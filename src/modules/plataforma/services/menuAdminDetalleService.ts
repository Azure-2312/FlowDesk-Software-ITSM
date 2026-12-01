import { llamarFuncion, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function actualizarOpcionMenuAdmin(idOpcion: number, body: any) {
  const { nombre, url_menu, descripcion, id_padre, orden, perfiles_ids } = body;

  // url_menu vacío = carpeta que solo agrupa subopciones (no navega).
  if (!nombre || !nombre.trim()) {
    throw new ErrorDominio("El nombre es obligatorio");
  }
  const urlMenu = typeof url_menu === "string" ? url_menu.trim() : "";

  const padreId = id_padre ? Number(id_padre) : null;

  if (padreId === idOpcion) {
    throw new ErrorDominio("Una opción no puede ser su propio padre");
  }

  let nivelCalculado = 1;
  if (padreId) {
    const padre = await llamarFuncion<{ nivel: number }>("fn_menu_nivel", [padreId]);
    if (padre.length === 0) {
      throw new ErrorDominio("La opción padre no existe");
    }
    if (padre[0].nivel >= 5) {
      throw new ErrorDominio("No se permite superar el límite de niveles de anidación en el menú");
    }
    nivelCalculado = padre[0].nivel + 1;
  }

  await llamarProcedimiento("sp_menu_actualizar", [
    idOpcion,
    nombre.trim(),
    urlMenu,
    descripcion ? descripcion.trim() : null,
    padreId,
    nivelCalculado,
    orden ? Number(orden) : 1,
    Array.isArray(perfiles_ids) ? perfiles_ids : null,
  ]);

  return { ok: true };
}

export async function alternarEstadoOpcionMenuAdmin(idOpcion: number) {
  const opcion = await llamarProcedimiento<{ estado_registro: boolean | null }>("sp_menu_alternar_estado", [idOpcion], 1);
  if (opcion?.estado_registro == null) {
    throw new ErrorDominio("Opción de menú no encontrada", 404);
  }

  return { ok: true, estado_registro: opcion.estado_registro };
}
