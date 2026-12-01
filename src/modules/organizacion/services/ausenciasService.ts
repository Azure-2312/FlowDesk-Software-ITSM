import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import type { SesionUsuario } from "@/types";
import {
  esPerfilSupervisor,
  exigirTecnicoActivo,
  exigirTecnicoDelSupervisor,
} from "./alcanceSupervisorService";

type Sesion = Pick<SesionUsuario, "id_usuario" | "perfilActivo">;

function validarRangoFechas(fechaDesde: string, fechaHasta: string) {
  const desde = new Date(fechaDesde);
  const hasta = new Date(fechaHasta);

  if (Number.isNaN(desde.getTime()) || Number.isNaN(hasta.getTime())) {
    throw new ErrorDominio("Las fechas de la ausencia no son válidas.");
  }

  if (hasta < desde) {
    throw new ErrorDominio("La fecha de fin no puede ser anterior a la fecha de inicio.");
  }
}

async function validarSolapamiento(
  idTecnico: number,
  fechaDesde: string,
  fechaHasta: string,
  idAusenciaExcluir?: number
) {
  const existente = await llamarFuncionFila<{ id_ausencia: number }>("fn_ausencia_cruzada", [
    idTecnico,
    fechaDesde,
    fechaHasta,
    idAusenciaExcluir ?? null,
  ]);

  if (existente) {
    throw new ErrorDominio(
      "El técnico ya tiene una ausencia que se cruza con ese rango de fechas.",
      409
    );
  }
}

async function validarReemplazo(
  idTecnico: number,
  valorReemplazo: unknown,
  sesion: Sesion
): Promise<number | null> {
  if (valorReemplazo === undefined || valorReemplazo === null || valorReemplazo === "") {
    return null;
  }

  const idReemplazo = Number(valorReemplazo);
  if (!Number.isInteger(idReemplazo) || idReemplazo <= 0) {
    throw new ErrorDominio("El técnico de reemplazo no es válido.");
  }

  if (idReemplazo === idTecnico) {
    throw new ErrorDominio(
      "El técnico de reemplazo debe ser distinto al técnico ausente."
    );
  }

  await exigirTecnicoActivo(idReemplazo);
  await exigirTecnicoDelSupervisor(idReemplazo, sesion);

  return idReemplazo;
}

async function validarReemplazoDisponible(
  idReemplazo: number | null,
  fechaDesde: string,
  fechaHasta: string
) {
  if (!idReemplazo) return;

  const ausencia = await llamarFuncionFila<{ id_ausencia: number; motivo: string }>("fn_ausencia_cruzada", [idReemplazo, fechaDesde, fechaHasta, null]);

  if (ausencia) {
    throw new ErrorDominio(
      "El técnico de reemplazo también tiene una ausencia en ese rango de fechas.",
      409
    );
  }
}

async function validarTurnosEnRango(
  idTecnico: number,
  fechaDesde: string,
  fechaHasta: string
) {
  const turno = await llamarFuncionFila<{ id_turno: number; fecha: string; turno: string }>("fn_turno_en_rango", [idTecnico, fechaDesde, fechaHasta]);

  if (turno) {
    throw new ErrorDominio(
      `El técnico tiene turnos asignados en ese rango (${turno.fecha} · ${turno.turno}). Elimina o reasigna los turnos antes de registrar la ausencia.`,
      409
    );
  }
}

export async function listarAusencias(sesion: Sesion) {
  const ausencias = await llamarFuncion<any>("fn_ausencia_listar", [esPerfilSupervisor(sesion) ? sesion.id_usuario : null]);

  return { ok: true, ausencias };
}

