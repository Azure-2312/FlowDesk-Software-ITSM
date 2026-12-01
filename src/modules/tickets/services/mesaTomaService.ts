import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarCargaTecnico } from "./tecnicoCargaService";

export interface UsuarioTecnico {
  idUsuario: number;
  nombres: string;
}

/**
 * Toma atómicamente un ticket de la cola del departamento del técnico y deja
 * constancia en la bitácora de comentarios.
 */
export async function tomarTicketDeMesa(idTicket: number, usuario: UsuarioTecnico) {
  if (!Number.isInteger(idTicket) || idTicket <= 0) {
    throw new ErrorDominio("ID de ticket inválido");
  }

  const tecnico = await llamarFuncionFila<{ id_departamento: number }>("fn_tecnico_departamento", [usuario.idUsuario]);
  if (!tecnico) {
    throw new ErrorDominio("No tienes un departamento técnico asignado.", 403);
  }

  // Validación de saturación de capacidad del técnico (RN-16)
  await validarCargaTecnico(usuario.idUsuario, idTicket);

  // Asigna el ticket y deja la constancia en la bitácora en una sola operación.
  const ticketTomado = await llamarProcedimiento<{
    id_ticket: number;
    codigo_ticket: string;
    titulo: string;
    id_estado: number;
  }>(
    "sp_ticket_tomar",
    [idTicket, usuario.idUsuario, tecnico.id_departamento, `Ticket tomado para atención por el especialista ${usuario.nombres}.`],
    4
  );

  if (!ticketTomado?.id_ticket) {
    throw new ErrorDominio(
      "El ticket ya fue tomado por otro especialista, no pertenece a tu departamento o no está disponible (resuelto, cerrado, cancelado o pendiente de aprobación).",
      409
    );
  }

  return ticketTomado;
}
