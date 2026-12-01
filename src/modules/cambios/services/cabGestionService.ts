import { llamarFuncion, llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/** CAB presidido por el Gestor de Cambios: convocatoria, agenda y actas. */

export async function listarReuniones() {
  return llamarFuncion("fn_cab_reunion_listar");
}

export async function listarCambiosParaAgenda() {
  return llamarFuncion("fn_cambio_listar_cambios_para_agenda");
}

export async function crearReunion(idUsuario: number, body: any) {
  const vTitulo = validarTexto(body.titulo, 5, 200, "El título de la reunión", true);
  if (!vTitulo.valido) throw new ErrorDominio(vTitulo.mensaje!);
  if (!body.fecha_reunion) throw new ErrorDominio("Debes indicar la fecha de la reunión.");

  const tipo = String(body.tipo || "ORDINARIA").toUpperCase();
  if (!["ORDINARIA", "EXTRAORDINARIA", "EMERGENCIA"].includes(tipo)) {
    throw new ErrorDominio("El tipo de reunión no es válido.");
  }
  const agenda = Array.isArray(body.agenda) ? body.agenda : [];

  const fila = await llamarProcedimientoFila<any>("sp_cab_reunion_crear", [String(body.titulo).trim(), body.fecha_reunion, tipo, JSON.stringify(agenda), idUsuario], 5);
  return { mensaje: "Reunión del CAB convocada.", reunion: fila };
}

export async function actualizarReunion(idReunion: number, body: any) {
  const reunion = await llamarFuncionFila<{ id_reunion: number }>("fn_cab_reunion_obtener_reunion_actualizar", [idReunion]);
  if (!reunion) throw new ErrorDominio("La reunión no existe.", 404);

  const estado = body.estado ? String(body.estado).toUpperCase() : null;
  if (estado && !["PROGRAMADA", "REALIZADA", "CANCELADA"].includes(estado)) {
    throw new ErrorDominio("El estado de la reunión no es válido.");
  }
  const agenda = Array.isArray(body.agenda) ? JSON.stringify(body.agenda) : null;

  const fila = await llamarProcedimientoFila<any>("sp_cab_reunion_cambiar_estado", [estado, body.acta ?? null, agenda, idReunion], 3);
  return { mensaje: "Reunión actualizada.", reunion: fila };
}
