import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import type { SesionUsuario } from "@/types";
import {
  esPerfilSupervisor,
  exigirTecnicoActivo,
  exigirTecnicoDelSupervisor,
} from "./alcanceSupervisorService";

export const TURNOS_VALIDOS = ["MANANA", "TARDE", "NOCHE", "GUARDIA_24X7"] as const;
export type TurnoOperativo = (typeof TURNOS_VALIDOS)[number];

interface FiltrosTurnos {
  desde?: string | null;
  hasta?: string | null;
  idUsuario?: string | null;
}

type Sesion = Pick<SesionUsuario, "id_usuario" | "perfilActivo">;

function normalizarFechaTurno(valor: unknown): string {
  const texto = String(valor ?? "").trim().slice(0, 10);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(texto)) {
    throw new ErrorDominio("La fecha del turno no es válida.");
  }

  const [anio, mes, dia] = texto.split("-").map(Number);
  const fecha = new Date(anio, mes - 1, dia);
  if (
    Number.isNaN(fecha.getTime()) ||
    fecha.getFullYear() !== anio ||
    fecha.getMonth() !== mes - 1 ||
    fecha.getDate() !== dia
  ) {
    throw new ErrorDominio("La fecha del turno no es válida.");
  }

  return texto;
}

function normalizarTurno(valor: unknown): TurnoOperativo {
  const turno = String(valor ?? "").trim().toUpperCase() as TurnoOperativo;
  if (!TURNOS_VALIDOS.includes(turno)) {
    throw new ErrorDominio("El turno seleccionado no es válido.");
  }
  return turno;
}

export async function listarTurnos(
  sesion: Sesion,
  filtros: FiltrosTurnos = {}
) {
  let idTecnico: number | null = null;
  const desde = filtros.desde ? normalizarFechaTurno(filtros.desde) : null;
  const hasta = filtros.hasta ? normalizarFechaTurno(filtros.hasta) : null;
  if (filtros.idUsuario) {
    idTecnico = Number(filtros.idUsuario);
    if (!Number.isInteger(idTecnico) || idTecnico <= 0) {
      throw new ErrorDominio("El técnico seleccionado no es válido.");
    }
  }

  const turnos = await llamarFuncion<any>("fn_turno_listar", [desde, hasta, idTecnico, esPerfilSupervisor(sesion) ? sesion.id_usuario : null]);

  return { ok: true, turnos };
}

export async function crearTurno(body: any, sesion: Sesion) {
  const { id_usuario_tecnico, fecha, turno, notas } = body;

  if (!id_usuario_tecnico || !fecha || !turno) {
    throw new ErrorDominio("Técnico, fecha y turno son obligatorios.");
  }

  const idTecnico = Number(id_usuario_tecnico);
  if (!Number.isInteger(idTecnico) || idTecnico <= 0) {
    throw new ErrorDominio("El técnico seleccionado no es válido.");
  }

  const fechaTurno = normalizarFechaTurno(fecha);
  const turnoNormalizado = normalizarTurno(turno);

  await exigirTecnicoActivo(idTecnico);
  await exigirTecnicoDelSupervisor(idTecnico, sesion);

  const ausencia = await llamarFuncionFila<{ id_ausencia: number }>("fn_ausencia_cruzada", [idTecnico, fechaTurno, fechaTurno, null]);

  if (ausencia) {
    throw new ErrorDominio(
      "No se puede asignar el turno: el técnico tiene una ausencia registrada para esa fecha.",
      409
    );
  }

  const guardado = await llamarProcedimiento<{ id_turno: number }>(
    "sp_turno_guardar",
    [
      idTecnico,
      fechaTurno,
      turnoNormalizado,
      notas ? String(notas).trim().slice(0, 255) : null,
      sesion.id_usuario,
    ],
    1
  );
  const turnoGuardado = await llamarFuncionFila<any>("fn_turno_fila", [guardado!.id_turno]);

  return { ok: true, turno: turnoGuardado };
}

export async function eliminarTurno(id: string | null, sesion: Sesion) {
  if (!id) throw new ErrorDominio("ID requerido");

  const idTurno = Number(id);
  if (!Number.isInteger(idTurno) || idTurno <= 0) {
    throw new ErrorDominio("ID de turno inválido");
  }

  const actual = await llamarFuncionFila<{ id_usuario_tecnico: number }>("fn_turno_fila", [idTurno]);

  if (!actual) throw new ErrorDominio("Turno no encontrado", 404);
  await exigirTecnicoDelSupervisor(Number(actual.id_usuario_tecnico), sesion);

  await llamarProcedimiento("sp_turno_eliminar", [idTurno]);

  return { ok: true, mensaje: "Turno eliminado" };
}
