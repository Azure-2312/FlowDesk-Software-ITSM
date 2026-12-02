import { llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Acciones del Supervisor (perfil 4) sobre cambios cuya lógica es de dominio y
 * no depende de su área: aprobación técnica y reprogramación de la ventana.
 * Movidas desde src/modules/perfiles/supervisor para que el rol solo conserve
 * su UI y su alcance (consultas filtradas por departamento).
 */

/**
 * Concepto técnico del Supervisor sobre una RFC en evaluación. Queda registrado
 * en la RFC para que lo vea el CAB, pero NO la aprueba ni la rechaza: eso lo
 * decide la votación del CAB (o el ECAB en emergencias). Solo sobre RFC de
 * técnicos de sus grupos; el Administrador, sobre cualquiera.
 */
export async function resolverAprobacionTecnica(
  idUsuario: number,
  idCambio: number,
  decision: string,
  comentario?: string,
  esAdministrador = false
) {
  // La pantalla envía APROBADO u OBSERVADO; se aceptan ambos vocabularios.
  const d = String(decision || "").toUpperCase();
  const normalizada = ["APROBAR", "APROBADO"].includes(d) ? "APROBAR"
    : ["RECHAZAR", "RECHAZADO", "OBSERVADO"].includes(d) ? "RECHAZAR" : "";
  if (!normalizada) {
    throw new ErrorDominio("La decisión debe ser APROBAR u OBSERVAR.");
  }
  const texto = String(comentario ?? "").trim();
  if (normalizada === "RECHAZAR" && texto.length < 5) {
    throw new ErrorDominio("Indica por qué no recomiendas el cambio (mínimo 5 caracteres).");
  }
  const fila = await llamarProcedimientoFila<any>("sp_cambio_actualizar_aprobacion_tecnica_resolver", [normalizada, texto || null, idUsuario, idCambio, esAdministrador], 3);
  if (!fila) {
    throw new ErrorDominio("La RFC no existe, ya no está en evaluación o no es de tus grupos.", 404);
  }
  return {
    mensaje: `Concepto técnico registrado (${normalizada === "APROBAR" ? "recomienda" : "no recomienda"} el cambio). La decisión final es del CAB.`,
    cambio: fila,
  };
}
