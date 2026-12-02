import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion } from "@/shared/lib/auth";
import { COOKIE_SESION } from "@/shared/lib/constants";
import { listarCamposPersonalizadosCambio } from "@/modules/cambios/services/camposPersonalizadosService";
import { controladorEscrituraCampos } from "@/modules/problemas/api/config/camposPersonalizadosController";

export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  try {
    const data = await listarCamposPersonalizadosCambio();
    return NextResponse.json(data);
  } catch (error: any) {
    console.error("Error al obtener campos personalizados de cambio:", error);
    return NextResponse.json({ error: "Error al cargar campos personalizados" }, { status: 500 });
  }
}

// Gestor de Cambios (perfil 8)
export const { POST, PUT, DELETE } = controladorEscrituraCampos("cambio", [8]);
