import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto, validarFechaNoPasada } from "@/shared/lib/validaciones";

export interface FiltrosCambios {
  tipo: string | null;
  estado: string | null;
  vista: string | null;
}

export async function listarCambios(sesion: any, filtros: FiltrosCambios) {
  const { tipo, estado, vista } = filtros;

  // Estados que muestra cada vista (las demás no filtran por estado).
  const estadosVista: Record<string, number[]> = {
    implementacion: [3, 4, 5],
    calendario: [3, 4, 5, 6],
    impacto: [3, 4, 5],
    historial: [6, 7, 8],
  };
  // Alcance del perfil: se aplica con cualquier vista (igual que el detalle),
  // salvo el calendario, que es la agenda compartida de la organización.
  const perfilCambios = Number(sesion.perfilActivo?.id_perfil);
  const propios = vista === "implementacion" || vista === "mis_cambios" || (perfilCambios === 2 && vista !== "calendario");
  const params = [
    (vista && estadosVista[vista]) || null,
    vista === "sin_asignar",
    propios,
    sesion.id_usuario,
    vista !== "calendario" && perfilCambios === 5,
    vista !== "calendario" && perfilCambios === 4,
    tipo ? tipo.toUpperCase() : null,
    estado ? parseInt(estado, 10) : null,
  ];

  return llamarFuncion("fn_cambio_listar_cambios", params);
}

/**
 * Avisos de mantenimiento visibles para cualquier usuario autenticado
 * (página /avisos/mantenimientos): cambios aprobados, en planificación o en
 * ejecución cuya ventana es vigente o futura. No expone datos internos.
 */
export async function listarAvisosMantenimiento() {
  return llamarFuncion("fn_cambio_listar_avisos_mantenimiento");
}

export async function listarAprobadoresEmergencia() {
  return llamarFuncion<{
    id_usuario: number;
    nombre_completo: string;
    correo_electronico: string;
    perfil_nombre: string;
  }>("fn_usuario_listar_aprobadores_emergencia");
}

export async function listarIncidentesParaRelacion() {
  return llamarFuncion<{
    id_ticket: number;
    codigo_ticket: string;
    titulo: string;
    id_prioridad: number;
    fecha_creacion: string;
  }>("fn_ticket_listar_incidentes_para_relacion");
}

/** Solicitudes que pueden originar una RFC: en atención y ya autorizadas por el jefe. */
export async function listarSolicitudesParaRelacion() {
  return llamarFuncion<{ id_ticket: number; codigo_ticket: string; titulo: string; id_prioridad: number }>("fn_ticket_listar_solicitudes_para_relacion");
}

/** Valida que el ticket sea una solicitud que todavía se atiende y no espera aprobación. */
async function validarSolicitudOrigen(idSolicitud: unknown): Promise<number | null> {
  if (idSolicitud === undefined || idSolicitud === null || idSolicitud === "") return null;
  const id = Number(idSolicitud);
  if (!Number.isInteger(id) || id <= 0) throw new ErrorDominio("La solicitud de origen no es válida.");
  const fila = await llamarFuncionFila<{ es_solicitud: boolean; en_atencion: boolean; espera: boolean }>("fn_ticket_obtener_solicitud_origen_validar", [id]);
  if (!fila) throw new ErrorDominio("La solicitud de origen no existe.", 404);
  if (!fila.es_solicitud) throw new ErrorDominio("El ticket de origen indicado no es una solicitud de servicio.");
  if (fila.espera) throw new ErrorDominio("La solicitud todavía espera la aprobación del jefe (o fue rechazada).");
  if (!fila.en_atencion) throw new ErrorDominio("La solicitud de origen ya está resuelta, cerrada o cancelada.");
  return id;
}

