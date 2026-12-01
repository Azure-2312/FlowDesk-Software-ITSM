import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";

export interface ConfigMatrizProblemas {
  usar_matriz_propia: boolean;
  permitir_prioridad_manual: boolean;
  perfiles_prioridad_manual: number[];
  recalcular_al_cambiar: boolean;
  tooltips_impacto: Record<string, string>;
  tooltips_urgencia: Record<string, string>;
}

export const CONFIG_MATRIZ_PROBLEMAS_DEFECTO: ConfigMatrizProblemas = {
  usar_matriz_propia: false,
  permitir_prioridad_manual: true,
  perfiles_prioridad_manual: [1, 10, 4], // Admin, Gestor de Problemas, Supervisor
  recalcular_al_cambiar: true,
  tooltips_impacto: {
    "1": "Baja: afecta a funciones accesorias o a un único usuario sin impacto en operaciones críticas.",
    "2": "Media: degradación parcial del rendimiento de un servicio sin paralización total.",
    "3": "Alta: afectación crítica o interrupción total de un servicio esencial o más de 100 usuarios.",
  },
  tooltips_urgencia: {
    "1": "Baja: la investigación puede programarse de forma estándar sin riesgo de recurrencia inmediata.",
    "2": "Media: existen incidentes concurrentes o riesgo de recurrencia en horas punta.",
    "3": "Alta: incidentes activos bloqueantes o compromiso de continuidad de negocio inminente.",
  },
};

export async function obtenerMatrizPrioridad() {
  const [prioridades, celdasCompartidas, celdasProblemas, configRow] = await Promise.all([
    llamarFuncion<any>("fn_matriz_prioridades"),
    llamarFuncion<any>("fn_matriz_prioridad_compartida"),
    llamarFuncion<any>("fn_matriz_prioridad_de_problemas"),
    llamarFuncionFila<{ valor: any }>("fn_configuracion_sistema_obtener_matriz_prioridad"),
  ]);

  let config = CONFIG_MATRIZ_PROBLEMAS_DEFECTO;
  if (configRow?.valor) {
    config = typeof configRow.valor === "string" ? JSON.parse(configRow.valor) : configRow.valor;
  }

  return {
    ok: true,
    prioridades,
    celdas_compartidas: celdasCompartidas,
    celdas_problemas: celdasProblemas,
    config,
  };
}

export async function actualizarMatrizPrioridad(body: any, idUsuario: number) {
  const { config, celdas_problemas, celdas_compartidas } = body;

  if (Array.isArray(celdas_problemas) && celdas_problemas.length > 0) {
    for (const celda of celdas_problemas) {
      await llamarProcedimiento("sp_matriz_prioridad_guardar_problemas", [celda.nivel_impacto, celda.nivel_urgencia, celda.id_prioridad]);
    }
  }

  if (Array.isArray(celdas_compartidas) && celdas_compartidas.length > 0) {
    for (const celda of celdas_compartidas) {
      await llamarProcedimiento("sp_matriz_prioridad_guardar_compartida", [celda.nivel_impacto, celda.nivel_urgencia, celda.id_prioridad]);
    }
  }

  if (config) {
    await llamarProcedimiento("sp_configuracion_sistema_guardar", [JSON.stringify(config), idUsuario]);
  }

  return { ok: true, mensaje: "Matriz y opciones de prioridad actualizadas exitosamente." };
}
