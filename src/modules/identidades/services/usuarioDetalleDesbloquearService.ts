import { llamarProcedimiento } from "@/shared/lib/db";

export async function desbloquearUsuario(idUsuario: number, idUsuarioSesion: number) {
  await llamarProcedimiento("sp_usuario_desbloquear", [idUsuario, idUsuarioSesion]);

  return {
    ok: true,
    mensaje: "Usuario desbloqueado exitosamente. Ya puede iniciar sesión.",
  };
}
