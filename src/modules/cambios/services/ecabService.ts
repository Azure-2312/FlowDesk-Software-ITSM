import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Comité de Emergencia (ECAB): dictamen de cambios de tipo EMERGENCIA.
 * Lógica de dominio del cambio, movida desde el portal del Aprobador
 * (`src/modules/perfiles/aprobador`) para que el rol solo conserve su UI.
 */

export async function listarEmergencias() {
  const pendientes = await llamarFuncion("fn_cambio_listar_emergencias");

  const recientes = await llamarFuncion("fn_ecab_decision_listar");

  return { pendientes, recientes };
}

export async function resolverEmergencia(
  idUsuario: number,
  idCambio: number,
  decision: string,
  condiciones?: string,
  plazoHoras?: number
) {
  const normalizada = String(decision || "").toUpperCase();
  if (!["APROBADO", "RECHAZADO"].includes(normalizada)) throw new ErrorDominio("La decisión debe ser APROBADO o RECHAZADO.");

  const cambio = await llamarFuncionFila<{ id_estado: number; tipo_cambio: string }>("fn_cambio_obtener_emergencia_resolver", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (cambio.tipo_cambio !== "EMERGENCIA") throw new ErrorDominio("Solo se dictaminan cambios de emergencia en el ECAB.", 409);

  const existente = await llamarFuncionFila<{ existe: boolean }>("fn_cambio_existe_emergencia_resolver", [idCambio]);
  if (existente?.existe) throw new ErrorDominio("Este cambio ya tiene un dictamen del ECAB.", 409);

  const fila = await llamarProcedimientoFila<any>("sp_ecab_decision_crear", [idCambio, normalizada, condiciones ?? null, plazoHoras ?? null, idUsuario], 5);

  if (normalizada === "APROBADO") {
    await llamarProcedimiento("sp_cambio_aprobar_emergencia", [idCambio]);
  } else {
    await llamarProcedimiento("sp_cambio_rechazar_emergencia", [idCambio]);
  }

  return { mensaje: "Dictamen del ECAB registrado.", decision: fila };
}
