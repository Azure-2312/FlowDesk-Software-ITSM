import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { listarActivosParaTicket } from "@/modules/tickets/services/catalogosService";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;
  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  const usuario = Number(new URL(req.url).searchParams.get("usuario"));
  try {
    const activos = await listarActivosParaTicket(sesion, Number.isInteger(usuario) && usuario > 0 ? usuario : null);
    return NextResponse.json({ activos });
  } catch (err) {
    console.error("Error al cargar los activos del solicitante:", err);
    return NextResponse.json({ error: "Error al cargar los equipos" }, { status: 500 });
  }
}
