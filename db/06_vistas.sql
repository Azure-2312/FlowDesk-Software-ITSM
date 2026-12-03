-- ============================================================================
-- 06 · VISTAS
-- ----------------------------------------------------------------------------
-- Vistas de consulta. Requiere 01.
--
-- Generado desde la base en producción el 03/12/2026.
-- ============================================================================

BEGIN;

CREATE OR REPLACE VIEW public.vista_ticket AS
 SELECT t.id_ticket,
    t.codigo_ticket,
    t.titulo,
    t.descripcion,
    t.id_tipo_ticket,
    t.id_categoria,
    t.id_impacto,
    t.id_urgencia,
    t.id_prioridad,
    t.id_estado,
    t.id_motivo_espera,
    t.id_usuario_solicitante,
    t.id_usuario_asignado,
    t.solucion_aplicada,
    t.motivo_cancelacion,
    t.fecha_limite_sla,
    t.fecha_primera_respuesta,
    t.fecha_resolucion,
    t.fecha_cierre,
    t.sla_cumplido,
    t.usuario_creacion,
    t.fecha_creacion,
    t.usuario_modificacion,
    t.fecha_modificacion,
    t.estado_registro,
    t.id_servicio,
    t.id_departamento,
    t.canal_comunicacion,
    t.categoria_resolucion,
    t.calificacion_csat,
    t.comentario_csat,
    t.fecha_csat,
    t.tiempo_pausado_minutos,
    t.fecha_ultima_pausa,
    t.campos_adicionales,
    t.id_ci,
    t.fecha_reapertura,
    t.motivo_reapertura,
    t.conteo_reaperturas,
    t.id_departamento_empresa,
    t.fecha_limite_respuesta_sla,
    ti.id_problema,
    COALESCE(ti.es_incidente_mayor, false) AS es_incidente_mayor,
    COALESCE(ts.estado_aprobacion, 'NO_APLICA'::character varying) AS estado_aprobacion,
    ts.id_paso_actual
   FROM ticket t
     LEFT JOIN ticket_incidente ti ON ti.id_ticket = t.id_ticket
     LEFT JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket;

COMMIT;
