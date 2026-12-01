import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface FiltrosAsignacionesLicencia {
  idLicencia?: string | null;
  activas?: string | null;
}

export async function listarAsignacionesLicencia(filtros: FiltrosAsignacionesLicencia) {
  const { idLicencia, activas } = filtros;

  return llamarFuncion("fn_licencia_asignacion_listar", [idLicencia ? Number(idLicencia) : null, activas === "1"]);
}

export async function crearAsignacionLicencia(sesion: any, body: any) {
  const { id_licencia, id_usuario, id_activo, fecha_asignacion } = body;

  if (!id_licencia || (!id_usuario && !id_activo)) {
    throw new ErrorDominio("Debe indicar la licencia y al menos un usuario o activo destinatario.");
  }

  const lic = await llamarFuncionFila<{ id_licencia: number; cantidad_adquirida: number; cantidad_en_uso: number }>("fn_licencia_software_obtener_asignacion_licencia_crear", [Number(id_licencia)]);

  if (!lic) {
    throw new ErrorDominio("Licencia no encontrada o inactiva.", 404);
  }

  if (lic.cantidad_en_uso >= lic.cantidad_adquirida) {
    throw new ErrorDominio("No hay cupos disponibles para esta licencia (capacidad agotada).");
  }

  let row;
  try {
    row = await llamarProcedimientoFila("sp_licencia_asignacion_crear", [
        Number(id_licencia),
        id_usuario ? Number(id_usuario) : null,
        id_activo ? Number(id_activo) : null,
        fecha_asignacion || null,
        sesion.id_usuario,
      ], 8);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe una asignación activa de esta licencia para el destinatario.");
    }
    throw error;
  }

  await llamarProcedimiento("sp_licencia_software_actualizar_asignacion_licencia_crear", [Number(id_licencia)]);

  return { mensaje: "Licencia asignada exitosamente.", asignacion: row };
}

export async function revocarAsignacionLicencia(body: any) {
  const { id_asignacion, motivo_devolucion } = body;

  if (!id_asignacion) {
    throw new ErrorDominio("ID de asignación requerido.");
  }

  const actual = await llamarFuncionFila<{ id_asignacion: number; id_licencia: number; fecha_devolucion: string | null }>("fn_licencia_asignacion_obtener", [Number(id_asignacion)]);

  if (!actual) {
    throw new ErrorDominio("Asignación no encontrada.", 404);
  }

  if (actual.fecha_devolucion) {
    throw new ErrorDominio("Esta asignación ya fue devuelta/revocada anteriormente.");
  }

  const row = await llamarProcedimientoFila("sp_licencia_asignacion_actualizar", [motivo_devolucion?.trim() || "Devolución regular de activo/licencia", Number(id_asignacion)], 8);

  await llamarProcedimiento("sp_licencia_software_actualizar_revocar_asignacion_licencia", [actual.id_licencia]);

  return { mensaje: "Licencia revocada y reincorporada al inventario disponible.", asignacion: row };
}
