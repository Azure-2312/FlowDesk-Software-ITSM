import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Autorizaciones que el Gestor de Área delega a los colaboradores de su
 * departamento empresarial (página "Colaboradores de mi área").
 */

export const TIPOS_AUTORIZACION = [
  "aprobar_solicitud",
  "registrar_ticket",
  "ver_reportes",
  "gestionar_activos",
] as const;

export type TipoAutorizacion = (typeof TIPOS_AUTORIZACION)[number];

/** Resuelve el departamento empresarial activo de un usuario. */
export async function resolverDepartamentoEmpresa(idUsuario: number) {
  return llamarFuncionFila<{ id_departamento_empresa: number | null; nombre: string | null }>("fn_usuario_departamento_empresa", [idUsuario]);
}

export async function listarAutorizaciones(departamentoEmpresaId: number) {
  if (!departamentoEmpresaId) {
    throw new ErrorDominio("Tu usuario no tiene un departamento empresarial activo asignado.", 409);
  }

  const autorizaciones = await llamarFuncion("fn_autorizacion_listar", [departamentoEmpresaId]);

  return { autorizaciones, tipos: TIPOS_AUTORIZACION };
}

export async function otorgarAutorizacion(
  idUsuario: number,
  tipo: string,
  otorgadoPor: number
) {
  const normalizado = String(tipo || "").trim().toLowerCase();
  if (!(TIPOS_AUTORIZACION as readonly string[]).includes(normalizado)) {
    throw new ErrorDominio(
      `Tipo de autorización no válido. Usa: ${TIPOS_AUTORIZACION.join(", ")}.`
    );
  }
  if (!idUsuario) throw new ErrorDominio("Debes indicar el colaborador.");
  if (idUsuario === otorgadoPor) {
    throw new ErrorDominio("No puedes otorgarte autorizaciones a ti mismo.", 409);
  }

  const area = await resolverDepartamentoEmpresa(otorgadoPor);
  if (!area?.id_departamento_empresa) {
    throw new ErrorDominio("Tu usuario no tiene un departamento empresarial activo asignado.", 409);
  }

  const objetivo = await resolverDepartamentoEmpresa(idUsuario);
  if (!objetivo) throw new ErrorDominio("El colaborador indicado no existe.", 404);
  if (objetivo.id_departamento_empresa !== area.id_departamento_empresa) {
    throw new ErrorDominio("Solo puedes autorizar a colaboradores de tu propio departamento.", 403);
  }

  const otorgada = await llamarProcedimiento<{ id_autorizacion: number }>(
    "sp_autorizacion_otorgar",
    [idUsuario, normalizado, otorgadoPor],
    1
  );
  const fila = await llamarFuncionFila("fn_autorizacion_fila", [otorgada!.id_autorizacion]);

  return { mensaje: "Autorización otorgada.", autorizacion: fila };
}

export async function revocarAutorizacion(idAutorizacion: number, otorgadoPor?: number) {
  if (!idAutorizacion) throw new ErrorDominio("Falta el identificador de la autorización.");

  if (otorgadoPor) {
    const area = await resolverDepartamentoEmpresa(otorgadoPor);
    const pertenece = await llamarFuncionFila<{ id_autorizacion: number }>("fn_autorizacion_en_area", [
      idAutorizacion,
      area?.id_departamento_empresa ?? -1,
    ]);
    if (!pertenece) {
      throw new ErrorDominio("La autorización no existe o no pertenece a tu área.", 404);
    }
  }

  await llamarProcedimiento("sp_autorizacion_revocar", [idAutorizacion]);
  const fila = await llamarFuncionFila("fn_autorizacion_fila", [idAutorizacion]);
  if (!fila) throw new ErrorDominio("La autorización no existe.", 404);

  return { mensaje: "Autorización revocada.", autorizacion: fila };
}
