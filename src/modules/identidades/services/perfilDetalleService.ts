import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function actualizarPerfil(idPerfil: number, body: any) {
  const { nombre, descripcion, opciones_ids } = body;

  if (!nombre || !nombre.trim()) {
    throw new ErrorDominio("El nombre del perfil es obligatorio");
  }

  const repetido = await llamarFuncionFila("fn_perfil_por_nombre", [nombre, idPerfil]);
  if (repetido) {
    throw new ErrorDominio("Ya existe otro perfil con ese nombre", 409);
  }

  // Datos, opciones de menú (con los menús de los que dependen) y vistas, en una sola operación.
  await llamarProcedimiento("sp_perfil_actualizar", [
    idPerfil,
    nombre.trim(),
    descripcion ? descripcion.trim() : null,
    Array.isArray(opciones_ids) ? opciones_ids : null,
    body.vistas_por_opcion && typeof body.vistas_por_opcion === "object" ? JSON.stringify(body.vistas_por_opcion) : null,
  ]);

  return { ok: true };
}

export async function alternarEstadoPerfil(idPerfil: number) {
  if (idPerfil === 1) {
    throw new ErrorDominio("No se puede desactivar el perfil principal de Administrador");
  }

  const perfil = await llamarProcedimiento<{ estado_registro: boolean | null }>("sp_perfil_alternar_estado", [idPerfil], 1);
  if (perfil?.estado_registro == null) {
    throw new ErrorDominio("Perfil no encontrado", 404);
  }

  return { ok: true, estado_registro: perfil.estado_registro };
}