export async function crearCambio(sesion: any, body: any) {
  const config = await llamarFuncionFila<{
    perfiles_solicitantes: number[];
    tipos_rfc: string[];
    exige_ci: boolean;
    exige_plan_pruebas: boolean;
    permite_emergencia: boolean;
    campos_personalizados: any[];
    exige_reversion: boolean;
    duracion_maxima_horas: number;
  }>("fn_configuracion_rfc_obtener_cambio_crear");

  const idPerfil = sesion.perfilActivo?.id_perfil || 0;
  if (idPerfil !== 1 && !(config?.perfiles_solicitantes || [2, 8]).includes(idPerfil)) {
    throw new ErrorDominio("El perfil activo no está habilitado para presentar RFC.", 403);
  }

  const {
    titulo,
    descripcion,
    tipo_cambio,
    id_impacto,
    id_urgencia,
    id_prioridad,
    justificacion,
    motivo_cambio,
    entorno,
    id_ci_afectado,
    requiere_interrupcion,
    id_servicio_afectado,
    ventana_inicio,
    ventana_fin,
    plan_implementacion,
    plan_reversion,
    plan_pruebas,
    criterios_exito,
    id_problema_origen,
    id_incidente_origen,
    id_solicitud_origen,
    id_modelo_estandar,
    checklist_elegibilidad,
    medio_autorizacion_emergencia,
    id_usuario_autorizador_emergencia,
    justificacion_urgencia,
    cuestionario_riesgo,
    nivel_riesgo,
    evidencias,
  } = body;

  const tipoNormalizado = String(tipo_cambio || "").toUpperCase();
  const idSolicitudOrigen = await validarSolicitudOrigen(id_solicitud_origen);
  if (!["ESTANDAR", "NORMAL", "EMERGENCIA"].includes(tipoNormalizado)) {
    throw new ErrorDominio("Tipo de RFC no válido según las directrices ITIL v4.");
  }
  if (tipoNormalizado === "EMERGENCIA" && config && config.permite_emergencia === false) {
    throw new ErrorDominio("Las RFC de emergencia están deshabilitadas por configuración.");
  }

  if (!ventana_inicio || !ventana_fin) {
    throw new ErrorDominio("Las fechas de inicio y fin de la ventana de cambio son obligatorias.");
  }
  const vFecha = validarFechaNoPasada(ventana_inicio, "El inicio de la ventana de cambio");
  if (!vFecha.valido) throw new ErrorDominio(vFecha.mensaje!);
  const inicio = new Date(ventana_inicio).getTime();
  const fin = new Date(ventana_fin).getTime();
  if (!Number.isFinite(inicio) || !Number.isFinite(fin) || fin <= inicio) {
    throw new ErrorDominio("La ventana de cambio debe tener fechas válidas y su fin debe ser posterior al inicio.");
  }
  if ((fin - inicio) / 3600000 > Number(config?.duracion_maxima_horas || 24)) {
    throw new ErrorDominio(`La ventana supera el máximo configurado de ${config?.duracion_maxima_horas || 24} horas.`);
  }

  if (!id_ci_afectado) {
    throw new ErrorDominio("Debe seleccionar el elemento de configuración (CI / Activo) afectado.");
  }
  const ciExiste = await llamarFuncionFila<{ id_ci: number; nombre: string }>("fn_elemento_configuracion_obtener_cambio_crear", [id_ci_afectado]);
  if (!ciExiste) {
    throw new ErrorDominio(`El CI afectado (id ${id_ci_afectado}) no existe o no está activo en la CMDB.`, 404);
  }

  const solapamientoRow = await llamarFuncionFila<{ id_cambio: number; codigo_cambio: string; titulo: string }>("fn_cambio_obtener_cambio_crear", [id_ci_afectado, ventana_fin, ventana_inicio]);
  if (solapamientoRow) {
    throw new ErrorDominio(
      `No se puede registrar el RFC: el CI afectado ya tiene un cambio activo en esa ventana (${solapamientoRow.codigo_cambio} - ${solapamientoRow.titulo}).`,
      409
    );
  }

  let servicioNombre: string | null = null;
  if (requiere_interrupcion) {
    if (!id_servicio_afectado) {
      throw new ErrorDominio("Debe seleccionar el servicio del catálogo que sufrirá interrupción o caída.");
    }
    const servRow = await llamarFuncionFila<{ id_servicio: number; nombre: string }>("fn_servicio_catalogo_obtener", [id_servicio_afectado]);
    if (!servRow) {
      throw new ErrorDominio("El servicio seleccionado no existe o no está activo en el catálogo.");
    }
    servicioNombre = servRow.nombre;
  }

  let finalTitulo = "";
  let finalDescripcion = "";
  let finalJustificacion = "";
  let finalPlanImpl = "";
  let finalPlanRollback = "";
  let finalPlanPruebas: string | null = null;
  let finalCriteriosExito: string | null = null;
  let finalMotivo = "";
  let finalImpacto = 2;
  let finalUrgencia = 2;
  let finalPrioridad = 3;
  let finalEstado = 2;
  let autorizadorEmergenciaNombre: string | null = null;

  if (tipoNormalizado === "ESTANDAR") {
    if (!id_modelo_estandar) {
      throw new ErrorDominio("Debe seleccionar un Modelo de Cambio Estándar preautorizado.");
    }
    const modelo = await llamarFuncionFila<any>("fn_cambio_modelo_estandar_obtener_cambio_crear", [id_modelo_estandar]);
    if (!modelo) {
      throw new ErrorDominio("El modelo estándar seleccionado no existe en el catálogo de cambios.", 404);
    }

    const listaElegible = Array.isArray(modelo.lista_elegibilidad) ? modelo.lista_elegibilidad : [];
    if (listaElegible.length > 0) {
      const confirmados = typeof checklist_elegibilidad === "object" && checklist_elegibilidad !== null
        ? checklist_elegibilidad
        : {};
      const todasConfirmadas = listaElegible.every((_: any, idx: number) => confirmados[idx] === true);
      if (!todasConfirmadas) {
        throw new ErrorDominio("Debe confirmar todas las condiciones de la lista de verificación de elegibilidad.");
      }
    }

    finalTitulo = (titulo && String(titulo).trim()) || modelo.nombre;
    finalDescripcion = (descripcion && String(descripcion).trim()) || modelo.descripcion || `[RFC Estándar] ${modelo.nombre}`;
    finalJustificacion = (justificacion && String(justificacion).trim()) || modelo.contenido_prellenado?.motivo || "Procedimiento estándar preautorizado.";
    finalPlanImpl = (plan_implementacion && String(plan_implementacion).trim()) || modelo.contenido_prellenado?.plan_implementacion || "Conforme al modelo estándar preautorizado.";
    finalPlanRollback = (plan_reversion && String(plan_reversion).trim()) || modelo.contenido_prellenado?.plan_reversion || "Conforme al procedimiento estándar preautorizado.";
    finalPlanPruebas = (plan_pruebas && String(plan_pruebas).trim()) || modelo.contenido_prellenado?.plan_pruebas || "Verificación estándar del servicio.";
    finalCriteriosExito = (criterios_exito && String(criterios_exito).trim()) || "Funcionamiento operativo validado según modelo estándar.";
    finalMotivo = (motivo_cambio && String(motivo_cambio).trim()) || modelo.contenido_prellenado?.motivo || "Mantenimiento operativo estándar";
    finalImpacto = 1;
    finalUrgencia = 1;
    finalPrioridad = 4;
    finalEstado = 3;
  } else if (tipoNormalizado === "EMERGENCIA") {
    if (!medio_autorizacion_emergencia || !String(medio_autorizacion_emergencia).trim()) {
      throw new ErrorDominio("Debe especificar el medio de autorización de la emergencia (llamada, sala de crisis, etc.).");
    }
    if (!id_usuario_autorizador_emergencia) {
      throw new ErrorDominio("Debe seleccionar el aprobador de emergencia que autorizó la intervención.");
    }
    const autorizador = await llamarFuncionFila<{ id_usuario: number; nombre_completo: string }>("fn_usuario_obtener_cambio_crear", [id_usuario_autorizador_emergencia]);
    if (!autorizador) {
      throw new ErrorDominio("El usuario seleccionado no cuenta con perfil facultado para autorizar cambios de emergencia.", 403);
    }
    autorizadorEmergenciaNombre = autorizador.nombre_completo;

    const vUrg = validarTexto(justificacion_urgencia, 10, 2000, "La justificación de urgencia", true);
    if (!vUrg.valido) throw new ErrorDominio(vUrg.mensaje!);

    if (!id_incidente_origen) {
      throw new ErrorDominio("Un cambio de emergencia debe asociarse obligatoriamente al incidente origen.");
    }

    const vTit = validarTexto(titulo, 5, 150, "El título del cambio", true);
    if (!vTit.valido) throw new ErrorDominio(vTit.mensaje!);

    finalTitulo = titulo.trim();
    finalDescripcion = (descripcion && String(descripcion).trim()) || `[RFC Emergencia] ${titulo.trim()}`;
    finalJustificacion = (justificacion && String(justificacion).trim()) || justificacion_urgencia.trim();
    finalPlanImpl = (plan_implementacion && String(plan_implementacion).trim()) || "Pendiente de regularización post-emergencia";
    finalPlanRollback = (plan_reversion && String(plan_reversion).trim()) || "Pendiente de regularización post-emergencia";
    finalPlanPruebas = (plan_pruebas && String(plan_pruebas).trim()) || null;
    finalCriteriosExito = (criterios_exito && String(criterios_exito).trim()) || null;
    finalMotivo = (motivo_cambio && String(motivo_cambio).trim()) || "Restablecimiento de servicio ante incidente crítico";
    finalImpacto = id_impacto ? Math.min(Number(id_impacto), 3) : 3;
    finalUrgencia = id_urgencia ? Math.min(Number(id_urgencia), 3) : 3;
    finalPrioridad = id_prioridad || 1;
    finalEstado = 2;
  } else {
    const vTit = validarTexto(titulo, 5, 150, "El título del cambio", true);
    if (!vTit.valido) throw new ErrorDominio(vTit.mensaje!);

    const vJust = validarTexto(justificacion, 10, 2000, "La justificación de negocio", true);
    if (!vJust.valido) throw new ErrorDominio(vJust.mensaje!);

    const vPlan = validarTexto(plan_implementacion, 10, 3000, "El plan de implementación", true);
    if (!vPlan.valido) throw new ErrorDominio(vPlan.mensaje!);

    if (!plan_reversion || !String(plan_reversion).trim()) {
      throw new ErrorDominio("El plan de rollback es obligatorio para cambios normales.");
    }
    if (!plan_pruebas || !String(plan_pruebas).trim()) {
      throw new ErrorDominio("El plan de pruebas es obligatorio para cambios normales.");
    }
    if (!criterios_exito || !String(criterios_exito).trim()) {
      throw new ErrorDominio("Los criterios de éxito son obligatorios para cambios normales.");
    }
    if (!entorno || !String(entorno).trim()) {
      throw new ErrorDominio("Debe seleccionar el entorno afectado.");
    }
    if (!motivo_cambio || !String(motivo_cambio).trim()) {
      throw new ErrorDominio("Debe seleccionar el motivo del cambio.");
    }

    finalTitulo = titulo.trim();
    finalDescripcion = (descripcion && String(descripcion).trim()) || `[RFC Normal] ${titulo.trim()}`;
    finalJustificacion = justificacion.trim();
    finalPlanImpl = plan_implementacion.trim();
    finalPlanRollback = plan_reversion.trim();
    finalPlanPruebas = plan_pruebas.trim();
    finalCriteriosExito = criterios_exito.trim();
    finalMotivo = motivo_cambio.trim();
    finalImpacto = id_impacto || 2;
    finalUrgencia = id_urgencia || 2;
    finalPrioridad = id_prioridad || 3;
    finalEstado = 2;
  }

  const custom = body.campos_personalizados && typeof body.campos_personalizados === "object" ? body.campos_personalizados : {};
  for (const field of config?.campos_personalizados || []) {
    const value = custom[field.clave];
    if (field.obligatorio && (value === undefined || value === null || String(value).trim() === "")) {
      throw new ErrorDominio(`Completa el campo obligatorio: ${field.etiqueta}.`);
    }
    if (value !== undefined && field.tipo === "lista" && !(field.opciones || []).includes(String(value))) {
      throw new ErrorDominio(`Valor no válido para ${field.etiqueta}.`);
    }
  }

  const camposAdicionalesCompletos = {
    ...custom,
    motivo_cambio: finalMotivo,
    entorno: entorno || "Producción",
    criterios_exito: finalCriteriosExito,
    requiere_interrupcion: Boolean(requiere_interrupcion),
    id_servicio_afectado: id_servicio_afectado ? Number(id_servicio_afectado) : null,
    servicio_afectado_nombre: servicioNombre,
    id_modelo_estandar: id_modelo_estandar ? Number(id_modelo_estandar) : null,
    checklist_elegibilidad: checklist_elegibilidad || null,
    medio_autorizacion_emergencia: medio_autorizacion_emergencia || null,
    id_usuario_autorizador_emergencia: id_usuario_autorizador_emergencia ? Number(id_usuario_autorizador_emergencia) : null,
    autorizador_emergencia_nombre: autorizadorEmergenciaNombre,
    justificacion_urgencia: justificacion_urgencia || null,
    cuestionario_riesgo: cuestionario_riesgo || null,
    nivel_riesgo: nivel_riesgo || (tipoNormalizado === "ESTANDAR" ? "Bajo" : "Medio"),
    evidencias: evidencias || null,
  };

  const year = new Date().getFullYear();
  const countRow = await llamarFuncionFila<{ c: string }>("fn_cambio_contar_cambio_crear", [year]);
  const correlativo = String((parseInt(countRow?.c || "0", 10) + 1)).padStart(4, "0");
  const codigo_cambio = `RFC-${year}-${correlativo}`;

  const row = await llamarProcedimientoFila<{ id_cambio: number; codigo_cambio: string }>("sp_cambio_crear_cambio_crear", [
    codigo_cambio,
    finalTitulo,
    finalDescripcion,
    tipoNormalizado,
    finalImpacto,
    finalUrgencia,
    finalPrioridad,
    finalEstado,
    finalJustificacion,
    finalPlanImpl,
    finalPlanRollback,
    finalPlanPruebas,
    ventana_inicio,
    ventana_fin,
    id_ci_afectado,
    id_problema_origen || null,
    id_incidente_origen || null,
    idSolicitudOrigen,
    sesion.id_usuario,
    sesion.id_usuario,
    sesion.id_usuario,
    JSON.stringify(camposAdicionalesCompletos),
  ], 2);

  // La solicitud deja constancia de la RFC que la atenderá.
  if (idSolicitudOrigen && row) {
    await llamarProcedimiento("sp_comentario_ticket_crear", [
        idSolicitudOrigen,
        sesion.id_usuario,
        `Se registró la solicitud de cambio ${row.codigo_cambio} para atender esta solicitud. Su avance se sigue en Gestión de Cambios.`,
      ]);
  }

  if (id_ci_afectado) {
    try {
      await llamarProcedimiento("sp_cmdb_actualizacion_crear_cambio_crear", [
          `RFC ${codigo_cambio}: ${finalTitulo}`,
          id_ci_afectado,
          row?.id_cambio,
          sesion.id_usuario,
        ]);
    } catch (error) {
      console.error("Trazabilidad CMDB: no se pudo registrar la actualización del CI:", error);
    }
  }

  return {
    mensaje: "Solicitud de Cambio (RFC) creada exitosamente.",
    id_cambio: row?.id_cambio,
    codigo_cambio: row?.codigo_cambio,
  };
}
