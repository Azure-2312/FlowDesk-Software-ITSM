import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { cerrarTicketsVencidos } from "@/modules/tickets/services/cierreTacitoService";

/**
 * Servicio del panel del Solicitante (perfil 3).
 * Alcance: los tickets que el usuario registro (`ticket.id_usuario_solicitante`)
 * (no consulta equipos: eso lo ven Gestión de Activos, TI y su jefe de área).
 */

export async function obtenerPanelSolicitante(idUsuario: number) {
  await cerrarTicketsVencidos();
  const kpis = await llamarFuncionFila<any>("fn_panel_solicitante_indicadores", [idUsuario]);

  const ticketsRecientes = await llamarFuncion<{
    id_ticket: number;
    codigo_ticket: string;
    titulo: string;
    tipo: string | null;
    estado: string | null;
    color_estado: string | null;
    fecha_creacion: string;
    fecha_limite_sla: string | null;
  }>("fn_panel_solicitante_recientes", [idUsuario]);

  const articulos = await llamarFuncion<{ id_articulo: number; titulo: string }>("fn_panel_solicitante_articulos");

  return {
    kpis: {
      abiertos: kpis?.abiertos ?? 0,
      en_espera: kpis?.en_espera ?? 0,
      resueltos_30d: kpis?.resueltos_30d ?? 0,
      vencidos: kpis?.vencidos ?? 0,
    },
    ticketsRecientes,
    articulos,
  };
}
