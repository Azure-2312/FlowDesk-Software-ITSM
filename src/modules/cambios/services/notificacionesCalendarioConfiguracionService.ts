import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

// Snapshot de fábrica referencial para submódulo 1.3.3.4
export const VALORES_FABRICA_1334: Record<string, any> = {
  notificaciones: {
    comunicado_interrupcion: {
      activo: true,
      momentos_envio: ["T-48h", "T-2h"],
      plantilla: "Aviso de mantenimiento programado con posible interrupción de servicio para las áreas afectadas por la RFC {{codigo_rfc}}: '{{titulo}}'. Ventana prevista: {{ventana_inicio}} a {{ventana_fin}}.",
      audiencia: "areas_afectadas",
      condicion_activacion: "requiere_interrupcion = true AND estado = 'programado'"
    },
    agrupar_resumen_diario: false,
    horas_silencio: {
      activa: false,
      inicio: "22:00",
      fin: "07:00",
      excepto_emergencias: true
    },
    no_notificar_al_autor: true,
    eventos: [
      { evento: "rfc.solicitada", nombre: "RFC Solicitada", descripcion: "Se ha registrado formalmente una nueva solicitud de cambio.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "gestor_cambios"], plantilla: "rfc_solicitada_confirmacion", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.evaluacion_iniciada", nombre: "Evaluación Técnica Iniciada", descripcion: "El evaluador asignado ha tomado la RFC para análisis.", activo: true, canales: ["sistema"], destinatarios: ["solicitante", "evaluador"], plantilla: "rfc_evaluacion_iniciada", condiciones: { tipos: ["normal"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.informacion_solicitada", nombre: "Información Complementaria Solicitada", descripcion: "Se requieren aclaraciones o datos adicionales del solicitante.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante"], plantilla: "rfc_solicitud_informacion", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.informacion_respondida", nombre: "Información Complementaria Respondida", descripcion: "El solicitante ha respondido los requerimientos pendientes.", activo: true, canales: ["sistema"], destinatarios: ["evaluador", "aprobadores_etapa_actual"], plantilla: "rfc_respuesta_informacion", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.enviada_a_autorizacion", nombre: "Enviada a Circuito de Autorización", descripcion: "La evaluación concluyó favorablemente y se abre el flujo de decisión.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "gestor_cambios", "aprobadores_etapa_actual"], plantilla: "rfc_enviada_autorizacion", condiciones: { tipos: ["normal"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.etapa_pendiente", nombre: "Etapa de Aprobación Pendiente", descripcion: "Notificación dirigida al aprobador responsable de la etapa activa.", activo: true, canales: ["correo", "sistema"], destinatarios: ["aprobadores_etapa_actual"], plantilla: "rfc_etapa_pendiente", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.etapa_aprobada", nombre: "Etapa de Aprobación Dictaminada Favorable", descripcion: "Una de las etapas intermedias ha sido aprobada.", activo: true, canales: ["sistema"], destinatarios: ["solicitante", "gestor_cambios"], plantilla: "rfc_etapa_aprobada", condiciones: { tipos: ["normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.aprobada", nombre: "RFC Totalmente Autorizada", descripcion: "Todas las instancias de control han autorizado la intervención.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios", "supervisor_grupo"], plantilla: "rfc_autorizada_total", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.aprobada_con_condiciones", nombre: "RFC Autorizada con Condiciones", descripcion: "Se concedió autorización sujeta al cumplimiento de condiciones previas.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios"], plantilla: "rfc_aprobada_condiciones", condiciones: { tipos: ["normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.rechazada", nombre: "RFC Rechazada Formalmente", descripcion: "La solicitud fue denegada por una de las autoridades resolutivas.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "gestor_cambios"], plantilla: "rfc_rechazada", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.reenviada", nombre: "RFC Reenviada con Ajustes", descripcion: "El solicitante subsanó observaciones y reinicia el circuito.", activo: true, canales: ["sistema"], destinatarios: ["gestor_cambios", "evaluador"], plantilla: "rfc_reenviada", condiciones: { tipos: ["normal", "estandar"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "cab.convocado", nombre: "Reunión de CAB Convocada", descripcion: "Envío formal de orden del día y agenda de RFCs a tratar en el comité.", activo: true, canales: ["correo", "sistema"], destinatarios: ["miembros_comite", "gestor_cambios"], plantilla: "cab_convocatoria_agenda", condiciones: { tipos: ["normal"], riesgos: ["alto", "critico"], prioridades: ["todas"] }, anticipacion: "T-24h", inmutable: false },
      { evento: "cab.dictamen_emitido", nombre: "Dictamen Colegiado del CAB Emitido", descripcion: "El pleno del CAB emitió acuerdo final sobre la solicitud.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios", "miembros_comite"], plantilla: "cab_dictamen_emitido", condiciones: { tipos: ["normal"], riesgos: ["alto", "critico"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "ecab.convocado", nombre: "Convocatoria Inmediata Comité de Emergencia (ECAB)", descripcion: "Convocatoria urgente por RFC de emergencia o incidente crítico.", activo: true, canales: ["correo", "sistema", "sms"], destinatarios: ["miembros_comite", "gestor_cambios", "direccion"], plantilla: "ecab_convocatoria_urgente", condiciones: { tipos: ["emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: true },
      { evento: "rfc.programada", nombre: "RFC Programada en Calendario", descripcion: "Ventana de mantenimiento confirmada y recursos técnicos asignados.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios", "responsables_servicios"], plantilla: "rfc_programada", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.reprogramada", nombre: "RFC Reprogramada", descripcion: "Cambio de ventana de ejecución por aplazamiento justificado.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios", "responsables_servicios"], plantilla: "rfc_reprogramada", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.recordatorio_previo", nombre: "Recordatorio Previo al Inicio de Ventana", descripcion: "Aviso anticipado al equipo implementador previo a la hora fijada.", activo: true, canales: ["correo", "sistema"], destinatarios: ["implementador", "equipo_implementador", "gestor_cambios"], plantilla: "rfc_recordatorio_ventana", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "T-2h", inmutable: false },
      { evento: "rfc.implementacion_iniciada", nombre: "Inicio de Trabajos de Implementación", descripcion: "El implementador formalizó el inicio real de la intervención.", activo: true, canales: ["sistema"], destinatarios: ["gestor_cambios", "supervisor_grupo", "responsables_servicios"], plantilla: "rfc_inicio_implementacion", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.resultado_registrado", nombre: "Resultado de Implementación Registrado", descripcion: "El técnico registró el estado técnico final de los trabajos.", activo: true, canales: ["sistema"], destinatarios: ["solicitante", "gestor_cambios", "supervisor_grupo"], plantilla: "rfc_resultado_registrado", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.fallida", nombre: "Intervención de Cambio Fallida", descripcion: "El cambio no logró el objetivo previsto o causó anomalías no resueltas.", activo: true, canales: ["correo", "sistema"], destinatarios: ["gestor_cambios", "supervisor_grupo", "responsables_servicios", "direccion"], plantilla: "rfc_fallida_alerta", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: true },
      { evento: "rfc.rollback_ejecutado", nombre: "Plan de Retirada (Rollback) Ejecutado", descripcion: "Se ejecutó el procedimiento de reversión al estado previo.", activo: true, canales: ["correo", "sistema"], destinatarios: ["gestor_cambios", "supervisor_grupo", "responsables_servicios"], plantilla: "rfc_rollback_alerta", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: true },
      { evento: "rfc.pir_pendiente", nombre: "Revisión Post-Implementación (PIR) Pendiente", descripcion: "Se ha abierto el plazo normativo para la evaluación de resultados.", activo: true, canales: ["sistema"], destinatarios: ["gestor_cambios", "supervisor_grupo"], plantilla: "rfc_pir_pendiente", condiciones: { tipos: ["normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.cerrada", nombre: "RFC Cerrada Definitivamente", descripcion: "Proceso completado formalmente con confirmación de CMDB.", activo: true, canales: ["sistema"], destinatarios: ["solicitante", "gestor_cambios"], plantilla: "rfc_cerrada", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.cancelada", nombre: "RFC Cancelada", descripcion: "La solicitud fue desestimada y la ventana en calendario liberada.", activo: true, canales: ["sistema"], destinatarios: ["solicitante", "gestor_cambios", "implementador"], plantilla: "rfc_cancelada", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.conflicto_detectado", nombre: "Conflicto de Calendario o Capacidad Detectado", descripcion: "Alerta de solapamiento con otra RFC, período de congelamiento o sobrecupo.", activo: true, canales: ["correo", "sistema"], destinatarios: ["gestor_cambios", "implementador"], plantilla: "rfc_conflicto_detectado", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "rfc.emergencia_registrada", nombre: "Emergencia Registrada en Sistema", descripcion: "Alerta prioritaria ante la creación de un cambio de tipo Emergencia.", activo: true, canales: ["correo", "sistema", "sms"], destinatarios: ["gestor_cambios", "supervisor_grupo", "direccion"], plantilla: "rfc_emergencia_alerta_inmediata", condiciones: { tipos: ["emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: true },
      { evento: "rfc.aprobacion_proxima_a_vencer", nombre: "Plazo de Aprobación Próximo a Vencer (75%)", descripcion: "Recordatorio preventivo al aprobador responsable para evitar retrasos.", activo: true, canales: ["correo", "sistema"], destinatarios: ["aprobadores_etapa_actual"], plantilla: "rfc_aprobacion_preventiva", condiciones: { tipos: ["normal"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "75% del plazo", inmutable: false },
      { evento: "rfc.aprobacion_vencida", nombre: "Plazo de Aprobación Vencido (Escalamiento 100%)", descripcion: "Aviso de escalamiento al superior jerárquico por vencimiento de plazo.", activo: true, canales: ["correo", "sistema"], destinatarios: ["aprobadores_etapa_actual", "gestor_cambios", "supervisor_grupo"], plantilla: "rfc_aprobacion_vencida_escalada", condiciones: { tipos: ["normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "100% del plazo", inmutable: false },
      { evento: "rfc.autorizacion_caducada", nombre: "Autorización Caducada por Inacción", descripcion: "La autorización concedida expiró sin haber iniciado la ejecución.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "gestor_cambios", "implementador"], plantilla: "rfc_autorizacion_caducada", condiciones: { tipos: ["estandar", "normal"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "modelo_estandar.suspendido", nombre: "Modelo de Cambio Estándar Suspendido", descripcion: "Un modelo estándar superó el umbral de fallos y ha sido suspendido automáticamente.", activo: true, canales: ["correo", "sistema"], destinatarios: ["gestor_cambios", "supervisor_grupo"], plantilla: "modelo_estandar_suspendido_alerta", condiciones: { tipos: ["estandar"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "", inmutable: false },
      { evento: "congelamiento.proximo", nombre: "Aviso Preventivo de Período de Congelamiento", descripcion: "Aviso general sobre la próxima entrada en vigor de una ventana de congelamiento.", activo: true, canales: ["correo", "sistema"], destinatarios: ["solicitante", "implementador", "gestor_cambios"], plantilla: "congelamiento_proximo_aviso", condiciones: { tipos: ["estandar", "normal", "emergencia"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "7 días antes", inmutable: false },
      { evento: "ventana.proxima", nombre: "Aviso de Apertura de Ventana de Mantenimiento", descripcion: "Aviso operativo a técnicos con RFCs autorizadas sobre la proximidad de la ventana.", activo: true, canales: ["sistema"], destinatarios: ["implementador", "equipo_implementador"], plantilla: "ventana_proxima_aviso", condiciones: { tipos: ["estandar", "normal"], riesgos: ["todos"], prioridades: ["todas"] }, anticipacion: "T-24h", inmutable: false }
    ]
  },
  ventanas_mantenimiento: {
    zona_horaria: "America/Lima",
    ventanas: [
      {
        id: 1,
        codigo: "VENT-SEM",
        nombre: "Noche entre semana",
        descripcion: "Ventana nocturna de lunes a jueves para cambios estándar y normales sin interrupción prolongada.",
        recurrencia: "semanal",
        dias_semana: [1, 2, 3, 4],
        regla_mensual: {},
        hora_inicio: "22:00:00",
        hora_fin: "05:00:00",
        cruce_medianoche: true,
        fecha_vigencia_desde: null,
        fecha_vigencia_hasta: null,
        excepciones_fechas: [],
        alcance_tipo: "toda_la_organizacion",
        id_servicios: [],
        clases_ci: [],
        entornos: ["produccion", "preproduccion"],
        id_departamentos: [],
        tipos_cambio_permitidos: ["estandar", "normal"],
        capacidad_simultanea: 3,
        capacidad_acumulada: 12,
        permite_interrupcion: false,
        permite_en_feriados: false,
        color: "#3b82f6",
        activo: false
      },
      {
        id: 2,
        codigo: "VENT-FDS",
        nombre: "Fin de semana",
        descripcion: "Ventana extendida para intervenciones mayores con ventana de interrupción autorizada.",
        recurrencia: "semanal",
        dias_semana: [6, 0],
        regla_mensual: {},
        hora_inicio: "22:00:00",
        hora_fin: "06:00:00",
        cruce_medianoche: true,
        fecha_vigencia_desde: null,
        fecha_vigencia_hasta: null,
        excepciones_fechas: [],
        alcance_tipo: "toda_la_organizacion",
        id_servicios: [],
        clases_ci: [],
        entornos: ["produccion", "preproduccion", "pruebas"],
        id_departamentos: [],
        tipos_cambio_permitidos: ["estandar", "normal", "emergencia"],
        capacidad_simultanea: 5,
        capacidad_acumulada: 20,
        permite_interrupcion: true,
        permite_en_feriados: false,
        color: "#10b981",
        activo: false
      },
      {
        id: 3,
        codigo: "VENT-PARCHES",
        nombre: "Ventana mensual de parches",
        descripcion: "Segundo sábado del mes para mantenimiento acumulativo y despliegue de parches de seguridad.",
        recurrencia: "mensual",
        dias_semana: [],
        regla_mensual: { tipo: "posicion", orden: 2, dia_semana: 6 },
        hora_inicio: "22:00:00",
        hora_fin: "06:00:00",
        cruce_medianoche: true,
        fecha_vigencia_desde: null,
        fecha_vigencia_hasta: null,
        excepciones_fechas: [],
        alcance_tipo: "servicios",
        id_servicios: [],
        clases_ci: [],
        entornos: ["produccion"],
        id_departamentos: [],
        tipos_cambio_permitidos: ["estandar", "normal"],
        capacidad_simultanea: 4,
        capacidad_acumulada: 10,
        permite_interrupcion: true,
        permite_en_feriados: false,
        color: "#8b5cf6",
        activo: false
      }
    ]
  },
  periodos_congelamiento: {
    zona_horaria: "America/Lima",
    motivos_catalogo: [
      { codigo: "cierre_contable", nombre: "Cierre contable / fiscal" },
      { codigo: "campana", nombre: "Campaña comercial o institucional" },
      { codigo: "fin_de_ano", nombre: "Festividades de fin de año" },
      { codigo: "evento_institucional", nombre: "Evento corporativo de alta exposición" },
      { codigo: "auditoria", nombre: "Auditoría de cumplimiento o regulatoria" },
      { codigo: "otro", nombre: "Otro motivo justificado" }
    ],
    periodos: [
      {
        id: 1,
        nombre: "Cierre Anual y Balance Contable",
        motivo: "cierre_contable",
        descripcion: "Período crítico de facturación, balance contable anual y consolidación financiera institucional.",
        fecha_inicio: "2026-12-20T00:00:00Z",
        fecha_fin: "2027-01-05T23:59:59Z",
        recurrente_anual: true,
        mes_dia_inicio: "12-20",
        mes_dia_fin: "01-05",
        alcance_tipo: "toda_la_organizacion",
        id_servicios: [],
        id_ci: [],
        id_departamentos: [],
        severidad: "bloqueo_total",
        tipos_exentos: ["emergencia"],
        dias_aviso_anticipado: 15,
        color: "#ef4444",
        activo: true
      },
      {
        id: 2,
        nombre: "Cierre Contable Semestral",
        motivo: "cierre_contable",
        descripcion: "Restricción de cambios de alto impacto durante el cierre contable de mitad de año.",
        fecha_inicio: "2026-06-25T00:00:00Z",
        fecha_fin: "2026-07-02T23:59:59Z",
        recurrente_anual: true,
        mes_dia_inicio: "06-25",
        mes_dia_fin: "07-02",
        alcance_tipo: "toda_la_organizacion",
        id_servicios: [],
        id_ci: [],
        id_departamentos: [],
        severidad: "bloqueo_con_excepcion",
        tipos_exentos: ["emergencia"],
        dias_aviso_anticipado: 10,
        color: "#f97316",
        activo: true
      },
      {
        id: 3,
        nombre: "Campaña Institucional Alta Demanda",
        motivo: "campana",
        descripcion: "Período de auditoría e inscripciones de alta concurrencia de usuarios.",
        fecha_inicio: "2026-03-01T00:00:00Z",
        fecha_fin: "2026-03-15T23:59:59Z",
        recurrente_anual: false,
        mes_dia_inicio: null,
        mes_dia_fin: null,
        alcance_tipo: "servicios",
        id_servicios: [],
        id_ci: [],
        id_departamentos: [],
        severidad: "advertencia",
        tipos_exentos: ["estandar", "emergencia"],
        dias_aviso_anticipado: 7,
        color: "#f59e0b",
        activo: true
      }
    ]
  },
  feriados: {
    zona_horaria: "America/Lima",
    politicas: {
      estandar: "bloquear",
      normal: "advertir",
      emergencia: "ignorar",
      fin_de_semana_estandar: "bloquear",
      fin_de_semana_normal: "advertir",
      fin_de_semana_emergencia: "ignorar",
      dias_no_laborables_semana: [6, 0]
    },
    feriados: [
      { id: 1, fecha_inicio: "2026-01-01", fecha_fin: "2026-01-01", nombre: "Año Nuevo", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 2, fecha_inicio: "2026-04-02", fecha_fin: "2026-04-02", nombre: "Jueves Santo", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: false, activo: true },
      { id: 3, fecha_inicio: "2026-04-03", fecha_fin: "2026-04-03", nombre: "Viernes Santo", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: false, activo: true },
      { id: 4, fecha_inicio: "2026-05-01", fecha_fin: "2026-05-01", nombre: "Día del Trabajo", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 5, fecha_inicio: "2026-06-07", fecha_fin: "2026-06-07", nombre: "Batalla de Arica y Día de la Bandera", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 6, fecha_inicio: "2026-06-29", fecha_fin: "2026-06-29", nombre: "San Pedro y San Pablo", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 7, fecha_inicio: "2026-07-23", fecha_fin: "2026-07-23", nombre: "Día de la Fuerza Aérea del Perú", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 8, fecha_inicio: "2026-07-28", fecha_fin: "2026-07-28", nombre: "Fiestas Patrias - Día 1", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 9, fecha_inicio: "2026-07-29", fecha_fin: "2026-07-29", nombre: "Fiestas Patrias - Día 2", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 10, fecha_inicio: "2026-08-06", fecha_fin: "2026-08-06", nombre: "Batalla de Junín", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 11, fecha_inicio: "2026-08-30", fecha_fin: "2026-08-30", nombre: "Santa Rosa de Lima", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 12, fecha_inicio: "2026-10-08", fecha_fin: "2026-10-08", nombre: "Combate de Angamos", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 13, fecha_inicio: "2026-11-01", fecha_fin: "2026-11-01", nombre: "Día de Todos los Santos", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 14, fecha_inicio: "2026-12-08", fecha_fin: "2026-12-08", nombre: "Inmaculada Concepción", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 15, fecha_inicio: "2026-12-09", fecha_fin: "2026-12-09", nombre: "Batalla de Ayacucho", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true },
      { id: 16, fecha_inicio: "2026-12-25", fecha_fin: "2026-12-25", nombre: "Navidad del Señor", tipo: "nacional", alcance: "toda_la_organizacion", recurrente_anual: true, activo: true }
    ]
  },
  conflictos_capacidad: {
    duracion_maxima_rfc_horas: 12,
    tolerancia_inicio_minutos: 30,
    perfil_excepcion_conflicto: "gestor_cambios",
    frecuencia_evaluacion_periodica_minutos: 60,
    reglas: [
      { id: "mismo_ci", codigo: "mismo_ci", nombre: "Mismo elemento de configuración (CI)", descripcion: "Otra RFC programada sobre el mismo CI con ventanas solapadas o dentro del tiempo de colchón de seguridad.", severidad: { estandar: "bloquear", normal: "bloquear", emergencia: "advertir" }, colchon_minutos: 60, activa: true },
      { id: "mismo_servicio", codigo: "mismo_servicio", nombre: "Mismo servicio tecnológico o de negocio", descripcion: "Otra RFC interviniendo simultáneamente sobre el mismo servicio.", severidad: { estandar: "bloquear", normal: "advertir", emergencia: "ignorar" }, solo_servicios_criticos: true, activa: true },
      { id: "ci_relacionados", codigo: "ci_relacionados", nombre: "Elementos de configuración relacionados (CMDB)", descripcion: "RFC programada sobre CI dependientes según topología de relaciones de la CMDB.", severidad: { estandar: "advertir", normal: "advertir", emergencia: "ignorar" }, profundidad_relaciones: 1, tipos_relacion: ["depende_de", "conecta_con", "aloja_a"], activa: true },
      { id: "mismo_implementador", codigo: "mismo_implementador", nombre: "Mismo implementador técnico asignado", descripcion: "El técnico especialista implementador tiene otra RFC asignada en horario solapado.", severidad: { estandar: "bloquear", normal: "bloquear", emergencia: "advertir" }, activa: true },
      { id: "fuera_de_ventana", codigo: "fuera_de_ventana", nombre: "Programación fuera de ventana de mantenimiento", descripcion: "El horario propuesto está fuera de las ventanas de mantenimiento autorizadas y vigentes.", severidad: { estandar: "bloquear", normal: "advertir", emergencia: "ignorar" }, activa: true },
      { id: "congelamiento", codigo: "congelamiento", nombre: "Intervención en período de congelamiento", descripcion: "La programación coincide con un período de congelamiento institucional activo.", severidad: { estandar: "bloquear", normal: "bloquear", emergencia: "advertir" }, activa: true },
      { id: "feriado_no_laborable", codigo: "feriado_no_laborable", nombre: "Intervención en feriado o día no laborable", descripcion: "La intervención coincide con días feriados o no laborables del calendario.", severidad: { estandar: "bloquear", normal: "advertir", emergencia: "ignorar" }, activa: true },
      { id: "capacidad_concurrencia", codigo: "capacidad_concurrencia", nombre: "Límite de capacidad y concurrencia máxima", descripcion: "Supera el límite de intervenciones concurrentes permitidas en paralelo.", severidad: { estandar: "bloquear", normal: "bloquear", emergencia: "advertir" }, max_global_simultaneo: 5, max_por_servicio_critico: 2, max_por_ci: 1, max_por_dia: 10, activa: true }
    ]
  },
  presentacion_calendario: {
    criterio_color: "tipo_cambio",
    paleta_colores: {
      tipos: { estandar: "#10b981", normal: "#3b82f6", emergencia: "#ef4444" },
      estados: { programado: "#06b6d4", en_ejecucion: "#f97316", implementado: "#14b8a6", cancelado: "#94a3b8" },
      riesgos: { bajo: "#10b981", medio: "#f59e0b", alto: "#f97316", critico: "#dc2626" }
    },
    vistas_disponibles: ["mes", "semana", "dia", "agenda", "linea_tiempo_servicio"],
    vista_por_defecto: "mes",
    capas_visibles_defecto: {
      rfcs_programadas: true,
      ventanas_mantenimiento: true,
      periodos_congelamiento: true,
      feriados: true,
      reuniones_cab: true
    },
    filtros_defecto: { tipo: "todos", riesgo: "todos", estado: "activos" },
    campos_tooltip_tarjeta: {
      codigo_rfc: true,
      titulo: true,
      tipo_cambio: true,
      estado: true,
      nivel_riesgo: true,
      horario_ventana: true,
      implementador: true,
      servicios_afectados: true
    },
    visibilidad_por_perfil: {
      usuario_estandar_ver_solo_mantenimiento: true,
      mostrar_detalles_tecnicos_solo_con_permiso: true
    },
    recordatorios_previos: ["T-48h", "T-24h", "T-1h"],
    exportacion_ics: {
      permitir_suscripcion: true,
      caducidad_token_dias: 90,
      capas_incluidas: ["rfcs_programadas", "ventanas_mantenimiento", "periodos_congelamiento"]
    },
    densidad: "comoda",
    primer_dia_semana: 1,
    zona_horaria: "America/Lima"
  }
};

export interface ResultadoConfig {
  httpStatus: number;
  payload: any;
}

// Algoritmo de cálculo de diferencias semánticas (Pattern 3.1).
// Se conserva la redacción exacta de las diferencias mostradas en la UI.
function calcularDiff(base: any, nuevo: any): { agregados: string[]; modificados: string[]; eliminados: string[] } {
  const agregados: string[] = [];
  const modificados: string[] = [];
  const eliminados: string[] = [];

  if (!base || typeof base !== "object") {
    return { agregados: ["Configuración inicial completa"], modificados: [], eliminados: [] };
  }

  // Comparar llaves principales
  const llavesBase = Object.keys(base);
  const llavesNuevo = Object.keys(nuevo);

  for (const k of llavesNuevo) {
    if (!llavesBase.includes(k)) {
      agregados.push(`Parámetro agregado: ${k}`);
    } else if (JSON.stringify(base[k]) !== JSON.stringify(nuevo[k])) {
      if (Array.isArray(base[k]) && Array.isArray(nuevo[k])) {
        const idKey = base[k][0]?.id ? "id" : base[k][0]?.codigo ? "codigo" : base[k][0]?.evento ? "evento" : null;
        if (idKey) {
          const mapBase = new Map(base[k].map((item: any) => [item[idKey], item]));
          const mapNuevo = new Map(nuevo[k].map((item: any) => [item[idKey], item]));

          for (const [id, item] of mapNuevo.entries()) {
            if (!mapBase.has(id)) {
              agregados.push(`Nuevo elemento en ${k}: ${(item as any).nombre || (item as any).evento || id}`);
            } else if (JSON.stringify(mapBase.get(id)) !== JSON.stringify(item)) {
              modificados.push(`Modificado en ${k}: ${(item as any).nombre || (item as any).evento || id}`);
            }
          }
          for (const [id, item] of mapBase.entries()) {
            if (!mapNuevo.has(id)) {
              eliminados.push(`Eliminado de ${k}: ${(item as any).nombre || (item as any).evento || id}`);
            }
          }
        } else {
          modificados.push(`Lista modificada: ${k} (elementos: ${base[k].length} -> ${nuevo[k].length})`);
        }
      } else {
        modificados.push(`Parámetro modificado: ${k}`);
      }
    }
  }

  for (const k of llavesBase) {
    if (!llavesNuevo.includes(k)) {
      eliminados.push(`Parámetro eliminado: ${k}`);
    }
  }

  return { agregados, modificados, eliminados };
}

export async function obtenerConfiguracionNotificacionesCalendario(idUsuario: number | undefined, pestana: string) {
  // Versión publicada activa
  const versionPublicada = await llamarFuncionFila("fn_version_publicada", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Borrador activo
  const borradorActual = await llamarFuncionFila("fn_version_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Bloqueo concurrente (15 min)
  const recursoLock = `cambios:1.3.3.4:${pestana}`;
  const bloqueoActual = await llamarFuncionFila("fn_edicion_bloqueo_detalle", [recursoLock]);

  const snapshotBase = versionPublicada?.instantanea || VALORES_FABRICA_1334[pestana] || {};
  const snapshotActivo = borradorActual?.instantanea || snapshotBase;
  const diferencias = calcularDiff(snapshotBase, snapshotActivo);

  // Contar RFCs abiertas que podrían ser impactadas
  const rfcsAbiertas = await llamarFuncionFila("fn_cambio_contar_configuracion_flujo_evaluacion");

  // Historial de versiones
  const historialVersiones = await llamarFuncion("fn_version_historial", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Catálogos auxiliares para selectores y simulador
  const usuariosCatalogo = await llamarFuncion("fn_usuario_listar_configuracion_flujo_evaluacion");

  const departamentosCatalogo = await llamarFuncion("fn_departamento_empresa_listar_configuracion_flujo");

  const serviciosCatalogo = await llamarFuncion("fn_servicio_catalogo_listar_configuracion_notificaciones");

  const ciCatalogo = await llamarFuncion("fn_elemento_configuracion_listar_configuracion");

  return {
    pestana,
    version_publicada: versionPublicada ? {
      ...versionPublicada,
      instantanea: versionPublicada.instantanea || VALORES_FABRICA_1334[pestana]
    } : {
      numero_version: 1,
      instantanea: VALORES_FABRICA_1334[pestana]
    },
    borrador: borradorActual ? {
      ...borradorActual,
      instantanea: borradorActual.instantanea
    } : null,
    tiene_borrador: !!borradorActual,
    bloqueo: bloqueoActual ? {
      bloqueado_por_mi: idUsuario === bloqueoActual.id_usuario,
      usuario_nombre: bloqueoActual.nombre_completo || "Otro usuario",
      expira_en: bloqueoActual.fecha_expiracion
    } : null,
    diff_preview: diferencias,
    rfcs_abiertas_impactadas: parseInt(rfcsAbiertas?.total || "0", 10),
    historial_versiones: historialVersiones || [],
    catalogo_usuarios: usuariosCatalogo || [],
    catalogo_departamentos: departamentosCatalogo || [],
    catalogo_servicios: serviciosCatalogo || [],
    catalogo_ci: ciCatalogo || []
  };
}

export async function procesarAccionNotificacionesCalendario(idUsuario: number, body: any): Promise<ResultadoConfig> {
  const { accion, pestana, instantanea, motivo, version_id_origen } = body;

  if (!pestana) {
    throw new ErrorDominio("La pestaña es obligatoria");
  }

  const userId = idUsuario;
  const recursoLock = `cambios:1.3.3.4:${pestana}`;

  if (accion === "adquirir_bloqueo") {
    await llamarProcedimiento("sp_edicion_liberar_vencida", [recursoLock]);
    const existente = await llamarFuncionFila("fn_edicion_bloqueo", [recursoLock]);

    if (existente && existente.id_usuario !== userId && new Date(existente.fecha_expiracion) > new Date()) {
      return {
        httpStatus: 423,
        payload: {
          bloqueado: true,
          mensaje: "La pestaña está siendo editada por otro usuario"
        }
      };
    }

    await llamarProcedimiento("sp_edicion_tomar", [recursoLock, userId]);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo adquirido" } };
  }

  if (accion === "liberar_bloqueo") {
    await llamarProcedimiento("sp_edicion_liberar_propia", [recursoLock, userId]);
    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo liberado" } };
  }

  if (accion === "guardar_borrador") {
    const versionPub = await llamarFuncionFila("fn_version_publicada_contenido", ["gestion_de_cambios", "1.3.3.4", pestana]);

    const diferencias = calcularDiff(versionPub?.instantanea || VALORES_FABRICA_1334[pestana], instantanea);

    // Eliminar borrador anterior si existiese
    await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

    // Insertar nuevo borrador
    const nuevoBorrador = await llamarProcedimientoFila("sp_version_registrar", [
      "gestion_de_cambios",
      "1.3.3.4",
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(instantanea),
      JSON.stringify(diferencias),
      motivo || "Borrador de trabajo",
      null,
      userId,
    ], 3);

    return {
      httpStatus: 200,
      payload: {
        ok: true,
        mensaje: "Borrador guardado exitosamente",
        borrador: {
          id_version: nuevoBorrador?.id_version,
          instantanea,
          diferencias,
          fecha_creacion: nuevoBorrador?.fecha_creacion
        }
      }
    };
  }

  if (accion === "restaurar_fabrica") {
    const fabrica = VALORES_FABRICA_1334[pestana];
    if (!fabrica) {
      throw new ErrorDominio("No existen valores de fábrica para esta pestaña", 404);
    }

    const versionPub = await llamarFuncionFila("fn_version_publicada_numero", ["gestion_de_cambios", "1.3.3.4", pestana]);

    const diferencias = calcularDiff(versionPub?.instantanea, fabrica);

    await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

    await llamarProcedimientoFila("sp_version_registrar", [
      "gestion_de_cambios",
      "1.3.3.4",
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(fabrica),
      JSON.stringify(diferencias),
      "Restauración a valores de fábrica",
      null,
      userId,
    ], 3);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Valores de fábrica cargados en borrador", instantanea: fabrica, diferencias } };
  }

  if (accion === "restaurar_version") {
    if (!version_id_origen) {
      throw new ErrorDominio("version_id_origen es obligatorio");
    }

    const versionHistorica = await llamarFuncionFila("fn_version_contenido_de_pantalla", [version_id_origen, "gestion_de_cambios", "1.3.3.4"]);

    if (!versionHistorica?.instantanea) {
      throw new ErrorDominio("Versión histórica no encontrada", 404);
    }

    const versionPub = await llamarFuncionFila("fn_version_publicada_contenido", ["gestion_de_cambios", "1.3.3.4", pestana]);

    const diferencias = calcularDiff(versionPub?.instantanea, versionHistorica.instantanea);

    await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

    await llamarProcedimientoFila("sp_version_registrar", [
      "gestion_de_cambios",
      "1.3.3.4",
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(versionHistorica.instantanea),
      JSON.stringify(diferencias),
      `Restaurado desde v${versionHistorica.numero_version}`,
      null,
      userId,
    ], 3);

    return {
      httpStatus: 200,
      payload: {
        ok: true,
        mensaje: `Versión ${versionHistorica.numero_version} cargada en borrador`,
        instantanea: versionHistorica.instantanea,
        diferencias
      }
    };
  }

  throw new ErrorDominio("Acción no reconocida");
}

export async function publicarConfiguracionNotificacionesCalendario(idUsuario: number, body: any) {
  const { pestana, instantanea, motivo, impacto_resumen } = body;

  if (!pestana || !instantanea) {
    throw new ErrorDominio("Pestaña y contenido son obligatorios");
  }

  if (!motivo || motivo.trim().length < 5) {
    throw new ErrorDominio("El motivo de publicación es obligatorio (mínimo 5 caracteres)");
  }

  const userId = idUsuario;
  const recursoLock = `cambios:1.3.3.4:${pestana}`;

  // Validar bloqueo concurrente
  const bloqueoActual = await llamarFuncionFila("fn_edicion_usuario_y_expiracion", [recursoLock]);

  if (bloqueoActual && bloqueoActual.id_usuario !== userId) {
    throw new ErrorDominio("No puede publicar: la pestaña está bloqueada por otro usuario", 423);
  }

  // Obtener versión publicada actual
  const versionActual = await llamarFuncionFila("fn_version_publicada_resumen", ["gestion_de_cambios", "1.3.3.4", pestana]);

  const nuevoNumeroVersion = (versionActual?.numero_version || 0) + 1;
  const diferencias = calcularDiff(versionActual?.instantanea || VALORES_FABRICA_1334[pestana], instantanea);

  // Marcar anteriores como no publicadas
  await llamarProcedimiento("sp_version_retirar_publicada", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Insertar nueva versión publicada
  const nuevaVersion = await llamarProcedimientoFila("sp_version_registrar", [
    "gestion_de_cambios",
    "1.3.3.4",
    pestana,
    nuevoNumeroVersion,
    true,
    false,
    JSON.stringify(instantanea),
    JSON.stringify(diferencias),
    motivo.trim(),
    impacto_resumen || "Publicación de configuración",
    userId,
  ], 3);

  // Eliminar borrador
  await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Sincronización con tablas físicas compartidas
  if (pestana === "ventanas_mantenimiento" && Array.isArray(instantanea.ventanas)) {
    for (const v of instantanea.ventanas) {
      if (!v.codigo) continue;
      await llamarProcedimiento("sp_ventanas_mantenimiento_guardar", [
        v.codigo, v.nombre, v.descripcion || "", v.recurrencia || "semanal",
        JSON.stringify(v.dias_semana || []), JSON.stringify(v.regla_mensual || {}),
        v.hora_inicio, v.hora_fin, !!v.cruce_medianoche,
        v.fecha_vigencia_desde || null, v.fecha_vigencia_hasta || null,
        JSON.stringify(v.excepciones_fechas || []), v.alcance_tipo || "toda_la_organizacion",
        JSON.stringify(v.id_servicios || []), JSON.stringify(v.clases_ci || []),
        JSON.stringify(v.entornos || []), JSON.stringify(v.id_departamentos || []),
        JSON.stringify(v.tipos_cambio_permitidos || ["estandar", "normal"]),
        parseInt(v.capacidad_simultanea || 5, 10), parseInt(v.capacidad_acumulada || 20, 10),
        !!v.permite_interrupcion, !!v.permite_en_feriados,
        v.color || "#2563eb", !!v.activo
      ]);
    }
  } else if (pestana === "periodos_congelamiento" && Array.isArray(instantanea.periodos)) {
    for (const p of instantanea.periodos) {
      if (!p.nombre) continue;
      if (p.id && typeof p.id === "number") {
        await llamarProcedimiento("sp_periodos_congelamiento_actualizar", [
          p.nombre, p.motivo || "cierre_contable", p.descripcion || "",
          p.fecha_inicio, p.fecha_fin, !!p.recurrente_anual,
          p.mes_dia_inicio || null, p.mes_dia_fin || null, p.alcance_tipo || "toda_la_organizacion",
          JSON.stringify(p.id_servicios || []), JSON.stringify(p.id_ci || []), JSON.stringify(p.id_departamentos || []),
          p.severidad || "bloqueo_total", JSON.stringify(p.tipos_exentos || ["emergencia"]),
          parseInt(p.dias_aviso_anticipado || 7, 10), p.color || "#dc2626", !!p.activo, p.id
        ]);
      } else {
        await llamarProcedimiento("sp_periodos_congelamiento_crear_configuracion", [
          p.nombre, p.motivo || "cierre_contable", p.descripcion || "",
          p.fecha_inicio, p.fecha_fin, !!p.recurrente_anual,
          p.mes_dia_inicio || null, p.mes_dia_fin || null, p.alcance_tipo || "toda_la_organizacion",
          JSON.stringify(p.id_servicios || []), JSON.stringify(p.id_ci || []), JSON.stringify(p.id_departamentos || []),
          p.severidad || "bloqueo_total", JSON.stringify(p.tipos_exentos || ["emergencia"]),
          parseInt(p.dias_aviso_anticipado || 7, 10), p.color || "#dc2626", !!p.activo
        ]);
      }
    }
  } else if (pestana === "feriados" && Array.isArray(instantanea.feriados)) {
    for (const f of instantanea.feriados) {
      if (!f.nombre || !f.fecha_inicio) continue;
      if (f.id && typeof f.id === "number") {
        await llamarProcedimiento("sp_calendario_feriados_actualizar", [f.fecha_inicio, f.fecha_fin || f.fecha_inicio, f.nombre, f.tipo || "nacional", f.alcance || "toda_la_organizacion", !!f.recurrente_anual, !!f.activo, f.id]);
      } else {
        await llamarProcedimiento("sp_calendario_feriados_crear", [f.fecha_inicio, f.fecha_fin || f.fecha_inicio, f.nombre, f.tipo || "nacional", f.alcance || "toda_la_organizacion", !!f.recurrente_anual, !!f.activo]);
      }
    }
  }

  // Liberar bloqueo concurrente
  await llamarProcedimiento("sp_edicion_liberar", [recursoLock]);

  return {
    ok: true,
    mensaje: `Versión ${nuevoNumeroVersion} publicada exitosamente`,
    version: nuevaVersion,
    diferencias
  };
}

export async function descartarBorradorNotificacionesCalendario(idUsuario: number, pestana: string) {
  if (!pestana) {
    throw new ErrorDominio("La pestaña es obligatoria");
  }

  const userId = idUsuario;
  const recursoLock = `cambios:1.3.3.4:${pestana}`;

  // Eliminar borrador
  await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.4", pestana]);

  // Liberar bloqueo
  await llamarProcedimiento("sp_edicion_liberar_propia", [recursoLock, userId]);

  return { ok: true, mensaje: "Borrador descartado y bloqueo liberado" };
}
