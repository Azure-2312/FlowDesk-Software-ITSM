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

async function detectarCandidatos() {
  const reglas = await llamarFuncion<any>("fn_problema_regla_umbral_listar_detectar_candidatos");
  const maxDias = reglas.reduce(
    (m, r) => Math.max(m, Math.ceil((r.ventana_horas ?? 720) / 24)),
    30
  );
  // Los incidentes ya vinculados a un problema no vuelven a proponerse.
  const incidentes = await cargarIncidentes(maxDias, true);

  const resultado: any[] = [];
  const vistos = new Set<string>();
  for (const regla of reglas) {
    const dimension = regla.agrupar_por || "servicio";
    // Ventana en horas y prioridad mínima (P1 = nivel 1 … P4 = nivel 4).
    const corte = Date.now() - Number(regla.ventana_horas ?? 720) * 3600000;
    const nivelMinimo = Number(String(regla.prioridad_minima ?? "P4").replace(/\D/g, "")) || 4;
    const filtrados = incidentes.filter(
      (i) =>
        (!i.fecha || new Date(i.fecha).getTime() >= corte) &&
        (i.prioridad_nivel == null || i.prioridad_nivel <= nivelMinimo)
    );
    for (const grupo of agruparPor(filtrados, dimension)) {
      // Incidentes sin el dato (sin servicio, CI…) no forman un patrón común.
      if (grupo.valor === "Sin clasificar") continue;
      if (grupo.total >= (regla.umbral_incidentes ?? 3)) {
        const clave = `${dimension}:${grupo.valor}`;
        if (vistos.has(clave)) continue;
        vistos.add(clave);
        resultado.push({
          id_regla: regla.id_regla,
          regla: regla.nombre,
          dimension,
          valor: grupo.valor,
          total: grupo.total,
          tickets: grupo.tickets,
        });
      }
    }
  }
  return resultado.sort((a, b) => b.total - a.total);
}

/* ------------------------------------------------------------------ Panel */

export async function obtenerPanelProblemas() {
  const kpis = await llamarFuncionFila<any>("fn_problema_obtener_panel_problemas");

  const mayores = await llamarFuncionFila<any>("fn_incidente_mayor_contar");

  const kedb = await llamarFuncion<any>("fn_error_conocido_listar_panel_problemas");

  const proximos = await llamarFuncion<any>("fn_problema_panel_por_vencer");

  const sinAsignar = await llamarFuncion<any>("fn_problema_panel_sin_asignar");

  const candidatos = await detectarCandidatos();

  return {
    kpis: {
      ...kpis,
      mayores_activos: mayores?.activos ?? 0,
      candidatos: candidatos.length,
    },
    kedb,
    proximos,
    sin_asignar: sinAsignar,
    candidatos: candidatos.slice(0, 5),
  };
}

/* -------------------------------------------------------------- Asignación */

export async function listarAsignacion() {
  const problemas = await llamarFuncion<any>("fn_problema_listar_asignacion");
  const tecnicos = await llamarFuncion<any>("fn_usuario_listar_asignacion");
  const departamentos = await llamarFuncion<any>("fn_departamento_listar_asignaciones");
  const prioridades = await llamarFuncion<any>("fn_prioridad_ticket_listar_asignacion");
  return { problemas, tecnicos, departamentos, prioridades };
}

export async function asignarProblema(idUsuario: number, body: any) {
  const idProblema = Number(body?.id_problema);
  if (!idProblema) throw new ErrorDominio("Debe indicar el problema.");

  await llamarProcedimiento("sp_problema_actualizar_problema_asignar", [
      numOrNull(body?.id_usuario_asignado),
      numOrNull(body?.id_departamento),
      numOrNull(body?.id_prioridad),
      idUsuario,
      idProblema,
    ]);
  return { ok: true };
}

/* ------------------------------------------- Identificación proactiva (HAM) */

export async function listarCandidatos() {
  const reglas = await llamarFuncion<any>("fn_problema_regla_umbral_listar_candidatos");
  const candidatos = await detectarCandidatos();
  const problemasExistentes = await llamarFuncion<any>("fn_problema_listar_candidatos");
  const prioridades = await llamarFuncion<any>("fn_prioridad_ticket_listar_asignacion");
  return { reglas, candidatos, problemas_existentes: problemasExistentes, prioridades };
}

