import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { ComentarioTicket, Ticket } from "@/types";
import { validarTexto } from "@/shared/lib/validaciones";

export async function crearComentarioTicket(sesion: any, idTicket: number, body: any) {
  const { comentario, es_interno } = body;

  const vCom = validarTexto(comentario, 2, 2000, "El comentario", true);
  if (!vCom.valido) {
    throw new ErrorDominio(vCom.mensaje!);
  }

  const ticket = await llamarFuncionFila<Ticket>("fn_ticket_para_comentar", [idTicket]);

  if (!ticket) {
    throw new ErrorDominio("Ticket no encontrado", 404);
  }

  const idPerfil = sesion.perfilActivo?.id_perfil;
  let puedeComentar = false;
  if (idPerfil === 1) {
    puedeComentar = true;
  } else if (idPerfil === 3) {
    puedeComentar = ticket.id_usuario_solicitante === sesion.id_usuario;
  } else if (idPerfil === 2) {
    puedeComentar = ticket.id_usuario_asignado === sesion.id_usuario;
  } else if (idPerfil === 4) {
    puedeComentar = true;
  } else if (idPerfil === 5) {
    const gestor = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [sesion.id_usuario, true]);
    puedeComentar = !!gestor?.id_departamento_empresa && ticket.id_departamento_empresa === gestor.id_departamento_empresa;
  }
  if (!puedeComentar) {
    throw new ErrorDominio("No tienes permiso para comentar en este ticket.", 403);
  }

  const userRow = await llamarFuncionFila<{ nivel_prioridad: number }>("fn_usuario_nivel_prioridad", [sesion.id_usuario]);
  const esPersonalTI = [1, 2, 4, 6, 8, 9, 10].includes(idPerfil || 0);
  const esPrioridadEjecutivaOVip = Number(userRow?.nivel_prioridad || 5) <= 2;
  const tienePermisoInterno = esPersonalTI || esPrioridadEjecutivaOVip;

  const esNotaInternaSegura = tienePermisoInterno && Boolean(es_interno);

  const creado = await llamarProcedimiento<{ id_comentario: number }>(
    "sp_ticket_comentar",
    [idTicket, sesion.id_usuario, comentario.trim(), esNotaInternaSegura],
    1
  );
  const res = await llamarFuncionFila<ComentarioTicket>("fn_ticket_comentario", [creado!.id_comentario]);

  return { comentario: res };
}
