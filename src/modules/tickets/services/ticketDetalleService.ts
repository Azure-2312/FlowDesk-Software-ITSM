import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarCargaTecnico } from "./tecnicoCargaService";
import { cerrarTicketsVencidos } from "./cierreTacitoService";
import { resolverFlujoEstados, resolverReglasVistaTicket } from "../reglasVistaTicket";
import { Ticket, ComentarioTicket, ActualizarTicketPayload, TicketAprobacion, AdjuntoTicket, ServicioFlujoPaso } from "@/types";
import { calcularSla, ticketEnAtencion, ticketEsperaAprobacion } from "@/shared/lib/reglas-ticket";

export async function obtenerDetalleTicket(sesion: any, idTicket: number) {
  await cerrarTicketsVencidos();
  const ticket = await llamarFuncionFila<Ticket>("fn_ticket_detalle", [idTicket]);

  if (!ticket) {
    throw new ErrorDominio("Ticket no encontrado", 404);
  }

  const idPerfil = sesion.perfilActivo?.id_perfil;
  let autorizado = false;
  if ([1, 4, 6].includes(idPerfil || 0)) {
    autorizado = true;
  } else if (idPerfil === 3) {
    autorizado = ticket.id_usuario_solicitante === sesion.id_usuario;
  } else if (idPerfil === 2) {
    const asignacion = await llamarFuncionFila<{ id_departamento: number }>("fn_tecnico_departamento", [sesion.id_usuario]);
    autorizado = ticket.id_usuario_asignado === sesion.id_usuario ||
      (!!asignacion && ticket.id_departamento === asignacion.id_departamento);
  } else if (idPerfil === 5) {
    const gestor = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [sesion.id_usuario, true]);
    if (gestor?.id_departamento_empresa) {
      if (ticket.id_departamento_empresa === gestor.id_departamento_empresa) {
        autorizado = true;
      } else {
        const solDepto = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [ticket.id_usuario_solicitante, false]);
        autorizado = solDepto?.id_departamento_empresa === gestor.id_departamento_empresa;
      }
    }
  }
  // Aprobador (CAB / jefatura): ve las solicitudes sujetas a su compuerta de aprobación
  if (idPerfil === 7) {
    autorizado = Number(ticket.id_tipo_ticket) === 2 && !!ticket.estado_aprobacion;
  }
  if (idPerfil === 4 && autorizado) {
    const supervisaDepartamento = await llamarFuncionFila<{ existe: boolean }>(
      "fn_supervisor_tiene_departamento",
      [ticket.id_departamento, sesion.id_usuario]
    );
    autorizado = supervisaDepartamento?.existe === true;
  }
  // Cualquier perfil puede consultar los tickets que él mismo registró
  // (aparecen en su bandeja "Mis tickets").
  if (!autorizado && ticket.id_usuario_solicitante === sesion.id_usuario) {
    autorizado = true;
  }
  if (!autorizado) {
    throw new ErrorDominio("No tienes permiso para ver este ticket", 403);
  }

  // Reglas operativas (vistas_ticket_perfil): misma fuente que usa la pantalla
  const filaReglas = await llamarFuncionFila<{ valor: any }>("fn_configuracion_valor", ["vistas_ticket_perfil"]);
  const reglas = resolverReglasVistaTicket(filaReglas?.valor, idPerfil ?? null, sesion.id_usuario);
  const esIncidenteTicket = Number(ticket.id_tipo_ticket) === 1;
  if (esIncidenteTicket ? !reglas.ver_incidentes : !reglas.ver_solicitudes) {
    throw new ErrorDominio(
      `Tu perfil activo no tiene habilitada la consulta de ${esIncidenteTicket ? "incidentes" : "solicitudes"}.`,
      403
    );
  }
  const userRow = await llamarFuncionFila<{ nivel_prioridad: number }>("fn_usuario_nivel_prioridad", [sesion.id_usuario]);
  const esPersonalTI = [1, 2, 4, 6, 8, 9, 10].includes(idPerfil || 0);
  const esPrioridadEjecutivaOVip = Number(userRow?.nivel_prioridad || 5) <= 2;
  // Notas internas: lo define la regla configurada; sin configuración se mantiene
  // el criterio histórico (personal de TI o solicitante VIP/Ejecutivo).
  const hayReglaConfigurada = !!filaReglas?.valor;
  const puedeVerNotasInternas = hayReglaConfigurada
    ? reglas.seccion_notas_internas
    : esPersonalTI || esPrioridadEjecutivaOVip;

  // Calcular SLA restante
  const sla = calcularSla(ticket);
  ticket.minutos_restantes_sla = sla.minutos_restantes_sla;
  ticket.sla_vencido = sla.sla_vencido;

  // Obtener comentarios
  const comentarios = await llamarFuncion<ComentarioTicket>("fn_ticket_comentarios", [idTicket, puedeVerNotasInternas]);

  // Obtener historial de aprobaciones jerárquicas
  const aprobaciones = await llamarFuncion<TicketAprobacion>("fn_ticket_aprobaciones", [idTicket]);
  ticket.aprobaciones = aprobaciones;

  // Pasos del flujo del servicio (solo solicitudes): la ficha muestra en cuál está
  if (Number(ticket.id_tipo_ticket) === 2 && ticket.id_servicio) {
    ticket.pasos_flujo = await llamarFuncion<ServicioFlujoPaso>("fn_servicio_pasos", [ticket.id_servicio]);
  }

  // Obtener evidencias técnicas y archivos adjuntos
  const adjuntos = await llamarFuncion<AdjuntoTicket>("fn_ticket_adjuntos", [idTicket]);
  ticket.adjuntos = adjuntos;

  return { ticket, comentarios };
}

