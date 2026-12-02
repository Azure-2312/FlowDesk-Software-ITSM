import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { listarRecordatorios } from "@/modules/operacion/services/recordatoriosService";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;
  if (!sesion) return NextResponse.json({ error: "No autenticado" }, { status: 401 });

  try {
    const recordatorios = await listarRecordatorios(sesion.id_usuario);
    return NextResponse.json({ recordatorios });
  } catch (error) {
    console.error("Error al obtener recordatorios:", error);
    return NextResponse.json({ error: "Error al cargar recordatorios" }, { status: 500 });
  }
}

