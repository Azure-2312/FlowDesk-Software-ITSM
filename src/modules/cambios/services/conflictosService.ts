import { llamarFuncion } from "@/shared/lib/db";

export async function validarProgramacion(idCambio: number, inicio: string, fin: string) {
  const solapamiento = await llamarFuncion("fn_cambio_listar_programacion_validar", [idCambio, fin, inicio]);

  const congelamiento = await llamarFuncion("fn_periodos_congelamiento_listar_programacion_validar", [fin, inicio]);

  const feriado = await llamarFuncion("fn_calendario_feriados_listar_programacion_validar", [fin, inicio]);

  return { solapamiento, congelamiento, feriado };
}