export async function convertirCandidato(idUsuario: number, body: any) {
  const titulo = String(body?.titulo ?? "").trim();
  if (!titulo) throw new ErrorDominio("El título es obligatorio.");
  const ids: number[] = Array.isArray(body?.ids_tickets)
    ? body.ids_tickets.map((x: unknown) => Number(x)).filter((n: number) => Number.isFinite(n) && n > 0)
    : [];

  const nuevo = await llamarProcedimientoFila<any>("sp_problema_crear_convertir_candidato", [
      titulo,
      String(body?.descripcion ?? "").trim() ||
        `Candidato detectado por recurrencia de ${ids.length} incidente(s).`,
      numOrNull(body?.id_impacto),
      numOrNull(body?.id_urgencia),
      numOrNull(body?.id_prioridad),
      idUsuario,
    ], 2);

  for (const idTicket of ids) {
    await llamarProcedimiento("sp_ticket_incidente_actualizar", [nuevo.id_problema, idTicket]);
    await llamarProcedimiento("sp_problema_incidente_crear", [nuevo.id_problema, idTicket]);
  }
  return { ok: true, id_problema: nuevo.id_problema, codigo_problema: nuevo.codigo_problema };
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
  const metodo = String(body?.metodo ?? "5_WHYS");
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

/* ------------------------------------------------ Cambios derivados (RFC) */

export async function listarCambiosDerivados() {
  const cambios = await llamarFuncion<any>("fn_cambio_listar_cambios_derivados");
  const problemas = await llamarFuncion<any>("fn_problema_listar_cambios_derivados");
  return { cambios, problemas };
}

export async function crearCambioDesdeProblema(idUsuario: number, body: any) {
  const idProblema = Number(body?.id_problema);
  if (!idProblema) throw new ErrorDominio("Debe indicar el problema.");
  const titulo = String(body?.titulo ?? "").trim();
  if (!titulo) throw new ErrorDominio("El título es obligatorio.");

  const ventanaInicio = body?.ventana_inicio ? new Date(body.ventana_inicio) : new Date();
  const ventanaFin = body?.ventana_fin ? new Date(body.ventana_fin) : new Date(Date.now() + 7 * 86400000);

  const fila = await llamarProcedimientoFila<any>("sp_cambio_crear_cambio_desde_problema_crear", [
      titulo,
      body?.descripcion ? String(body.descripcion).trim() : null,
      body?.tipo_cambio ?? "NORMAL",
      body?.justificacion ? String(body.justificacion).trim() : null,
      body?.plan_implementacion ? String(body.plan_implementacion).trim() : "Por definir",
      body?.plan_reversion ? String(body.plan_reversion).trim() : "Por definir",
      ventanaInicio,
      ventanaFin,
      idProblema,
      idUsuario,
    ], 2);
  return { ok: true, id_cambio: fila.id_cambio, codigo_cambio: fila.codigo_cambio };
}

/* ------------------------------------------------- Conocimiento derivado */

export async function listarConocimiento() {
  const articulos = await llamarFuncion<any>("fn_articulo_conocimiento_listar");
  const pendientes = await llamarFuncion<any>("fn_problema_listar_conocimiento");
  return { articulos, pendientes };
}

export async function crearArticuloDesdeProblema(idUsuario: number, body: any) {
  const idProblema = Number(body?.id_problema);
  if (!idProblema) throw new ErrorDominio("Debe indicar el problema.");
  const titulo = String(body?.titulo ?? "").trim();
  if (!titulo) throw new ErrorDominio("El título es obligatorio.");

  const fila = await llamarProcedimientoFila<any>("sp_articulo_conocimiento_crear", [
      titulo,
      body?.contenido_markdown ? String(body.contenido_markdown) : null,
      numOrNull(body?.id_categoria),
      idProblema,
      idUsuario,
    ], 2);
  return { ok: true, id_articulo: fila.id_articulo, codigo_articulo: fila.codigo_articulo };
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