export async function actualizarTicket(sesion: any, idTicket: number, body: ActualizarTicketPayload) {
  const actual = await llamarFuncionFila<any>("fn_ticket_obtener", [idTicket, true]);

  if (!actual) {
    throw new ErrorDominio("Ticket no encontrado", 404);
  }

  const idPerfilActivo = sesion.perfilActivo.id_perfil;
  const esAdmin = idPerfilActivo === 1;
  const esTecnico = idPerfilActivo === 2;
  const esSolicitante = idPerfilActivo === 3;
  const esSupervisor = idPerfilActivo === 4;
  const esSupervisorOAdmin = esSupervisor || esAdmin;

  if (esSupervisor) {
    const supervisaDepartamento = await llamarFuncionFila<{ existe: boolean }>(
      "fn_supervisor_tiene_departamento",
      [actual.id_departamento, sesion.id_usuario]
    );
    if (!supervisaDepartamento?.existe) {
      throw new ErrorDominio("El ticket no pertenece a un departamento de TI bajo tu supervisión.", 403);
    }
  }

  // 1. GESTIÓN DE COMPUERTA DE APROBACIÓN (ITIL 4 / SOX / ISO 27001)
  if (body.decision_aprobacion) {
    if (!sesionTieneCapacidad(sesion, CAPACIDADES.SOLICITUDES_APROBAR)) {
      throw new ErrorDominio("Solo el Gestor de Área puede resolver aprobaciones de negocio.", 403);
    }
    if (actual.id_tipo_ticket !== 2) {
      throw new ErrorDominio("Solo las solicitudes tienen compuerta de aprobación.");
    }
    if (actual.estado_aprobacion !== "PENDIENTE_APROBACION" || !["APROBADO", "RECHAZADO"].includes(body.decision_aprobacion)) {
      throw new ErrorDominio("La solicitud no está pendiente o la decisión no es válida.");
    }

    // Principio SoD (ISO 27001 / ITIL 4): Autoexclusión estricta de aprobador titular
    if (actual.id_usuario_solicitante === sesion.id_usuario) {
      throw new ErrorDominio(
        "Violación de Segregación de Funciones (SoD / ISO 27001): El solicitante titular no puede dictaminar su propio requerimiento.",
        403
      );
    }

    // Principio SoD por Departamento (ISO 27001): El Gestor de Área solo puede dictaminar tickets de su propia área
    if (idPerfilActivo === 5) {
      const gestor = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [sesion.id_usuario, false]);
      const ticketDeptoEmpresa = actual.id_departamento_empresa || (
        await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [actual.id_usuario_solicitante, false])
      )?.id_departamento_empresa;

      if (!gestor?.id_departamento_empresa || gestor.id_departamento_empresa !== ticketDeptoEmpresa) {
        throw new ErrorDominio(
          "Violación de Segregación de Funciones (SoD): Como Gestor de Área, solo puedes aprobar requerimientos correspondientes a tu propio departamento.",
          403
        );
      }
    }

    const decision = body.decision_aprobacion;
    if (decision === "RECHAZADO" && (!body.comentario_aprobacion || body.comentario_aprobacion.trim().length < 5)) {
      throw new ErrorDominio("Indica el motivo del rechazo (mínimo 5 caracteres).");
    }

    // Delegar compuerta de aprobación al Stored Procedure: sp_resolver_aprobacion_ticket
    // Registra ticket_aprobacion, actualiza ticket_solicitud, transiciona ticket y bitácora en una llamada atómica.
    await llamarProcedimiento(
      "sp_resolver_aprobacion_ticket",
      [idTicket, sesion.id_usuario, decision, body.comentario_aprobacion?.trim() || null],
      4
    );

    const ticketActualizado = await llamarFuncionFila("fn_ticket_obtener", [idTicket, false]);
    return { ticket: ticketActualizado };
  }

  // 2. EVALUACIÓN DE SATISFACCIÓN CSAT (ITIL 4 / ISO 20000)
  if (body.calificacion_csat !== undefined) {
    if (!esSolicitante || actual.id_usuario_solicitante !== sesion.id_usuario || actual.id_estado !== 5 || actual.calificacion_csat != null) {
      throw new ErrorDominio("Solo el titular puede calificar una vez un ticket resuelto.", 403);
    }

    const estrellas = Math.max(1, Math.min(5, Math.round(body.calificacion_csat)));
    const comentCsat = body.comentario_csat?.trim() || null;

    // Delegar evaluación de satisfacción al Stored Procedure: sp_evaluar_csat_ticket
    await llamarProcedimiento("sp_evaluar_csat_ticket", [idTicket, sesion.id_usuario, estrellas, comentCsat], 4);

    const ticketActualizado = await llamarFuncionFila("fn_ticket_obtener", [idTicket, false]);
    return { ticket: ticketActualizado };
  }

  // 3. REGLAS DE SEGREGACIÓN DE FUNCIONES (SoD) PARA ASIGNACIÓN
  if (esSolicitante) {
    const camposPermitidos = ["id_estado", "es_reapertura", "motivo_reapertura"];
    if (Object.keys(body).some((campo) => !camposPermitidos.includes(campo))) {
      throw new ErrorDominio("El solicitante solo puede confirmar el cierre o pedir reapertura.", 403);
    }
  } else if (esTecnico) {
    const camposPermitidos = ["id_usuario_asignado", "id_estado", "id_motivo_espera", "solucion_aplicada", "categoria_resolucion", "nota_cambio", "es_nota_interna", "es_reapertura", "motivo_reapertura", "id_problema", "id_ci"];
    if (Object.keys(body).some((campo) => !camposPermitidos.includes(campo))) {
      throw new ErrorDominio("El técnico no puede modificar campos de gobierno o despacho.", 403);
    }
  } else if (esSupervisor || esAdmin) {
    const camposPermitidos = ["id_usuario_asignado", "id_departamento", "id_paso_actual", "id_estado", "id_motivo_espera", "solucion_aplicada", "categoria_resolucion", "motivo_cancelacion", "nota_cambio", "es_nota_interna", "id_problema", "id_ci", "es_reapertura", "motivo_reapertura"];
    if (Object.keys(body).some((campo) => !camposPermitidos.includes(campo))) {
      throw new ErrorDominio("No se pueden modificar campos fuera de la operación del ticket.", 403);
    }
  } else {
    throw new ErrorDominio("Este perfil no está autorizado para operar tickets.", 403);
  }

  if (body.id_paso_actual !== undefined && actual.id_tipo_ticket !== 2) {
    throw new ErrorDominio("El paso de workflow solo aplica a solicitudes.");
  }
  if (body.id_paso_actual !== undefined) {
    // El paso se mueve mientras la solicitud está en atención y ya no espera al jefe,
    // y solo a un paso del flujo de su propio servicio.
    if (!ticketEnAtencion(actual) || ticketEsperaAprobacion(actual)) {
      throw new ErrorDominio("Solo se cambia el paso de una solicitud aprobada y en atención.");
    }
    const pasos = await llamarFuncion<ServicioFlujoPaso>("fn_servicio_pasos", [actual.id_servicio]);
    const destino = pasos.find((p) => p.id_paso === Number(body.id_paso_actual));
    if (!destino) {
      throw new ErrorDominio("El paso no pertenece al flujo del servicio de esta solicitud.");
    }
    if (destino.id_paso === actual.id_paso_actual) {
      throw new ErrorDominio("La solicitud ya está en ese paso.");
    }
    if (!body.nota_cambio?.trim()) {
      body.nota_cambio = `Paso del flujo: ${destino.orden}. ${destino.nombre_paso}.`;
      body.es_nota_interna = false;
    }
  }
  if (body.id_problema !== undefined && actual.id_tipo_ticket !== 1) {
    throw new ErrorDominio("Solo los incidentes pueden vincularse a un problema.");
  }

  // Solo se trabaja un ticket en atención y que no espere la decisión del jefe
  // (regla común: shared/lib/reglas-ticket).
  if (!body.decision_aprobacion) {
    const asignaTecnico =
      body.id_usuario_asignado !== undefined &&
      body.id_usuario_asignado !== null &&
      body.id_usuario_asignado !== actual.id_usuario_asignado;
    if (asignaTecnico && (!ticketEnAtencion(actual) || ticketEsperaAprobacion(actual))) {
      throw new ErrorDominio(
        ticketEsperaAprobacion(actual)
          ? "La solicitud todavía espera la aprobación del jefe (o fue rechazada); no se puede asignar a un técnico."
          : "El ticket ya no está en atención (resuelto, cerrado o cancelado); no se puede asignar."
      );
    }
    if (body.id_estado !== undefined && Number(body.id_estado) !== 7 && ticketEsperaAprobacion(actual)) {
      throw new ErrorDominio("La solicitud todavía espera la aprobación del jefe (o fue rechazada); no se puede atender.");
    }
  }

  if (body.id_usuario_asignado !== undefined && body.id_usuario_asignado !== actual.id_usuario_asignado) {
    if (body.id_usuario_asignado !== null) {
      await validarCargaTecnico(Number(body.id_usuario_asignado), idTicket);
    }
    if (esTecnico) {
      if (actual.id_usuario_asignado !== null || body.id_usuario_asignado !== sesion.id_usuario) {
        throw new ErrorDominio(
          "Un técnico no puede asignar tickets a otros especialistas. Solo puede tomar tickets sin asignar para sí mismo.",
          403
        );
      }
      const tecnico = await llamarFuncionFila<{ id_departamento: number }>("fn_tecnico_departamento", [sesion.id_usuario]);
      if (!tecnico || tecnico.id_departamento !== actual.id_departamento) {
        throw new ErrorDominio("Solo puedes tomar tickets de tu departamento técnico.", 403);
      }
    } else if (!esSupervisorOAdmin) {
      throw new ErrorDominio(
        "Solo los supervisores o administradores tienen autorización para asignar o transferir técnicos",
        403
      );
    }
  }

  // 4. REGLAS DE OPERACIÓN PARA TÉCNICOS Y SOLICITANTES
  if (esTecnico) {
    const tecnicoEfectivo = body.id_usuario_asignado !== undefined ? body.id_usuario_asignado : actual.id_usuario_asignado;
    if (tecnicoEfectivo !== sesion.id_usuario) {
      throw new ErrorDominio(
        "No tienes permiso para operar sobre este ticket porque está asignado a otro especialista",
        403
      );
    }
  }

  if (body.id_estado !== undefined) {
    const estadoDestino = Number(body.id_estado);
    const transicionesTecnico: Record<number, number[]> = { 1: [3], 2: [3], 3: [4, 5], 4: [3] };
    const transicionesSupervisor: Record<number, number[]> = { ...transicionesTecnico, 1: [2, 3, 7], 2: [3, 7], 3: [4, 5, 7], 4: [3, 7] };
    const permitidos = esTecnico ? transicionesTecnico[actual.id_estado] || [] : esSupervisor ? transicionesSupervisor[actual.id_estado] || [] : [];
    if (esSolicitante) {
      // El solicitante solo confirma el cierre (5 -> 6) o reabre (5 -> 3); la reapertura se valida más abajo.
      const confirmaCierre = actual.id_estado === 5 && estadoDestino === 6;
      const reabre = actual.id_estado === 5 && estadoDestino === 3 && body.es_reapertura === true;
      if (!confirmaCierre && !reabre) {
        throw new ErrorDominio("Transición no permitida para el solicitante.", 403);
      }
      // El cierre lo confirma después de calificar la atención (encuesta CSAT).
      if (confirmaCierre && actual.calificacion_csat == null) {
        throw new ErrorDominio("Califica la atención recibida antes de confirmar el cierre del ticket.", 409);
      }
    } else if (!permitidos.includes(estadoDestino)) {
      throw new ErrorDominio("Transición de estado no permitida para este perfil.", 403);
    }
  }

  const esAccionReapertura = body.es_reapertura === true || Boolean(body.motivo_reapertura && (body.id_estado === 3 || body.id_estado === 2));

  if (esSolicitante) {
    if (actual.id_usuario_solicitante !== sesion.id_usuario) {
      throw new ErrorDominio("No tienes permiso para modificar este ticket", 403);
    }

    if (esAccionReapertura) {
      // Regla ITIL v4: Reapertura permitida únicamente en estado Resuelto (5) y dentro de la ventana configurada (horas_reapertura)
      if (actual.id_estado !== 5) {
        throw new ErrorDominio(
          "Solo se puede reabrir un ticket cuando está en estado 'Resuelto'. Los tickets cerrados definitivamente requieren una nueva solicitud."
        );
      }

      if (!body.motivo_reapertura || body.motivo_reapertura.trim().length < 8) {
        throw new ErrorDominio("Debe indicar obligatoriamente el motivo de reapertura (mínimo 8 caracteres).");
      }

      if (actual.fecha_resolucion) {
        // Ventana configurada en Reglas operativas (flujo_estados_acciones.horas_reapertura)
        const filaFlujo = await llamarFuncionFila<{ valor: any }>("fn_configuracion_valor", ["flujo_estados_acciones"]);
        const { horas_reapertura } = resolverFlujoEstados(filaFlujo?.valor);
        const horasDesdeResolucion = (Date.now() - new Date(actual.fecha_resolucion).getTime()) / (1000 * 60 * 60);
        if (horasDesdeResolucion > horas_reapertura) {
          throw new ErrorDominio(
            `La ventana de reapertura (${horas_reapertura} horas posteriores a la resolución) ha expirado. Por favor, registre un nuevo ticket de soporte.`
          );
        }
      }
    } else if (body.id_estado !== 6 || actual.id_estado !== 5) {
      throw new ErrorDominio(
        "El solicitante únicamente puede confirmar y cerrar un ticket resuelto, o solicitar su reapertura dentro de la ventana configurada.",
        403
      );
    }
  }

  let nuevoEstado = body.id_estado !== undefined ? body.id_estado : actual.id_estado;
  const nuevoAsignado = body.id_usuario_asignado !== undefined ? body.id_usuario_asignado : actual.id_usuario_asignado;
  const nuevoDepto = body.id_departamento !== undefined ? body.id_departamento : actual.id_departamento;
  const nuevoMotivoEspera = body.id_motivo_espera !== undefined ? body.id_motivo_espera : actual.id_motivo_espera;
  const nuevaSolucion = body.solucion_aplicada !== undefined ? body.solucion_aplicada : actual.solucion_aplicada;
  const nuevaCategoriaResolucion = body.categoria_resolucion !== undefined ? body.categoria_resolucion : actual.categoria_resolucion;
  const nuevoMotivoCancelacion = body.motivo_cancelacion !== undefined ? body.motivo_cancelacion : actual.motivo_cancelacion;

  // Reapertura: el ticket regresa a En progreso (3)
  if (esAccionReapertura) {
    nuevoEstado = 3;
  }

  // Regla ITIL: Si se asigna técnico por primera vez y estaba Abierto (1), pasa a Asignado (2)
  if (nuevoAsignado && !actual.id_usuario_asignado && nuevoEstado === 1) {
    nuevoEstado = 2;
  }

  // Datos obligatorios según el estado de destino (ITIL 4)
  if (nuevoEstado === 4 && !nuevoMotivoEspera) {
    throw new ErrorDominio(
      "Según ITIL 4, al pausar el ticket en 'En espera' es obligatorio seleccionar el motivo de pausa del SLA"
    );
  }
  if (nuevoEstado === 5 && (!nuevaSolucion || nuevaSolucion.trim().length === 0)) {
    throw new ErrorDominio(
      "Según ITIL 4, al resolver un ticket es obligatorio documentar la solución o medida temporal aplicada"
    );
  }
  if (nuevoEstado === 7 && (!nuevoMotivoCancelacion || nuevoMotivoCancelacion.trim().length === 0)) {
    throw new ErrorDominio("Debe indicar el motivo de la cancelación del ticket");
  }

  // Stored Procedure sp_cambiar_estado_ticket: en una sola operación actualiza el ticket,
  // calcula pausas y SLA, resolución, cierre y reapertura, paso del workflow, problema
  // vinculado y deja la nota en la bitácora.
  await llamarProcedimiento(
    "sp_cambiar_estado_ticket",
    [
      idTicket,
      sesion.id_usuario,
      nuevoEstado,
      nuevoAsignado,
      nuevoDepto,
      nuevoMotivoEspera,
      nuevaSolucion,
      nuevaCategoriaResolucion,
      nuevoMotivoCancelacion,
      body.id_ci || null,
      esAccionReapertura,
      body.motivo_reapertura?.trim() || null,
      body.id_paso_actual !== undefined,
      body.id_paso_actual ?? null,
      body.id_problema !== undefined,
      body.id_problema || null,
      body.nota_cambio?.trim() || null,
      body.es_nota_interna ?? false,
    ],
    6
  );

  const ticketActualizado = await llamarFuncionFila<Ticket>("fn_ticket_obtener", [idTicket, false]);

  return { ticket: ticketActualizado };
}
