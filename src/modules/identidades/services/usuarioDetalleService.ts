import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { hashearClave, compararClave, validarFortalezaClave } from "@/shared/lib/auth";
import { PERFILES } from "@/shared/lib/capacidades";
import { ErrorDominio } from "@/shared/lib/errores";
import {
  validarDni,
  validarNombre,
  validarCorreo,
  validarCelular,
} from "@/shared/lib/validaciones";

export interface ContextoAuditoriaUsuario {
  idUsuarioSesion: number;
  ip: string;
}

async function usuarioTienePerfilActivo(idUsuario: number, idPerfil: number): Promise<boolean> {
  const fila = await llamarFuncionFila<{ existe: boolean }>("fn_usuario_tiene_perfil", [idUsuario, idPerfil]);
  return Boolean(fila?.existe);
}

async function existeOtroAdministradorActivo(idExcluido: number): Promise<boolean> {
  const fila = await llamarFuncionFila<{ existe: boolean }>("fn_usuario_otro_con_perfil", [PERFILES.ADMINISTRADOR, idExcluido]);
  return Boolean(fila?.existe);
}

export async function actualizarUsuario(idUsuario: number, body: any, contexto: ContextoAuditoriaUsuario) {
  const {
    dni,
    nombres,
    apellido_paterno,
    apellido_materno,
    celular,
    correo_personal,
    correo_electronico,
    clave, // opcional: si viene vacío, no se cambia la contraseña
    perfiles,
    id_departamento_empresa,
    nivel_prioridad,
  } = body;

  const perfilesNormalizados = Array.isArray(perfiles) ? perfiles.map(Number) : null;
  const correoLimpio = (correo_electronico || "").trim().toLowerCase();
  const correoPersonalLimpio = (correo_personal || "").trim().toLowerCase() || null;
  const prioridadInt = Number(nivel_prioridad) >= 1 && Number(nivel_prioridad) <= 5 ? Number(nivel_prioridad) : 5;

  const vDni = validarDni(dni);
  if (!vDni.valido) throw new ErrorDominio(vDni.mensaje!);

  const vNom = validarNombre(nombres, "El nombre del usuario", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  const vPat = validarNombre(apellido_paterno, "El apellido paterno", true);
  if (!vPat.valido) throw new ErrorDominio(vPat.mensaje!);

  const vMat = validarNombre(apellido_materno, "El apellido materno", false);
  if (!vMat.valido) throw new ErrorDominio(vMat.mensaje!);

  const vCel = validarCelular(celular, false);
  if (!vCel.valido) throw new ErrorDominio(vCel.mensaje!);

  const vCorp = validarCorreo(correo_electronico, "El correo corporativo", true);
  if (!vCorp.valido) throw new ErrorDominio(vCorp.mensaje!);

  if (correo_personal) {
    const vPers = validarCorreo(correo_personal, "El correo personal", false);
    if (!vPers.valido) throw new ErrorDominio(vPers.mensaje!);
  }

  if (perfilesNormalizados?.includes(PERFILES.GESTOR_AREA) && !id_departamento_empresa) {
    throw new ErrorDominio("Asigna un departamento empresarial a los usuarios con perfil Gestor de Área.");
  }

  if (perfilesNormalizados && perfilesNormalizados.length === 0) {
    throw new ErrorDominio("El usuario debe conservar al menos un perfil.");
  }

  if (perfilesNormalizados && !perfilesNormalizados.includes(PERFILES.ADMINISTRADOR)) {
    const eraAdministrador = await usuarioTienePerfilActivo(idUsuario, PERFILES.ADMINISTRADOR);
    if (eraAdministrador && !(await existeOtroAdministradorActivo(idUsuario))) {
      throw new ErrorDominio("No puedes retirar el perfil de Administrador al último administrador activo.");
    }
  }

  if (clave && clave.trim()) {
    const errorClave = validarFortalezaClave(clave.trim());
    if (errorClave) {
      throw new ErrorDominio(errorClave);
    }

    const actual = await llamarFuncion<{ clave: string }>("fn_usuario_clave", [idUsuario]);
    if (actual.length > 0) {
      const esMisma = await compararClave(clave.trim(), actual[0].clave);
      if (esMisma) {
        throw new ErrorDominio("La nueva contraseña no puede ser idéntica a la anterior");
      }
    }
  }

  try {
    const claveHash = clave ? await hashearClave(clave) : null;

    // Datos, perfiles, área de sus tickets y auditoría en una sola operación.
    await llamarProcedimiento("sp_usuario_actualizar", [
      idUsuario,
      dni.trim(),
      nombres.trim(),
      apellido_paterno.trim(),
      apellido_materno?.trim() || null,
      celular?.trim() || null,
      correoPersonalLimpio,
      correoLimpio,
      claveHash,
      id_departamento_empresa || null,
      prioridadInt,
      contexto.idUsuarioSesion,
      perfilesNormalizados,
      // Máximo 30 caracteres: es el tamaño de la columna.
      clave ? "ACTUALIZAR_USUARIO_Y_CLAVE" : "ACTUALIZAR_DATOS_USUARIO",
      `El Administrador modificó los datos del usuario ID ${idUsuario} (${correoLimpio})` + (clave ? " incluyendo nueva contraseña" : ""),
      JSON.stringify({ id_usuario_afectado: idUsuario, correo: correoLimpio, perfiles: perfilesNormalizados ?? perfiles, cambio_clave: Boolean(clave) }),
      contexto.ip,
    ]);

    return { ok: true };
  } catch (error: any) {
    if (error.code === "23505") {
      throw new ErrorDominio("El DNI o el correo ya están registrados", 409);
    }
    throw error;
  }
}

/** Activa/desactiva al usuario (soft delete). Nunca borra la fila. */
export async function alternarEstadoUsuario(idUsuario: number, contexto: ContextoAuditoriaUsuario) {
  const actuales = await llamarFuncion<{ estado_registro: boolean; correo_electronico: string }>("fn_usuario_estado", [idUsuario]);
  if (actuales.length === 0) {
    throw new ErrorDominio("Usuario no encontrado", 404);
  }

  const nuevoEstado = !actuales[0].estado_registro;

  if (!nuevoEstado) {
    if (idUsuario === contexto.idUsuarioSesion) {
      throw new ErrorDominio("No puedes desactivar tu propia cuenta.");
    }

    const eraAdministrador = await usuarioTienePerfilActivo(idUsuario, PERFILES.ADMINISTRADOR);
    if (eraAdministrador && !(await existeOtroAdministradorActivo(idUsuario))) {
      throw new ErrorDominio("No puedes desactivar al último administrador activo.");
    }
  }

  await llamarProcedimiento("sp_usuario_cambiar_estado", [
    idUsuario,
    nuevoEstado,
    contexto.idUsuarioSesion,
    `El Administrador ${nuevoEstado ? "reactivó" : "suspendió"} al usuario ID ${idUsuario} (${actuales[0].correo_electronico})`,
    contexto.ip,
  ]);

  return { ok: true, estado_registro: nuevoEstado };
}
