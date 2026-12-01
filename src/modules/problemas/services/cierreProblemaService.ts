import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

const ESTADO_RESUELTO = 5;
const ESTADO_CERRADO = 6;
const ESTADO_EN_INVESTIGACION = 2;

export async function listarProblemasMayores() {
  const [pendientes, historial] = await Promise.all([
    llamarFuncion("fn_problema_listar_problemas_mayores"),
    llamarFuncion("fn_problema_cierre_aprobacion_listar"),
  ]);
  return { pendientes, historial };
}

export async function resolverProblema(
  idUsuario: number,
  idProblema: number,
  decision: string,
  riesgoAceptado?: string,
  comentario?: string
) {
  const normalizada = String(decision || "").toUpperCase();
  if (!["APROBADO", "RECHAZADO"].includes(normalizada)) throw new ErrorDominio("La decisión debe ser APROBADO o RECHAZADO.");
  const riesgo = String(riesgoAceptado ?? "").trim();
  const motivo = String(comentario ?? "").trim();
  if (normalizada === "APROBADO" && riesgo.length < 10) {
    throw new ErrorDominio("Describe el riesgo residual que se acepta al cerrar (mínimo 10 caracteres).");
  }
  if (normalizada === "RECHAZADO" && motivo.length < 10) {
    throw new ErrorDominio("Indica qué falta para poder cerrar el problema (mínimo 10 caracteres).");
  }

  const problema = await llamarFuncionFila<{ id_estado: number; es_mayor: boolean; autorizado: boolean; id_usuario_asignado: number | null }>("fn_problema_obtener_problema_resolver", [idProblema]);
  if (!problema) throw new ErrorDominio("El problema no existe.", 404);
  if (!problema.es_mayor) throw new ErrorDominio("No es un problema mayor: su cierre lo decide el Gestor de Problemas.", 409);
  if (problema.autorizado) throw new ErrorDominio("El cierre de este problema ya fue autorizado.", 409);
  if (Number(problema.id_estado) !== ESTADO_RESUELTO) {
    throw new ErrorDominio("El problema debe estar en estado Resuelto para autorizar su cierre.", 409);
  }
  if (problema.id_usuario_asignado === idUsuario) {
    throw new ErrorDominio("Segregación de funciones: quien resolvió el problema no puede autorizar su cierre.", 403);
  }

  await llamarProcedimiento("sp_problema_cierre_aprobacion_crear", [idProblema, normalizada, normalizada === "APROBADO" ? riesgo : null, motivo || null, idUsuario]);

  await llamarProcedimiento("sp_problema_cambiar_estado", [normalizada === "APROBADO" ? ESTADO_CERRADO : ESTADO_EN_INVESTIGACION, idUsuario, idProblema]);

  return {
    mensaje:
      normalizada === "APROBADO"
        ? "Cierre autorizado: el problema quedó cerrado con el riesgo residual registrado."
        : "Cierre devuelto: el problema vuelve a investigación con tu observación.",
  };
}
