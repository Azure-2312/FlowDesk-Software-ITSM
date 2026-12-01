import { llamarFuncion } from "@/shared/lib/db";

/**
 * Disposición de activos dados de baja (solo lectura): motivo de la baja,
 * CI asociados y sustento en el historial. Lectura de dominio movida desde
 * src/modules/perfiles/auditor para que el rol solo conserve su UI.
 */
export async function listarBajasDisposicion() {
  return llamarFuncion("fn_activo_listar_bajas_disposicion");
}
