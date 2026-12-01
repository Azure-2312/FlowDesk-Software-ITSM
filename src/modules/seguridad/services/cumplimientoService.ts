import { llamarFuncion } from "@/shared/lib/db";

/** Cumplimiento de procesos: segregación de funciones y cambios irregulares. */

export async function detectarSod() {
  const autoaprobacionTickets = await llamarFuncion("fn_cumplimiento_autoaprobacion_tickets");

  const autoaprobacionCambios = await llamarFuncion("fn_cumplimiento_autoaprobacion_cambios");

  const aprobadorResolutor = await llamarFuncion("fn_cumplimiento_aprobador_resolutor");

  const perfilesIncompatibles = await llamarFuncion("fn_cumplimiento_perfiles_incompatibles");

  return {
    autoaprobacionTickets,
    autoaprobacionCambios,
    aprobadorResolutor,
    perfilesIncompatibles,
  };
}

export async function listarCambiosIrregulares() {
  const sinAutorizacion = await llamarFuncion("fn_cumplimiento_cambios_sin_autorizacion");

  const fueraDeVentana = await llamarFuncion("fn_cumplimiento_cambios_fuera_ventana");

  return { sinAutorizacion, fueraDeVentana };
}
