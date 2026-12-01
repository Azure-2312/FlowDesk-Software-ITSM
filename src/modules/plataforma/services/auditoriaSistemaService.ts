import { llamarFuncion } from "@/shared/lib/db";

export interface FiltrosAuditoriaSistema {
  modulo?: string | null;
  accion?: string | null;
  buscar?: string | null;
  fechaDesde?: string | null;
  fechaHasta?: string | null;
}

export async function listarAuditoriaSistema(filtros: FiltrosAuditoriaSistema) {
  const { modulo, accion, buscar, fechaDesde, fechaHasta } = filtros;

  const logs = await llamarFuncion("fn_auditoria_listar", [
    modulo || null,
    accion || null,
    fechaDesde || null,
    fechaHasta || null,
    buscar && buscar.trim() ? `%${buscar.trim()}%` : null,
  ]);
  return { logs };
}
