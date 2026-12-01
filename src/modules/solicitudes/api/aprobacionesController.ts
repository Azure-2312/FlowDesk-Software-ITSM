import { NextRequest, NextResponse } from "next/server";
import { verificarTokenSesion, COOKIE_SESION } from "@/shared/lib/auth";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio, respuestaError } from "@/shared/lib/errores";

export const dynamic = "force-dynamic";
export const revalidate = 0;

/**
 * GET /api/aprobaciones
 * Consulta las solicitudes pendientes de visto bueno institucional para el usuario en sesión.
 * Cumple con RN-32 (SoD Autoexclusión) y RN-33 (Jurisdicción Departamental).
 */
export async function GET(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  if (!sesionTieneCapacidad(sesion, CAPACIDADES.SOLICITUDES_APROBAR)) {
    return NextResponse.json(
      { error: "No tienes autorización para consultar la bandeja de aprobaciones de negocio." },
      { status: 403 }
    );
  }

  const idPerfil = sesion.perfilActivo?.id_perfil || 0;
  const vista = req.nextUrl.searchParams.get("vista") || "pendientes";

  try {
    // RN-33: el Gestor de Área (perfil 5) solo ve las solicitudes de su departamento.
    const tickets = await llamarFuncion("fn_aprobacion_listar", [sesion.id_usuario, idPerfil === 5, vista === "historial"]);

    return NextResponse.json({
      tickets,
      total: tickets.length,
      id_usuario_actual: sesion.id_usuario,
    });
  } catch (err) {
    console.error("Error al obtener bandeja de aprobaciones:", err);
    return NextResponse.json(
      { error: "Error al consultar solicitudes pendientes de aprobación." },
      { status: 500 }
    );
  }
}

/**
 * POST /api/aprobaciones
 * Registra formalmente el dictamen de APROBADO o RECHAZADO sobre una solicitud de servicio.
 * Aplica validación estricta de Segregación de Funciones (RN-32 SoD) y Jurisdicción (RN-33).
 */
export async function POST(req: NextRequest) {
  const token = req.cookies.get(COOKIE_SESION)?.value;
  const sesion = token ? verificarTokenSesion(token) : null;

  if (!sesion) {
    return NextResponse.json({ error: "No autenticado" }, { status: 401 });
  }

  if (!sesionTieneCapacidad(sesion, CAPACIDADES.SOLICITUDES_APROBAR)) {
    return NextResponse.json(
      { error: "No tienes atribuciones para dictaminar requerimientos de negocio." },
      { status: 403 }
    );
  }

  try {
    const body = await req.json();
    const idTicket = parseInt(body.id_ticket, 10);
    const decision = body.decision || body.decision_aprobacion;
    const comentario = (body.comentario || body.comentario_aprobacion || "").trim();

    if (!idTicket || isNaN(idTicket)) {
      return NextResponse.json({ error: "Identificador de ticket inválido." }, { status: 400 });
    }

    if (!["APROBADO", "RECHAZADO"].includes(decision)) {
      return NextResponse.json(
        { error: "La decisión debe ser 'APROBADO' o 'RECHAZADO'." },
        { status: 400 }
      );
    }

    // RN-21: Sustento Obligatorio ante Denegación de Solicitudes
    if (decision === "RECHAZADO" && comentario.length < 5) {
      return NextResponse.json(
        { error: "Debe registrar un sustento formal para la denegación (mínimo 5 caracteres)." },
        { status: 400 }
      );
    }

    // 1. Obtener ticket actual y validar estado
    const actual = await llamarFuncionFila<{
      id_ticket: number;
      codigo_ticket: string;
      titulo: string;
      id_tipo_ticket: number;
      id_usuario_solicitante: number;
      id_departamento_empresa: number | null;
      id_estado: number;
      estado_aprobacion: string;
      id_paso_actual: number | null;
    }>(
      "fn_aprobacion_solicitud",
      [idTicket]
    );

    if (!actual) {
      return NextResponse.json(
        { error: "La solicitud de servicio especificada no existe." },
        { status: 404 }
      );
    }

    if (actual.estado_aprobacion !== "PENDIENTE_APROBACION") {
      return NextResponse.json(
        { error: `La solicitud ya se encuentra en estado de aprobación '${actual.estado_aprobacion}'.` },
        { status: 409 }
      );
    }

    // 2. BLINDAJE SoD - Autoexclusión Estricta (RN-32 / ISO 27001 / ITIL 4)
    if (actual.id_usuario_solicitante === sesion.id_usuario) {
      return NextResponse.json(
        {
          error: "Violación de Segregación de Funciones (SoD / ISO 27001 - RN-32): El solicitante titular no puede dictaminar su propio requerimiento.",
          codigo: "SOD_AUTOEXCLUSION_VIOLADA",
        },
        { status: 403 }
      );
    }

    // 3. BLINDAJE SoD - Delimitación Departamental (RN-33)
    const idPerfil = sesion.perfilActivo?.id_perfil || 0;
    if (idPerfil === 5) {
      const gestor = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [sesion.id_usuario, false]);

      if (!gestor?.id_departamento_empresa || gestor.id_departamento_empresa !== actual.id_departamento_empresa) {
        return NextResponse.json(
          {
            error: "Violación de Jurisdicción Departamental (RN-33): Como Gestor de Área, solo puedes dictaminar requerimientos correspondientes a tu propio departamento.",
            codigo: "JURISDICCION_DEPARTAMENTAL_INVALIDA",
          },
          { status: 403 }
        );
      }
    }

    // 4. Stored Procedure sp_resolver_aprobacion_ticket: registra el dictamen con su paso
    // del workflow, actualiza la solicitud y el ticket (2 si aprobó, 7 si rechazó) y deja
    // la bitácora en una sola operación.
    const dictamen = await llamarProcedimiento<{ nuevo_estado_ticket: number }>(
      "sp_resolver_aprobacion_ticket",
      [idTicket, sesion.id_usuario, decision, comentario || null],
      4
    );
    const resultado = {
      id_ticket: idTicket,
      decision,
      nuevo_estado_ticket: dictamen?.nuevo_estado_ticket,
    };

    return NextResponse.json({
      ok: true,
      mensaje: decision === "APROBADO"
        ? "Requerimiento aprobado satisfactoriamente y derivado a la Mesa de TI."
        : "Requerimiento denegado y notificado al solicitante.",
      resultado,
    });
  } catch (err) {
    if (!(err instanceof ErrorDominio)) console.error("Error al procesar dictamen de aprobación:", err);
    const { error, status } = respuestaError(err, "Error al registrar la decisión de aprobación.");
    return NextResponse.json({ error }, { status });
  }
}
