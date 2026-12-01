import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { UMBRAL_MONTO_APROBACION as UMBRAL_MONTO } from "@/shared/lib/parametros";

/**
 * Aprobaciones por monto sobre el ciclo de vida del activo/software:
 * bajas de activos y renovaciones de licencias que superan el umbral.
 * Lógica de dominio movida desde el portal del Aprobador
 * (`src/modules/perfiles/aprobador`) para que el rol solo conserve su UI.
 */

export async function listarBajasPorMonto() {
  return llamarFuncion("fn_solicitud_baja_activo_listar_bajas_por_monto", [UMBRAL_MONTO]);
}

export async function listarRenovaciones() {
  return llamarFuncion("fn_licencia_software_listar_renovaciones", [UMBRAL_MONTO]);
}

export async function listarHistorialRenovaciones() {
  return llamarFuncion("fn_aprobacion_monto_listar");
}

export async function resolverRenovacion(idUsuario: number, idLicencia: number, decision: string, comentario?: string) {
  const normalizada = String(decision || "").toUpperCase();
  if (!["APROBADO", "RECHAZADO"].includes(normalizada)) throw new ErrorDominio("La decisión debe ser APROBADO o RECHAZADO.");
  if (!comentario || String(comentario).trim().length < 3) throw new ErrorDominio("El comentario de la decisión es obligatorio.");

  const licencia = await llamarFuncionFila<any>("fn_licencia_software_obtener_renovacion_resolver", [idLicencia]);
  if (!licencia) throw new ErrorDominio("La licencia no existe.", 404);
  const pendiente = await llamarFuncionFila<{ en_ventana: boolean; decidida: boolean }>("fn_licencia_software_renovacion_en_ventana", [idLicencia]);
  if (pendiente?.decidida) throw new ErrorDominio("La renovación de este periodo ya fue decidida.", 409);
  if (!pendiente?.en_ventana) throw new ErrorDominio("La licencia todavía no está dentro de los 90 días previos a su vencimiento.", 409);
  if (Number(licencia.costo_anual) < UMBRAL_MONTO) {
    throw new ErrorDominio(`El monto no alcanza el umbral de autorización (${UMBRAL_MONTO}).`, 409);
  }

  await llamarProcedimiento("sp_aprobacion_monto_crear_renovacion_resolver", [idLicencia, licencia.costo_anual, normalizada, String(comentario).trim(), idUsuario]);

  if (normalizada === "APROBADO") {
    await llamarProcedimiento("sp_licencia_software_actualizar_renovacion_resolver", [idLicencia]);
  }

  return {
    mensaje: normalizada === "APROBADO"
      ? "Renovación aprobada: la licencia vence un año más tarde."
      : "Renovación rechazada: la licencia no se renovará en este periodo.",
  };
}
