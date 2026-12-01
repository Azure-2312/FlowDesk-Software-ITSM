import { llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import type { SesionUsuario } from "@/types";

type Sesion = Pick<SesionUsuario, "id_usuario" | "perfilActivo">;

export function esPerfilSupervisor(sesion: Sesion) {
  return sesion.perfilActivo?.id_perfil === 4;
}

export async function tecnicoPerteneceAlSupervisor(
  idUsuarioTecnico: number,
  idSupervisor: number
): Promise<boolean> {
  const fila = await llamarFuncionFila<{ existe: boolean }>("fn_tecnico_del_supervisor", [idUsuarioTecnico, idSupervisor]);
  return Boolean(fila?.existe);
}

export async function exigirTecnicoDelSupervisor(
  idUsuarioTecnico: number,
  sesion: Sesion
) {
  if (!esPerfilSupervisor(sesion)) return;
  if (!(await tecnicoPerteneceAlSupervisor(idUsuarioTecnico, sesion.id_usuario))) {
    throw new ErrorDominio(
      "Solo puedes gestionar técnicos de tus grupos.",
      403
    );
  }
}

export async function exigirTecnicoActivo(idUsuarioTecnico: number) {
  const fila = await llamarFuncionFila<{ existe: boolean }>("fn_tecnico_activo", [idUsuarioTecnico]);
  if (!fila?.existe) {
    throw new ErrorDominio("El técnico seleccionado no está activo.", 422);
  }
}
