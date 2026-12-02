import { llamarFuncion } from "@/shared/lib/db";
import type { LogAccesoItem } from "@/modules/seguridad/logsTypes";

export interface FiltrosLogsSeguridad {
  buscar?: string | null;
  resultado?: string | null;
}

export async function listarLogsSeguridad(filtros: FiltrosLogsSeguridad) {
  const { buscar, resultado: filtroResultado } = filtros;

  const logs = await llamarFuncion<LogAccesoItem>("fn_acceso_listar", [
    filtroResultado === "exitoso" ? true : filtroResultado === "fallido" ? false : null,
    buscar && buscar.trim().length > 0 ? `%${buscar.trim()}%` : null,
  ]);
  return { logs };
}
