import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/**
 * Servicio del panel del Administrador (perfil 1).
 * Enfoque exclusivo de administración del sistema:
 * Seguridad, accesos e inicios de sesión, auditoría de cambios de configuración
 * y modificaciones de perfiles/datos de colaboradores.
 */

export async function obtenerPanelAdministrador() {
  const kpis = await llamarFuncionFila<any>("fn_panel_admin_indicadores");

  // 1. Logs de seguridad e inicios de sesión (exitosos y fallidos)
  const logsInicioSesion = await llamarFuncion<{
    id_registro: number;
    correo_intento: string | null;
    exitoso: boolean;
    ip: string | null;
    fecha: string;
    usuario_nombre: string | null;
  }>("fn_panel_admin_accesos");

  // 2. Logs de cambios en la configuración del sistema (realizados por administradores)
  const logsAuditoriaConfiguracion = await llamarFuncion<{
    id_auditoria: number;
    modulo: string;
    accion: string;
    descripcion: string;
    detalles: any;
    direccion_ip: string | null;
    fecha_creacion: string;
    admin_nombre: string | null;
    admin_correo: string | null;
  }>("fn_panel_admin_auditoria");

  // 3. Trazabilidad de colaboradores modificados recientemente (datos de contacto, roles, perfiles)
  const usuariosModificadosRecientes = await llamarFuncion<{
    id_usuario: number;
    nombre_completo: string;
    correo_electronico: string;
    celular: string | null;
    fecha_modificacion: string | null;
    fecha_creacion: string;
    modificado_por: string | null;
    perfiles_asignados: string;
  }>("fn_panel_admin_usuarios_modificados");

  // 4. Usuarios sin perfil asignado (requieren atención RBAC)
  const usuariosSinPerfil = await llamarFuncion<{
    id_usuario: number;
    nombre: string;
    correo_electronico: string;
    fecha_creacion: string;
  }>("fn_panel_admin_usuarios_sin_perfil");

  return {
    kpis: {
      usuarios_activos: kpis?.usuarios_activos ?? 0,
      accesos_fallidos: kpis?.accesos_fallidos ?? 0,
      logins_hoy: kpis?.logins_hoy ?? 0,
      cambios_configuracion_30d: kpis?.cambios_configuracion_30d ?? 0,
      usuarios_sin_perfil: kpis?.usuarios_sin_perfil ?? 0,
      perfiles_activos: kpis?.perfiles_activos ?? 0,
    },
    logsInicioSesion,
    logsAuditoriaConfiguracion,
    usuariosModificadosRecientes,
    usuariosSinPerfil,
  };
}
