import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/**
 * Contratos y cobertura, más renovaciones y vencimientos, para el Gestor de
 * Activos y Configuración.
 */

export async function listarContratos() {
  const [contratos, proveedores] = await Promise.all([
    llamarFuncion("fn_contrato_listar_contratos"),
    llamarFuncion("fn_proveedor_listar_contratos"),
  ]);
  return { contratos, proveedores };
}

export async function crearContrato(idUsuario: number, body: any) {
  const vCodigo = validarTexto(body.codigo, 3, 40, "El código del contrato", true);
  if (!vCodigo.valido) throw new ErrorDominio(vCodigo.mensaje!);
  const vNombre = validarTexto(body.nombre, 3, 200, "El nombre del contrato", true);
  if (!vNombre.valido) throw new ErrorDominio(vNombre.mensaje!);

  const codigo = String(body.codigo).trim().toUpperCase();
  const existe = await llamarFuncionFila<{ existe: boolean }>("fn_activo_existe_contrato_crear", [codigo]);
  if (existe?.existe) throw new ErrorDominio("Ya existe un contrato con ese código.", 409);

  const fila = await llamarProcedimientoFila<any>("sp_contrato_crear", [
      codigo, String(body.nombre).trim(),
      body.id_proveedor ? Number(body.id_proveedor) : null,
      body.tipo ?? null, body.descripcion ?? null,
      body.fecha_inicio ?? null, body.fecha_fin ?? null,
      body.monto !== undefined && body.monto !== "" ? Number(body.monto) : null,
      body.moneda ?? "PEN", body.cobertura ?? null,
      Boolean(body.renovacion_automatica),
      body.dias_aviso !== undefined && body.dias_aviso !== "" ? Number(body.dias_aviso) : 30,
      idUsuario,
    ], 4);
  return { mensaje: "Contrato registrado.", contrato: fila };
}

export async function actualizarContrato(idUsuario: number, body: any) {
  const idContrato = Number(body.id_contrato);
  if (!idContrato) throw new ErrorDominio("Falta el identificador del contrato.");
  const estado = body.estado ? String(body.estado).toUpperCase() : null;
  if (estado && !["VIGENTE", "POR_VENCER", "VENCIDO", "RENOVADO", "CANCELADO"].includes(estado)) {
    throw new ErrorDominio("Estado de contrato no válido.");
  }

  const fila = await llamarProcedimientoFila<any>("sp_contrato_actualizar", [
      estado, body.cobertura ?? null,
      body.monto !== undefined && body.monto !== "" ? Number(body.monto) : null,
      body.fecha_fin ?? null,
      body.renovacion_automatica === undefined ? null : Boolean(body.renovacion_automatica),
      body.dias_aviso !== undefined && body.dias_aviso !== "" ? Number(body.dias_aviso) : null,
      idContrato,
    ], 3);
  if (!fila) throw new ErrorDominio("El contrato no existe.", 404);
  return { mensaje: "Contrato actualizado.", contrato: fila };
}

export async function listarRenovaciones() {
  const [porVencer, renovaciones, contratos] = await Promise.all([
    llamarFuncion("fn_contrato_listar_renovaciones"),
    llamarFuncion("fn_renovacion_contrato_listar"),
    llamarFuncion("fn_contrato_catalogo_por_nombre"),
  ]);
  return { porVencer, renovaciones, contratos };
}

export async function crearRenovacion(idUsuario: number, body: any) {
  const idContrato = Number(body.id_contrato);
  if (!idContrato) throw new ErrorDominio("Debes indicar el contrato a renovar.");
  const contrato = await llamarFuncionFila<{ id_contrato: number }>("fn_contrato_obtener", [idContrato]);
  if (!contrato) throw new ErrorDominio("El contrato no existe.", 404);

  const fila = await llamarProcedimientoFila<any>("sp_renovacion_contrato_crear", [
      idContrato,
      body.monto_propuesto !== undefined && body.monto_propuesto !== "" ? Number(body.monto_propuesto) : null,
      idUsuario,
      body.comentario ?? null,
    ], 3);
  return { mensaje: "Solicitud de renovación registrada.", renovacion: fila };
}

export async function resolverRenovacion(idUsuario: number, body: any) {
  const idRenovacion = Number(body.id_renovacion);
  if (!idRenovacion) throw new ErrorDominio("Falta el identificador de la renovación.");
  const estado = String(body.estado || "").toUpperCase();
  if (!["APROBADA", "RECHAZADA", "EJECUTADA"].includes(estado)) {
    throw new ErrorDominio("Estado de renovación no válido.");
  }

  const fila = await llamarProcedimientoFila<any>("sp_renovacion_contrato_cambiar_estado", [estado, body.comentario ?? null, idRenovacion], 3);
  if (!fila) throw new ErrorDominio("La renovación no existe.", 404);

  if (estado === "EJECUTADA") {
    await llamarProcedimiento("sp_contrato_cambiar_estado", [fila.id_contrato]);
  }
  return { mensaje: "Renovación actualizada.", renovacion: fila };
}
