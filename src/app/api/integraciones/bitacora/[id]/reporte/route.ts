import { NextRequest } from "next/server";
import { getReporteBitacora } from "@/modules/integraciones/api/integracionesController";

export const dynamic = "force-dynamic";

export function GET(req: NextRequest, { params }: { params: { id: string } }) {
  return getReporteBitacora(req, params.id);
}
