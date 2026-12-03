import { llamarFuncionFila } from "@/shared/lib/db";
import { cerrarTicketsVencidos } from "@/modules/tickets/services/cierreTacitoService";

export interface ContextoIndicadores {
  idPerfil?: number;
  idUsuario: number;
}

/**
 * Indicadores agregados globales. El alcance depende del perfil:
 * - Supervisor (4): solo los departamentos que supervisa.
 * - Gestor de Área (5): solo su departamento de empresa.
 * No expone contenido de tickets ni PII.
 */
export async function obtenerIndicadores(contexto: ContextoIndicadores) {
  await cerrarTicketsVencidos();
  return llamarFuncionFila<Record<string, number | string>>("fn_reporte_indicadores", [
    contexto.idPerfil === 4 ? contexto.idUsuario : null,
    contexto.idPerfil === 5 ? contexto.idUsuario : null,
  ]);
}
