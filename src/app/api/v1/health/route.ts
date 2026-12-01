import { baseDisponible } from "@/shared/lib/db";
import { apiConfigurada, respuestaApi } from "@/shared/lib/seguridad-api-externa";

export const dynamic = "force-dynamic";

/** Estado público mínimo (sin detalles internos del servidor ni de la BD). */
export async function GET() {
  const bdOk = await baseDisponible();
  const operativo = bdOk && apiConfigurada();
  return respuestaApi(
    { servicio: "FlowDesk ITSM · API de Solicitantes", estado: operativo ? "operativo" : "degradado", fecha: new Date().toISOString() },
    operativo ? 200 : 503
  );
}
