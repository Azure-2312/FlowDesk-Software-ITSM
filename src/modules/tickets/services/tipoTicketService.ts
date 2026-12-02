import { llamarFuncionFila } from "@/shared/lib/db";

/**
 * Resuelve el identificador del tipo de ticket a partir de su codigo
 * (por ejemplo "INCIDENTE"). Devuelve undefined si el tipo no existe o
 * esta inactivo.
 */
export async function obtenerIdTipoTicketPorCodigo(codigo: string): Promise<number | undefined> {
  const tipo = await llamarFuncionFila<{ id_tipo_ticket: number }>("fn_ticket_tipo_por_codigo", [codigo]);
  return tipo?.id_tipo_ticket;
}

/**
 * Comprueba que un ticket existe y pertenece al tipo de ticket indicado.
 * Lo usan las rutas de incidentes y de solicitudes para exponer solo su tipo.
 */
export async function validarTipoTicket(
  idTicket: string | number,
  codigo: string
): Promise<boolean> {
  const tipo = await llamarFuncionFila<{ id_tipo_ticket: number }>("fn_ticket_tipo_por_codigo", [codigo]);
  const ticket = await llamarFuncionFila<{ id_tipo_ticket: number }>("fn_ticket_tipo", [idTicket]);
  if (!tipo || !ticket) return false;
  return Number(tipo.id_tipo_ticket) === Number(ticket.id_tipo_ticket);
}
