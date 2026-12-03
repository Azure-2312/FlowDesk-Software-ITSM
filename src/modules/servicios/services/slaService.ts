import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface PoliticaSla {
  meta_cumplimiento_porcentaje: number;
  pausar_espera_solicitante: boolean;
  pausar_espera_proveedor: boolean;
  umbral_alerta_preventiva_pct: number;
  umbral_alerta_critica_pct: number;
}

export const POLITICA_SLA_DEFECTO: PoliticaSla = {
  meta_cumplimiento_porcentaje: 80,
  pausar_espera_solicitante: true,
  pausar_espera_proveedor: true,
  umbral_alerta_preventiva_pct: 75,
  umbral_alerta_critica_pct: 90,
};

export async function obtenerObjetivosSla() {
  const [prioridades, configRow, motivosEspera, objetivosOla] = await Promise.all([
    llamarFuncion("fn_sla_prioridades"),
    llamarFuncionFila<{ valor: unknown }>("fn_configuracion_valor", ["politica_sla_global"]),
    llamarFuncion("fn_sla_motivos_espera"),
    llamarFuncion("fn_sla_objetivos_problema").catch(() => []),
  ]);

  let politicaSla: PoliticaSla = POLITICA_SLA_DEFECTO;
  if (configRow?.valor) {
    politicaSla =
      typeof configRow.valor === "string"
        ? (JSON.parse(configRow.valor) as PoliticaSla)
        : (configRow.valor as PoliticaSla);
  }

  return { prioridades, politicaSla, motivosEspera, objetivosOla };
}

export interface PrioridadSla {
  id_prioridad: number;
  codigo?: string;
  nombre?: string;
  tiempo_primera_respuesta_hrs: number | string;
  tiempo_resolucion_horas: number | string;
}

export interface ObjetivoOla {
  id_prioridad: number;
  prioridad_codigo?: string;
  prioridad_nombre?: string;
  primera_respuesta_horas: number | string;
  diagnostico_horas: number | string;
  resolucion_total_horas: number | string;
}

export interface ActualizacionObjetivosSla {
  prioridades?: PrioridadSla[];
  politicaSla?: PoliticaSla;
  objetivosOla?: ObjetivoOla[];
}

export interface ContextoAuditoria {
  idUsuario: number;
  nombres: string;
  ip: string;
}

export async function actualizarObjetivosSla(
  body: ActualizacionObjetivosSla,
  contexto: ContextoAuditoria
) {
  const { prioridades, politicaSla, objetivosOla } = body;

  if (!Array.isArray(prioridades) || prioridades.length === 0) {
    throw new ErrorDominio("Debe especificar la matriz de prioridades.");
  }

  for (const p of prioridades) {
    const resp = Number(p.tiempo_primera_respuesta_hrs);
    const resol = Number(p.tiempo_resolucion_horas);
    if (isNaN(resp) || resp <= 0 || isNaN(resol) || resol <= 0) {
      throw new ErrorDominio(
        `Tiempos inválidos para prioridad ${p.codigo || p.nombre}. Deben ser valores numéricos mayores a 0.`
      );
    }
    if (resp > resol) {
      throw new ErrorDominio(
        `El tiempo de primera respuesta no puede ser mayor al tiempo de resolución total en ${p.codigo || p.nombre}.`
      );
    }
  }

  if (Array.isArray(objetivosOla)) {
    for (const o of objetivosOla) {
      const resp = Number(o.primera_respuesta_horas);
      const diag = Number(o.diagnostico_horas);
      const resol = Number(o.resolucion_total_horas);
      if (isNaN(resp) || resp <= 0 || isNaN(diag) || diag <= 0 || isNaN(resol) || resol <= 0) {
        throw new ErrorDominio(
          `Tiempos inválidos para OLA de ${o.prioridad_codigo || o.prioridad_nombre}. Deben ser números mayores a 0.`
        );
      }
    }
  }

  const meta = Number(politicaSla?.meta_cumplimiento_porcentaje);
  if (isNaN(meta) || meta < 1 || meta > 100) {
    throw new ErrorDominio("La meta de cumplimiento debe ser un porcentaje entre 1 y 100.");
  }

  await llamarProcedimiento("sp_sla_guardar_objetivos", [
    JSON.stringify(
      prioridades.map((p) => ({
        id_prioridad: p.id_prioridad,
        respuesta: Number(p.tiempo_primera_respuesta_hrs),
        resolucion: Number(p.tiempo_resolucion_horas),
      }))
    ),
    JSON.stringify(
      (Array.isArray(objetivosOla) ? objetivosOla : []).map((o) => ({
        id_prioridad: o.id_prioridad,
        respuesta: Number(o.primera_respuesta_horas),
        diagnostico: Number(o.diagnostico_horas),
        resolucion: Number(o.resolucion_total_horas),
      }))
    ),
    JSON.stringify({
      meta_cumplimiento_porcentaje: meta,
      pausar_espera_solicitante: politicaSla?.pausar_espera_solicitante ?? true,
      pausar_espera_proveedor: politicaSla?.pausar_espera_proveedor ?? true,
      umbral_alerta_preventiva_pct: Number(politicaSla?.umbral_alerta_preventiva_pct ?? 75),
      umbral_alerta_critica_pct: Number(politicaSla?.umbral_alerta_critica_pct ?? 90),
    }),
  ]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "SERVICIOS_SLA",
      "ACTUALIZAR_OBJETIVOS_SLA",
      `El usuario ${contexto.nombres} actualizó los objetivos globales de SLA y la matriz OLA/SLA (Meta: ${meta}%).`,
      JSON.stringify({ prioridades, politicaSla, objetivosOla }),
      contexto.ip,
    ]
  );

  return { ok: true, mensaje: "Objetivos SLA y OLA actualizados exitosamente." };
}
