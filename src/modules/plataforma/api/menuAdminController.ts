import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneAlgunaCapacidad } from "@/shared/lib/capacidades";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";
import { listarOpcionesMenuAdmin } from "@/modules/plataforma/services/menuAdminService";

export const dynamic = "force-dynamic";

function obtenerSesionActual() {
  const token = cookies().get(COOKIE_SESION)?.value;
  return token ? verificarTokenSesion(token) : null;
}

export async function GET() {
  const sesion = obtenerSesionActual();
  if (!sesion) return NextResponse.json({ error: "No hay sesión activa" }, { status: 401 });
  if (
    !sesionTieneAlgunaCapacidad(sesion, [
      CAPACIDADES.ADMIN_MENU,
      CAPACIDADES.AUDITORIA_VER,
    ])
  ) {
    return NextResponse.json(
      { error: "Solo el Administrador o el Auditor pueden consultar la configuración del menú." },
      { status: 403 }
    );
  }

  try {
    const data = await listarOpcionesMenuAdmin();
    return NextResponse.json(data);
  } catch (err) {
    if (!(err instanceof ErrorDominio)) console.error("Error al consultar configuración del menú:", err);
    const { error, status } = respuestaError(err, "Error al consultar la configuración del menú");
    return NextResponse.json({ error }, { status });
  }
}

