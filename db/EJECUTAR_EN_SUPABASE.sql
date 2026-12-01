-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 18_rutinas_servicios, 19_rutinas_conocimiento.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/18_rutinas_servicios.sql  ####################
-- ============================================================================
-- 18 · RUTINAS DE SERVICIOS, CATEGORÍAS, SLA Y SUPERVISIÓN
-- ----------------------------------------------------------------------------
-- El código ya no lleva consultas de estos módulos: lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). Los permisos por perfil y las validaciones de
-- datos siguen en la aplicación.
--
-- Requiere 17 (nombres en español de los pasos). Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE c TEXT;
BEGIN
  FOREACH c IN ARRAY ARRAY['respuesta', 'resolucion'] LOOP
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = 'categoria_ticket' AND column_name = 'sla_default_' || c) THEN
      EXECUTE format('ALTER TABLE categoria_ticket RENAME COLUMN %I TO %I', 'sla_default_' || c, 'sla_predeterminado_' || c);
    END IF;
  END LOOP;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_servicio_detalle, fn_servicio_listar, fn_servicio_fila, fn_servicio_pasos, fn_servicio_perfiles,
  fn_servicio_audiencias, fn_servicio_siguiente_numero, fn_departamento_ti_activo, fn_categoria_activa,
  fn_categoria_fila, fn_categoria_detalle, fn_categoria_servicios, fn_categoria_por_codigo, fn_categoria_por_nombre,
  fn_categoria_dependencias, fn_sla_prioridades, fn_sla_motivos_espera, fn_sla_objetivos_problema,
  fn_matriz_prioridades, fn_matriz_celdas, fn_supervision_indicadores, fn_supervision_tecnicos,
  fn_supervision_alertas, fn_supervision_escalamientos, fn_supervision_incumplidos_por_servicio,
  fn_supervision_incumplidos_por_tecnico, fn_supervision_incumplidos_total, fn_supervision_productividad,
  fn_supervision_aprobaciones_tecnicas, fn_supervision_cambios_programables, fn_supervision_recursos,
  fn_supervision_recurso, fn_supervision_problemas, fn_supervision_alcanza_problema, sp_auditoria_registrar,
  sp_configuracion_guardar, sp_servicio_guardar_flujo, sp_servicio_guardar_perfiles, sp_servicio_crear,
  sp_servicio_actualizar, sp_servicio_asignar_categoria, sp_categoria_cambiar_estado, sp_categoria_actualizar,
  sp_categoria_eliminar, sp_sla_guardar_objetivos, sp_matriz_guardar_celdas, sp_equipo_recurso_crear,
  sp_equipo_recurso_eliminar, sp_supervision_asignar_problema;

-- ---------------------------------------------------------------------------
-- 1. Catálogo de servicios
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_servicio_detalle(p_id_servicio INT)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying,
               tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying,
               descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer,
               sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb,
               id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text,
               fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE s.id_servicio = p_id_servicio;
$$;

CREATE FUNCTION fn_servicio_listar(p_estado VARCHAR, p_id_tipo INT, p_id_categoria INT, p_sin_categoria BOOLEAN, p_buscar VARCHAR)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying,
               tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying,
               descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer,
               sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb,
               id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text,
               fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE CASE p_estado WHEN 'inactivos' THEN s.estado_registro = false WHEN 'todos' THEN true ELSE s.estado_registro = true END
     AND (p_id_tipo IS NULL OR s.id_tipo_ticket = p_id_tipo)
     AND (NOT p_sin_categoria OR s.id_categoria IS NULL)
     AND (p_id_categoria IS NULL OR s.id_categoria = p_id_categoria)
     AND (p_buscar IS NULL OR s.nombre ILIKE p_buscar OR s.codigo_servicio ILIKE p_buscar OR s.descripcion_comercial ILIKE p_buscar)
   ORDER BY s.id_tipo_ticket ASC, s.id_servicio ASC;
$$;

CREATE FUNCTION fn_servicio_fila(p_id_servicio INT)
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio;
$$;

