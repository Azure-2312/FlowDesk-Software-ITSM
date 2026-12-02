import { llamarFuncion } from "@/shared/lib/db";

// Cambios cuya ventana se cruza con la del cambio que se programa. Feriados y
// congelamientos ya no se revisan: la fecha la decide quien programa.
export async function validarProgramacion(idCambio: number, inicio: string, fin: string) {
  const solapamiento = await llamarFuncion("fn_cambio_listar_programacion_validar", [idCambio, fin, inicio]);
  return { solapamiento };
}
