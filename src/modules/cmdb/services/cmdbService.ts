import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface FiltrosCmdb {
  tipo?: string | null;
  criticidad?: string | null;
  estado?: string | null; // "activos", "inactivos", "todos"
}

export async function listarCmdb(filtros: FiltrosCmdb) {
  const { tipo, criticidad, estado } = filtros;

  // Por defecto, solo los activos.
  const activo = estado === "todos" ? null : estado !== "inactivos";

  const elementos = await llamarFuncion("fn_elemento_configuracion_listar_cmdb", [activo, tipo ? tipo.toUpperCase() : null, criticidad ? criticidad.toUpperCase() : null]);

  const relaciones = await llamarFuncion("fn_ci_relacion_listar_cmdb");

  return { elementos, relaciones };
}

export async function crearCi(sesion: any, body: any) {
  const {
    codigo_ci,
    nombre,
    tipo_ci,
    ambiente,
    ip_principal,
    version_software,
    criticidad,
    id_activo,
    id_departamento_soporte,
    relacion, // opcional { id_ci_padre, tipo_relacion }
  } = body;

  if (!codigo_ci || !nombre || !tipo_ci || !ambiente || !criticidad) {
    throw new ErrorDominio("Código, nombre, tipo, ambiente y criticidad son obligatorios para el CI.");
  }

  let ciRow: { id_ci: number; codigo_ci: string; nombre: string } | null;
  try {
    ciRow = await llamarProcedimientoFila<{ id_ci: number; codigo_ci: string; nombre: string }>("sp_elemento_configuracion_crear", [
      codigo_ci.trim().toUpperCase(),
      nombre.trim(),
      tipo_ci.toUpperCase(),
      ambiente.toUpperCase(),
      ip_principal ? ip_principal.trim() : null,
      version_software ? version_software.trim() : null,
      criticidad.toUpperCase(),
      id_activo || null,
      id_departamento_soporte || 4,
      sesion.id_usuario,
    ], 3);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe un Elemento de Configuración con ese código CI.");
    }
    throw error;
  }

  if (ciRow && relacion?.id_ci_padre) {
    await llamarProcedimiento("sp_ci_relacion_crear", [relacion.id_ci_padre, ciRow.id_ci, relacion.tipo_relacion || "DEPENDE_DE"]);
  }

  return { mensaje: "Elemento de Configuración (CI) registrado exitosamente.", ci: ciRow };
}

export async function actualizarCi(sesion: any, body: any) {
  const { id_ci } = body;

  if (!id_ci) {
    throw new ErrorDominio("ID de CI requerido");
  }

  const actual = await llamarFuncionFila<any>("fn_elemento_configuracion_obtener_ci_actualizar", [id_ci]);
  if (!actual) {
    throw new ErrorDominio("CI no encontrado", 404);
  }

  let nuevoEstado = actual.estado_registro;
  let motivoInactivacion = actual.motivo_inactivacion;
  let fechaInactivacion = actual.fecha_inactivacion;
  let usuarioInactivacion = actual.usuario_inactivacion;

  if (body.estado_registro !== undefined) {
    nuevoEstado = Boolean(body.estado_registro);
    if (!nuevoEstado) {
      if (!body.motivo_inactivacion || typeof body.motivo_inactivacion !== "string" || body.motivo_inactivacion.trim().length < 5) {
        throw new ErrorDominio("Debe ingresar una justificación detallada (mínimo 5 caracteres) para dar de baja el CI.");
      }
      motivoInactivacion = body.motivo_inactivacion.trim();
      fechaInactivacion = new Date();
      usuarioInactivacion = sesion.id_usuario;
    } else {
      motivoInactivacion = null;
      fechaInactivacion = null;
      usuarioInactivacion = null;
    }
  }

  const codigo_ci = body.codigo_ci !== undefined ? body.codigo_ci.trim().toUpperCase() : actual.codigo_ci;
  const nombre = body.nombre !== undefined ? body.nombre.trim() : actual.nombre;
  const tipo_ci = body.tipo_ci !== undefined ? body.tipo_ci.toUpperCase() : actual.tipo_ci;
  const ambiente = body.ambiente !== undefined ? body.ambiente.toUpperCase() : actual.ambiente;
  const ip_principal = body.ip_principal !== undefined ? (body.ip_principal.trim() || null) : actual.ip_principal;
  const version_software = body.version_software !== undefined ? (body.version_software.trim() || null) : actual.version_software;
  const criticidad = body.criticidad !== undefined ? body.criticidad.toUpperCase() : actual.criticidad;
  const id_departamento_soporte = body.id_departamento_soporte !== undefined ? body.id_departamento_soporte : actual.id_departamento_soporte;

  let actualizado;
  try {
    actualizado = await llamarProcedimientoFila("sp_elemento_configuracion_actualizar", [
        codigo_ci,
        nombre,
        tipo_ci,
        ambiente,
        ip_principal,
        version_software,
        criticidad,
        id_departamento_soporte,
        nuevoEstado,
        motivoInactivacion,
        fechaInactivacion,
        usuarioInactivacion,
        id_ci,
      ], 16);
  } catch (err: any) {
    if (err?.code === "23505") {
      throw new ErrorDominio("Ya existe un CI con ese código.");
    }
    throw err;
  }

  return { mensaje: "Elemento de configuración actualizado exitosamente", ci: actualizado };
}
