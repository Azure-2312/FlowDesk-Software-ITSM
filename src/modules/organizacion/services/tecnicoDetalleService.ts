import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";

export async function retirarTecnico(idUsuario: number) {
  await llamarProcedimiento("sp_tecnico_retirar", [idUsuario]);
  return { ok: true };
}

export async function actualizarTecnico(idUsuario: number, body: any, sesion: any) {
  const actual = await llamarFuncionFila<any>("fn_tecnico_fila", [idUsuario]);

  if (!actual) {
    throw new ErrorDominio("Detalle del técnico no encontrado", 404);
  }

  const esAdminOSupervisor = sesionTieneCapacidad(sesion, CAPACIDADES.ADMIN_TECNICOS);

  if (sesion.perfilActivo.id_perfil === 4) {
    const gestionaActual = await llamarFuncionFila<{ existe: boolean }>("fn_supervisor_tiene_departamento", [actual.id_departamento, sesion.id_usuario]);
    if (!gestionaActual?.existe) {
      throw new ErrorDominio("El técnico no pertenece a tus grupos de TI.", 403);
    }
    if (body.id_departamento !== undefined) {
      const gestionaDestino = await llamarFuncionFila<{ existe: boolean }>("fn_supervisor_tiene_departamento", [body.id_departamento, sesion.id_usuario]);
      if (!gestionaDestino?.existe) {
        throw new ErrorDominio("No puedes transferir técnicos a un grupo que no supervisas.", 403);
      }
    }
  }

  // El propio técnico solo puede cambiar su estado operativo (disponibilidad)
  const estado_operativo = body.estado_operativo !== undefined ? body.estado_operativo : actual.estado_operativo;

  // Solo admin o supervisor pueden cambiar departamento, nivel o capacidad
  const id_departamento = esAdminOSupervisor && body.id_departamento !== undefined ? body.id_departamento : actual.id_departamento;
  const nivel_soporte = esAdminOSupervisor && body.nivel_soporte !== undefined ? body.nivel_soporte : actual.nivel_soporte;
  const capacidad_maxima_tickets = esAdminOSupervisor && body.capacidad_maxima_tickets !== undefined ? body.capacidad_maxima_tickets : actual.capacidad_maxima_tickets;
  const especialidad_principal = esAdminOSupervisor && body.especialidad_principal !== undefined ? body.especialidad_principal : actual.especialidad_principal;

  await llamarProcedimiento("sp_tecnico_actualizar", [
    idUsuario,
    estado_operativo,
    id_departamento,
    nivel_soporte,
    capacidad_maxima_tickets,
    especialidad_principal,
  ]);
  const actualizado = await llamarFuncionFila("fn_tecnico_fila", [idUsuario]);

  return { tecnico: actualizado };
}
