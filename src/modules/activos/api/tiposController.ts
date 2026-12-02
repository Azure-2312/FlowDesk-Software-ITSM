import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { listarTiposActivo } from "@/modules/activos/services/tiposActivoService";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  try {
    const tipos = await listarTiposActivo();
    return NextResponse.json({ tipos });
  } catch (error) {
    console.error("Error al obtener tipos de activo:", error);
    return NextResponse.json({ error: "Error al consultar tipos de activo" }, { status: 500 });
  }
}