CREATE FUNCTION fn_servicio_pasos(p_id_servicio INT)
RETURNS TABLE (id_paso integer, id_servicio integer, orden smallint, codigo_paso character varying, nombre_paso character varying,
               rol_ejecutor character varying, es_compuerta_aprobacion boolean, pausa_sla boolean, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT p.id_paso, p.id_servicio, p.orden, p.codigo_paso, p.nombre_paso, p.rol_ejecutor,
         p.es_compuerta_aprobacion, p.pausa_sla, p.estado_registro
    FROM servicio_flujo_paso p
   WHERE p.estado_registro = true AND (p_id_servicio IS NULL OR p.id_servicio = p_id_servicio)
   ORDER BY p.id_servicio, p.orden ASC;
$$;

CREATE FUNCTION fn_servicio_perfiles(p_id_servicio INT)
RETURNS TABLE (id_perfil integer)
LANGUAGE sql STABLE AS $$
  SELECT sp.id_perfil FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = p_id_servicio ORDER BY sp.id_perfil;
$$;

CREATE FUNCTION fn_servicio_audiencias(p_ids_servicios INT[])
RETURNS TABLE (id_servicio integer, perfiles_habilitados integer[])
LANGUAGE sql STABLE AS $$
  SELECT sp.id_servicio, array_agg(sp.id_perfil ORDER BY sp.id_perfil)::int[] AS perfiles_habilitados
    FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = ANY (p_ids_servicios) GROUP BY sp.id_servicio;
$$;

CREATE FUNCTION fn_servicio_siguiente_numero(p_id_tipo INT, p_id_categoria INT, p_id_servicio_excluir INT)
RETURNS TABLE (siguiente integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(MAX(substring(s.codigo_servicio from '([0-9]+)$')::int), 0) + 1 AS siguiente
    FROM servicio_catalogo s
   WHERE s.id_tipo_ticket = p_id_tipo
     AND s.id_categoria IS NOT DISTINCT FROM p_id_categoria
     AND (p_id_servicio_excluir IS NULL OR s.id_servicio <> p_id_servicio_excluir)
     AND s.codigo_servicio ~ '[0-9]+$';
$$;

CREATE FUNCTION fn_departamento_ti_activo(p_id_departamento INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d WHERE d.id_departamento = p_id_departamento AND d.estado_registro = true) AS existe;
$$;

-- ---------------------------------------------------------------------------
-- 2. Categorías
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_categoria_activa(p_id_categoria INT)
RETURNS TABLE (id_tipo_ticket integer, codigo_corto character varying, sla_predeterminado_respuesta integer,
               sla_predeterminado_resolucion integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_tipo_ticket, c.codigo_corto, c.sla_predeterminado_respuesta, c.sla_predeterminado_resolucion
    FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true;
$$;

CREATE FUNCTION fn_categoria_fila(p_id_categoria INT)
RETURNS SETOF categoria_ticket
LANGUAGE sql STABLE AS $$
  SELECT c.* FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria;
$$;

CREATE FUNCTION fn_categoria_detalle(p_id_categoria INT)
RETURNS TABLE (id_categoria integer, id_tipo_ticket integer, nombre character varying, descripcion character varying,
               estado_registro boolean, id_padre integer, codigo_corto character varying, sla_predeterminado_respuesta integer,
               sla_predeterminado_resolucion integer, tipo_nombre character varying, tipo_codigo character varying,
               categoria_padre_nombre character varying, total_servicios integer, total_tickets integer)
LANGUAGE sql STABLE AS $$
  SELECT c.*, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo, cp.nombre AS categoria_padre_nombre,
         COUNT(DISTINCT s.id_servicio)::int AS total_servicios,
         COUNT(DISTINCT t.id_ticket)::int AS total_tickets
    FROM categoria_ticket c
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = c.id_tipo_ticket
    LEFT JOIN categoria_ticket cp ON cp.id_categoria = c.id_padre
    LEFT JOIN servicio_catalogo s ON s.id_categoria = c.id_categoria
    LEFT JOIN ticket t ON t.id_categoria = c.id_categoria
   WHERE c.id_categoria = p_id_categoria
   GROUP BY c.id_categoria, tt.nombre, tt.codigo, cp.nombre;
$$;

CREATE FUNCTION fn_categoria_servicios(p_id_categoria INT)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, nombre character varying, entregable text,
               sla_horas_resolucion integer, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT s.id_servicio, s.codigo_servicio, s.nombre, s.entregable, s.sla_horas_resolucion, s.estado_registro
    FROM servicio_catalogo s WHERE s.id_categoria = p_id_categoria ORDER BY s.nombre ASC;
$$;

CREATE FUNCTION fn_categoria_por_codigo(p_id_tipo INT, p_codigo VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND c.codigo_corto = p_codigo AND c.id_categoria <> p_id_excluir;
$$;

CREATE FUNCTION fn_categoria_por_nombre(p_id_tipo INT, p_nombre VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND LOWER(c.nombre) = LOWER(p_nombre) AND c.id_categoria <> p_id_excluir;
$$;

CREATE FUNCTION fn_categoria_dependencias(p_id_categoria INT)
RETURNS TABLE (servicios integer, tickets integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*)::int FROM servicio_catalogo s WHERE s.id_categoria = p_id_categoria) AS servicios,
         (SELECT COUNT(*)::int FROM ticket t WHERE t.id_categoria = p_id_categoria) AS tickets;
$$;

-- ---------------------------------------------------------------------------
-- 3. Objetivos de SLA y matriz de prioridad
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_sla_prioridades()
RETURNS TABLE (id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, tiempo_primera_respuesta_hrs integer,
               tiempo_resolucion_horas integer, color character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, codigo, nombre, nivel, tiempo_primera_respuesta_hrs, tiempo_resolucion_horas, color, estado_registro
    FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_sla_motivos_espera()
RETURNS TABLE (id_motivo_espera integer, nombre character varying, descripcion character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT id_motivo_espera, nombre, descripcion, estado_registro FROM motivo_espera_ticket
   WHERE estado_registro = true ORDER BY id_motivo_espera ASC;
$$;

CREATE FUNCTION fn_sla_objetivos_problema()
RETURNS TABLE (id_objetivo integer, id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, primera_respuesta_horas integer, diagnostico_horas integer,
               resolucion_total_horas integer, descripcion_operativa text)
LANGUAGE sql STABLE AS $$
  SELECT pot.id_objetivo, pot.id_prioridad, pt.codigo AS prioridad_codigo, pt.nombre AS prioridad_nombre, pt.color AS prioridad_color,
         pot.primera_respuesta_horas, pot.diagnostico_horas, pot.resolucion_total_horas, pot.descripcion_operativa
    FROM problema_objetivo_tiempo pot
    JOIN prioridad_ticket pt ON pt.id_prioridad = pot.id_prioridad
   ORDER BY pt.nivel ASC;
$$;

CREATE FUNCTION fn_matriz_prioridades()
RETURNS TABLE (id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, color character varying,
               tiempo_resolucion_horas integer)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, codigo, nombre, nivel, color, tiempo_resolucion_horas FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_matriz_celdas(p_entidad VARCHAR)
RETURNS SETOF matriz_prioridad_institucional
LANGUAGE sql STABLE AS $$
  SELECT m.* FROM matriz_prioridad_institucional m WHERE m.entidad = p_entidad ORDER BY m.nivel_impacto DESC, m.nivel_urgencia DESC;
$$;

-- ---------------------------------------------------------------------------
-- 4. Supervisión
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_supervision_indicadores(p_id_supervisor INT)
RETURNS TABLE (abiertos integer, sin_asignar integer, vencidos integer, por_vencer integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)) AND t.id_usuario_asignado IS NULL AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')))::int AS sin_asignar,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
                            AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) BETWEEN now() AND now() + interval '4 hours')::int AS por_vencer,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM ticket t
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true);
$$;

CREATE FUNCTION fn_supervision_tecnicos(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, nombre text, asignados_abiertos integer, vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         COUNT(t.id_ticket) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS asignados_abiertos,
         COUNT(t.id_ticket) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM usuario u
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario AND t.estado_registro = true
   WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY asignados_abiertos DESC;
$$;

CREATE FUNCTION fn_supervision_alertas(p_id_supervisor INT)
RETURNS TABLE (incidentes_mayores integer, p1p2_sin_asignar integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*)::int FROM incidente_mayor im
           WHERE im.estado IN ('ABIERTO', 'MITIGADO') AND im.estado_registro = true) AS incidentes_mayores,
         (SELECT COUNT(*)::int FROM ticket t
           WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
             AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND t.id_usuario_asignado IS NULL AND t.id_prioridad IN (1, 2)) AS p1p2_sin_asignar;
$$;

CREATE FUNCTION fn_supervision_escalamientos(p_id_supervisor INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, id_estado integer,
               estado_nombre character varying, id_prioridad integer, prioridad_nombre character varying, fecha_limite_sla timestamp with time zone,
               riesgo text, asignado_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_estado, et.nombre AS estado_nombre,
         t.id_prioridad, pt.nombre AS prioridad_nombre,
         (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) AS fecha_limite_sla,
         CASE WHEN (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now() THEN 'VENCIDO' ELSE 'EN_RIESGO' END AS riesgo,
         CONCAT(ua.nombres, ' ', ua.apellido_paterno) AS asignado_nombre
    FROM ticket t
    LEFT JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = t.id_prioridad
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
     AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) <= now() + interval '4 hours'
   ORDER BY fecha_limite_sla ASC;
$$;

CREATE FUNCTION fn_supervision_incumplidos_por_servicio(p_id_supervisor INT)
RETURNS TABLE (servicio character varying, vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(s.nombre, 'Sin servicio') AS servicio, COUNT(*)::int AS vencidos
    FROM ticket t
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))
   GROUP BY s.nombre
   ORDER BY vencidos DESC;
$$;

CREATE FUNCTION fn_supervision_incumplidos_por_tecnico(p_id_supervisor INT)
RETURNS TABLE (tecnico text, vencidos integer, aun_abiertos integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(CONCAT(u.nombres, ' ', u.apellido_paterno), 'Sin asignar') AS tecnico,
         COUNT(*)::int AS vencidos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS aun_abiertos
    FROM ticket t
    LEFT JOIN usuario u ON u.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY vencidos DESC;
$$;

CREATE FUNCTION fn_supervision_incumplidos_total(p_id_supervisor INT)
RETURNS TABLE (vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS vencidos FROM ticket t
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()));
$$;

CREATE FUNCTION fn_supervision_productividad(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, tecnico text, resueltos integer, horas_promedio numeric, csat_promedio numeric,
               sla_incumplidos integer)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico,
         COUNT(t.id_ticket) FILTER (WHERE t.fecha_resolucion IS NOT NULL)::int AS resueltos,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600)::numeric, 1) AS horas_promedio,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio,
         COUNT(t.id_ticket) FILTER (WHERE t.sla_cumplido = false)::int AS sla_incumplidos
    FROM usuario u
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario AND t.estado_registro = true
   WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY resueltos DESC;
