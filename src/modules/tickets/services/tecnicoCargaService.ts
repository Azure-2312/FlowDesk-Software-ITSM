import { llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Tope de tickets activos cuando la ficha del técnico no tiene uno propio.
 * Es el mismo valor que usa la ficha al dar de alta un técnico.
 */
export const CAPACIDAD_POR_DEFECTO = 8;

/**
 * Valida que se pueda asignar trabajo a un técnico (asignación del Supervisor o
 * toma del propio técnico):
 * - no tiene una ausencia registrada para hoy ni está marcado de vacaciones o licencia;
 * - no alcanzó el tope de tickets activos de su ficha (Abierto, Asignado,
 *   En proceso, En espera).
 *
 * @param idTecnico ID del usuario técnico
 * @param idTicketExcluir ID del ticket actual si es una reasignación o actualización
 */
export async function validarCargaTecnico(
  idTecnico: number,
  idTicketExcluir?: number
): Promise<{ cargaActual: number; disponible: boolean }> {
  if (!idTecnico || isNaN(idTecnico)) {
    return { cargaActual: 0, disponible: true };
  }

  const hoy = new Date().toLocaleDateString("en-CA", { timeZone: "America/Lima" });
  const ausencia = await llamarFuncionFila<{ id_ausencia: number; motivo: string }>("fn_ausencia_cruzada", [idTecnico, hoy, hoy, null]);
  if (ausencia) {
    throw new ErrorDominio(
      `El técnico tiene una ausencia registrada para hoy (${ausencia.motivo}). Asigna el ticket a su reemplazo o a otro técnico disponible.`,
      422
    );
  }

  const ficha = await llamarFuncionFila<{ capacidad_maxima_tickets: number | null; estado_operativo: string | null }>("fn_tecnico_fila", [idTecnico]);
  if (ficha?.estado_operativo === "VACACIONES") {
    throw new ErrorDominio("El técnico está de vacaciones o con licencia. Asigna el ticket a otro técnico disponible.", 422);
  }
  const capacidad = Number(ficha?.capacidad_maxima_tickets) > 0 ? Number(ficha?.capacidad_maxima_tickets) : CAPACIDAD_POR_DEFECTO;

  const idExcluirNum = Number(idTicketExcluir);
  const excluir = idTicketExcluir && !isNaN(idExcluirNum) ? idExcluirNum : null;
  const res = await llamarFuncionFila<{ total: string }>("fn_tecnico_carga", [idTecnico, excluir]);

  const cargaActual = parseInt(res?.total || "0", 10);
  if (cargaActual >= capacidad) {
    throw new ErrorDominio(
      `El técnico ya tiene ${cargaActual} tickets activos y su tope es ${capacidad}. Debe resolver o liberar casos antes de recibir otro.`,
      422
    );
  }

  return { cargaActual, disponible: true };
}
