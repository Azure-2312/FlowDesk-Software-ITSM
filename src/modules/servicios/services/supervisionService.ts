import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/**
 * Servicio de supervisión (perfil 4).
 * Alcance: tickets, cambios y activos del área técnica del supervisor
 * (departamentos donde `departamento_ti.id_supervisor` = usuario).
 */

type Sesion = { id_usuario: number };

export async function obtenerPanelSupervision(sesion: Sesion) {
  const kpis = await llamarFuncionFila<any>("fn_supervision_indicadores", [sesion.id_usuario]);

  const tecnicos = await llamarFuncion<any>("fn_supervision_tecnicos", [sesion.id_usuario]);

  const alertasRow = await llamarFuncionFila<any>("fn_supervision_alertas", [sesion.id_usuario]);

  const sobrecargados = tecnicos.filter((t) => t.asignados_abiertos >= 10).length;

  return {
    kpis: {
      abiertos: kpis?.abiertos ?? 0,
      sin_asignar: kpis?.sin_asignar ?? 0,
      vencidos: kpis?.vencidos ?? 0,
      por_vencer: kpis?.por_vencer ?? 0,
      csat_promedio: kpis?.csat_promedio !== null && kpis?.csat_promedio !== undefined ? Number(kpis.csat_promedio) : null,
    },
    alertas: {
      incidentes_mayores: alertasRow?.incidentes_mayores ?? 0,
      p1p2_sin_asignar: alertasRow?.p1p2_sin_asignar ?? 0,
      tecnicos_sobrecargados: sobrecargados,
    },
    tecnicos,
  };
}

export async function listarEscalamientos(sesion: Sesion) {
  return llamarFuncion("fn_supervision_escalamientos", [sesion.id_usuario]);
}

export async function listarIncumplimientos(sesion: Sesion) {
  const porServicio = await llamarFuncion<any>("fn_supervision_incumplidos_por_servicio", [sesion.id_usuario]);

  const porTecnico = await llamarFuncion<any>("fn_supervision_incumplidos_por_tecnico", [sesion.id_usuario]);

  const total = await llamarFuncionFila<any>("fn_supervision_incumplidos_total", [sesion.id_usuario]);

  return { total: total?.vencidos ?? 0, porServicio, porTecnico };
}

export async function listarProductividad(sesion: Sesion) {
  return llamarFuncion("fn_supervision_productividad", [sesion.id_usuario]);
}

export async function listarAprobacionesTecnicas(sesion: Sesion) {
  return llamarFuncion("fn_supervision_aprobaciones_tecnicas", [sesion.id_usuario]);
}
