import { llamarProcedimiento } from "@/shared/lib/db";

/** Registra que un usuario quedó enterado de un cambio (idempotente). */
export async function registrarEnteradoCambio(idCambio: number, idUsuario: number) {
  if (idCambio) {
    await llamarProcedimiento("sp_cambio_enterado_crear", [idCambio, idUsuario]);
  }
  return { exito: true };
}
