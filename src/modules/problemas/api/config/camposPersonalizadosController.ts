import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";
import { exigirPerfil } from "@/shared/lib/api-auth";
import {
  actualizarCampoPersonalizado,
  crearCampoPersonalizado,
  eliminarCampoPersonalizado,
  listarCamposPersonalizados,
} from "@/modules/problemas/services/camposPersonalizadosService";

export const dynamic = "force-dynamic";

/**
 * Escritura de los campos personalizados de una entidad (cambio o problema):
 * crear, editar o desactivar y eliminar. Solo el perfil dueño del módulo (y el
 * Administrador) escribe, y solo sobre los campos de su entidad.
 */
export function controladorEscrituraCampos(entidad: string, perfiles: number[]) {
  const sesionDe = (req: NextRequest) => {
    const token = req.cookies.get(COOKIE_SESION)?.value;
    return token ? verificarTokenSesion(token) : null;
  };
  const responderError = (error: unknown, mensajePorDefecto: string) => {
    if (!(error instanceof ErrorDominio)) console.error(mensajePorDefecto, error);
    const { error: mensaje, status } = respuestaError(error, mensajePorDefecto);
    return NextResponse.json({ error: mensaje }, { status });
  };

  async function POST(req: NextRequest) {
    const negado = exigirPerfil(perfiles);
    if (negado) return negado;
    const sesion = sesionDe(req);
    if (!sesion) return NextResponse.json({ error: "No autenticado" }, { status: 401 });
    try {
      const body = await req.json();
      return NextResponse.json(await crearCampoPersonalizado({ ...body, entidad }, sesion.id_usuario));
    } catch (error) {
      return responderError(error, "Error al registrar el campo personalizado");
    }
  }

  async function PUT(req: NextRequest) {
    const negado = exigirPerfil(perfiles);
    if (negado) return negado;
    if (!sesionDe(req)) return NextResponse.json({ error: "No autenticado" }, { status: 401 });
    try {
      return NextResponse.json(await actualizarCampoPersonalizado(await req.json(), entidad));
    } catch (error) {
      return responderError(error, "Error al actualizar el campo personalizado");
    }
  }

  async function DELETE(req: NextRequest) {
    const negado = exigirPerfil(perfiles);
    if (negado) return negado;
    if (!sesionDe(req)) return NextResponse.json({ error: "No autenticado" }, { status: 401 });
    const id = new URL(req.url).searchParams.get("id");
    if (!id) return NextResponse.json({ error: "ID requerido" }, { status: 400 });
    try {
      return NextResponse.json(await eliminarCampoPersonalizado(id, entidad));
    } catch (error) {
      return responderError(error, "Error al eliminar el campo personalizado");
    }
  }

  return { POST, PUT, DELETE };
}

export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;
  if (!sesion) return NextResponse.json({ error: "No autenticado" }, { status: 401 });

  const { searchParams } = new URL(req.url);
  try {
    const data = await listarCamposPersonalizados(searchParams.get("entidad") || "problema");
    return NextResponse.json(data);
  } catch (error) {
    console.error("Error al obtener campos personalizados:", error);
    return NextResponse.json({ error: "Error al cargar campos personalizados" }, { status: 500 });
  }
}

// Gestor de Problemas (perfil 10)
export const { POST, PUT, DELETE } = controladorEscrituraCampos("problema", [10]);
