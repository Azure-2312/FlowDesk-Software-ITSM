export const dynamic = "force-dynamic";

import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneAlgunaCapacidad } from "@/shared/lib/capacidades";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";
import {
  actualizarCategoria,
  eliminarCategoria,
} from "@/modules/servicios/services/categoriaDetalleService";

export async function PATCH(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  if (!sesionTieneAlgunaCapacidad(sesion, [CAPACIDADES.ADMIN_CONFIGURACION, CAPACIDADES.SERVICIOS_CATALOGO_GESTIONAR])) {
    return NextResponse.json(
      { error: "Tu perfil no puede modificar categorías del catálogo." },
      { status: 403 }
    );
  }

  const idCategoria = Number(params.id);
  if (!idCategoria || isNaN(idCategoria)) {
    return NextResponse.json({ error: "Identificador de categoría inválido." }, { status: 400 });
  }

  try {
    const body = await req.json();
    const ip = req.headers.get("x-forwarded-for") ?? "desconocida";
    const data = await actualizarCategoria(idCategoria, body, { idUsuario: sesion.id_usuario, ip });
    return NextResponse.json(data);
  } catch (err) {
    if (!(err instanceof ErrorDominio)) console.error("Error al actualizar categoría:", err);
    const { error, status } = respuestaError(err, "Error al actualizar la categoría.");
    return NextResponse.json({ error }, { status });
  }
}

export async function DELETE(
  req: NextRequest,
  { params }: { params: { id: string } }
) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  if (!sesionTieneAlgunaCapacidad(sesion, [CAPACIDADES.ADMIN_CONFIGURACION, CAPACIDADES.SERVICIOS_CATALOGO_GESTIONAR])) {
    return NextResponse.json(
      { error: "Tu perfil no puede eliminar categorías del catálogo." },
      { status: 403 }
    );
  }

  const idCategoria = Number(params.id);
  if (!idCategoria || isNaN(idCategoria)) {
    return NextResponse.json({ error: "Identificador de categoría inválido." }, { status: 400 });
  }

  try {
    const ip = req.headers.get("x-forwarded-for") ?? "desconocida";
    const data = await eliminarCategoria(idCategoria, { idUsuario: sesion.id_usuario, ip });
    return NextResponse.json(data);
  } catch (err) {
    if (!(err instanceof ErrorDominio)) console.error("Error al eliminar categoría:", err);
    const { error, status } = respuestaError(err, "Error al eliminar la categoría.");
    return NextResponse.json({ error }, { status });
  }
}
