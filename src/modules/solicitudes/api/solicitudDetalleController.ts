import { NextRequest, NextResponse } from "next/server";
import { GET as obtenerTicket, PATCH as actualizarTicket } from "@/modules/tickets/api/ticketDetalleController";
import { obtenerIdTipoTicketPorCodigo } from "@/modules/tickets/services/tipoTicketService";

type Contexto = { params: { id: string } };

/** Lee el detalle (con los permisos del ticket) y comprueba que sea del tipo SOLICITUD. */
async function leerDelTipo(req: NextRequest, context: Contexto): Promise<{ detalle: Response; valido: boolean }> {
  const detalle = await obtenerTicket(req, context);
  if (!detalle.ok) return { detalle, valido: false };
  const data = await detalle.clone().json();
  const tipo = await obtenerIdTipoTicketPorCodigo("SOLICITUD");
  if (!tipo || Number(data.ticket?.id_tipo_ticket) !== Number(tipo)) {
    return { detalle: NextResponse.json({ error: "Solicitud de servicio no encontrada." }, { status: 404 }), valido: false };
  }
  return { detalle, valido: true };
}

export async function GET(req: NextRequest, context: Contexto) {
  return (await leerDelTipo(req, context)).detalle;
}

export async function PATCH(req: NextRequest, context: Contexto) {
  const { detalle, valido } = await leerDelTipo(req, context);
  if (!valido) return detalle;
  return actualizarTicket(req, context);
}
