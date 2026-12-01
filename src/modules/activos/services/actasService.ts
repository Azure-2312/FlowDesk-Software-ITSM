import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Actas de entrega de activos.
 * Cada vez que un activo pasa a un custodio (asignación o transferencia) se
 * genera un acta PENDIENTE; el custodio la firma en físico y el Gestor de
 * Activos la registra como firmada (registrarActaFirmada). Si el
 * activo cambia de manos o vuelve al stock antes de que la acepte, el acta
 * pendiente anterior queda ANULADA.
 */
export type TipoActa = "ENTREGA" | "TRANSFERENCIA";

export async function anularActasPendientes(idActivo: number, motivo: string) {
  await llamarProcedimiento("sp_acta_entrega_cambiar_estado_anular_actas_pendientes", [`[Anulada: ${motivo}]`, idActivo]);
}

/**
 * El custodio firma el acta en físico al recibir el equipo y el Gestor de
 * Activos registra la firma (los usuarios no consultan los equipos en el sistema).
 */
export async function registrarActaFirmada(idActivo: number, idUsuarioGestor: number) {
  const acta = await llamarFuncionFila<{ id_acta: number; id_usuario: number; estado_activo: string }>("fn_acta_entrega_obtener", [idActivo]);
  if (!acta) throw new ErrorDominio("El activo no tiene un acta de entrega pendiente.", 404);
  await llamarProcedimiento("sp_acta_entrega_cambiar_estado_acta_firmada_registrar", [acta.id_acta]);
  await llamarProcedimiento("sp_activo_historial_crear_acta_firmada_registrar", [idActivo, acta.estado_activo, acta.id_usuario, idUsuarioGestor]);
  return { mensaje: "Acta de entrega registrada como firmada." };
}

export async function registrarActaEntrega(idActivo: number, idCustodio: number, tipo: TipoActa, observaciones?: string | null) {
  await anularActasPendientes(idActivo, "el activo pasó a otro custodio");
  await llamarProcedimiento("sp_acta_entrega_crear", [idActivo, idCustodio, tipo, observaciones?.trim() || null]);
}
