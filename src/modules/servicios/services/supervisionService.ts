import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Servicio de supervisión (perfil 4).
 * Alcance: tickets, cambios y activos del área técnica del supervisor
 * (departamentos donde `departamento_ti.id_supervisor` = usuario).
 */

type Sesion = { id_usuario: number };

export async function obtenerPanelSupervision(sesion: Sesion) {
  const kpis = await llamarFuncionFila<any>("fn_supervision_indicadores", [sesion.id_usuario]);

  const tecnicos = await llamarFuncion<any>("fn_supervision_tecnicos", [sesion.id_usuario]);

  const alertasRow = await llamarFuncionFila<any>("fn_supervision_alertas", [sesion.id_usuario]);

  const sobrecargados = tecnicos.filter((t) => t.asignados_abiertos >= 10).length;

  return {
    kpis: {
      abiertos: kpis?.abiertos ?? 0,
      sin_asignar: kpis?.sin_asignar ?? 0,
      vencidos: kpis?.vencidos ?? 0,
      por_vencer: kpis?.por_vencer ?? 0,
      csat_promedio: kpis?.csat_promedio !== null && kpis?.csat_promedio !== undefined ? Number(kpis.csat_promedio) : null,
    },
    alertas: {
      incidentes_mayores: alertasRow?.incidentes_mayores ?? 0,
      p1p2_sin_asignar: alertasRow?.p1p2_sin_asignar ?? 0,
      tecnicos_sobrecargados: sobrecargados,
    },
    tecnicos,
  };
}

export async function listarEscalamientos(sesion: Sesion) {
  return llamarFuncion("fn_supervision_escalamientos", [sesion.id_usuario]);
}

export async function listarIncumplimientos(sesion: Sesion) {
  const porServicio = await llamarFuncion<any>("fn_supervision_incumplidos_por_servicio", [sesion.id_usuario]);

  const porTecnico = await llamarFuncion<any>("fn_supervision_incumplidos_por_tecnico", [sesion.id_usuario]);

  const total = await llamarFuncionFila<any>("fn_supervision_incumplidos_total", [sesion.id_usuario]);

  return { total: total?.vencidos ?? 0, porServicio, porTecnico };
}

export async function listarProductividad(sesion: Sesion) {
  return llamarFuncion("fn_supervision_productividad", [sesion.id_usuario]);
}

export async function listarAprobacionesTecnicas(sesion: Sesion) {
  return llamarFuncion("fn_supervision_aprobaciones_tecnicas", [sesion.id_usuario]);
}

export async function listarCambiosProgramables(sesion: Sesion) {
  return llamarFuncion("fn_supervision_cambios_programables", [sesion.id_usuario]);
}

export async function listarRecursosEquipo(sesion: Sesion, tipo?: string | null) {
  return llamarFuncion("fn_supervision_recursos", [sesion.id_usuario, tipo ? String(tipo).toUpperCase() : null]);
}

export async function crearRecursoEquipo(sesion: Sesion, body: any) {
  const tipo = String(body.tipo || "").toUpperCase();
  if (!["VISTA", "RESPUESTA"].includes(tipo)) {
    throw new ErrorDominio("El tipo debe ser VISTA o RESPUESTA.");
  }
  const nombre = String(body.nombre || "").trim();
  if (nombre.length < 3) throw new ErrorDominio("El nombre debe tener al menos 3 caracteres.");

  const creado = await llamarProcedimiento<{ id_recurso: number }>(
    "sp_equipo_recurso_crear",
    [tipo, nombre, JSON.stringify(body.contenido ?? {}), body.id_departamento ?? null, sesion.id_usuario],
    1
  );
  const fila = await llamarFuncionFila<any>("fn_supervision_recurso", [creado!.id_recurso]);
  return { mensaje: "Recurso del equipo creado.", recurso: fila };
}

export async function eliminarRecursoEquipo(sesion: Sesion, idRecurso: number) {
  const fila = await llamarProcedimiento<{ id_recurso: number | null }>("sp_equipo_recurso_eliminar", [idRecurso], 1);
  if (!fila?.id_recurso) throw new ErrorDominio("El recurso no existe.", 404);
  return { mensaje: "Recurso eliminado." };
}

export async function listarProblemasSinAsignar(sesion: Sesion) {
  return llamarFuncion("fn_supervision_problemas", [sesion.id_usuario]);
}

export async function asignarProblema(sesion: Sesion, idProblema: number, idUsuarioAsignado: number) {
  if (!idUsuarioAsignado) throw new ErrorDominio("Debes seleccionar un responsable.");
  const alcance = await llamarFuncionFila<{ existe: boolean }>("fn_supervision_alcanza_problema", [idProblema, sesion.id_usuario]);
  if (!alcance?.existe) throw new ErrorDominio("Problema no encontrado en tu área.", 404);

  const fila = await llamarProcedimiento<any>(
    "sp_supervision_asignar_problema",
    [idProblema, idUsuarioAsignado, sesion.id_usuario],
    3
  );
  return { mensaje: "Problema asignado.", problema: fila };
}
