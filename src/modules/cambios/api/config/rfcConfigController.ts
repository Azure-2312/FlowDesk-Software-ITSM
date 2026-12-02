import { NextRequest, NextResponse } from "next/server";
import { COOKIE_SESION, verificarTokenSesion } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { obtenerConfiguracionRfc } from "@/modules/cambios/services/rfcConfigService";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;
  if (!sesion || !sesionTieneCapacidad(sesion, CAPACIDADES.CAMBIOS_CONFIG_VER)) return NextResponse.json({ error: "No autorizado para consultar la configuración de RFC" }, { status: 403 });
  try {
    const row = await obtenerConfiguracionRfc();
    return NextResponse.json(row);
  } catch (e) {
    console.error("Error al consultar configuración RFC:", e);
    return NextResponse.json({ error: "No se pudo consultar la configuración RFC" }, { status: 500 });
  }
}

