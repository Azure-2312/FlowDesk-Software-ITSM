import { NextRequest, NextResponse } from "next/server";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";
import { getUsuarioSesionConfig } from "@/shared/lib/configuracionModulo";
import {
  obtenerConfiguracionCmdbRelaciones,
  publicarConfiguracionCmdbRelaciones,
} from "@/modules/cmdb/services/cmdbRelacionesConfiguracionService";
import { exigirPerfil } from "@/shared/lib/api-auth";

export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  try {
    const usuario = await getUsuarioSesionConfig(req);
    const { searchParams } = new URL(req.url);
    const pestana = searchParams.get("pestana") || "clases_ci";

    const data = await obtenerConfiguracionCmdbRelaciones(usuario?.id_usuario, pestana);
    return NextResponse.json(data);
  } catch (error: any) {
    console.error("Error en GET configuracion 1.5.4:", error);
    return NextResponse.json({ error: error.message || "Error al obtener configuración" }, { status: 500 });
  }
}

export async function PUT(req: NextRequest) {
  // Solo el perfil dueño de esta configuración (y el Administrador) escribe
  const negado = exigirPerfil([9]);
  if (negado) return negado;
  try {
    const usuario = await getUsuarioSesionConfig(req);
    if (!usuario?.id_usuario) {
      return NextResponse.json({ error: "Sesión inválida o expirada" }, { status: 401 });
    }

    const body = await req.json();
    const data = await publicarConfiguracionCmdbRelaciones(usuario.id_usuario, body);
    return NextResponse.json(data);
  } catch (error: any) {
    if (!(error instanceof ErrorDominio)) console.error("Error en PUT configuracion 1.5.4:", error);
    const { error: mensaje, status } = respuestaError(error, error?.message || "Error al publicar versión");
    return NextResponse.json({ error: mensaje }, { status });
  }
}

