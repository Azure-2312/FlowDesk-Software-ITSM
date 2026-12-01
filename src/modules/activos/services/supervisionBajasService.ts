import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila, transaccion } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";
import { UMBRAL_MONTO_APROBACION as UMBRAL_MONTO } from "@/shared/lib/parametros";

/**
 * Bajas de activos: una sola regla para todo el ciclo.
 *
 * 1. Solicitar: quien gestiona activos registra la solicitud. El activo NO
 *    cambia de estado hasta que se apruebe.
 * 2. Decidir (aprobar o rechazar), nunca quien la solicitó:
 *    · valor de compra menor al umbral (UMBRAL_MONTO_APROBACION): el Gestor de
 *      Activos, el Gestor de Área del custodio o del solicitante, o el
 *      Supervisor del grupo dueño del activo;
 *    · valor igual o mayor al umbral: el Aprobador (queda en aprobacion_monto);
 *    · el Administrador puede decidir cualquiera.
 * 3. Aprobada: el activo pasa a BAJA, deja de tener custodio y sus actas
 *    pendientes se anulan. Luego el Gestor de Activos registra la disposición.
 */

const PERFIL = { ADMIN: 1, SUPERVISOR: 4, GESTOR_AREA: 5, APROBADOR: 7, GESTOR_ACTIVOS: 9 } as const;

export interface SesionBajas {
  id_usuario: number;
  id_perfil?: number;
}

export async function solicitarBaja(sesion: SesionBajas, idActivo: number, motivo: unknown) {
  if (!Number.isInteger(idActivo) || idActivo <= 0) throw new ErrorDominio("Debes indicar el activo.");
  const vMotivo = validarTexto(typeof motivo === "string" ? motivo : null, 10, 2000, "El motivo de la baja", true);
  if (!vMotivo.valido) throw new ErrorDominio(vMotivo.mensaje!);

  const activo = await llamarFuncionFila<{ estado_activo: string; codigo_patrimonial: string }>("fn_activo_obtener_baja_solicitar", [idActivo]);
  if (!activo) throw new ErrorDominio("El activo no existe.", 404);
  if (activo.estado_activo === "BAJA") throw new ErrorDominio("El activo ya está dado de baja.", 409);

  const pendiente = await llamarFuncionFila<{ id_solicitud: number }>("fn_solicitud_baja_activo_obtener_baja_solicitar", [idActivo]);
  if (pendiente) throw new ErrorDominio("El activo ya tiene una solicitud de baja pendiente.", 409);

  const fila = await llamarProcedimientoFila<{ id_solicitud: number }>("sp_solicitud_baja_activo_crear", [idActivo, String(motivo).trim(), sesion.id_usuario], 1);
  return {
    mensaje: `Solicitud de baja de ${activo.codigo_patrimonial} registrada. El activo sigue en su estado actual hasta que se apruebe.`,
    id_solicitud: fila?.id_solicitud,
  };
}

/** Qué bajas ve el perfil (la consulta aplica la regla de cada alcance). */
async function alcancePerfil(sesion: SesionBajas): Promise<{ alcance: string; area: number | null } | null> {
  const perfil = sesion.id_perfil;
  if (perfil === PERFIL.ADMIN) return { alcance: "todas", area: null };
  if (perfil === PERFIL.APROBADOR) return { alcance: "por_monto", area: null };
  if (perfil === PERFIL.GESTOR_ACTIVOS) return { alcance: "bajo_monto", area: null };
  if (perfil === PERFIL.GESTOR_AREA) {
    const area = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_obtener_alcance_perfil", [sesion.id_usuario]);
    return area?.id_departamento_empresa ? { alcance: "area", area: area.id_departamento_empresa } : null;
  }
  if (perfil === PERFIL.SUPERVISOR) return { alcance: "supervisor", area: null };
  // Otros perfiles: solo lo que ellos solicitaron o tienen en custodia
  return { alcance: "propias", area: null };
}

/**
 * Bandeja de bajas del perfil: "pendientes" muestra solo lo que ese perfil
 * puede decidir; "historial", lo ya resuelto dentro de su alcance.
 */
export async function listarBajasAprobaciones(sesion: SesionBajas, vista: string = "pendientes") {
  const esHistorial = vista === "historial";
  const alcance = await alcancePerfil(sesion);
  if (!alcance) return [];

  const filas = await llamarFuncion<any>("fn_solicitud_baja_activo_listar_bajas_aprobaciones", [Number(UMBRAL_MONTO), esHistorial, alcance.alcance, alcance.area, sesion.id_usuario]);
  // El Aprobador decide por monto y motivo; no necesita saber quién tiene el equipo
  if (sesion.id_perfil === PERFIL.APROBADOR) filas.forEach((f) => { f.custodio_nombre = null; });
  return filas;
}

