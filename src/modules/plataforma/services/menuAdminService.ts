import { llamarFuncion, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { OpcionMenuAdmin } from "@/types";
import { obtenerRegistroVistas } from "@/shared/lib/vistas";

export async function listarOpcionesMenuAdmin() {
  const opciones = await llamarFuncion<Omit<OpcionMenuAdmin, "perfiles_ids">>("fn_menu_admin_listar");

  const permisos = await llamarFuncion<{ id_opcion_menu: number; id_perfil: number }>("fn_perfil_opciones");

  let vistasPermisos: { id_opcion_menu: number; id_perfil: number; vista: string }[] = [];
  try {
    vistasPermisos = await llamarFuncion<{ id_opcion_menu: number; id_perfil: number; vista: string }>("fn_menu_admin_vistas");
  } catch {
    // Si la tabla aún no contiene datos
  }

  const resultado: OpcionMenuAdmin[] = opciones.map((op) => {
    const regVistas = op.url_menu ? obtenerRegistroVistas(op.url_menu) : undefined;
    return {
      ...op,
      perfiles_ids: permisos
        .filter((p) => p.id_opcion_menu === op.id_opcion_menu)
        .map((p) => p.id_perfil),
      vistas: regVistas ? regVistas.vistas.map(v => ({ codigo: v.codigo, etiqueta: v.etiqueta })) : [],
      vistas_perfiles: vistasPermisos.filter((vp) => vp.id_opcion_menu === op.id_opcion_menu),
    };
  });

  return { opciones: resultado };
}

export async function crearOpcionMenuAdmin(body: any) {
  const { nombre, url_menu, descripcion, id_padre, orden, perfiles_ids } = body;

  // url_menu vacío = carpeta que solo agrupa subopciones (no navega).
  if (!nombre || !nombre.trim()) {
    throw new ErrorDominio("El nombre es obligatorio");
  }
  const urlMenu = typeof url_menu === "string" ? url_menu.trim() : "";

  let nivelCalculado = 1;
  const padreId = id_padre ? Number(id_padre) : null;

  if (padreId) {
    const padre = await llamarFuncion<{ nivel: number }>("fn_menu_nivel", [padreId]);
    if (padre.length === 0) {
      throw new ErrorDominio("La opción padre seleccionada no existe");
    }
    if (padre[0].nivel >= 5) {
      throw new ErrorDominio("No se puede superar el límite de niveles permitido en el sistema.");
    }
    nivelCalculado = padre[0].nivel + 1;
  }

  const creada = await llamarProcedimiento<{ id_opcion_menu: number }>(
    "sp_menu_crear",
    [
      nombre.trim(),
      urlMenu,
      descripcion ? descripcion.trim() : null,
      padreId,
      nivelCalculado,
      orden ? Number(orden) : 1,
      Array.isArray(perfiles_ids) && perfiles_ids.length > 0 ? perfiles_ids : null,
    ],
    1
  );

  return { httpStatus: 201, payload: { ok: true, id_opcion_menu: creada!.id_opcion_menu } };
}
