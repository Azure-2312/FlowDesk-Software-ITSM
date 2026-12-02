import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { compararClave, hashearClave, validarFortalezaClave } from "@/shared/lib/auth";
import { ErrorDominio } from "@/shared/lib/errores";
import { Usuario, Perfil, SesionUsuario } from "@/types";

export async function obtenerMiCuenta(idUsuario: number) {
  const usuarios = await llamarFuncion<Usuario>("fn_mi_cuenta", [idUsuario]);

  if (usuarios.length === 0) {
    throw new ErrorDominio("Usuario no encontrado", 404);
  }

  const perfiles = await llamarFuncion<Perfil>("fn_mi_cuenta_perfiles", [idUsuario]);

  const detalleTecnico = await llamarFuncionFila<{
    nivel_soporte: number;
    especialidad_principal: string | null;
    capacidad_maxima_tickets: number | null;
    estado_operativo: string | null;
    departamento_nombre: string | null;
  }>("fn_mi_cuenta_tecnico", [idUsuario]);

  return { usuario: usuarios[0], perfiles, detalleTecnico: detalleTecnico ?? null };
}

/** Campos permitidos para actualización: solo contraseña y foto de perfil. */
export interface DatosActualizarCuenta {
  foto_perfil?: string | null;
  clave_actual?: string | null;
  clave_nueva?: string | null;
}

export interface ResultadoActualizarCuenta {
  payload: Record<string, unknown>;
  tokenSesion: string;
}

export async function actualizarMiCuenta(
  sesion: SesionUsuario,
  datos: DatosActualizarCuenta
): Promise<ResultadoActualizarCuenta> {
  const { foto_perfil, clave_actual, clave_nueva } = datos;

  // 1. Actualización de Foto de Perfil (si viene definida)
  if (foto_perfil !== undefined) {
    // Si viene imagen en base64, verificamos un límite seguro de peso (~5MB)
    if (foto_perfil && foto_perfil.length > 5 * 1024 * 1024) {
      throw new ErrorDominio("La imagen seleccionada supera el tamaño máximo permitido (5 MB)");
    }

    await llamarProcedimiento("sp_usuario_cambiar_foto", [sesion.id_usuario, foto_perfil || null]);
  }

  // 2. Actualización de Contraseña (si viene definida)
  if (clave_nueva && clave_nueva.trim()) {
    if (!clave_actual) {
      throw new ErrorDominio("Debes ingresar tu contraseña actual para cambiarla");
    }
    const errorFortaleza = validarFortalezaClave(clave_nueva.trim());
    if (errorFortaleza) {
      throw new ErrorDominio(errorFortaleza);
    }

    const usuarioDb = await llamarFuncion<{ clave: string }>("fn_usuario_clave", [sesion.id_usuario]);

    if (usuarioDb.length === 0) {
      throw new ErrorDominio("Usuario no encontrado", 404);
    }

    const coincide = await compararClave(clave_actual, usuarioDb[0].clave);
    if (!coincide) {
      throw new ErrorDominio("La contraseña actual no es correcta");
    }

    const esMismaClave = await compararClave(clave_nueva.trim(), usuarioDb[0].clave);
    if (esMismaClave) {
      throw new ErrorDominio("La nueva contraseña no puede ser idéntica a la anterior. Elige una diferente.");
    }

    const nuevoHash = await hashearClave(clave_nueva.trim());

    await llamarProcedimiento("sp_usuario_cambiar_clave", [sesion.id_usuario, nuevoHash]);
  }

  return {
    payload: {
      ok: true,
      mensaje: foto_perfil !== undefined && !clave_nueva
        ? "Foto de perfil actualizada con éxito"
        : "Contraseña actualizada con éxito",
      foto_perfil: foto_perfil || null,
    },
    tokenSesion: "", // Mantiene el token actual intacto sin necesidad de reautenticar
  };
}
