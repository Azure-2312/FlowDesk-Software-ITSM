import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { listarLicencias } from "@/modules/activos/services/licenciasService";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  if (!sesionTieneCapacidad(sesion, CAPACIDADES.LICENCIAS_VER)) {
    return NextResponse.json({ error: "No autorizado para consultar licencias de software" }, { status: 403 });
  }

  try {
    const rows = await listarLicencias();
    return NextResponse.json(rows);
  } catch (error) {
    console.error("Error al obtener licencias:", error);
    return NextResponse.json({ error: "Error al consultar licencias de software" }, { status: 500 });
  }
}

