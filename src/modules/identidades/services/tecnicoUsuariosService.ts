import { llamarFuncion } from "@/shared/lib/db";

/** Busca usuarios activos para el registro de personal técnico. */
export async function buscarUsuariosTecnicos(termino: string) {
  const q = termino.trim();
  return llamarFuncion<any>("fn_usuario_buscar", [q ? `%${q}%` : null]);
}
