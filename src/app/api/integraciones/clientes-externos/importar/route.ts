import { NextRequest } from "next/server";
import { postImportarClientesExternos } from "@/modules/integraciones/api/integracionesController";

export const dynamic = "force-dynamic";
// La API del Equipo 10 puede tardar ~1 minuto en "despertar" y cada alta hashea su contraseña.
export const maxDuration = 120;

export function POST(req: NextRequest) {
  return postImportarClientesExternos(req);
}
