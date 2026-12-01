import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/** Detección de conflictos de calendario y capacidad para el Gestor de Cambios. */

export async function detectarConflictos() {
  const [solapamientos, congelamientos, feriados, capacidad, duracionMaxima] = await Promise.all([
    llamarFuncion("fn_cambio_conflictos_ci"),
    llamarFuncion("fn_cambio_conflictos_congelamiento"),
    llamarFuncion("fn_cambio_conflictos_feriado"),
    llamarFuncion("fn_cambio_conflictos_capacidad", [5]),
    llamarFuncionFila<{ duracion_maxima_horas: number }>("fn_configuracion_rfc_obtener_detectar_conflictos"),
  ]);

  const maxDuracion = duracionMaxima?.duracion_maxima_horas ?? 12;
  const duraciones = await llamarFuncion("fn_cambio_conflictos_duracion", [maxDuracion]);

  return {
    solapamientos,
    congelamientos,
    feriados,
    capacidad,
    duraciones,
    parametros: { max_simultaneo: 5, duracion_maxima_horas: maxDuracion },
  };
}

export async function validarProgramacion(idCambio: number, inicio: string, fin: string) {
  const solapamiento = await llamarFuncion("fn_cambio_listar_programacion_validar", [idCambio, fin, inicio]);

  const congelamiento = await llamarFuncion("fn_periodos_congelamiento_listar_programacion_validar", [fin, inicio]);

  const feriado = await llamarFuncion("fn_calendario_feriados_listar_programacion_validar", [fin, inicio]);

  return { solapamiento, congelamiento, feriado };
}
