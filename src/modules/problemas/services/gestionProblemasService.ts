import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

function numOrNull(valor: unknown): number | null {
  if (valor === null || valor === undefined || valor === "") return null;
  const n = Number(valor);
  return Number.isFinite(n) ? n : null;
}

interface IncidenteAgrupable {
  id_ticket: number;
  codigo_ticket: string;
  titulo: string;
  servicio: string | null;
  categoria: string | null;
  ci: string | null;
  resolucion: string | null;
  fecha: string | null;
  prioridad_nivel: number | null;
}

async function cargarIncidentes(dias: number, soloSinProblema = false): Promise<IncidenteAgrupable[]> {
  return llamarFuncion<IncidenteAgrupable>("fn_ticket_listar_incidentes_cargar", [dias, soloSinProblema]);
}

function valorDimension(inc: IncidenteAgrupable, dimension: string): string {
  const bruto =
    dimension === "ci" ? inc.ci :
    dimension === "categoria" ? inc.categoria :
    dimension === "resolucion" ? inc.resolucion :
    inc.servicio;
  const v = (bruto ?? "").trim();
  return v.length > 0 ? v : "Sin clasificar";
}

function agruparPor(incidentes: IncidenteAgrupable[], dimension: string) {
  const map = new Map<string, { valor: string; total: number; tickets: any[] }>();
  for (const inc of incidentes) {
    const clave = valorDimension(inc, dimension);
    if (!map.has(clave)) map.set(clave, { valor: clave, total: 0, tickets: [] });
    const grupo = map.get(clave)!;
    grupo.total += 1;
    if (grupo.tickets.length < 25) {
      grupo.tickets.push({
        id_ticket: inc.id_ticket,
        codigo_ticket: inc.codigo_ticket,
        titulo: inc.titulo,
        fecha: inc.fecha,
      });
    }
  }
  return [...map.values()].sort((a, b) => b.total - a.total);
}

/* ------------------------------------------------------------------ Panel */

export async function obtenerPanelProblemas() {
  const kpis = await llamarFuncionFila<any>("fn_problema_obtener_panel_problemas");

  const mayores = await llamarFuncionFila<any>("fn_incidente_mayor_contar");

  const kedb = await llamarFuncion<any>("fn_error_conocido_listar_panel_problemas");

  const proximos = await llamarFuncion<any>("fn_problema_panel_por_vencer");

  const sinAsignar = await llamarFuncion<any>("fn_problema_panel_sin_asignar");

  return {
    kpis: {
      ...kpis,
      mayores_activos: mayores?.activos ?? 0,
    },
    kedb,
    proximos,
    sin_asignar: sinAsignar,
  };
}

export async function listarRecurrentes(dimension = "servicio") {
  const dim = ["servicio", "categoria", "ci", "resolucion"].includes(dimension) ? dimension : "servicio";
  const incidentes = await cargarIncidentes(90);
  const grupos = agruparPor(incidentes, dim);
  return { dimension: dim, total_incidentes: incidentes.length, grupos };
}

/* ------------------------------------------------- Análisis de causa raíz */

export async function listarAnalisis(idProblema?: number | null) {
  const problemas = await llamarFuncion<any>("fn_problema_listar_analisis");
  let analisis: any[] = [];
  if (idProblema) {
    analisis = await llamarFuncion<any>("fn_problema_analisis_listar", [idProblema]);
  }
  return { problemas, analisis };
}

export async function guardarAnalisis(idUsuario: number, body: any) {
  const idProblema = Number(body?.id_problema);
  if (!idProblema) throw new ErrorDominio("Debe indicar el problema.");
  const metodo = String(body?.metodo || "metodo_5_porques");
  const conclusion = body?.conclusion ? String(body.conclusion).trim() : null;

  const fila = await llamarProcedimientoFila<any>("sp_problema_analisis_crear", [
      idProblema,
      metodo,
      body?.cinco_porques ?? null,
      body?.ishikawa ?? null,
      body?.linea_tiempo ?? null,
      conclusion,
      idUsuario,
    ], 1);

  await llamarProcedimiento("sp_problema_actualizar_analisis_guardar", [metodo, conclusion, body?.es_error_conocido ?? null, idUsuario, idProblema]);

  return { ok: true, id_analisis: fila.id_analisis };
}

/* -------------------------------------------------- Objetivos de tiempo */

export async function listarObjetivos() {
  const objetivos = await llamarFuncion<any>("fn_problema_objetivo_tiempo_listar");
  const prioridades = await llamarFuncion<any>("fn_prioridad_ticket_listar_objetivos");
  return { objetivos, prioridades };
}

export async function actualizarObjetivo(_idUsuario: number, body: any) {
  const id = Number(body?.id_objetivo);
  if (!id) throw new ErrorDominio("Debe indicar el objetivo.");
  await llamarProcedimiento("sp_problema_objetivo_tiempo_actualizar", [
      numOrNull(body?.primera_respuesta_horas),
      numOrNull(body?.diagnostico_horas),
      numOrNull(body?.resolucion_total_horas),
      body?.descripcion_operativa ?? null,
      body?.umbrales_alerta ?? null,
      id,
    ]);
  return { ok: true };
}

/* -------------------------------------------------------------- Reportes */

export async function obtenerReportesProblemas() {
  const resumen = await llamarFuncionFila<any>("fn_problema_obtener_reportes_problemas");

  const porEstado = await llamarFuncion<any>("fn_problema_reporte_estados");

  const porPrioridad = await llamarFuncion<any>("fn_problema_reporte_prioridades");

  const mayores = await llamarFuncionFila<any>("fn_incidente_mayor_obtener");

  const recurrentes = (await listarRecurrentes("servicio")).grupos.slice(0, 8);

  return {
    resumen: {
      ...resumen,
      mayores_total: mayores?.total ?? 0,
      mayores_activos: mayores?.activos ?? 0,
    },
    porEstado,
    porPrioridad,
    recurrentes,
  };
}
