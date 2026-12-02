import { llamarFuncion } from "@/shared/lib/db";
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

