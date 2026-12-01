import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/**
 * Reportes gerenciales (HU-27) y base para la exportacion CSV.
 *
 * Todas las cifras son agregadas de la tabla `ticket`: el reporte no expone
 * contenido de tickets ni datos personales. El alcance del usuario se aplica
 * siempre en el servidor (mismo criterio que `indicadoresService`):
 * - Supervisor (4): solo los departamentos de TI que supervisa.
 * - Gestor de Area (5): solo su departamento de empresa.
 * - Demas perfiles con `reportes:ver`: alcance global.
 */

/** Error de validacion de filtros: el controlador debe responder HTTP 400. */
export class ErrorValidacionReporte extends Error {
  constructor(mensaje: string) {
    super(mensaje);
    this.name = "ErrorValidacionReporte";
  }
}

export interface ContextoReporteGerencial {
  idPerfil?: number;
  idUsuario: number;
}

export interface FiltrosReporteGerencial {
  desde?: string; // AAAA-MM-DD
  hasta?: string; // AAAA-MM-DD
  idDepartamento?: number;
  idPrioridad?: number;
}

export interface KpisReporteGerencial {
  total: number;
  incidentes: number;
  solicitudes: number;
  activos: number;
  abiertos: number;
  asignados: number;
  en_proceso: number;
  en_espera: number;
  resueltos_total: number;
  a_tiempo: number;
  sla_vencidos: number;
  mttr_horas: number | null;
  mtta_horas: number | null;
  csat_promedio: number | null;
  csat_respondidas: number;
}

export interface FilaDepartamentoReporte {
  id_departamento: number | null;
  departamento: string;
  total: number;
  activos: number;
  resueltos: number;
  a_tiempo: number;
  mttr_horas: number | null;
  mtta_horas: number | null;
}

export interface FilaPrioridadReporte {
  id_prioridad: number;
  codigo: string;
  prioridad: string;
  color: string | null;
  total: number;
  activos: number;
  resueltos: number;
  a_tiempo: number;
  mttr_horas: number | null;
}

export interface FilaEstadoReporte {
  id_estado: number;
  estado: string;
  orden: number;
  color: string | null;
  total: number;
}

export interface FilaMesReporte {
  mes: string;
  total: number;
  resueltos: number;
  a_tiempo: number;
  mttr_horas: number | null;
}

export interface CatalogoDepartamentoReporte {
  id: number;
  nombre: string;
}

export interface CatalogoPrioridadReporte {
  id: number;
  codigo: string;
  nombre: string;
}

export interface ReporteGerencial {
  kpis: KpisReporteGerencial;
  porDepartamento: FilaDepartamentoReporte[];
  porPrioridad: FilaPrioridadReporte[];
  porEstado: FilaEstadoReporte[];
  porMes: FilaMesReporte[];
  catalogos: {
    departamentos: CatalogoDepartamentoReporte[];
    prioridades: CatalogoPrioridadReporte[];
  };
}

const FORMATO_FECHA = /^\d{4}-\d{2}-\d{2}$/;

function validarFechaParametro(valor: string, nombre: string): string {
  const limpio = valor.trim();
  if (!FORMATO_FECHA.test(limpio) || Number.isNaN(Date.parse(limpio))) {
    throw new ErrorValidacionReporte(`El filtro '${nombre}' debe tener formato AAAA-MM-DD.`);
  }
  return limpio;
}

function validarIdParametro(valor: string, nombre: string): number {
  const numero = Number(valor.trim());
  if (!Number.isInteger(numero) || numero <= 0) {
    throw new ErrorValidacionReporte(`El filtro '${nombre}' no es valido.`);
  }
  return numero;
}

/**
 * Valida y normaliza los parametros de consulta del reporte.
 * Lanza `ErrorValidacionReporte` cuando el rango de fechas o los identificadores son invalidos.
 */
export function parsearFiltrosReporteGerencial(
  searchParams: URLSearchParams | { get(nombre: string): string | null }
): FiltrosReporteGerencial {
  const filtros: FiltrosReporteGerencial = {};

  const desde = searchParams.get("desde");
  const hasta = searchParams.get("hasta");
  const idDepartamento = searchParams.get("id_departamento");
  const idPrioridad = searchParams.get("id_prioridad");

  if (desde && desde.trim()) filtros.desde = validarFechaParametro(desde, "desde");
  if (hasta && hasta.trim()) filtros.hasta = validarFechaParametro(hasta, "hasta");

  if (filtros.desde && filtros.hasta && filtros.desde > filtros.hasta) {
    throw new ErrorValidacionReporte("La fecha 'desde' no puede ser posterior a la fecha 'hasta'.");
  }

  if (idDepartamento && idDepartamento.trim()) {
    filtros.idDepartamento = validarIdParametro(idDepartamento, "departamento");
  }
  if (idPrioridad && idPrioridad.trim()) {
    filtros.idPrioridad = validarIdParametro(idPrioridad, "prioridad");
  }

  return filtros;
}

/**
 * Construye el reporte gerencial completo: indicadores globales, desglose por
 * departamento, prioridad, estado y mes, mas los catalogos de filtros.
 */
export async function obtenerReporteGerencial(
  contexto: ContextoReporteGerencial,
  filtros: FiltrosReporteGerencial = {}
): Promise<ReporteGerencial> {
  // Alcance por perfil (misma logica que indicadoresService) y filtros.
  const parametros = [
    contexto.idPerfil === 4 ? contexto.idUsuario : null,
    contexto.idPerfil === 5 ? contexto.idUsuario : null,
    filtros.desde ?? null,
    filtros.hasta ?? null,
    filtros.idDepartamento ?? null,
    filtros.idPrioridad ?? null,
  ];

  const [kpis, porDepartamento, porPrioridad, porEstado, porMes, departamentos, prioridades] =
    await Promise.all([
      llamarFuncionFila<Record<string, unknown>>("fn_reporte_gerencial_indicadores", parametros),
      llamarFuncion<Record<string, unknown>>("fn_reporte_gerencial_departamentos", parametros),
      llamarFuncion<Record<string, unknown>>("fn_reporte_gerencial_prioridades", parametros),
      llamarFuncion<Record<string, unknown>>("fn_reporte_gerencial_estados", parametros),
      llamarFuncion<Record<string, unknown>>("fn_reporte_gerencial_meses", parametros),
      llamarFuncion<{ id: number; nombre: string }>("fn_reporte_departamentos"),
      llamarFuncion<{ id_prioridad: number; codigo: string; nombre: string }>("fn_ticket_catalogo_prioridades"),
    ]);

  return {
    kpis: (kpis || {}) as unknown as KpisReporteGerencial,
    porDepartamento: porDepartamento as unknown as FilaDepartamentoReporte[],
    porPrioridad: porPrioridad as unknown as FilaPrioridadReporte[],
    porEstado: porEstado as unknown as FilaEstadoReporte[],
    porMes: porMes as unknown as FilaMesReporte[],
    catalogos: {
      departamentos,
      prioridades: prioridades.map((p) => ({ id: p.id_prioridad, codigo: p.codigo, nombre: p.nombre })),
    },
  };
}