function normalizarDecision(decision: unknown): "APROBADA" | "RECHAZADA" {
  const d = String(decision || "").toUpperCase();
  if (["APROBAR", "APROBADO", "APROBADA"].includes(d)) return "APROBADA";
  if (["RECHAZAR", "RECHAZADO", "RECHAZADA"].includes(d)) return "RECHAZADA";
  throw new ErrorDominio("La decisión debe ser APROBAR o RECHAZAR.");
}

export async function decidirBaja(sesion: SesionBajas, idSolicitud: number, decision: unknown, comentario?: unknown) {
  if (!Number.isInteger(idSolicitud) || idSolicitud <= 0) throw new ErrorDominio("Falta el identificador de la solicitud.");
  const estado = normalizarDecision(decision);
  const texto = typeof comentario === "string" ? comentario.trim() : "";
  if (estado === "RECHAZADA" && texto.length < 5) {
    throw new ErrorDominio("Indica el motivo del rechazo (mínimo 5 caracteres).");
  }

  const s = await llamarFuncionFila<any>("fn_solicitud_baja_activo_obtener_baja_decidir", [idSolicitud]);
  if (!s) throw new ErrorDominio("La solicitud de baja no existe.", 404);
  if (s.estado !== "PENDIENTE") throw new ErrorDominio("La solicitud ya fue resuelta.", 409);
  if (s.id_usuario_solicita === sesion.id_usuario) {
    throw new ErrorDominio("Segregación de funciones: quien solicita la baja no puede aprobarla ni rechazarla.", 403);
  }

  const perfil = sesion.id_perfil;
  const porMonto = Number(s.costo) >= UMBRAL_MONTO;
  if (perfil !== PERFIL.ADMIN) {
    if (porMonto && perfil !== PERFIL.APROBADOR) {
      throw new ErrorDominio(`El activo vale ${UMBRAL_MONTO} o más: la baja la decide el Aprobador.`, 403);
    }
    if (!porMonto) {
      let permitido = perfil === PERFIL.GESTOR_ACTIVOS;
      if (perfil === PERFIL.GESTOR_AREA) {
        const area = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_obtener_alcance_perfil", [sesion.id_usuario]);
        permitido = !!area?.id_departamento_empresa &&
          [s.area_custodio, s.area_solicitante].includes(area.id_departamento_empresa);
      }
      if (perfil === PERFIL.SUPERVISOR) {
        const sup = await llamarFuncionFila<{ existe: boolean }>("fn_activo_existe_baja_decidir", [s.id_departamento, sesion.id_usuario]);
        permitido = !!sup?.existe;
      }
      if (!permitido) {
        throw new ErrorDominio(
          perfil === PERFIL.APROBADOR
            ? `El activo vale menos de ${UMBRAL_MONTO}: la baja la decide el Gestor de Activos o el Gestor de Área.`
            : "Esta solicitud de baja no está dentro de tu alcance.",
          403
        );
      }
    }
  }

  const comentarioFinal = texto || (estado === "APROBADA" ? "Baja aprobada." : "Baja rechazada.");
  await transaccion(async (cli) => {
    const upd = await llamarProcedimientoFila("sp_solicitud_baja_activo_actualizar_baja_decidir", [estado, sesion.id_usuario, comentarioFinal, idSolicitud], 1, cli);
    if (!upd) throw new ErrorDominio("La solicitud ya fue resuelta por otro usuario.", 409);

    if (porMonto) {
      await llamarProcedimiento("sp_aprobacion_monto_crear_baja_decidir", [idSolicitud, s.costo, estado === "APROBADA" ? "APROBADO" : "RECHAZADO", comentarioFinal, sesion.id_usuario], 0, cli);
    }

    if (estado === "APROBADA") {
      await llamarProcedimiento("sp_activo_actualizar_baja_decidir", [String(s.motivo).slice(0, 500), sesion.id_usuario, s.id_activo], 0, cli);
      await llamarProcedimiento("sp_activo_historial_crear_baja_decidir", [s.id_activo, s.estado_activo, s.id_usuario_custodio, `Baja aprobada: ${String(s.motivo).slice(0, 400)}`, sesion.id_usuario], 0, cli);
      await llamarProcedimiento("sp_acta_entrega_cambiar_estado_baja_decidir", [s.id_activo], 0, cli);
    }
  });

  return { mensaje: `Solicitud ${estado === "APROBADA" ? "aprobada: el activo quedó dado de baja" : "rechazada"}.` };
}
