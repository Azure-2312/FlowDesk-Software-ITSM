import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarPlantillas(id?: string | null) {
  if (id) {
    const plantilla = await llamarFuncionFila<any>("fn_plantilla_problema_obtener_plantillas", [id]);
    if (!plantilla) throw new ErrorDominio("Plantilla no encontrada", 404);
    return { ok: true, plantilla };
  }

  const plantillas = await llamarFuncion<any>("fn_plantilla_problema_listar");

  return { ok: true, plantillas };
}

export async function crearPlantilla(body: any, idUsuario: number) {
  const {
    nombre,
    descripcion,
    activa = true,
    id_categoria,
    perfiles_visibles = [],
    valores_prellenados = {},
    campos_bloqueados = {},
    tareas_incluidas = [],
  } = body;

  if (!nombre || nombre.trim().length < 5 || nombre.trim().length > 100) {
    throw new ErrorDominio("El nombre de la plantilla es obligatorio (entre 5 y 100 caracteres)");
  }

  const existente = await llamarFuncionFila<{ id_plantilla: number }>("fn_plantilla_problema_obtener_plantilla_crear", [nombre.trim()]);
  if (existente) {
    throw new ErrorDominio("Ya existe una plantilla con este nombre");
  }

  const res = await llamarProcedimientoFila<any>("sp_plantilla_problema_crear", [
      nombre.trim(),
      descripcion || null,
      activa,
      id_categoria || null,
      JSON.stringify(perfiles_visibles),
      JSON.stringify(valores_prellenados),
      JSON.stringify(campos_bloqueados),
      JSON.stringify(tareas_incluidas),
      idUsuario,
    ], 13);

  return { ok: true, plantilla: res };
}

export async function actualizarPlantilla(body: any) {
  const {
    id_plantilla,
    nombre,
    descripcion,
    activa,
    id_categoria,
    perfiles_visibles,
    valores_prellenados,
    campos_bloqueados,
    tareas_incluidas,
  } = body;

  if (!id_plantilla) {
    throw new ErrorDominio("ID de plantilla requerido");
  }

  if (nombre && (nombre.trim().length < 5 || nombre.trim().length > 100)) {
    throw new ErrorDominio("El nombre debe tener entre 5 y 100 caracteres");
  }

  if (nombre) {
    const repetido = await llamarFuncionFila<{ id_plantilla: number }>("fn_plantilla_problema_obtener_plantilla_actualizar", [nombre.trim(), id_plantilla]);
    if (repetido) {
      throw new ErrorDominio("Ya existe otra plantilla con este nombre");
    }
  }

  const res = await llamarProcedimientoFila<any>("sp_plantilla_problema_actualizar", [
      nombre ? nombre.trim() : null,
      descripcion !== undefined ? descripcion : null,
      activa !== undefined ? activa : null,
      id_categoria !== undefined ? id_categoria : null,
      perfiles_visibles ? JSON.stringify(perfiles_visibles) : null,
      valores_prellenados ? JSON.stringify(valores_prellenados) : null,
      campos_bloqueados ? JSON.stringify(campos_bloqueados) : null,
      tareas_incluidas ? JSON.stringify(tareas_incluidas) : null,
      id_plantilla,
    ], 13);

  return { ok: true, plantilla: res };
}

export async function eliminarPlantilla(id: string) {
  const plantilla = await llamarFuncionFila<{ veces_usada: number }>("fn_plantilla_problema_obtener_plantilla_eliminar", [id]);

  if (!plantilla) throw new ErrorDominio("Plantilla no encontrada", 404);

  if (plantilla.veces_usada > 0) {
    throw new ErrorDominio(
      `No se puede eliminar la plantilla porque ha sido usada en ${plantilla.veces_usada} problemas. Solo puede desactivarse.`
    );
  }

  await llamarProcedimiento("sp_plantilla_problema_eliminar", [id]);

  return { ok: true, mensaje: "Plantilla eliminada exitosamente" };
}
