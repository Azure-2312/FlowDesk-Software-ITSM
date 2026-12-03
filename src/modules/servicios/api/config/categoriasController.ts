import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneAlgunaCapacidad } from "@/shared/lib/capacidades";
import { llamarFuncion } from "@/shared/lib/db";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";
import { crearCategoria } from "@/modules/servicios/services/categoriaDetalleService";

// Categorías del catálogo de servicios (cada una pertenece a incidentes o a solicitudes).
const PUEDE_GESTIONAR = [CAPACIDADES.ADMIN_CONFIGURACION, CAPACIDADES.SERVICIOS_CATALOGO_GESTIONAR];

function sesionDe(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  return token ? verificarTokenSesion(token) : null;
}

export async function GET(req: NextRequest) {
  const sesion = sesionDe(req);
  if (!sesion) return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  if (!sesionTieneAlgunaCapacidad(sesion, PUEDE_GESTIONAR)) {
    return NextResponse.json({ error: "Tu perfil no puede gestionar categorías del catálogo." }, { status: 403 });
  }
  try {
    const categorias = await llamarFuncion("fn_categoria_conocimiento_listar");
    return NextResponse.json({ categorias });
  } catch (error) {
    console.error("Error al listar categorías del catálogo:", error);
    return NextResponse.json({ error: "Error al consultar categorías" }, { status: 500 });
  }
}

export async function POST(req: NextRequest) {
  const sesion = sesionDe(req);
  if (!sesion) return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  if (!sesionTieneAlgunaCapacidad(sesion, PUEDE_GESTIONAR)) {
    return NextResponse.json({ error: "Tu perfil no puede crear categorías del catálogo." }, { status: 403 });
  }
  try {
    const body = await req.json();
    const resultado = await crearCategoria(body, {
      idUsuario: sesion.id_usuario,
      ip: req.headers.get("x-forwarded-for") || "127.0.0.1",
    });
    return NextResponse.json(resultado, { status: 201 });
  } catch (error) {
    if (!(error instanceof ErrorDominio)) console.error("Error al crear categoría del catálogo:", error);
    const { error: mensaje, status } = respuestaError(error, "Error al registrar la categoría");
    return NextResponse.json({ error: mensaje }, { status });
  }
}
