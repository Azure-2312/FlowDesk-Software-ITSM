import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { Perfil, PerfilConOpciones } from "@/types";

export async function listarPerfiles(incluirTodos: boolean) {
  if (!incluirTodos) {
    const perfiles = await llamarFuncion<Perfil>("fn_perfil_activos");
    return { perfiles };
  }

  // Si pide "todos", traemos tanto activos como inactivos, con sus opciones de menú y conteo de usuarios
  const perfiles = await llamarFuncion<Perfil & { cantidad_usuarios: string }>("fn_perfil_listar");

  const permisos = await llamarFuncion<{ id_perfil: number; id_opcion_menu: number }>("fn_perfil_opciones");

  const resultado: PerfilConOpciones[] = perfiles.map((p) => ({
    id_perfil: p.id_perfil,
    nombre: p.nombre,
    descripcion: p.descripcion,
    estado_registro: p.estado_registro,
    cantidad_usuarios: Number(p.cantidad_usuarios || 0),
    opciones_ids: permisos
      .filter((perm) => perm.id_perfil === p.id_perfil)
      .map((perm) => perm.id_opcion_menu),
  }));

  return { perfiles: resultado };
}

export async function crearPerfil(body: any) {
  const { nombre, descripcion, opciones_ids } = body;

  if (!nombre || !nombre.trim()) {
    throw new ErrorDominio("El nombre del perfil es obligatorio");
  }

  const repetido = await llamarFuncionFila("fn_perfil_por_nombre", [nombre, null]);
  if (repetido) {
    throw new ErrorDominio("Ya existe un perfil con ese nombre", 409);
  }

  const creado = await llamarProcedimiento<{ id_perfil: number }>(
    "sp_perfil_crear",
    [nombre.trim(), descripcion ? descripcion.trim() : null, Array.isArray(opciones_ids) && opciones_ids.length > 0 ? opciones_ids : null],
    1
  );

  return { httpStatus: 201, payload: { ok: true, id_perfil: creado!.id_perfil } };
}
