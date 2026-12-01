import { llamarFuncionFila } from "@/shared/lib/db";

export interface Contador {
  total: number;
  color: "gris" | "ambar" | "rojo";
}

export type ContadoresTecnico = Record<string, Contador>;

/** Calcula los contadores de las bandejas y colas del técnico. */
export async function obtenerContadoresTecnico(idUsuario: number): Promise<ContadoresTecnico> {
  // Todos los conteos se calculan en una sola consulta.
  const c = await llamarFuncionFila<Record<string, number>>("fn_tecnico_contadores", [idUsuario]);

  const totalAsignados = c?.asignados ?? 0;
  const vencidosAsignados = c?.asignados_vencidos ?? 0;
  const totalPendientes = c?.pendientes ?? 0;
  const criticosPendientes = c?.pendientes_criticos ?? 0;
  const totalSlaRiesgo = vencidosAsignados;
  const totalTareas = 0; // Tareas unificadas
  const totalProblemas = c?.problemas ?? 0;
  const totalCandidatos = c?.candidatos_problema ?? 0;
  const totalCambiosImp = c?.cambios_implementar ?? 0;
  const cambiosEnEjecucion = c?.cambios_en_ejecucion ?? 0;
  const totalMisCambios = c?.mis_cambios ?? 0;
  const totalCambiosAfectan = 0;
  const totalMantenimientos = 0;
  const totalConteos = 0;
  const totalArticulos = c?.articulos_revision ?? 0;
  const totalRevisiones = 0;

  return {
    mis_asignados: {
      total: totalAsignados,
      color: vencidosAsignados > 0 ? "rojo" : "gris",
    },
    pendientes_grupo: {
      total: totalPendientes,
      color: criticosPendientes > 0 ? "rojo" : "ambar",
    },
    sla_riesgo: {
      total: totalSlaRiesgo,
      color: totalSlaRiesgo > 0 ? "rojo" : "ambar",
    },
    mis_tareas: {
      total: totalTareas,
      color: "ambar",
    },
    mis_problemas: {
      total: totalProblemas,
      color: "gris",
    },
    candidatos_problema: {
      total: totalCandidatos,
      color: "ambar",
    },
    cambios_implementar: {
      total: totalCambiosImp,
      color: cambiosEnEjecucion > 0 ? "rojo" : "ambar",
    },
    mis_cambios: {
      total: totalMisCambios,
      color: "ambar",
    },
    cambios_afectan: {
      total: totalCambiosAfectan,
      color: "ambar",
    },
    mantenimientos: {
      total: totalMantenimientos,
      color: "ambar",
    },
    conteos: {
      total: totalConteos,
      color: "ambar",
    },
    mis_articulos: {
      total: totalArticulos,
      color: "ambar",
    },
    revisiones_articulos: {
      total: totalRevisiones,
      color: "ambar",
    },
  };
}
