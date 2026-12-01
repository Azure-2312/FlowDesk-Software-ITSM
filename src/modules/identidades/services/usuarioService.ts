import { llamarFuncion, llamarProcedimiento } from "@/shared/lib/db";
import { hashearClave, validarFortalezaClave } from "@/shared/lib/auth";
import { ErrorDominio } from "@/shared/lib/errores";
import { UsuarioConPerfiles } from "@/types";
import {
  validarDni,
  validarNombre,
  validarCorreo,
  validarCelular,
} from "@/shared/lib/validaciones";

export async function listarUsuarios() {
  // 1) Todos los usuarios (activos e inactivos, para poder reactivarlos)
  const usuarios = await llamarFuncion<Omit<UsuarioConPerfiles, "perfiles">>("fn_usuario_listar");

  // 2) Todas las asignaciones usuario-perfil activas, en una sola consulta
  const asignaciones = await llamarFuncion<{ id_usuario: number; id_perfil: number; nombre: string }>("fn_usuario_perfiles_todos");

  // 3) Indexación eficiente O(M): Agrupar perfiles por usuario en un mapa para búsqueda O(1)
  const perfilesPorUsuario = new Map<number, { id_perfil: number; nombre: string }[]>();
  for (const a of asignaciones) {
    let lista = perfilesPorUsuario.get(a.id_usuario);
    if (!lista) {
      lista = [];
      perfilesPorUsuario.set(a.id_usuario, lista);
    }
    lista.push({ id_perfil: a.id_perfil, nombre: a.nombre });
  }

  // 4) Enlace lineal O(N): Ensamblar usuarios sin búsquedas anidadas
  const resultado: UsuarioConPerfiles[] = usuarios.map((u) => ({
    ...u,
    perfiles: perfilesPorUsuario.get(u.id_usuario) || [],
  }));
  const departamentos_empresa = await llamarFuncion<{ id_departamento_empresa: number; nombre: string }>("fn_departamento_empresa_activos");
  return { usuarios: resultado, departamentos_empresa };
}

export async function crearUsuario(body: any, idUsuarioSesion: number) {
  const {
    dni,
    nombres,
    apellido_paterno,
    apellido_materno,
    celular,
    correo_personal,
    correo_electronico,
    clave,
    perfiles, // number[] — ids de perfiles a asignar
    id_departamento_empresa,
    nivel_prioridad,
  } = body;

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

  if (!clave) {
    throw new ErrorDominio("La contraseña es obligatoria");
  }
  if (Array.isArray(perfiles) && perfiles.includes(5) && !id_departamento_empresa) {
    throw new ErrorDominio("Asigna un departamento empresarial a los usuarios con perfil Gestor de Área.");
  }

  const errorClave = validarFortalezaClave(clave);
  if (errorClave) {
    throw new ErrorDominio(errorClave);
  }

  try {
    const claveHash = await hashearClave(clave);

    // El usuario y sus perfiles se crean en una sola operación.
    const creado = await llamarProcedimiento<{ id_usuario: number }>(
      "sp_usuario_crear",
      [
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
        idUsuarioSesion,
        Array.isArray(perfiles) ? perfiles : [],
      ],
      1
    );

    return { httpStatus: 201, payload: { ok: true, id_usuario: creado!.id_usuario } };
  } catch (error: any) {
    // Código 23505 de PostgreSQL = violación de restricción UNIQUE (DNI o correo repetido)
    if (error.code === "23505") {
      throw new ErrorDominio("El DNI o el correo ya están registrados", 409);
    }
    throw error;
  }
}
