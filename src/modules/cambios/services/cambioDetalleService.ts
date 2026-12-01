import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { ErrorDominio } from "@/shared/lib/errores";
import { registrarVotoCab } from "./votacionCabService";

export async function obtenerDetalleCambio(sesion: any, idCambio: number) {
  const cambio = await llamarFuncionFila("fn_cambio_obtener_detalle_cambio", [idCambio]);
  if (!cambio) {
    throw new ErrorDominio("Cambio no encontrado", 404);
  }
  // Técnico: las RFC que registró o que le toca implementar
  if (
    sesion.perfilActivo?.id_perfil === 2 &&
    (cambio as any).id_usuario_solicitante !== sesion.id_usuario &&
    (cambio as any).id_usuario_responsable !== sesion.id_usuario
  ) {
    throw new ErrorDominio("Solo puedes consultar las RFC que registraste o que te toca implementar.", 403);
  }
  // Gestor de Área: solo las RFC que afectan a su área (misma regla que su V°B°)
  if (sesion.perfilActivo?.id_perfil === 5) {
    const delArea = await llamarFuncionFila<{ existe: boolean }>("fn_cambio_existe_detalle_cambio", [sesion.id_usuario, idCambio]);
    if (!delArea?.existe) throw new ErrorDominio("Cambio no encontrado.", 404);
  }
  if (sesion.perfilActivo?.id_perfil === 4) {
    const dentroDelEquipo = await llamarFuncionFila<{ existe: boolean }>("fn_cambio_es_del_supervisor", [idCambio, sesion.id_usuario]);
    if (!dentroDelEquipo?.existe) throw new ErrorDominio("Cambio no encontrado.", 404);
  }

  const aprobaciones = await llamarFuncion("fn_cambio_aprobacion_listar_detalle_cambio", [idCambio]);

  return {
    ...cambio,
    aprobaciones,
  };
}

export async function actualizarCambio(sesion: any, idCambio: number, body: any) {
  const cambioActual = await llamarFuncionFila<{
    id_cambio: number;
    id_usuario_solicitante: number;
    id_usuario_responsable: number | null;
    id_estado: number;
    codigo_cambio: string;
  }>("fn_cambio_obtener_cambio_actualizar", [idCambio]);

  if (!cambioActual) {
    throw new ErrorDominio("Cambio no encontrado", 404);
  }

  const { decision, comentario, id_estado, resultado_pir, incidentes_inducidos } = body;

  // Caso A: voto en el Comité CAB (misma regla que la bandeja del Aprobador)
  if (decision) {
    if (!sesionTieneCapacidad(sesion, CAPACIDADES.CAMBIOS_APROBAR)) {
      throw new ErrorDominio("Solo el perfil Aprobador CAB puede emitir un voto.", 403);
    }
    return registrarVotoCab(sesion.id_usuario, idCambio, decision, comentario);
  }

  // Solo Gestor de Cambios puede actualizar ejecución y revisión post-implementación.
  if (!sesionTieneCapacidad(sesion, CAPACIDADES.CAMBIOS_GESTIONAR)) {
    throw new ErrorDominio("Solo el Gestor de Cambios puede actualizar el ciclo de vida y el PIR.", 403);
  }
  const camposPermitidos = ["id_estado", "resultado_pir", "incidentes_inducidos"];
  if (Object.keys(body).some((campo) => !camposPermitidos.includes(campo))) {
    throw new ErrorDominio("La RFC contiene campos que no se pueden modificar.");
  }

  // Caso B: Actualización de estado del ciclo de vida o PIR (Post Implementation Review)
  let destino: number | null = null;

  if (id_estado !== undefined) {
    const transicionesGestor: Record<number, number[]> = { 3: [4], 4: [5], 5: [6, 7] };
    destino = Number(id_estado);
    if (!(transicionesGestor[cambioActual.id_estado] || []).includes(destino)) {
      throw new ErrorDominio("Transición de estado no permitida para esta RFC.");
    }
  }
  await llamarProcedimiento("sp_cambio_actualizar_cambio_actualizar", [destino, resultado_pir !== undefined, resultado_pir, incidentes_inducidos !== undefined, incidentes_inducidos, sesion.id_usuario, idCambio]);

  return { mensaje: "Cambio actualizado exitosamente." };
}
