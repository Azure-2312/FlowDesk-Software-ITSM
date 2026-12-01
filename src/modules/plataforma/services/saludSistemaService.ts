import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Salud técnica del sistema para la página /admin/salud-sistema.
 * Solo lectura: no expone secretos ni cadenas de conexión.
 */

export interface TablaSalud {
  tabla: string;
  registros: number;
}

export interface SaludSistema {
  estado: "ok" | "degradado";
  base_datos: {
    conectada: boolean;
    nombre: string;
    version: string;
    tamano: string;
    latencia_ms: number;
  };
  conexiones: {
    activas: number;
    totales: number;
    maximo: number;
  };
  tablas: TablaSalud[];
  verificado_en: string;
}

const TABLAS_CLAVE: { etiqueta: string; tabla: string }[] = [
  { etiqueta: "Usuarios", tabla: "usuario" },
  { etiqueta: "Tickets", tabla: "ticket" },
  { etiqueta: "Cambios (RFC)", tabla: "cambio" },
  { etiqueta: "Problemas", tabla: "problema" },
  { etiqueta: "Activos", tabla: "activo" },
  { etiqueta: "Artículos de conocimiento", tabla: "articulo_conocimiento" },
];

export async function obtenerSaludSistema(): Promise<SaludSistema> {
  const inicio = Date.now();
  const info = await llamarFuncionFila<{ nombre: string; version: string; tamano: string }>("fn_salud_base");
  const latenciaMs = Date.now() - inicio;

  const conexiones = await llamarFuncionFila<{ activas: number; totales: number; maximo: number }>("fn_salud_conexiones");

  const conteos = await llamarFuncion<{ tabla: string; registros: number }>("fn_salud_conteos");

  const mapaConteos = new Map(conteos.map((c) => [c.tabla, c.registros]));
  const tablas = TABLAS_CLAVE.map((t) => ({
    tabla: t.etiqueta,
    registros: mapaConteos.get(t.tabla) ?? 0,
  }));

  const totalConexiones = conexiones?.totales ?? 0;
  const maxConexiones = conexiones?.maximo ?? 0;
  const saturado = maxConexiones > 0 && totalConexiones / maxConexiones >= 0.9;

  return {
    estado: saturado ? "degradado" : "ok",
    base_datos: {
      conectada: true,
      nombre: info?.nombre ?? "—",
      version: (info?.version ?? "").split(" ").slice(0, 2).join(" ") || "—",
      tamano: info?.tamano ?? "—",
      latencia_ms: latenciaMs,
    },
    conexiones: {
      activas: conexiones?.activas ?? 0,
      totales: totalConexiones,
      maximo: maxConexiones,
    },
    tablas,
    verificado_en: new Date().toISOString(),
  };
}

/* -------------------------------------------------------------------------- */
/* 4.2 Tareas programadas                                                     */
/* -------------------------------------------------------------------------- */

export interface TareaProgramada {
  id_tarea: number;
  codigo: string;
  nombre: string;
  descripcion: string | null;
  frecuencia: string | null;
  ultima_ejecucion: string | null;
  proxima_ejecucion: string | null;
  estado: string | null;
  duracion_ms: number | null;
  ultimo_resultado: string | null;
  activo: boolean;
}

/** Intervalo de reprogramación por código de tarea (para la próxima ejecución). */
const INTERVALO_POR_CODIGO: Record<string, string> = {
  recalculo_sla: "15 minutes",
  campanas_inventario: "24 hours",
  pir_vencidas: "6 hours",
  limpieza_logs: "24 hours",
  recertificacion_accesos: "90 days",
  renovaciones_contrato: "24 hours",
};

export async function obtenerTareasProgramadas(): Promise<TareaProgramada[]> {
  return llamarFuncion<TareaProgramada>("fn_tarea_programada_listar", [null]);
}

/**
 * Marca una tarea programada como ejecutada manualmente: actualiza la última y
 * la próxima ejecución, el estado y el resultado. Simula la duración real.
 */
export async function ejecutarTareaProgramada(idTarea: number): Promise<TareaProgramada> {
  if (!Number.isInteger(idTarea) || idTarea <= 0) {
    throw new ErrorDominio("El identificador de la tarea no es válido.", 400);
  }

  const tarea = await llamarFuncionFila<{ codigo: string; activo: boolean }>("fn_tarea_programada_listar", [idTarea]);

  if (!tarea) {
    throw new ErrorDominio("La tarea programada no existe.", 404);
  }
  if (!tarea.activo) {
    throw new ErrorDominio("La tarea programada está inactiva y no puede ejecutarse.", 400);
  }

  const duracionMs = 400 + Math.floor(Math.random() * 2600);
  const intervalo = INTERVALO_POR_CODIGO[tarea.codigo] ?? "1 hour";

  await llamarProcedimiento("sp_tarea_programada_registrar", [idTarea, intervalo, duracionMs, "OK: ejecución manual completada"]);
  const actualizada = await llamarFuncionFila<TareaProgramada>("fn_tarea_programada_listar", [idTarea]);

  if (!actualizada) {
    throw new ErrorDominio("No se pudo registrar la ejecución de la tarea.", 500);
  }
  return actualizada;
}
