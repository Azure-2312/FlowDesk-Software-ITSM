import { randomUUID } from "crypto";
import { llamarFuncion, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarCelular, validarCorreo, validarRuc } from "@/shared/lib/validaciones";

export const ESTADOS_PROVEEDOR = ["ACTIVO", "EN_REVISION", "VENCIDO", "INACTIVO"] as const;

export interface DatosProveedor {
  nombre?: unknown;
  ruc?: unknown;
  tipo_servicio?: unknown;
  contacto_nombre?: unknown;
  contacto_correo?: unknown;
  contacto_telefono?: unknown;
  numero_contrato?: unknown;
  fecha_inicio?: unknown;
  fecha_vencimiento?: unknown;
  servicio_soportado?: unknown;
  compromiso_sla?: unknown;
  evaluacion_desempeno?: unknown;
  estado?: unknown;
  observaciones?: unknown;
}

/** Lista proveedores; el Gestor de Activos puede incluir los inactivos. */
export async function listarProveedores(incluirInactivos: boolean) {
  return llamarFuncion("fn_proveedor_listar", [incluirInactivos]);
}

function textoOpcional(valor: unknown): string | null {
  const texto = String(valor ?? "").trim();
  return texto || null;
}

export async function crearProveedor(datos: DatosProveedor, idUsuario: number) {
  const nombre = String(datos.nombre || "").trim();
  const tipo = String(datos.tipo_servicio || "").trim();
  if (!nombre || !tipo) {
    throw new ErrorDominio("Proveedor y tipo de servicio son obligatorios");
  }

  const evaluacion =
    datos.evaluacion_desempeno === "" || datos.evaluacion_desempeno == null
      ? null
      : Number(datos.evaluacion_desempeno);
  if (evaluacion !== null && (!Number.isInteger(evaluacion) || evaluacion < 1 || evaluacion > 5)) {
    throw new ErrorDominio("La evaluación debe ser de 1 a 5");
  }

  // El RUC vive solo en proveedor_ti.ruc: es el mismo dato que usa Facturación electrónica.
  const ruc = textoOpcional(datos.ruc);
  const vRuc = validarRuc(ruc, false);
  if (!vRuc.valido) throw new ErrorDominio(vRuc.mensaje!);
  const vCorreo = validarCorreo(textoOpcional(datos.contacto_correo), "El correo de contacto", false);
  if (!vCorreo.valido) throw new ErrorDominio(vCorreo.mensaje!);
  const vCelular = validarCelular(textoOpcional(datos.contacto_telefono), false);
  if (!vCelular.valido) throw new ErrorDominio(vCelular.mensaje!);

  const codigo = `PRV-${randomUUID().slice(0, 8).toUpperCase()}`;
  const values = [
    codigo,
    nombre,
    ruc,
    tipo,
    textoOpcional(datos.contacto_nombre),
    textoOpcional(datos.contacto_correo),
    textoOpcional(datos.contacto_telefono),
    textoOpcional(datos.numero_contrato),
    datos.fecha_inicio || null,
    datos.fecha_vencimiento || null,
    textoOpcional(datos.servicio_soportado),
    textoOpcional(datos.compromiso_sla),
    evaluacion,
    String(datos.estado || "ACTIVO").toUpperCase(),
    textoOpcional(datos.observaciones),
    idUsuario,
  ];

  try {
    return await llamarProcedimiento("sp_proveedor_crear", values, 8);
  } catch (e: any) {
    if (e?.code === "23505" && String(e?.constraint || "").includes("ruc")) {
      throw new ErrorDominio("Ya existe otro proveedor activo con ese RUC.", 409);
    }
    throw e;
  }
}

export async function actualizarProveedor(
  id: number,
  datos: { estado?: unknown; observaciones?: unknown },
  idUsuario: number
) {
  const estado = String(datos.estado || "ACTIVO").toUpperCase();
  if (!(ESTADOS_PROVEEDOR as readonly string[]).includes(estado)) {
    throw new ErrorDominio("Estado no válido");
  }

  // Al reactivar, el índice único puede rechazar el RUC si ya lo usa otro proveedor activo.
  const fila = await llamarProcedimiento<any>(
    "sp_proveedor_actualizar",
    [id, estado, datos.observaciones === undefined ? null : String(datos.observaciones).trim(), idUsuario],
    5
  ).catch((e: any) => {
    if (e?.code === "23505" && String(e?.constraint || "").includes("ruc")) {
      throw new ErrorDominio("Ya existe otro proveedor activo con ese RUC.", 409);
    }
    throw e;
  });
  if (!fila?.id_proveedor) {
    throw new ErrorDominio("Proveedor no encontrado", 404);
  }
  return fila;
}
