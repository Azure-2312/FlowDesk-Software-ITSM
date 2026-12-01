import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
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

export async function listarModelosCambio() {
  return llamarFuncion("fn_cambio_modelo_estandar_listar_modelos_cambio");
}

export async function listarHistorialDecisiones(idUsuario: number) {
  return llamarFuncion("fn_cambio_listar_historial_decisiones", [idUsuario]);
}

export async function obtenerReportesDecisiones(idUsuario: number) {
  const resumen = await llamarFuncionFila<any>("fn_cambio_aprobacion_obtener_reportes_decisiones", [idUsuario]);

  const porMes = await llamarFuncion("fn_cambio_aprobacion_listar_reportes_decisiones", [idUsuario]);

  const total = resumen?.total ?? 0;
  const aprobadas = resumen?.aprobadas ?? 0;
  return {
    resumen: {
      total,
      aprobadas,
      rechazadas: resumen?.rechazadas ?? 0,
      observadas: resumen?.observadas ?? 0,
      tasa_aprobacion: total > 0 ? Math.round((aprobadas / total) * 100) : null,
      horas_promedio: resumen?.horas_promedio !== null && resumen?.horas_promedio !== undefined ? Number(resumen.horas_promedio) : null,
    },
    porMes,
  };
}
