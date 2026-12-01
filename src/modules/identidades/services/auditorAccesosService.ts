import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/** Recertificación periódica de accesos: usuario × perfil. */

export async function listarRecertificacion() {
  return llamarFuncion("fn_recertificacion_listar");
}

export async function registrarRecertificacion(idAuditor: number, body: any) {
  const idUsuario = Number(body.id_usuario);
  const idPerfil = Number(body.id_perfil);
  const decision = String(body.decision || "").toUpperCase();
  if (!idUsuario || !idPerfil) throw new ErrorDominio("Debes indicar el usuario y el perfil a recertificar.");
  if (!["CONFIRMADO", "RETIRADO"].includes(decision)) {
    throw new ErrorDominio("La decisión debe ser CONFIRMADO o RETIRADO.");
  }

  const existe = await llamarFuncionFila<{ existe: boolean }>("fn_usuario_perfil_asignado", [idUsuario, idPerfil]);
  if (!existe?.existe) throw new ErrorDominio("El usuario no tiene ese perfil activo.", 409);

  const creada = await llamarProcedimiento<{ id_recertificacion: number }>(
    "sp_recertificacion_registrar",
    [idUsuario, idPerfil, decision, body.comentario ?? null, idAuditor],
    1
  );
  const fila = await llamarFuncionFila<any>("fn_recertificacion_fila", [creada!.id_recertificacion]);
  return { mensaje: "Recertificación registrada.", recertificacion: fila };
}