export async function crearAusencia(body: any, sesion: Sesion) {
  const { id_usuario_tecnico, id_usuario_reemplazo, fecha_desde, fecha_hasta, motivo } = body;

  if (!id_usuario_tecnico || !fecha_desde || !fecha_hasta || !motivo) {
    throw new ErrorDominio("Todos los campos son obligatorios");
  }

  const idTecnico = Number(id_usuario_tecnico);
  if (!Number.isInteger(idTecnico) || idTecnico <= 0) {
    throw new ErrorDominio("El técnico seleccionado no es válido.");
  }

  validarRangoFechas(fecha_desde, fecha_hasta);
  await exigirTecnicoActivo(idTecnico);
  await exigirTecnicoDelSupervisor(idTecnico, sesion);
  await validarSolapamiento(idTecnico, fecha_desde, fecha_hasta);
  await validarTurnosEnRango(idTecnico, fecha_desde, fecha_hasta);
  const idReemplazo = await validarReemplazo(
    idTecnico,
    id_usuario_reemplazo,
    sesion
  );
  await validarReemplazoDisponible(idReemplazo, fecha_desde, fecha_hasta);

  const creada = await llamarProcedimiento<{ id_ausencia: number }>(
    "sp_ausencia_crear",
    [idTecnico, idReemplazo, fecha_desde, fecha_hasta, motivo.trim(), sesion.id_usuario],
    1
  );
  const nueva = await llamarFuncionFila<any>("fn_ausencia_fila", [creada!.id_ausencia]);

  return { ok: true, ausencia: nueva };
}

export async function actualizarAusencia(body: any, sesion: Sesion) {
  const {
    id_ausencia,
    id_usuario_tecnico,
    id_usuario_reemplazo,
    fecha_desde,
    fecha_hasta,
    motivo,
  } = body;

  if (!id_ausencia || !id_usuario_tecnico || !fecha_desde || !fecha_hasta || !motivo) {
    throw new ErrorDominio("Todos los campos son obligatorios");
  }

  const idAusencia = Number(id_ausencia);
  const idTecnico = Number(id_usuario_tecnico);

  if (!Number.isInteger(idAusencia) || idAusencia <= 0) {
    throw new ErrorDominio("El identificador de la ausencia no es válido.");
  }
  if (!Number.isInteger(idTecnico) || idTecnico <= 0) {
    throw new ErrorDominio("El técnico seleccionado no es válido.");
  }

  const actual = await llamarFuncionFila<{
    id_usuario_tecnico: number;
    id_usuario_reemplazo: number | null;
  }>("fn_ausencia_fila", [idAusencia]);

  if (!actual) throw new ErrorDominio("Ausencia no encontrada", 404);

  await exigirTecnicoDelSupervisor(Number(actual.id_usuario_tecnico), sesion);
  await exigirTecnicoDelSupervisor(idTecnico, sesion);
  await exigirTecnicoActivo(idTecnico);
  validarRangoFechas(fecha_desde, fecha_hasta);
  await validarSolapamiento(idTecnico, fecha_desde, fecha_hasta, idAusencia);
  await validarTurnosEnRango(idTecnico, fecha_desde, fecha_hasta);

  const idReemplazo =
    id_usuario_reemplazo === undefined
      ? actual.id_usuario_reemplazo
      : await validarReemplazo(idTecnico, id_usuario_reemplazo, sesion);

  if (idReemplazo === idTecnico) {
    throw new ErrorDominio(
      "El técnico de reemplazo debe ser distinto al técnico ausente."
    );
  }
  await validarReemplazoDisponible(idReemplazo, fecha_desde, fecha_hasta);

  await llamarProcedimiento("sp_ausencia_actualizar", [idAusencia, idTecnico, idReemplazo, fecha_desde, fecha_hasta, motivo.trim()]);
  const actualizada = await llamarFuncionFila<any>("fn_ausencia_fila", [idAusencia]);

  if (!actualizada) throw new ErrorDominio("Ausencia no encontrada", 404);

  return { ok: true, ausencia: actualizada };
}

export async function eliminarAusencia(id: string | null, sesion: Sesion) {
  if (!id) throw new ErrorDominio("ID requerido");

  const idAusencia = Number(id);
  if (!Number.isInteger(idAusencia) || idAusencia <= 0) {
    throw new ErrorDominio("ID de ausencia inválido");
  }

  const actual = await llamarFuncionFila<{ id_usuario_tecnico: number }>("fn_ausencia_fila", [idAusencia]);

  if (!actual) throw new ErrorDominio("Ausencia no encontrada", 404);
  await exigirTecnicoDelSupervisor(Number(actual.id_usuario_tecnico), sesion);

  await llamarProcedimiento("sp_ausencia_eliminar", [idAusencia]);

  return { ok: true, mensaje: "Ausencia eliminada" };
}