$$;

CREATE FUNCTION fn_supervision_aprobaciones_tecnicas(p_id_supervisor INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               justificacion text, solicitante_nombre text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado, c.ventana_inicio, c.ventana_fin, c.justificacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre, c.fecha_creacion
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AND c.id_estado = 2
     AND NOT (COALESCE(c.campos_adicionales, '{}'::jsonb) ? 'aprobacion_tecnica')
   ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_supervision_cambios_programables(p_id_supervisor INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               solicitante_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 3 THEN 'Aprobado' WHEN 4 THEN 'En Planificación' ELSE 'Programado' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AND c.id_estado IN (3, 4)
   ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_supervision_recursos(p_id_supervisor INT, p_tipo VARCHAR)
RETURNS TABLE (id_recurso integer, tipo character varying, nombre character varying, contenido jsonb, fecha_creacion timestamp with time zone,
               creador_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recurso, r.tipo, r.nombre, r.contenido, r.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS creador_nombre
    FROM equipo_recurso_compartido r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario_creacion
   WHERE r.estado_registro = true
     AND (r.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) OR r.id_departamento IS NULL)
     AND (p_tipo IS NULL OR r.tipo = p_tipo)
   ORDER BY r.tipo, r.nombre;
$$;

CREATE FUNCTION fn_supervision_recurso(p_id_recurso INT)
RETURNS TABLE (id_recurso integer, tipo character varying, nombre character varying, contenido jsonb, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recurso, r.tipo, r.nombre, r.contenido, r.fecha_creacion FROM equipo_recurso_compartido r WHERE r.id_recurso = p_id_recurso;
$$;

CREATE FUNCTION fn_supervision_problemas(p_id_supervisor INT)
RETURNS TABLE (id_problema integer, codigo_problema character varying, titulo character varying, id_estado integer,
               prioridad_nombre character varying, fecha_creacion timestamp with time zone, asignado_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.id_estado, pt.nombre AS prioridad_nombre, p.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS asignado_nombre
    FROM problema p
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
    LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
   WHERE p.estado_registro = true AND p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
   ORDER BY (p.id_usuario_asignado IS NULL) DESC, p.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_supervision_alcanza_problema(p_id_problema INT, p_id_supervisor INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM problema p
          WHERE p.id_problema = p_id_problema AND p.estado_registro = true AND p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AS existe;
$$;

-- ---------------------------------------------------------------------------
-- 5. Escritura
-- ---------------------------------------------------------------------------

-- Generales: los usan varios módulos.
CREATE PROCEDURE sp_auditoria_registrar(p_id_usuario INT, p_modulo VARCHAR, p_accion VARCHAR, p_descripcion TEXT, p_detalles JSONB, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO log_auditoria_sistema (id_usuario, modulo, accion, descripcion, detalles, direccion_ip)
  VALUES (p_id_usuario, p_modulo, p_accion, p_descripcion, p_detalles, p_ip);
END $$;

-- Si no se indica usuario, conserva el último que la modificó.
CREATE PROCEDURE sp_configuracion_guardar(p_clave VARCHAR, p_categoria VARCHAR, p_descripcion VARCHAR, p_valor JSONB, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO configuracion_sistema AS c (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES (p_clave, p_categoria, p_descripcion, p_valor, p_id_usuario, now())
  ON CONFLICT (clave) DO UPDATE
     SET valor = EXCLUDED.valor,
         usuario_modificacion = COALESCE(EXCLUDED.usuario_modificacion, c.usuario_modificacion),
         fecha_modificacion = now();
END $$;

-- Reemplaza todos los pasos del servicio: si uno falla, quedan los anteriores.
CREATE PROCEDURE sp_servicio_guardar_flujo(p_id_servicio INT, p_pasos JSONB)
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM servicio_flujo_paso WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_flujo_paso (id_servicio, orden, codigo_paso, nombre_paso, rol_ejecutor, es_compuerta_aprobacion, pausa_sla, estado_registro)
  SELECT p_id_servicio, x.orden, x.codigo_paso, x.nombre_paso, x.rol_ejecutor, x.es_compuerta_aprobacion, x.pausa_sla, true
    FROM jsonb_to_recordset(p_pasos) AS x(orden SMALLINT, codigo_paso VARCHAR, nombre_paso VARCHAR, rol_ejecutor VARCHAR,
         es_compuerta_aprobacion BOOLEAN, pausa_sla BOOLEAN)
   ORDER BY x.orden;
END $$;

CREATE PROCEDURE sp_servicio_guardar_perfiles(p_id_servicio INT, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM servicio_catalogo_perfiles WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_catalogo_perfiles (id_servicio, id_perfil)
  SELECT DISTINCT p_id_servicio, x FROM unnest(p_perfiles) AS x;
END $$;

-- Crea el servicio con su audiencia y sus pasos (los estándar si p_pasos es NULL).
CREATE PROCEDURE sp_servicio_crear(
  p_codigo VARCHAR, p_id_tipo INT, p_id_categoria INT, p_nombre VARCHAR, p_descripcion TEXT, p_entregable TEXT,
  p_requiere_aprobacion BOOLEAN, p_sla_resolucion INT, p_sla_respuesta INT, p_costo NUMERIC, p_icono VARCHAR,
  p_esquema JSONB, p_id_departamento_resolutor INT, p_reglas_escalamiento JSONB, p_perfiles INT[], p_pasos JSONB,
  OUT id_servicio INT)
LANGUAGE plpgsql AS $$
DECLARE v_pasos JSONB := p_pasos;
BEGIN
  INSERT INTO servicio_catalogo AS s
    (codigo_servicio, id_tipo_ticket, id_categoria, nombre, descripcion_comercial, entregable, requiere_aprobacion,
     sla_horas_resolucion, sla_horas_respuesta, costo_referencial, icono, estado_registro,
     esquema_formulario, id_departamento_resolutor, reglas_escalamiento)
  VALUES (p_codigo, p_id_tipo, p_id_categoria, p_nombre, p_descripcion, p_entregable, p_requiere_aprobacion,
          p_sla_resolucion, p_sla_respuesta, p_costo, p_icono, true,
          p_esquema, p_id_departamento_resolutor, p_reglas_escalamiento)
  RETURNING s.id_servicio INTO sp_servicio_crear.id_servicio;

  CALL sp_servicio_guardar_perfiles(sp_servicio_crear.id_servicio, p_perfiles);

  IF v_pasos IS NULL THEN
    -- Pasos estándar ITIL 4; la aprobación solo si el servicio la exige.
    SELECT jsonb_agg(jsonb_build_object('orden', n, 'codigo_paso', cod, 'nombre_paso', nom, 'rol_ejecutor', rol,
                                        'es_compuerta_aprobacion', compuerta, 'pausa_sla', compuerta))
      INTO v_pasos
      FROM (SELECT row_number() OVER (ORDER BY o) AS n, cod, nom, rol, compuerta
              FROM (VALUES (1, 'SOLICITADO', 'Registro de solicitud o reporte con detalle', 'SOLICITANTE', false),
                           (2, 'PENDIENTE_APROBACION', 'Aprobación formal de Jefatura de Área', 'JEFE_APROBADOR', true),
                           (3, 'ATENCION_TECNICA', 'Diagnóstico y ejecución técnica del servicio', 'SOPORTE_N2', false),
                           (4, 'VERIFICACION_ENTREGA', 'Confirmación de conformidad por el usuario', 'SOLICITANTE', false)
                   ) AS v(o, cod, nom, rol, compuerta)
             WHERE o <> 2 OR p_requiere_aprobacion) e;
  END IF;
  CALL sp_servicio_guardar_flujo(sp_servicio_crear.id_servicio, v_pasos);
END $$;

-- p_perfiles NULL: no cambia la audiencia.
CREATE PROCEDURE sp_servicio_actualizar(
  p_id_servicio INT, p_nombre VARCHAR, p_descripcion TEXT, p_entregable TEXT, p_requiere_aprobacion BOOLEAN,
  p_sla_resolucion INT, p_sla_respuesta INT, p_costo NUMERIC, p_id_categoria INT, p_id_tipo INT, p_codigo VARCHAR,
  p_estado BOOLEAN, p_motivo_inactivacion TEXT, p_fecha_inactivacion TIMESTAMPTZ, p_usuario_inactivacion INT,
  p_esquema JSONB, p_id_departamento_resolutor INT, p_reglas_escalamiento JSONB, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE servicio_catalogo
     SET nombre = p_nombre, descripcion_comercial = p_descripcion, entregable = p_entregable,
         requiere_aprobacion = p_requiere_aprobacion, sla_horas_resolucion = p_sla_resolucion,
         sla_horas_respuesta = p_sla_respuesta, costo_referencial = p_costo, id_categoria = p_id_categoria,
         id_tipo_ticket = p_id_tipo, codigo_servicio = p_codigo, estado_registro = p_estado,
         motivo_inactivacion = p_motivo_inactivacion, fecha_inactivacion = p_fecha_inactivacion,
         usuario_inactivacion = p_usuario_inactivacion, esquema_formulario = p_esquema,
         id_departamento_resolutor = p_id_departamento_resolutor, reglas_escalamiento = p_reglas_escalamiento
   WHERE id_servicio = p_id_servicio;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_servicio_guardar_perfiles(p_id_servicio, p_perfiles);
  END IF;
END $$;

CREATE PROCEDURE sp_servicio_asignar_categoria(p_id_categoria INT, p_ids_servicios INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE servicio_catalogo SET id_categoria = p_id_categoria WHERE id_servicio = ANY (p_ids_servicios);
END $$;

CREATE PROCEDURE sp_categoria_cambiar_estado(p_id_categoria INT, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE categoria_ticket SET estado_registro = p_estado WHERE id_categoria = p_id_categoria;
END $$;

CREATE PROCEDURE sp_categoria_actualizar(
  p_id_categoria INT, p_nombre VARCHAR, p_codigo VARCHAR, p_descripcion VARCHAR, p_id_tipo INT,
  p_sla_respuesta INT, p_sla_resolucion INT, p_id_padre INT, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE categoria_ticket
     SET nombre = p_nombre, codigo_corto = p_codigo, descripcion = p_descripcion, id_tipo_ticket = p_id_tipo,
         sla_predeterminado_respuesta = p_sla_respuesta, sla_predeterminado_resolucion = p_sla_resolucion,
         id_padre = p_id_padre, estado_registro = p_estado
   WHERE id_categoria = p_id_categoria;
END $$;

CREATE PROCEDURE sp_categoria_eliminar(p_id_categoria INT)
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM categoria_ticket WHERE id_categoria = p_id_categoria;
END $$;

-- Guarda en una sola operación los tiempos por prioridad, los de problemas y la política.
CREATE PROCEDURE sp_sla_guardar_objetivos(p_prioridades JSONB, p_objetivos JSONB, p_politica JSONB)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE prioridad_ticket pt
     SET tiempo_primera_respuesta_hrs = x.respuesta, tiempo_resolucion_horas = x.resolucion
    FROM jsonb_to_recordset(p_prioridades) AS x(id_prioridad INT, respuesta INT, resolucion INT)
   WHERE pt.id_prioridad = x.id_prioridad;

  UPDATE problema_objetivo_tiempo o
     SET primera_respuesta_horas = x.respuesta, diagnostico_horas = x.diagnostico,
         resolucion_total_horas = x.resolucion, fecha_modificacion = now()
    FROM jsonb_to_recordset(p_objetivos) AS x(id_prioridad INT, respuesta INT, diagnostico INT, resolucion INT)
   WHERE o.id_prioridad = x.id_prioridad;

  CALL sp_configuracion_guardar('politica_sla_global', 'servicios',
       'Política institucional y objetivos de Acuerdos de Nivel de Servicio (SLA)', p_politica, NULL);
END $$;

CREATE PROCEDURE sp_matriz_guardar_celdas(p_entidad VARCHAR, p_celdas JSONB)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO matriz_prioridad_institucional (entidad, nivel_impacto, nivel_urgencia, id_prioridad, fecha_modificacion)
  -- Si una celda viene repetida, vale la última.
  SELECT DISTINCT ON (1, 2, 3) p_entidad, (x.c->>'nivel_impacto')::int, (x.c->>'nivel_urgencia')::int, (x.c->>'id_prioridad')::int, now()
    FROM jsonb_array_elements(p_celdas) WITH ORDINALITY AS x(c, n)
   ORDER BY 1, 2, 3, x.n DESC
  ON CONFLICT (entidad, nivel_impacto, nivel_urgencia) DO UPDATE
     SET id_prioridad = EXCLUDED.id_prioridad, fecha_modificacion = now();
END $$;

CREATE PROCEDURE sp_equipo_recurso_crear(p_tipo VARCHAR, p_nombre VARCHAR, p_contenido JSONB, p_id_departamento INT, p_id_usuario INT, OUT id_recurso INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO equipo_recurso_compartido AS r (tipo, nombre, contenido, id_departamento, id_usuario_creacion)
  VALUES (p_tipo, p_nombre, p_contenido, p_id_departamento, p_id_usuario)
  RETURNING r.id_recurso INTO sp_equipo_recurso_crear.id_recurso;
END $$;

-- id_recurso vuelve NULL si no existía o ya estaba eliminado.
CREATE PROCEDURE sp_equipo_recurso_eliminar(p_id_recurso INT, OUT id_recurso INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE equipo_recurso_compartido AS r SET estado_registro = false
   WHERE r.id_recurso = p_id_recurso AND r.estado_registro = true
  RETURNING r.id_recurso INTO sp_equipo_recurso_eliminar.id_recurso;
END $$;

CREATE PROCEDURE sp_supervision_asignar_problema(p_id_problema INT, p_id_asignado INT, p_id_usuario INT,
  OUT id_problema INT, OUT codigo_problema VARCHAR, OUT id_usuario_asignado INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE problema AS p
     SET id_usuario_asignado = p_id_asignado, usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE p.id_problema = p_id_problema
  RETURNING p.id_problema, p.codigo_problema, p.id_usuario_asignado
       INTO sp_supervision_asignar_problema.id_problema, sp_supervision_asignar_problema.codigo_problema,
            sp_supervision_asignar_problema.id_usuario_asignado;
END $$;

-- ---------------------------------------------------------------------------
-- 6. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_servicio_detalle', 'fn_servicio_listar', 'fn_servicio_fila', 'fn_servicio_pasos', 'fn_servicio_perfiles',
                'fn_servicio_audiencias', 'fn_servicio_siguiente_numero', 'fn_departamento_ti_activo', 'fn_categoria_activa',
                'fn_categoria_fila', 'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_categoria_por_codigo',
                'fn_categoria_por_nombre', 'fn_categoria_dependencias', 'fn_sla_prioridades', 'fn_sla_motivos_espera',
                'fn_sla_objetivos_problema', 'fn_matriz_prioridades', 'fn_matriz_celdas', 'fn_supervision_indicadores',
                'fn_supervision_tecnicos', 'fn_supervision_alertas', 'fn_supervision_escalamientos', 'fn_supervision_incumplidos_por_servicio',
                'fn_supervision_incumplidos_por_tecnico', 'fn_supervision_incumplidos_total', 'fn_supervision_productividad',
                'fn_supervision_aprobaciones_tecnicas', 'fn_supervision_cambios_programables', 'fn_supervision_recursos',
                'fn_supervision_recurso', 'fn_supervision_problemas', 'fn_supervision_alcanza_problema', 'sp_auditoria_registrar',
                'sp_configuracion_guardar', 'sp_servicio_guardar_flujo', 'sp_servicio_guardar_perfiles', 'sp_servicio_crear',
                'sp_servicio_actualizar', 'sp_servicio_asignar_categoria', 'sp_categoria_cambiar_estado', 'sp_categoria_actualizar',
                'sp_categoria_eliminar', 'sp_sla_guardar_objetivos', 'sp_matriz_guardar_celdas', 'sp_equipo_recurso_crear',
                'sp_equipo_recurso_eliminar', 'sp_supervision_asignar_problema']))
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.firma);
    FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.firma, rol);
      END IF;
    END LOOP;
  END LOOP;
END $$;



-- ####################  db/19_rutinas_conocimiento.sql  ####################
-- ============================================================================
-- 19 · RUTINAS DE LA BASE DE CONOCIMIENTO
-- ----------------------------------------------------------------------------
-- El código ya no lleva consultas de este módulo: lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). Los permisos por perfil y las validaciones de
-- datos siguen en la aplicación.
--
-- Requiere 18. Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos y relaciones se conservan.
--    Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.articulo_conocimiento_feedback') IS NOT NULL AND to_regclass('public.articulo_conocimiento_valoracion') IS NULL THEN
    ALTER TABLE articulo_conocimiento_feedback RENAME TO articulo_conocimiento_valoracion;
    ALTER TABLE articulo_conocimiento_valoracion RENAME COLUMN id_feedback TO id_valoracion;
  END IF;
  FOR r IN SELECT c.conname, c.conrelid::regclass::text AS tabla FROM pg_constraint c
            WHERE c.connamespace = 'public'::regnamespace AND c.conname LIKE 'articulo\_conocimiento\_feedback%'
  LOOP
    EXECUTE format('ALTER TABLE %s RENAME CONSTRAINT %I TO %I', r.tabla, r.conname,
                   replace(replace(r.conname, 'conocimiento_feedback', 'conocimiento_valoracion'), 'id_feedback', 'id_valoracion'));
  END LOOP;
  FOR r IN SELECT c.relname, c.relkind FROM pg_class c
            WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('i', 'S') AND c.relname LIKE '%conocimiento\_feedback%'
  LOOP
    EXECUTE format('ALTER %s public.%I RENAME TO %I', CASE r.relkind WHEN 'S' THEN 'SEQUENCE' ELSE 'INDEX' END, r.relname,
                   replace(replace(r.relname, 'conocimiento_feedback', 'conocimiento_valoracion'), 'id_feedback', 'id_valoracion'));
  END LOOP;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_articulo_listar, fn_articulo_acceso, fn_articulo_detalle, fn_articulo_fila, fn_articulo_resumen,
  fn_articulo_listar_todos, fn_articulo_completo, fn_articulo_historial, fn_articulo_versiones,
  fn_articulo_valoraciones, fn_articulo_tickets_vinculados, fn_categoria_conocimiento_listar,
  fn_categoria_articulos_activos, fn_perfil_listar_activos, sp_articulo_crear, sp_articulo_sumar_visita,
  sp_articulo_valorar, sp_articulo_actualizar, sp_articulo_cambiar_estado, sp_articulo_aprobar,
  sp_articulo_publicar, sp_categoria_conocimiento_crear, sp_categoria_conocimiento_actualizar;

-- ---------------------------------------------------------------------------
-- 1. Artículos
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_articulo_listar(p_vista VARCHAR, p_id_usuario INT, p_id_perfil INT, p_id_categoria INT, p_buscar VARCHAR)
RETURNS TABLE (id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text,
               id_categoria integer, categoria_nombre character varying, id_problema_origen integer, estado_editorial character varying,
               id_autor integer, autor_nombre text, visitas integer, utilidad_positiva integer, utilidad_negativa integer,
               fecha_publicacion timestamp with time zone, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.contenido_markdown, a.id_categoria, cat.nombre AS categoria_nombre,
         a.id_problema_origen, a.estado_editorial, a.id_autor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS autor_nombre,
         a.visitas, a.utilidad_positiva, a.utilidad_negativa, a.fecha_publicacion, a.fecha_creacion
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario u ON u.id_usuario = a.id_autor
   WHERE a.estado_registro = true
     AND CASE p_vista
           WHEN 'mis_articulos' THEN a.id_autor = p_id_usuario
           WHEN 'revisiones' THEN a.estado_editorial = 'EN_REVISION'
           WHEN 'aprobados' THEN a.estado_editorial = 'APROBADO'
           ELSE a.estado_editorial = 'PUBLICADO' AND (p_id_perfil = 1 OR p_id_perfil = ANY (a.audiencia_perfiles))
         END
     AND (p_id_categoria IS NULL OR a.id_categoria = p_id_categoria)
     AND (p_buscar IS NULL OR a.titulo ILIKE p_buscar OR a.contenido_markdown ILIKE p_buscar)
   ORDER BY a.utilidad_positiva DESC, a.visitas DESC;
$$;

CREATE FUNCTION fn_articulo_acceso(p_id_articulo INT, p_id_perfil INT)
RETURNS TABLE (estado_editorial character varying, id_autor integer, en_audiencia boolean)
LANGUAGE sql STABLE AS $$
  SELECT a.estado_editorial, a.id_autor, (p_id_perfil = ANY (COALESCE(a.audiencia_perfiles, '{}'))) AS en_audiencia
    FROM articulo_conocimiento a WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$$;

CREATE FUNCTION fn_articulo_detalle(p_id_articulo INT, p_id_usuario INT)
RETURNS TABLE (id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text,
               id_categoria integer, categoria_nombre character varying, id_problema_origen integer, estado_editorial character varying,
               id_autor integer, autor_nombre text, visitas integer, utilidad_positiva integer, utilidad_negativa integer,
               fecha_publicacion timestamp with time zone, fecha_creacion timestamp with time zone, mi_voto text)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.contenido_markdown, a.id_categoria, cat.nombre AS categoria_nombre,
         a.id_problema_origen, a.estado_editorial, a.id_autor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS autor_nombre,
         a.visitas, a.utilidad_positiva, a.utilidad_negativa, a.fecha_publicacion, a.fecha_creacion,
         (SELECT CASE WHEN f.es_positivo THEN 'POSITIVO' ELSE 'NEGATIVO' END
            FROM articulo_conocimiento_valoracion f
           WHERE f.id_articulo = a.id_articulo AND f.id_usuario = p_id_usuario
           ORDER BY f.fecha DESC LIMIT 1) AS mi_voto
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario u ON u.id_usuario = a.id_autor
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$$;

CREATE FUNCTION fn_articulo_fila(p_id_articulo INT)
RETURNS SETOF articulo_conocimiento
LANGUAGE sql STABLE AS $$
  SELECT a.* FROM articulo_conocimiento a WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$$;

CREATE FUNCTION fn_articulo_resumen(p_ids INT[])
RETURNS TABLE (id_articulo integer, codigo_articulo character varying, titulo character varying, estado_editorial character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.estado_editorial
    FROM articulo_conocimiento a WHERE a.id_articulo = ANY (p_ids) ORDER BY a.id_articulo;
$$;

-- ---------------------------------------------------------------------------
-- 2. Administración editorial
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_articulo_listar_todos()
RETURNS TABLE (id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text,
               estado_editorial character varying, version integer, visitas integer, utilidad_positiva integer,
               utilidad_negativa integer, fecha_creacion timestamp with time zone, fecha_publicacion timestamp with time zone,
               audiencia_perfiles smallint[], id_categoria integer, categoria character varying, autor text)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.contenido_markdown, a.estado_editorial, a.version, a.visitas,
         a.utilidad_positiva, a.utilidad_negativa, a.fecha_creacion, a.fecha_publicacion, a.audiencia_perfiles, a.id_categoria,
         cat.nombre AS categoria, CONCAT(ua.nombres, ' ', ua.apellido_paterno) AS autor
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario ua ON ua.id_usuario = a.id_autor
   WHERE a.estado_registro = true
   ORDER BY CASE a.estado_editorial WHEN 'EN_REVISION' THEN 0 WHEN 'BORRADOR' THEN 1 WHEN 'PUBLICADO' THEN 2 ELSE 3 END,
            a.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_articulo_completo(p_id_articulo INT)
RETURNS TABLE (id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text,
               id_categoria integer, id_problema_origen integer, estado_editorial character varying, id_autor integer,
               id_revisor integer, visitas integer, utilidad_positiva integer, utilidad_negativa integer, fecha_publicacion timestamp with time zone,
               usuario_creacion integer, fecha_creacion timestamp with time zone, estado_registro boolean,
               audiencia_perfiles smallint[], fecha_revision date, motivo_retiro text, version integer, veces_utilizado_en_tickets integer,
               tipo_plantilla character varying, clasificacion_seguridad character varying, categoria_nombre character varying,
               autor_nombre text, revisor_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT a.*, cat.nombre AS categoria_nombre, CONCAT(ua.nombres, ' ', ua.apellido_paterno) AS autor_nombre, CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS revisor_nombre
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario ua ON ua.id_usuario = a.id_autor
    LEFT JOIN usuario ur ON ur.id_usuario = a.id_revisor
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$$;

CREATE FUNCTION fn_articulo_historial(p_id_articulo INT)
RETURNS TABLE (id_historial integer, estado_anterior character varying, estado_nuevo character varying, comentario text,
               usuario_nombre text, fecha timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT h.id_historial, h.estado_anterior, h.estado_nuevo, h.comentario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, h.fecha
    FROM articulo_conocimiento_historial h
    LEFT JOIN usuario u ON u.id_usuario = h.id_usuario
   WHERE h.id_articulo = p_id_articulo
   ORDER BY h.fecha DESC;
$$;

CREATE FUNCTION fn_articulo_versiones(p_id_articulo INT)
RETURNS TABLE (id_version integer, numero_version character varying, titulo character varying, contenido_markdown text,
               motivo_cambio text, autor_nombre text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT v.id_version, v.numero_version, v.titulo, v.contenido_markdown, v.motivo_cambio, CONCAT(u.nombres, ' ', u.apellido_paterno) AS autor_nombre, v.fecha_creacion
    FROM articulo_conocimiento_version v
    LEFT JOIN usuario u ON u.id_usuario = v.id_autor
   WHERE v.id_articulo = p_id_articulo
   ORDER BY v.id_version DESC;
$$;

CREATE FUNCTION fn_articulo_valoraciones(p_id_articulo INT)
RETURNS TABLE (id_valoracion integer, es_positivo boolean, motivo_negativo text, comentario text, ip character varying,
               fecha timestamp with time zone, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT f.id_valoracion, f.es_positivo, f.motivo_negativo, f.comentario, f.ip, f.fecha, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM articulo_conocimiento_valoracion f
    LEFT JOIN usuario u ON u.id_usuario = f.id_usuario
   WHERE f.id_articulo = p_id_articulo
   ORDER BY f.fecha DESC;
$$;

CREATE FUNCTION fn_articulo_tickets_vinculados(p_id_articulo INT)
RETURNS TABLE (id_vinculo integer, id_ticket integer, codigo_ticket character varying, ticket_titulo character varying,
               resolvio_ticket boolean, fecha_vinculo timestamp with time zone, tecnico_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT v.id_vinculo, v.id_ticket, t.codigo_ticket, t.titulo AS ticket_titulo, v.resolvio_ticket, v.fecha_vinculo, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_nombre
    FROM articulo_conocimiento_vinculo_ticket v
    JOIN ticket t ON t.id_ticket = v.id_ticket
    JOIN usuario u ON u.id_usuario = v.id_tecnico
   WHERE v.id_articulo = p_id_articulo
   ORDER BY v.fecha_vinculo DESC;
$$;

-- ---------------------------------------------------------------------------
-- 3. Categorías y políticas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_categoria_conocimiento_listar()
RETURNS TABLE (id_categoria integer, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying,
               nombre character varying, descripcion character varying, codigo_corto character varying, sla_predeterminado_respuesta integer,
               sla_predeterminado_resolucion integer, estado_registro boolean, id_padre integer, total_servicios integer,
               servicios_activos integer, total_articulos integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria, c.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo, c.nombre, c.descripcion, c.codigo_corto,
         c.sla_predeterminado_respuesta, c.sla_predeterminado_resolucion, c.estado_registro, c.id_padre,
         COUNT(DISTINCT s.id_servicio)::int AS total_servicios,
         COUNT(DISTINCT s.id_servicio) FILTER (WHERE s.estado_registro = true)::int AS servicios_activos,
         COUNT(DISTINCT a.id_articulo) FILTER (WHERE a.estado_registro = true)::int AS total_articulos
    FROM categoria_ticket c
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = c.id_tipo_ticket
    LEFT JOIN servicio_catalogo s ON s.id_categoria = c.id_categoria
    LEFT JOIN articulo_conocimiento a ON a.id_categoria = c.id_categoria AND a.estado_registro = true
   GROUP BY c.id_categoria, tt.nombre, tt.codigo
   ORDER BY c.nombre ASC;
$$;

CREATE FUNCTION fn_categoria_articulos_activos(p_id_categoria INT)
RETURNS TABLE (total integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM articulo_conocimiento a WHERE a.id_categoria = p_id_categoria AND a.estado_registro = true;
$$;

CREATE FUNCTION fn_perfil_listar_activos()
RETURNS TABLE (id_perfil integer, nombre character varying, descripcion character varying, codigo text)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil, p.nombre, p.descripcion, LOWER(REPLACE(p.nombre, ' ', '_')) AS codigo
    FROM perfiles p WHERE p.estado_registro = true ORDER BY p.id_perfil ASC;
$$;

-- ---------------------------------------------------------------------------
-- 4. Escritura
-- ---------------------------------------------------------------------------

-- Crea el artículo con su código correlativo y su primer registro en el historial.
CREATE PROCEDURE sp_articulo_crear(
  p_titulo VARCHAR, p_contenido TEXT, p_id_categoria INT, p_id_problema INT, p_estado VARCHAR, p_audiencia SMALLINT[],
  p_id_autor INT, p_publicado BOOLEAN, p_comentario TEXT,
  OUT id_articulo INT, OUT codigo_articulo VARCHAR, OUT estado_editorial VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE v_numero INT;
BEGIN
  -- Dos altas simultáneas no toman el mismo número.
  PERFORM pg_advisory_xact_lock(hashtext('articulo_conocimiento_codigo'));
  SELECT COUNT(*) + 1 INTO v_numero FROM articulo_conocimiento;

  INSERT INTO articulo_conocimiento AS a
    (codigo_articulo, titulo, contenido_markdown, id_categoria, id_problema_origen, estado_editorial, audiencia_perfiles,
     id_autor, id_revisor, usuario_creacion, fecha_publicacion)
  VALUES ('ART-' || to_char(now(), 'YYYY') || '-' || lpad(v_numero::text, GREATEST(3, length(v_numero::text)), '0'),
          p_titulo, p_contenido, p_id_categoria, p_id_problema, p_estado, p_audiencia,
          p_id_autor, CASE WHEN p_publicado THEN p_id_autor END, p_id_autor, CASE WHEN p_publicado THEN now() END)
  RETURNING a.id_articulo, a.codigo_articulo, a.estado_editorial
       INTO sp_articulo_crear.id_articulo, sp_articulo_crear.codigo_articulo, sp_articulo_crear.estado_editorial;

  INSERT INTO articulo_conocimiento_historial (id_articulo, estado_anterior, estado_nuevo, comentario, id_usuario, fecha)
  VALUES (sp_articulo_crear.id_articulo, NULL, p_estado, p_comentario, p_id_autor, now());
END $$;

CREATE PROCEDURE sp_articulo_sumar_visita(p_id_articulo INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE articulo_conocimiento SET visitas = visitas + 1 WHERE id_articulo = p_id_articulo;
END $$;

-- Un voto por usuario y artículo. resultado: NO_DISPONIBLE, NUEVA, CAMBIADA o IGUAL.
-- Los contadores se recalculan de los votos registrados, así que nunca se desfasan.
CREATE PROCEDURE sp_articulo_valorar(p_id_articulo INT, p_id_usuario INT, p_es_positivo BOOLEAN, p_ip VARCHAR,
  OUT resultado VARCHAR, OUT utilidad_positiva INT, OUT utilidad_negativa INT)
LANGUAGE plpgsql AS $$
DECLARE v_id INT; v_previo BOOLEAN;
BEGIN
  -- Bloquea el artículo: dos votos simultáneos del mismo usuario no se duplican.
  PERFORM 1 FROM articulo_conocimiento a
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true AND a.estado_editorial = 'PUBLICADO'
     FOR UPDATE;
  IF NOT FOUND THEN
    resultado := 'NO_DISPONIBLE';
    RETURN;
  END IF;

  SELECT v.id_valoracion, v.es_positivo INTO v_id, v_previo
    FROM articulo_conocimiento_valoracion v
   WHERE v.id_articulo = p_id_articulo AND v.id_usuario = p_id_usuario
   ORDER BY v.fecha DESC LIMIT 1;

  IF v_id IS NULL THEN
    INSERT INTO articulo_conocimiento_valoracion (id_articulo, id_usuario, es_positivo, ip)
    VALUES (p_id_articulo, p_id_usuario, p_es_positivo, p_ip);
    resultado := 'NUEVA';
  ELSIF v_previo <> p_es_positivo THEN
    UPDATE articulo_conocimiento_valoracion v
       SET es_positivo = p_es_positivo, motivo_negativo = NULL, fecha = now(), ip = p_ip
     WHERE v.id_valoracion = v_id;
    resultado := 'CAMBIADA';
  ELSE
    resultado := 'IGUAL';
  END IF;

  UPDATE articulo_conocimiento AS a
     SET utilidad_positiva = (SELECT COUNT(*) FROM articulo_conocimiento_valoracion v WHERE v.id_articulo = a.id_articulo AND v.es_positivo),
         utilidad_negativa = (SELECT COUNT(*) FROM articulo_conocimiento_valoracion v WHERE v.id_articulo = a.id_articulo AND NOT v.es_positivo)
   WHERE a.id_articulo = p_id_articulo
  RETURNING a.utilidad_positiva, a.utilidad_negativa
       INTO sp_articulo_valorar.utilidad_positiva, sp_articulo_valorar.utilidad_negativa;
END $$;

-- Guarda la versión anterior, actualiza el contenido y registra el historial.
CREATE PROCEDURE sp_articulo_actualizar(
  p_id_articulo INT, p_titulo VARCHAR, p_contenido TEXT, p_id_categoria INT, p_tipo_plantilla VARCHAR,
  p_clasificacion VARCHAR, p_estado VARCHAR, p_id_usuario INT)
LANGUAGE plpgsql AS $$
DECLARE v_antes articulo_conocimiento%ROWTYPE;
BEGIN
  SELECT * INTO STRICT v_antes FROM articulo_conocimiento a WHERE a.id_articulo = p_id_articulo FOR UPDATE;

  INSERT INTO articulo_conocimiento_version (id_articulo, numero_version, titulo, contenido_markdown, motivo_cambio, id_autor)
  VALUES (p_id_articulo, '1.' || COALESCE(NULLIF(v_antes.version, 0), 1), v_antes.titulo, v_antes.contenido_markdown,
          'Modificación administrativa', p_id_usuario);

  UPDATE articulo_conocimiento a
     SET titulo = p_titulo, contenido_markdown = p_contenido, id_categoria = p_id_categoria,
         tipo_plantilla = COALESCE(p_tipo_plantilla, a.tipo_plantilla),
         clasificacion_seguridad = COALESCE(p_clasificacion, a.clasificacion_seguridad),
         estado_editorial = COALESCE(p_estado, a.estado_editorial),
         version = a.version + 1, fecha_revision = CURRENT_DATE
   WHERE a.id_articulo = p_id_articulo;

  INSERT INTO articulo_conocimiento_historial (id_articulo, estado_anterior, estado_nuevo, comentario, id_usuario, fecha)
  VALUES (p_id_articulo, v_antes.estado_editorial, COALESCE(p_estado, v_antes.estado_editorial),
          'Edición y actualización de contenido', p_id_usuario, now());
END $$;

CREATE PROCEDURE sp_articulo_cambiar_estado(
  p_id_articulo INT, p_estado VARCHAR, p_id_usuario INT, p_motivo_retiro TEXT, p_audiencia SMALLINT[], p_comentario TEXT)
LANGUAGE plpgsql AS $$
DECLARE v_anterior VARCHAR;
BEGIN
  SELECT a.estado_editorial INTO STRICT v_anterior FROM articulo_conocimiento a
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true FOR UPDATE;

  UPDATE articulo_conocimiento a
     SET estado_editorial = p_estado, id_revisor = p_id_usuario,
         fecha_publicacion = CASE WHEN p_estado = 'PUBLICADO' THEN now() ELSE a.fecha_publicacion END,
         fecha_revision = CASE WHEN p_estado IN ('PUBLICADO', 'RETIRADO') THEN CURRENT_DATE ELSE a.fecha_revision END,
         motivo_retiro = CASE WHEN p_estado = 'RETIRADO' THEN p_motivo_retiro ELSE a.motivo_retiro END,
         audiencia_perfiles = COALESCE(p_audiencia, a.audiencia_perfiles),
         version = a.version + 1
   WHERE a.id_articulo = p_id_articulo;

  INSERT INTO articulo_conocimiento_historial (id_articulo, estado_anterior, estado_nuevo, comentario, id_usuario, fecha)
  VALUES (p_id_articulo, v_anterior, p_estado, p_comentario, p_id_usuario, now());
END $$;

-- id_articulo vuelve NULL si no existe.
CREATE PROCEDURE sp_articulo_aprobar(p_id_articulo INT, OUT id_articulo INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE articulo_conocimiento AS a SET estado_editorial = 'APROBADO'
   WHERE a.id_articulo = p_id_articulo
  RETURNING a.id_articulo INTO sp_articulo_aprobar.id_articulo;
END $$;

-- Publica los artículos indicados o, si p_ids es NULL, todos los aprobados.
CREATE PROCEDURE sp_articulo_publicar(p_ids INT[], OUT publicados INT[])
LANGUAGE plpgsql AS $$
BEGIN
  WITH hechos AS (
    UPDATE articulo_conocimiento a
       SET estado_editorial = 'PUBLICADO', fecha_publicacion = now()
     WHERE CASE WHEN p_ids IS NULL THEN a.estado_editorial = 'APROBADO' AND a.estado_registro = true
                ELSE a.id_articulo = ANY (p_ids) END
    RETURNING a.id_articulo)
  SELECT COALESCE(array_agg(h.id_articulo ORDER BY h.id_articulo), '{}') INTO publicados FROM hechos h;
END $$;

CREATE PROCEDURE sp_categoria_conocimiento_crear(p_nombre VARCHAR, p_descripcion VARCHAR, p_codigo VARCHAR, OUT id_categoria INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO categoria_ticket AS c
    (id_tipo_ticket, nombre, descripcion, codigo_corto, estado_registro, sla_predeterminado_respuesta, sla_predeterminado_resolucion)
  VALUES (1, p_nombre, p_descripcion, p_codigo, true, 4, 24)
  RETURNING c.id_categoria INTO sp_categoria_conocimiento_crear.id_categoria;
END $$;

-- Los datos NULL conservan su valor.
CREATE PROCEDURE sp_categoria_conocimiento_actualizar(p_id_categoria INT, p_nombre VARCHAR, p_descripcion VARCHAR, p_codigo VARCHAR, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE categoria_ticket c
     SET nombre = COALESCE(p_nombre, c.nombre), descripcion = COALESCE(p_descripcion, c.descripcion),
         codigo_corto = COALESCE(p_codigo, c.codigo_corto), estado_registro = COALESCE(p_estado, c.estado_registro)
   WHERE c.id_categoria = p_id_categoria;
END $$;

-- ---------------------------------------------------------------------------
-- 5. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_articulo_listar', 'fn_articulo_acceso', 'fn_articulo_detalle', 'fn_articulo_fila', 'fn_articulo_resumen',
                'fn_articulo_listar_todos', 'fn_articulo_completo', 'fn_articulo_historial', 'fn_articulo_versiones',
                'fn_articulo_valoraciones', 'fn_articulo_tickets_vinculados', 'fn_categoria_conocimiento_listar',
                'fn_categoria_articulos_activos', 'fn_perfil_listar_activos', 'sp_articulo_crear', 'sp_articulo_sumar_visita',
                'sp_articulo_valorar', 'sp_articulo_actualizar', 'sp_articulo_cambiar_estado', 'sp_articulo_aprobar',
                'sp_articulo_publicar', 'sp_categoria_conocimiento_crear', 'sp_categoria_conocimiento_actualizar']))
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.firma);
    FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.firma, rol);
      END IF;
    END LOOP;
  END LOOP;
END $$;



COMMIT;

-- Resultado: todo debe decir OK.
SELECT 'Nombres en español' AS parte,
       CASE WHEN to_regclass('public.articulo_conocimiento_valoracion') IS NOT NULL AND (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'categoria_ticket' AND column_name LIKE 'sla_predeterminado%') = 2 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       'articulo_conocimiento_valoracion y sla_predeterminado_*' AS detalle
UNION ALL
(SELECT 'Rutinas de servicios' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 34 AND COUNT(*) FILTER (WHERE prokind = 'p') = 15 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 34 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 15 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_servicio_detalle', 'fn_servicio_listar', 'fn_servicio_fila', 'fn_servicio_pasos', 'fn_servicio_perfiles',
                'fn_servicio_audiencias', 'fn_servicio_siguiente_numero', 'fn_departamento_ti_activo', 'fn_categoria_activa',
                'fn_categoria_fila', 'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_categoria_por_codigo',
                'fn_categoria_por_nombre', 'fn_categoria_dependencias', 'fn_sla_prioridades', 'fn_sla_motivos_espera',
                'fn_sla_objetivos_problema', 'fn_matriz_prioridades', 'fn_matriz_celdas', 'fn_supervision_indicadores',
                'fn_supervision_tecnicos', 'fn_supervision_alertas', 'fn_supervision_escalamientos', 'fn_supervision_incumplidos_por_servicio',
                'fn_supervision_incumplidos_por_tecnico', 'fn_supervision_incumplidos_total', 'fn_supervision_productividad',
                'fn_supervision_aprobaciones_tecnicas', 'fn_supervision_cambios_programables', 'fn_supervision_recursos',
                'fn_supervision_recurso', 'fn_supervision_problemas', 'fn_supervision_alcanza_problema', 'sp_auditoria_registrar',
                'sp_configuracion_guardar', 'sp_servicio_guardar_flujo', 'sp_servicio_guardar_perfiles', 'sp_servicio_crear',
                'sp_servicio_actualizar', 'sp_servicio_asignar_categoria', 'sp_categoria_cambiar_estado', 'sp_categoria_actualizar',
                'sp_categoria_eliminar', 'sp_sla_guardar_objetivos', 'sp_matriz_guardar_celdas', 'sp_equipo_recurso_crear',
                'sp_equipo_recurso_eliminar', 'sp_supervision_asignar_problema']))
UNION ALL
(SELECT 'Rutinas de conocimiento' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 14 AND COUNT(*) FILTER (WHERE prokind = 'p') = 9 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 14 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 9 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_articulo_listar', 'fn_articulo_acceso', 'fn_articulo_detalle', 'fn_articulo_fila', 'fn_articulo_resumen',
                'fn_articulo_listar_todos', 'fn_articulo_completo', 'fn_articulo_historial', 'fn_articulo_versiones',
                'fn_articulo_valoraciones', 'fn_articulo_tickets_vinculados', 'fn_categoria_conocimiento_listar',
                'fn_categoria_articulos_activos', 'fn_perfil_listar_activos', 'sp_articulo_crear', 'sp_articulo_sumar_visita',
                'sp_articulo_valorar', 'sp_articulo_actualizar', 'sp_articulo_cambiar_estado', 'sp_articulo_aprobar',
                'sp_articulo_publicar', 'sp_categoria_conocimiento_crear', 'sp_categoria_conocimiento_actualizar']));
