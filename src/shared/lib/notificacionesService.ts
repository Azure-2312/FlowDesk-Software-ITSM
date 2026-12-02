// ============================================================================
// SERVICIO CENTRALIZADO DE NOTIFICACIONES IN-APP (N2 - FASE 2)
// ============================================================================
// Único punto de entrada del sistema para la emisión y consulta de eventos.
// Reemplaza integralmente SMTP, WhatsApp, SMS y Webhooks.
// ============================================================================

import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";

export interface NotificacionRegistro {
  id: number;
  usuario_id: number;
  evento: string;
  titulo: string;
  mensaje: string;
  entidad_tipo: string;
  entidad_id: number | null;
  url_destino: string;
  leida: boolean;
  creada_en: string;
  leida_en: string | null;
}

/**
 * Consulta las notificaciones de un usuario con paginación y filtro.
 */
export async function obtenerNotificacionesUsuario(
  usuarioId: number,
  opciones: { soloSinLeer?: boolean; limite?: number; pagina?: number } = {}
): Promise<{ notificaciones: NotificacionRegistro[]; total: number; noLeidas: number }> {
  const { soloSinLeer = false, limite = 10, pagina = 1 } = opciones;
  const desde = (pagina - 1) * limite;

  const total = Number((await llamarFuncionFila<{ total: string }>("fn_notificacion_contar", [usuarioId, soloSinLeer]))?.total || 0);
  const noLeidas = await contarNotificacionesNoLeidas(usuarioId);
  const filas = await llamarFuncion<NotificacionRegistro>("fn_notificacion_listar", [usuarioId, soloSinLeer, limite, desde]);

  return {
    notificaciones: filas,
    total,
    noLeidas,
  };
}

/**
 * Marca una notificación como leída.
 */
export async function marcarNotificacionLeida(idNotificacion: number, usuarioId: number): Promise<boolean> {
  await llamarProcedimiento("sp_notificacion_marcar_leida", [idNotificacion, usuarioId]);
  return true;
}

/**
 * Marca todas las notificaciones de un usuario como leídas.
 */
export async function marcarTodasNotificacionesLeidas(usuarioId: number): Promise<boolean> {
  await llamarProcedimiento("sp_notificacion_marcar_leida", [null, usuarioId]);
  return true;
}

/**
 * Obtiene el contador instantáneo de notificaciones no leídas para la campana de cabecera.
 */
export async function contarNotificacionesNoLeidas(usuarioId: number): Promise<number> {
  const fila = await llamarFuncionFila<{ total: string }>("fn_notificacion_contar", [usuarioId, true]);
  return Number(fila?.total || 0);
}
