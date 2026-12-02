import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { registrarVotoCab } from "./votacionCabService";
import { UMBRAL_MONTO_APROBACION as UMBRAL_MONTO } from "@/shared/lib/parametros";

export async function obtenerPanelAprobador(idUsuario: number) {
  const [pendientes, porVencer, bajasPendientes, problemasPendientes, proximaReunion, recientes] = await Promise.all([
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_panel_aprobador", [idUsuario]),
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_por_votar_proximos", [idUsuario]),
    llamarFuncionFila<{ c: number }>("fn_solicitud_baja_activo_contar_panel_aprobador", [UMBRAL_MONTO]),
    llamarFuncionFila<{ c: number }>("fn_problema_contar_panel_aprobador"),
    llamarFuncionFila<any>("fn_cab_reunion_obtener_panel_aprobador"),
    llamarFuncion("fn_cambio_aprobacion_listar_panel_aprobador", [idUsuario]),
  ]);

  return {
    kpis: {
      pendientes: pendientes?.c ?? 0,
      por_vencer: porVencer?.c ?? 0,
      bajas_pendientes: bajasPendientes?.c ?? 0,
      problemas_pendientes: problemasPendientes?.c ?? 0,
    },
    proximaReunion: proximaReunion ?? null,
    decisionesRecientes: recientes,
  };
}

export async function listarCambiosPendientes(idUsuario: number) {
  return llamarFuncion("fn_cambio_listar_cambios_pendientes", [idUsuario]);
}

/** Voto del Aprobador CAB desde su bandeja: misma regla de quórum que el detalle. */
export async function resolverCambio(idUsuario: number, idCambio: number, decision: string, comentario?: string) {
  return registrarVotoCab(idUsuario, idCambio, decision, comentario);
}

export async function listarHistorialDecisiones(idUsuario: number) {
  return llamarFuncion("fn_cambio_listar_historial_decisiones", [idUsuario]);
}
