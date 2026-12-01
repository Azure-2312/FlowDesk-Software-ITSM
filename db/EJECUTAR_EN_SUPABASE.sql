-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 18_rutinas_servicios, 20_rutinas_seguridad_usuarios, 21_rutinas_operacion_plataforma.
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
  INSERT INTO auditoria_sistema (id_usuario, modulo, accion, descripcion, detalles, direccion_ip)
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



-- ####################  db/20_rutinas_seguridad_usuarios.sql  ####################
-- ============================================================================
-- 20 · RUTINAS DE SEGURIDAD, USUARIOS Y ORGANIZACIÓN
-- ----------------------------------------------------------------------------
-- Inicio de sesión, cuenta, usuarios, perfiles, menú, notificaciones, departamentos,
-- técnicos, turnos, ausencias y auditoría. El código lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). El cifrado de claves, los permisos por perfil y las
-- validaciones siguen en la aplicación: aquí solo llega el hash de la clave.
--
-- Requiere 17 y 18. Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos y relaciones se conservan.
--    Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; v RECORD;
BEGIN
  FOR v IN SELECT * FROM (VALUES ('log_auditoria_sistema', 'auditoria_sistema', 'id_auditoria'),
                                 ('log_acceso', 'registro_acceso', 'id_registro')) AS x(anterior, nuevo, id_nuevo)
  LOOP
    IF to_regclass('public.' || v.anterior) IS NOT NULL AND to_regclass('public.' || v.nuevo) IS NULL THEN
      EXECUTE format('ALTER TABLE public.%I RENAME TO %I', v.anterior, v.nuevo);
      EXECUTE format('ALTER TABLE public.%I RENAME COLUMN id_log TO %I', v.nuevo, v.id_nuevo);
    END IF;
    FOR r IN SELECT c.conname FROM pg_constraint c
              WHERE c.conrelid = to_regclass('public.' || v.nuevo) AND position(v.anterior IN c.conname) > 0
    LOOP
      EXECUTE format('ALTER TABLE public.%I RENAME CONSTRAINT %I TO %I', v.nuevo, r.conname, replace(r.conname, v.anterior, v.nuevo));
    END LOOP;
    FOR r IN SELECT c.relname, c.relkind FROM pg_class c
              WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('i', 'S') AND position(v.anterior IN c.relname) > 0
    LOOP
      EXECUTE format('ALTER %s public.%I RENAME TO %I', CASE r.relkind WHEN 'S' THEN 'SEQUENCE' ELSE 'INDEX' END, r.relname,
                     replace(replace(r.relname, v.anterior, v.nuevo), 'id_log', v.id_nuevo));
    END LOOP;
  END LOOP;
  -- Nombres que quedaban de cuando la bitácora de la API se llamaba api_log_auditoria.
  FOR r IN SELECT c.conname FROM pg_constraint c WHERE c.conrelid = to_regclass('public.api_bitacora') AND position('api_log_auditoria' IN c.conname) > 0 LOOP
    EXECUTE format('ALTER TABLE public.api_bitacora RENAME CONSTRAINT %I TO %I', r.conname, replace(r.conname, 'api_log_auditoria', 'api_bitacora'));
  END LOOP;
  FOR r IN SELECT c.relname, c.relkind FROM pg_class c
            WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('i', 'S') AND position('api_log_auditoria' IN c.relname) > 0
  LOOP
    EXECUTE format('ALTER %s public.%I RENAME TO %I', CASE r.relkind WHEN 'S' THEN 'SEQUENCE' ELSE 'INDEX' END, r.relname,
                   replace(replace(r.relname, 'api_log_auditoria', 'api_bitacora'), 'id_log', 'id_bitacora'));
  END LOOP;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_login_usuario, fn_usuario_perfiles_activos, fn_mi_cuenta, fn_mi_cuenta_perfiles, fn_mi_cuenta_tecnico,
  fn_usuario_clave, fn_usuario_listar, fn_usuario_perfiles_todos, fn_usuario_buscar, fn_usuario_estado,
  fn_usuario_tiene_perfil, fn_usuario_otro_con_perfil, fn_perfil_activos, fn_perfil_listar, fn_perfil_opciones,
  fn_perfil_por_nombre, fn_menu_opciones_con_padres, fn_menu_por_perfil, fn_menu_por_usuario,
  fn_menu_vistas_perfil, fn_notificacion_contar, fn_notificacion_listar, fn_feriado_activos, fn_departamento_empresa_activos,
  fn_departamento_empresa_listar, fn_departamento_empresa_fila, fn_departamento_empresa_usuarios,
  fn_departamento_ti_listar, fn_departamento_ti_detalle, fn_departamento_ti_tecnicos, fn_departamento_ti_fila,
  fn_departamento_ti_por_codigo, fn_area_colaboradores, fn_usuario_departamento_empresa, fn_autorizacion_listar,
  fn_autorizacion_fila, fn_autorizacion_en_area, fn_tecnico_del_supervisor, fn_tecnico_activo,
  fn_tecnico_fila, fn_tecnico_listar, fn_ausencia_listar, fn_ausencia_cruzada, fn_ausencia_fila,
  fn_turno_en_rango, fn_turno_listar, fn_turno_fila, fn_auditoria_indicadores, fn_auditoria_cambios_irregulares,
  fn_auditoria_autoaprobaciones, fn_auditoria_bajas_sin_motivo, fn_auditoria_universo, fn_auditoria_muestra_tickets,
  fn_auditoria_muestra_cambios, fn_auditoria_muestra_bajas, fn_informe_listar, fn_informe_existe,
  fn_evidencia_listar, fn_evidencia_fila, fn_recertificacion_listar, fn_recertificacion_fila,
  fn_usuario_perfil_asignado, fn_cumplimiento_autoaprobacion_tickets, fn_cumplimiento_autoaprobacion_cambios,
  fn_cumplimiento_aprobador_resolutor, fn_cumplimiento_perfiles_incompatibles, fn_cumplimiento_cambios_sin_autorizacion,
  fn_cumplimiento_cambios_fuera_ventana, sp_acceso_registrar, sp_login_fallo, sp_login_exito,
  sp_usuario_desbloquear, sp_usuario_cambiar_foto, sp_usuario_cambiar_clave, sp_usuario_asignar_perfiles,
  sp_usuario_crear, sp_usuario_actualizar, sp_usuario_cambiar_estado, sp_perfil_agregar_opciones,
  sp_perfil_crear, sp_perfil_actualizar, sp_perfil_alternar_estado, sp_notificacion_emitir, sp_notificacion_marcar_leida,
  sp_departamento_empresa_crear, sp_departamento_empresa_actualizar, sp_departamento_ti_crear,
  sp_departamento_ti_actualizar, sp_autorizacion_otorgar, sp_autorizacion_revocar, sp_tecnico_retirar,
  sp_tecnico_actualizar, sp_tecnico_guardar, sp_ausencia_crear, sp_ausencia_actualizar, sp_ausencia_eliminar,
  sp_turno_guardar, sp_turno_eliminar, sp_informe_crear, sp_informe_cambiar_estado, sp_evidencia_crear,
  sp_recertificacion_registrar;

-- ---------------------------------------------------------------------------
-- 1. Inicio de sesión y cuenta
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_login_usuario(p_correo VARCHAR)
RETURNS TABLE (id_usuario integer, nombres character varying, correo_electronico character varying, clave character varying,
               intentos_fallidos smallint, bloqueado_hasta timestamp without time zone, cuenta_bloqueada boolean)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.nombres, u.correo_electronico, u.clave, u.intentos_fallidos, u.bloqueado_hasta, u.cuenta_bloqueada
    FROM usuario u WHERE LOWER(u.correo_electronico) = p_correo AND u.estado_registro = true;
$$;

CREATE FUNCTION fn_usuario_perfiles_activos(p_id_usuario INT, p_id_perfil INT)
RETURNS TABLE (id_perfil integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil, p.nombre
    FROM perfiles p
    INNER JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   WHERE up.id_usuario = p_id_usuario AND (p_id_perfil IS NULL OR up.id_perfil = p_id_perfil)
     AND up.estado_registro = true AND p.estado_registro = true
   ORDER BY p.id_perfil;
$$;

CREATE FUNCTION fn_mi_cuenta(p_id_usuario INT)
RETURNS TABLE (id_usuario integer, dni character varying, nombres character varying, apellido_paterno character varying,
               apellido_materno character varying, celular character varying, correo_electronico character varying,
               correo_personal character varying, estado_registro boolean, nivel_prioridad integer, foto_perfil text,
               id_departamento_empresa integer, departamento_empresa_nombre character varying, departamento_empresa_codigo character varying,
               id_departamento integer, departamento_ti_nombre character varying, departamento_ti_codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno, u.celular, u.correo_electronico, u.correo_personal,
         u.estado_registro, COALESCE(u.nivel_prioridad, 5) AS nivel_prioridad, u.foto_perfil, u.id_departamento_empresa,
         de.nombre AS departamento_empresa_nombre, de.codigo AS departamento_empresa_codigo,
         u.id_departamento, dt.nombre AS departamento_ti_nombre, dt.codigo AS departamento_ti_codigo
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
    LEFT JOIN departamento_ti dt ON dt.id_departamento = u.id_departamento
   WHERE u.id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_mi_cuenta_perfiles(p_id_usuario INT)
RETURNS TABLE (id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro
    FROM perfiles p
    INNER JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   WHERE up.id_usuario = p_id_usuario AND up.estado_registro = true AND p.estado_registro = true
   ORDER BY p.nombre;
$$;

CREATE FUNCTION fn_mi_cuenta_tecnico(p_id_usuario INT)
RETURNS TABLE (nivel_soporte smallint, especialidad_principal character varying, capacidad_maxima_tickets integer,
               estado_operativo character varying, departamento_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT td.nivel_soporte, td.especialidad_principal, td.capacidad_maxima_tickets, td.estado_operativo, d.nombre AS departamento_nombre
    FROM tecnico_detalle td
    LEFT JOIN departamento_ti d ON d.id_departamento = td.id_departamento
   WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true LIMIT 1;
$$;

CREATE FUNCTION fn_usuario_clave(p_id_usuario INT)
RETURNS TABLE (clave character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.clave FROM usuario u WHERE u.id_usuario = p_id_usuario;
$$;

-- ---------------------------------------------------------------------------
-- 2. Usuarios
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_usuario_listar()
RETURNS TABLE (id_usuario integer, dni character varying, nombres character varying, apellido_paterno character varying,
               apellido_materno character varying, celular character varying, correo_personal character varying,
               correo_electronico character varying, estado_registro boolean, intentos_fallidos smallint, cuenta_bloqueada boolean,
               id_departamento_empresa integer, nivel_prioridad integer, departamento_empresa_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno, u.celular, u.correo_personal, u.correo_electronico,
         u.estado_registro, u.intentos_fallidos, u.cuenta_bloqueada, u.id_departamento_empresa, u.nivel_prioridad,
         de.nombre AS departamento_empresa_nombre
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
   ORDER BY u.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_usuario_perfiles_todos()
RETURNS TABLE (id_usuario integer, id_perfil integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT up.id_usuario, p.id_perfil, p.nombre
    FROM usuario_perfiles up
    INNER JOIN perfiles p ON p.id_perfil = up.id_perfil
   WHERE up.estado_registro = true AND p.estado_registro = true
   ORDER BY up.id_usuario, p.id_perfil;
$$;

CREATE FUNCTION fn_usuario_buscar(p_termino VARCHAR)
RETURNS TABLE (id_usuario integer, nombres character varying, apellido_paterno character varying, apellido_materno character varying,
               correo_electronico character varying, numero_documento character varying, telefono character varying,
               nivel_prioridad integer, departamento_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.nombres, u.apellido_paterno, u.apellido_materno, u.correo_electronico,
         u.dni AS numero_documento, u.celular AS telefono, COALESCE(u.nivel_prioridad, 5) AS nivel_prioridad,
         de.nombre AS departamento_nombre
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.estado_registro = true
     AND (p_termino IS NULL OR u.nombres ILIKE p_termino OR u.apellido_paterno ILIKE p_termino OR u.apellido_materno ILIKE p_termino
          OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_termino
          OR CONCAT(u.nombres, ' ', u.apellido_paterno, ' ', COALESCE(u.apellido_materno, '')) ILIKE p_termino
          OR u.correo_electronico ILIKE p_termino OR u.dni ILIKE p_termino)
   ORDER BY u.nombres ASC LIMIT 30;
$$;

CREATE FUNCTION fn_usuario_estado(p_id_usuario INT)
RETURNS TABLE (estado_registro boolean, correo_electronico character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.estado_registro, u.correo_electronico FROM usuario u WHERE u.id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_usuario_tiene_perfil(p_id_usuario INT, p_id_perfil INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM usuario u INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
          WHERE u.id_usuario = p_id_usuario AND u.estado_registro = true
            AND up.id_perfil = p_id_perfil AND up.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_usuario_otro_con_perfil(p_id_perfil INT, p_id_excluir INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM usuario u INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
          WHERE u.estado_registro = true AND up.estado_registro = true
            AND up.id_perfil = p_id_perfil AND u.id_usuario <> p_id_excluir) AS existe;
$$;

-- ---------------------------------------------------------------------------
-- 3. Perfiles, menú y vistas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_perfil_activos()
RETURNS TABLE (id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro FROM perfiles p WHERE p.estado_registro = true ORDER BY p.nombre;
$$;

CREATE FUNCTION fn_perfil_listar()
RETURNS TABLE (id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean,
               cantidad_usuarios bigint)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro,
         COUNT(DISTINCT up.id_usuario) FILTER (WHERE up.estado_registro = true) AS cantidad_usuarios
    FROM perfiles p
    LEFT JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   GROUP BY p.id_perfil, p.nombre, p.descripcion, p.estado_registro
   ORDER BY p.id_perfil ASC;
$$;

CREATE FUNCTION fn_perfil_opciones()
RETURNS TABLE (id_perfil integer, id_opcion_menu integer)
LANGUAGE sql STABLE AS $$
  SELECT o.id_perfil, o.id_opcion_menu FROM opciones_menu_perfiles o WHERE o.estado_registro = true ORDER BY o.id_perfil, o.id_opcion_menu;
$$;

CREATE FUNCTION fn_perfil_por_nombre(p_nombre VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_perfil integer)
LANGUAGE sql STABLE AS $$
  SELECT p.id_perfil FROM perfiles p
   WHERE LOWER(TRIM(p.nombre)) = LOWER(TRIM(p_nombre)) AND (p_id_excluir IS NULL OR p.id_perfil <> p_id_excluir);
$$;

CREATE FUNCTION fn_menu_opciones_con_padres(p_opciones INT[])
RETURNS TABLE (id_opcion_menu integer)
LANGUAGE sql STABLE AS $$
  WITH RECURSIVE cadena AS (
      SELECT DISTINCT x AS id_opcion_menu FROM unnest(p_opciones) AS x
      UNION
      SELECT o.id_padre FROM cadena c
        JOIN opciones_menu o ON o.id_opcion_menu = c.id_opcion_menu AND o.estado_registro = true
       WHERE o.id_padre IS NOT NULL)
  SELECT c.id_opcion_menu FROM cadena c;
$$;

CREATE FUNCTION fn_menu_por_perfil(p_id_perfil INT)
RETURNS TABLE (id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying,
               id_padre integer, nivel smallint, orden smallint, contador_clave character varying, bloqueado boolean,
               abierto_por_defecto boolean)
LANGUAGE sql STABLE AS $$
  SELECT DISTINCT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden,
         om.contador_clave, om.bloqueado, om.abierto_por_defecto
    FROM opciones_menu om
    INNER JOIN opciones_menu_perfiles omp ON omp.id_opcion_menu = om.id_opcion_menu
   WHERE omp.id_perfil = p_id_perfil AND omp.estado_registro = true AND om.estado_registro = true
   ORDER BY om.nivel, om.orden;
$$;

CREATE FUNCTION fn_menu_por_usuario(p_id_usuario INT)
RETURNS TABLE (id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying,
               id_padre integer, nivel smallint, orden smallint, contador_clave character varying, bloqueado boolean,
               abierto_por_defecto boolean)
LANGUAGE sql STABLE AS $$
  SELECT DISTINCT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden,
         om.contador_clave, om.bloqueado, om.abierto_por_defecto
    FROM opciones_menu om
    INNER JOIN opciones_menu_perfiles omp ON omp.id_opcion_menu = om.id_opcion_menu
    INNER JOIN usuario_perfiles up ON up.id_perfil = omp.id_perfil
   WHERE up.id_usuario = p_id_usuario AND up.estado_registro = true AND omp.estado_registro = true AND om.estado_registro = true
   ORDER BY om.nivel, om.orden;
$$;

CREATE FUNCTION fn_menu_vistas_perfil(p_url VARCHAR, p_id_opcion INT, p_id_perfil INT)
RETURNS TABLE (vista character varying)
LANGUAGE sql STABLE AS $$
  SELECT v.vista FROM opciones_menu_vistas_perfiles v
    INNER JOIN opciones_menu om ON om.id_opcion_menu = v.id_opcion_menu
   WHERE (om.url_menu = p_url OR om.id_opcion_menu = p_id_opcion)
     AND v.id_perfil = p_id_perfil AND v.estado_registro = true;
$$;

-- ---------------------------------------------------------------------------
-- 4. Notificaciones y feriados
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_notificacion_contar(p_id_usuario INT, p_solo_sin_leer BOOLEAN)
RETURNS TABLE (total bigint)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) AS total FROM notificaciones n
   WHERE n.usuario_id = p_id_usuario AND (NOT p_solo_sin_leer OR n.leida = false);
$$;

CREATE FUNCTION fn_notificacion_listar(p_id_usuario INT, p_solo_sin_leer BOOLEAN, p_limite INT, p_desde INT)
RETURNS TABLE (id integer, usuario_id integer, evento character varying, titulo character varying, mensaje text,
               entidad_tipo character varying, entidad_id integer, url_destino character varying, leida boolean,
               creada_en timestamp without time zone, leida_en timestamp without time zone)
LANGUAGE sql STABLE AS $$
  SELECT n.id, n.usuario_id, n.evento, n.titulo, n.mensaje, n.entidad_tipo, n.entidad_id, n.url_destino, n.leida, n.creada_en, n.leida_en
    FROM notificaciones n
   WHERE n.usuario_id = p_id_usuario AND (NOT p_solo_sin_leer OR n.leida = false)
   ORDER BY n.creada_en DESC
   LIMIT p_limite OFFSET p_desde;
$$;

CREATE FUNCTION fn_feriado_activos()
RETURNS TABLE (fecha_inicio text, fecha_fin text, recurrente_anual boolean)
LANGUAGE sql STABLE AS $$
  SELECT f.fecha_inicio::text AS fecha_inicio, f.fecha_fin::text AS fecha_fin, f.recurrente_anual
    FROM calendario_feriados f WHERE f.activo = true;
$$;

-- ---------------------------------------------------------------------------
-- 5. Departamentos y colaboradores
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_departamento_empresa_activos()
RETURNS TABLE (id_departamento_empresa integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento_empresa, d.nombre FROM departamento_empresa d WHERE d.estado_registro = true ORDER BY d.nombre;
$$;

CREATE FUNCTION fn_departamento_empresa_listar()
RETURNS TABLE (id_departamento_empresa integer, codigo character varying, nombre character varying, descripcion text,
               estado_registro boolean, fecha_creacion timestamp with time zone, colaboradores integer)
LANGUAGE sql STABLE AS $$
  SELECT d.*, COUNT(u.id_usuario)::int AS colaboradores
    FROM departamento_empresa d
    LEFT JOIN usuario u ON u.id_departamento_empresa = d.id_departamento_empresa AND u.estado_registro = true
   GROUP BY d.id_departamento_empresa ORDER BY d.nombre;
$$;

CREATE FUNCTION fn_departamento_empresa_fila(p_id INT)
RETURNS SETOF departamento_empresa
LANGUAGE sql STABLE AS $$
  SELECT d.* FROM departamento_empresa d WHERE d.id_departamento_empresa = p_id;
$$;

CREATE FUNCTION fn_departamento_empresa_usuarios(p_id INT)
RETURNS TABLE (total integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM usuario u WHERE u.id_departamento_empresa = p_id AND u.estado_registro = true;
$$;

CREATE FUNCTION fn_departamento_ti_listar(p_id_supervisor INT, p_id_tecnico INT)
RETURNS TABLE (id_departamento integer, codigo character varying, nombre character varying, descripcion text,
               id_supervisor integer, supervisor_nombre text, supervisor_correo character varying, cantidad_tecnicos integer,
               tiempo_ola_horas integer, tiempo_ola_critico_hrs integer, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS supervisor_nombre,
         u.correo_electronico AS supervisor_correo, COUNT(t.id_tecnico_detalle)::int AS cantidad_tecnicos,
         d.tiempo_ola_horas, d.tiempo_ola_critico_hrs, d.estado_registro
    FROM departamento_ti d
    LEFT JOIN usuario u ON u.id_usuario = d.id_supervisor
    LEFT JOIN tecnico_detalle t ON t.id_departamento = d.id_departamento AND t.estado_registro = true
   WHERE d.estado_registro = true
     AND (p_id_supervisor IS NULL OR d.id_supervisor = p_id_supervisor)
     AND (p_id_tecnico IS NULL OR d.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td
                                                         WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true))
   GROUP BY d.id_departamento, u.nombres, u.apellido_paterno, u.correo_electronico
   ORDER BY d.id_departamento ASC;
$$;

CREATE FUNCTION fn_departamento_ti_detalle(p_id_departamento INT)
RETURNS TABLE (id_departamento integer, codigo character varying, nombre character varying, descripcion text,
               id_supervisor integer, supervisor_nombre text, tiempo_ola_horas integer, tiempo_ola_critico_hrs integer,
               estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS supervisor_nombre,
         d.tiempo_ola_horas, d.tiempo_ola_critico_hrs, d.estado_registro
    FROM departamento_ti d
    LEFT JOIN usuario u ON u.id_usuario = d.id_supervisor
   WHERE d.id_departamento = p_id_departamento;
$$;

CREATE FUNCTION fn_departamento_ti_tecnicos(p_id_departamento INT)
RETURNS TABLE (id_tecnico_detalle integer, id_usuario integer, nombres character varying, apellido_paterno character varying,
               nombre_completo text, correo_electronico character varying, celular character varying, nivel_soporte smallint,
               capacidad_maxima_tickets integer, estado_operativo character varying, especialidad_principal character varying,
               tickets_activos integer)
LANGUAGE sql STABLE AS $$
  SELECT td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre_completo, u.correo_electronico, u.celular,
         td.nivel_soporte, td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos
    FROM tecnico_detalle td
    INNER JOIN usuario u ON u.id_usuario = td.id_usuario
    LEFT JOIN ticket t ON t.id_usuario_asignado = td.id_usuario
   WHERE td.id_departamento = p_id_departamento AND td.estado_registro = true AND u.estado_registro = true
   GROUP BY td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, u.celular, td.nivel_soporte,
            td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal
   ORDER BY td.nivel_soporte ASC, u.nombres ASC;
$$;

CREATE FUNCTION fn_departamento_ti_fila(p_id_departamento INT)
RETURNS SETOF departamento_ti
LANGUAGE sql STABLE AS $$
  SELECT d.* FROM departamento_ti d WHERE d.id_departamento = p_id_departamento;
$$;

CREATE FUNCTION fn_departamento_ti_por_codigo(p_codigo VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_departamento integer)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento FROM departamento_ti d
   WHERE d.codigo = p_codigo AND (p_id_excluir IS NULL OR d.id_departamento <> p_id_excluir);
$$;

CREATE FUNCTION fn_area_colaboradores(p_id_area INT, p_id_usuario INT)
RETURNS TABLE (id_usuario integer, nombres character varying, apellido_paterno character varying, correo_electronico character varying,
               tickets_abiertos integer)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS tickets_abiertos
    FROM usuario u
    LEFT JOIN ticket t ON t.id_usuario_solicitante = u.id_usuario AND t.id_departamento_empresa = p_id_area AND t.estado_registro = true
   WHERE u.id_departamento_empresa = p_id_area AND u.estado_registro = true AND u.id_usuario <> p_id_usuario
   GROUP BY u.id_usuario ORDER BY u.apellido_paterno, u.nombres;
$$;

CREATE FUNCTION fn_usuario_departamento_empresa(p_id_usuario INT)
RETURNS TABLE (id_departamento_empresa integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_departamento_empresa, d.nombre
    FROM usuario u
    LEFT JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa AND d.estado_registro = true
   WHERE u.id_usuario = p_id_usuario AND u.estado_registro = true;
$$;

CREATE FUNCTION fn_autorizacion_listar(p_id_area INT)
RETURNS TABLE (id_autorizacion integer, id_usuario integer, tipo text, activo boolean, creado_en timestamp with time zone,
               colaborador_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_autorizacion, ca.id_usuario, ca.tipo, ca.activo, ca.creado_en, CONCAT(u.nombres, ' ', u.apellido_paterno) AS colaborador_nombre
    FROM colaborador_autorizacion ca
    JOIN usuario u ON u.id_usuario = ca.id_usuario
   WHERE u.id_departamento_empresa = p_id_area AND u.estado_registro = true
   ORDER BY u.apellido_paterno, u.nombres, ca.tipo;
$$;

CREATE FUNCTION fn_autorizacion_fila(p_id INT)
RETURNS TABLE (id_autorizacion integer, id_usuario integer, tipo text, activo boolean, creado_en timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_autorizacion, ca.id_usuario, ca.tipo, ca.activo, ca.creado_en FROM colaborador_autorizacion ca WHERE ca.id_autorizacion = p_id;
$$;

CREATE FUNCTION fn_autorizacion_en_area(p_id INT, p_id_area INT)
RETURNS TABLE (id_autorizacion integer)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_autorizacion FROM colaborador_autorizacion ca
    JOIN usuario u ON u.id_usuario = ca.id_usuario
   WHERE ca.id_autorizacion = p_id AND u.id_departamento_empresa = p_id_area;
$$;

-- ---------------------------------------------------------------------------
-- 6. Técnicos, ausencias y turnos
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_tecnico_del_supervisor(p_id_tecnico INT, p_id_supervisor INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tecnico_detalle td INNER JOIN departamento_ti d ON d.id_departamento = td.id_departamento
          WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true AND d.estado_registro = true
            AND d.id_supervisor = p_id_supervisor) AS existe;
$$;

CREATE FUNCTION fn_tecnico_activo(p_id_tecnico INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM tecnico_detalle td INNER JOIN usuario u ON u.id_usuario = td.id_usuario
          WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true AND u.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_tecnico_fila(p_id_usuario INT)
RETURNS SETOF tecnico_detalle
LANGUAGE sql STABLE AS $$
  SELECT td.* FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true;
$$;

CREATE FUNCTION fn_tecnico_listar(p_id_departamento INT, p_nivel INT, p_id_supervisor INT)
RETURNS TABLE (id_tecnico_detalle integer, id_usuario integer, nombres character varying, apellido_paterno character varying,
               nombre_completo text, correo_electronico character varying, celular character varying, id_departamento integer,
               departamento_nombre character varying, departamento_codigo character varying, nivel_soporte smallint,
               capacidad_maxima_tickets integer, estado_operativo character varying, especialidad_principal character varying,
               estado_registro boolean, ausencia_vigente boolean, motivo_ausencia character varying, tickets_activos integer,
               tickets_resueltos integer, tickets_criticos integer, tickets_sla_vencido integer)
LANGUAGE sql STABLE AS $$
  SELECT td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre_completo, u.correo_electronico, u.celular,
         td.id_departamento, dep.nombre AS departamento_nombre, dep.codigo AS departamento_codigo, td.nivel_soporte,
         td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal, td.estado_registro,
         -- Ausencia vigente: se calcula al leer para no depender de un proceso nocturno.
         EXISTS (SELECT 1 FROM tecnico_ausencias a
                  WHERE a.id_usuario_tecnico = td.id_usuario AND COALESCE(a.estado_registro, true) = true
                    AND CURRENT_DATE BETWEEN a.fecha_desde::date AND a.fecha_hasta::date) AS ausencia_vigente,
         (SELECT a.motivo FROM tecnico_ausencias a
           WHERE a.id_usuario_tecnico = td.id_usuario AND COALESCE(a.estado_registro, true) = true
             AND CURRENT_DATE BETWEEN a.fecha_desde::date AND a.fecha_hasta::date
           ORDER BY a.fecha_desde DESC LIMIT 1) AS motivo_ausencia,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (5, 6) AND t.estado_registro = true)::int AS tickets_resueltos,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.id_prioridad IN (1, 2) AND t.estado_registro = true)::int AS tickets_criticos,
         COUNT(t.id_ticket) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) AND t.estado_registro = true)::int AS tickets_sla_vencido
    FROM tecnico_detalle td
    INNER JOIN usuario u ON u.id_usuario = td.id_usuario
    INNER JOIN departamento_ti dep ON dep.id_departamento = td.id_departamento
    LEFT JOIN ticket t ON t.id_usuario_asignado = td.id_usuario
   WHERE td.estado_registro = true AND u.estado_registro = true
     AND (p_id_departamento IS NULL OR td.id_departamento = p_id_departamento)
     AND (p_nivel IS NULL OR td.nivel_soporte = p_nivel)
     AND (p_id_supervisor IS NULL OR td.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d
                                                             WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true))
   GROUP BY td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, u.celular, td.id_departamento,
            dep.id_departamento, dep.nombre, dep.codigo, td.nivel_soporte, td.capacidad_maxima_tickets, td.estado_operativo,
            td.especialidad_principal, td.estado_registro
   ORDER BY dep.id_departamento ASC, td.nivel_soporte ASC, u.nombres ASC;
$$;

CREATE FUNCTION fn_ausencia_listar(p_id_supervisor INT)
RETURNS TABLE (id_ausencia integer, id_usuario_tecnico integer, fecha_desde timestamp with time zone, fecha_hasta timestamp with time zone,
               motivo character varying, registrado_por integer, fecha_registro timestamp with time zone, estado_registro boolean,
               id_usuario_reemplazo integer, tecnico_nombre text, reemplazo_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT a.*, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_nombre,
         CASE WHEN ur.id_usuario IS NULL THEN NULL ELSE CONCAT(ur.nombres, ' ', ur.apellido_paterno) END AS reemplazo_nombre
    FROM tecnico_ausencias a
    JOIN usuario u ON u.id_usuario = a.id_usuario_tecnico
    LEFT JOIN usuario ur ON ur.id_usuario = a.id_usuario_reemplazo
   WHERE COALESCE(a.estado_registro, true) = true
     AND (p_id_supervisor IS NULL OR a.id_usuario_tecnico IN (SELECT td.id_usuario FROM tecnico_detalle td
            INNER JOIN departamento_ti d ON d.id_departamento = td.id_departamento
            WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true AND td.estado_registro = true))
   ORDER BY a.fecha_desde DESC;
$$;

CREATE FUNCTION fn_ausencia_cruzada(p_id_tecnico INT, p_desde DATE, p_hasta DATE, p_id_excluir INT)
RETURNS TABLE (id_ausencia integer, motivo character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.id_ausencia, a.motivo FROM tecnico_ausencias a
   WHERE a.id_usuario_tecnico = p_id_tecnico AND COALESCE(a.estado_registro, true) = true
     AND a.fecha_desde::date <= p_hasta AND a.fecha_hasta::date >= p_desde
     AND (p_id_excluir IS NULL OR a.id_ausencia <> p_id_excluir)
   LIMIT 1;
$$;

CREATE FUNCTION fn_ausencia_fila(p_id_ausencia INT)
RETURNS SETOF tecnico_ausencias
LANGUAGE sql STABLE AS $$
  SELECT a.* FROM tecnico_ausencias a WHERE a.id_ausencia = p_id_ausencia AND COALESCE(a.estado_registro, true) = true;
$$;

CREATE FUNCTION fn_turno_en_rango(p_id_tecnico INT, p_desde DATE, p_hasta DATE)
RETURNS TABLE (id_turno integer, fecha text, turno character varying)
LANGUAGE sql STABLE AS $$
  SELECT t.id_turno, t.fecha::text AS fecha, t.turno FROM tecnico_turnos t
   WHERE t.id_usuario_tecnico = p_id_tecnico AND t.estado_registro = true AND t.fecha BETWEEN p_desde AND p_hasta
   ORDER BY t.fecha ASC LIMIT 1;
$$;

CREATE FUNCTION fn_turno_listar(p_desde DATE, p_hasta DATE, p_id_tecnico INT, p_id_supervisor INT)
RETURNS TABLE (id_turno integer, id_usuario_tecnico integer, fecha date, turno character varying, notas character varying,
               registrado_por integer, fecha_registro timestamp with time zone, estado_registro boolean, tecnico_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT t.*, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_nombre
    FROM tecnico_turnos t
    INNER JOIN usuario u ON u.id_usuario = t.id_usuario_tecnico
   WHERE t.estado_registro = true
     AND (p_desde IS NULL OR t.fecha >= p_desde) AND (p_hasta IS NULL OR t.fecha <= p_hasta)
     AND (p_id_tecnico IS NULL OR t.id_usuario_tecnico = p_id_tecnico)
     AND (p_id_supervisor IS NULL OR t.id_usuario_tecnico IN (SELECT td.id_usuario FROM tecnico_detalle td
            INNER JOIN departamento_ti d ON d.id_departamento = td.id_departamento
            WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true AND td.estado_registro = true))
   ORDER BY t.fecha ASC,
            CASE t.turno WHEN 'MANANA' THEN 1 WHEN 'TARDE' THEN 2 WHEN 'NOCHE' THEN 3 WHEN 'GUARDIA_24X7' THEN 4 ELSE 5 END ASC,
            u.nombres ASC;
$$;

CREATE FUNCTION fn_turno_fila(p_id_turno INT)
RETURNS SETOF tecnico_turnos
LANGUAGE sql STABLE AS $$
  SELECT t.* FROM tecnico_turnos t WHERE t.id_turno = p_id_turno AND t.estado_registro = true;
$$;

-- ---------------------------------------------------------------------------
-- 7. Auditoría y cumplimiento
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_auditoria_indicadores()
RETURNS TABLE (eventos_auditoria integer, accesos_fallidos integer, cambios_sin_aprobacion integer, bajas_mes integer,
               informes_abiertos integer, cmdb_inconsistencias integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*)::int FROM auditoria_sistema l WHERE l.fecha_creacion >= now() - interval '30 days') AS eventos_auditoria,
         (SELECT COUNT(*)::int FROM registro_acceso la WHERE la.exitoso = false AND la.fecha >= now() - interval '7 days') AS accesos_fallidos,
         (SELECT COUNT(*)::int FROM cambio c WHERE c.estado_registro = true AND c.id_estado IN (5, 6)
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.decision = 'APROBADO' AND ca.estado_registro = true)) AS cambios_sin_aprobacion,
         (SELECT COUNT(*)::int FROM activo a WHERE a.estado_registro = true AND a.estado_activo = 'BAJA'
             AND a.fecha_inactivacion >= date_trunc('month', now())) AS bajas_mes,
         (SELECT COUNT(*)::int FROM informe_auditoria i WHERE i.estado_registro = true AND i.estado <> 'CERRADO') AS informes_abiertos,
         ((SELECT COUNT(*) FROM activo a WHERE a.estado_registro = true
              AND NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo AND ci.estado_registro = true))
          + (SELECT COUNT(*) FROM elemento_configuracion ci WHERE ci.estado_registro = true AND ci.id_activo IS NULL)
          + (SELECT COUNT(*) FROM elemento_configuracion ci WHERE ci.estado_registro = true
                AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci)))::int AS cmdb_inconsistencias;
$$;

CREATE FUNCTION fn_auditoria_cambios_irregulares(p_limite INT)
RETURNS TABLE (codigo_cambio character varying, titulo character varying, id_estado integer)
LANGUAGE sql STABLE AS $$
  SELECT c.codigo_cambio, c.titulo, c.id_estado FROM cambio c
   WHERE c.estado_registro = true AND c.id_estado IN (5, 6)
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.decision = 'APROBADO' AND ca.estado_registro = true)
   ORDER BY c.id_cambio DESC LIMIT p_limite;
$$;

CREATE FUNCTION fn_auditoria_autoaprobaciones(p_limite INT)
RETURNS TABLE (codigo_ticket character varying, titulo character varying)
LANGUAGE sql STABLE AS $$
  SELECT t.codigo_ticket, t.titulo
    FROM ticket_aprobacion ta
    JOIN ticket t ON t.id_ticket = ta.id_ticket
   WHERE ta.estado_registro = true AND ta.estado_decision = 'APROBADO' AND ta.id_usuario_aprobador = t.id_usuario_solicitante
   ORDER BY ta.fecha_decision DESC LIMIT p_limite;
$$;

CREATE FUNCTION fn_auditoria_bajas_sin_motivo(p_limite INT)
RETURNS TABLE (codigo_patrimonial character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.codigo_patrimonial FROM activo a
   WHERE a.estado_registro = true AND a.estado_activo = 'BAJA' AND (a.motivo_inactivacion IS NULL OR btrim(a.motivo_inactivacion) = '')
   ORDER BY a.fecha_inactivacion DESC NULLS LAST LIMIT p_limite;
$$;

CREATE FUNCTION fn_auditoria_universo()
RETURNS TABLE (tickets integer, cambios integer, bajas integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*) FROM ticket t WHERE t.estado_registro = true)::int AS tickets,
         (SELECT COUNT(*) FROM cambio c WHERE c.estado_registro = true)::int AS cambios,
         (SELECT COUNT(*) FROM activo a WHERE a.estado_registro = true AND a.estado_activo = 'BAJA')::int AS bajas;
$$;

CREATE FUNCTION fn_auditoria_muestra_tickets(p_cantidad INT)
RETURNS TABLE (id integer, codigo character varying, titulo character varying, estado character varying, responsable text,
               fecha_creacion timestamp with time zone)
LANGUAGE sql VOLATILE AS $$
  SELECT t.id_ticket AS id, t.codigo_ticket AS codigo, t.titulo, et.nombre AS estado, CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable, t.fecha_creacion
    FROM ticket t
    LEFT JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN usuario u ON u.id_usuario = t.id_usuario_solicitante
   WHERE t.estado_registro = true
   ORDER BY random() LIMIT p_cantidad;
$$;

CREATE FUNCTION fn_auditoria_muestra_cambios(p_cantidad INT)
RETURNS TABLE (id integer, codigo character varying, titulo character varying, estado text, responsable text,
               fecha_creacion timestamp with time zone)
LANGUAGE sql VOLATILE AS $$
  SELECT c.id_cambio AS id, c.codigo_cambio AS codigo, c.titulo,
         CASE c.id_estado WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
           WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
           WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable, c.fecha_creacion
    FROM cambio c
    LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true
   ORDER BY random() LIMIT p_cantidad;
$$;

CREATE FUNCTION fn_auditoria_muestra_bajas(p_cantidad INT)
RETURNS TABLE (id integer, codigo character varying, titulo text, estado character varying, responsable text,
               fecha_creacion timestamp with time zone)
LANGUAGE sql VOLATILE AS $$
  SELECT a.id_activo AS id, a.codigo_patrimonial AS codigo, a.marca || ' ' || a.modelo AS titulo, a.estado_activo AS estado,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable, a.fecha_inactivacion AS fecha_creacion
    FROM activo a
    LEFT JOIN usuario u ON u.id_usuario = a.usuario_inactivacion
   WHERE a.estado_registro = true AND a.estado_activo = 'BAJA'
   ORDER BY random() LIMIT p_cantidad;
$$;

CREATE FUNCTION fn_informe_listar()
RETURNS TABLE (id_informe integer, codigo_informe character varying, titulo character varying, periodo character varying,
               hallazgos text, recomendaciones text, estado character varying, fecha_creacion timestamp with time zone,
               fecha_cierre timestamp with time zone, auditor_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT i.id_informe, i.codigo_informe, i.titulo, i.periodo, i.hallazgos, i.recomendaciones, i.estado, i.fecha_creacion, i.fecha_cierre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS auditor_nombre
    FROM informe_auditoria i
    LEFT JOIN usuario u ON u.id_usuario = i.id_auditor
   WHERE i.estado_registro = true
   ORDER BY i.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_informe_existe(p_id_informe INT)
RETURNS TABLE (id_informe integer)
LANGUAGE sql STABLE AS $$
  SELECT i.id_informe FROM informe_auditoria i WHERE i.id_informe = p_id_informe AND i.estado_registro = true;
$$;

CREATE FUNCTION fn_evidencia_listar(p_id_informe INT)
RETURNS TABLE (id_evidencia integer, id_informe integer, descripcion text, contenido text, creado_en timestamp with time zone,
               creador_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT e.id_evidencia, e.id_informe, e.descripcion, e.contenido, e.creado_en, CONCAT(u.nombres, ' ', u.apellido_paterno) AS creador_nombre
    FROM informe_evidencia e
    LEFT JOIN usuario u ON u.id_usuario = e.creado_por
   WHERE e.id_informe = p_id_informe
   ORDER BY e.creado_en DESC;
$$;

CREATE FUNCTION fn_evidencia_fila(p_id INT)
RETURNS TABLE (id_evidencia integer, id_informe integer, descripcion text, contenido text, creado_en timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT e.id_evidencia, e.id_informe, e.descripcion, e.contenido, e.creado_en FROM informe_evidencia e WHERE e.id_evidencia = p_id;
$$;

CREATE FUNCTION fn_recertificacion_listar()
RETURNS TABLE (id_usuario integer, usuario_nombre text, correo_electronico character varying, id_perfil integer,
               perfil_nombre character varying, ultimo_acceso timestamp without time zone, ultima_decision character varying,
               fecha_decision timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, u.correo_electronico, p.id_perfil, p.nombre AS perfil_nombre,
         (SELECT MAX(la.fecha) FROM registro_acceso la WHERE la.id_usuario = u.id_usuario AND la.exitoso = true) AS ultimo_acceso,
         ra.decision AS ultima_decision, ra.fecha_decision
    FROM usuario u
    JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
    JOIN perfiles p ON p.id_perfil = up.id_perfil
    LEFT JOIN LATERAL (SELECT r.decision, r.fecha_decision FROM recertificacion_acceso r
                        WHERE r.id_usuario = u.id_usuario AND r.id_perfil = up.id_perfil
                        ORDER BY r.fecha_decision DESC LIMIT 1) ra ON true
   WHERE u.estado_registro = true
   ORDER BY u.apellido_paterno, u.nombres, p.nombre;
$$;

CREATE FUNCTION fn_recertificacion_fila(p_id INT)
RETURNS TABLE (id_recertificacion integer, id_usuario integer, id_perfil integer, decision character varying,
               fecha_decision timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recertificacion, r.id_usuario, r.id_perfil, r.decision, r.fecha_decision FROM recertificacion_acceso r WHERE r.id_recertificacion = p_id;
$$;

CREATE FUNCTION fn_usuario_perfil_asignado(p_id_usuario INT, p_id_perfil INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM usuario_perfiles up
          WHERE up.id_usuario = p_id_usuario AND up.id_perfil = p_id_perfil AND up.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_cumplimiento_autoaprobacion_tickets()
RETURNS TABLE (id_ticket_aprobacion integer, id_ticket integer, codigo_ticket character varying, titulo character varying,
               estado_decision character varying, fecha_decision timestamp with time zone, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT ta.id_ticket_aprobacion, ta.id_ticket, t.codigo_ticket, t.titulo, ta.estado_decision, ta.fecha_decision, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM ticket_aprobacion ta
    JOIN ticket t ON t.id_ticket = ta.id_ticket
    JOIN usuario u ON u.id_usuario = ta.id_usuario_aprobador
   WHERE ta.estado_registro = true AND ta.id_usuario_aprobador = t.id_usuario_solicitante
   ORDER BY ta.fecha_decision DESC;
$$;

CREATE FUNCTION fn_cumplimiento_autoaprobacion_cambios()
RETURNS TABLE (id_cambio_aprobacion integer, id_cambio integer, codigo_cambio character varying, titulo character varying,
               decision character varying, fecha_decision timestamp with time zone, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_cambio_aprobacion, ca.id_cambio, c.codigo_cambio, c.titulo, ca.decision, ca.fecha_decision, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM cambio_aprobacion ca
    JOIN cambio c ON c.id_cambio = ca.id_cambio
    JOIN usuario u ON u.id_usuario = ca.id_usuario_aprobador
   WHERE ca.estado_registro = true AND ca.id_usuario_aprobador = c.id_usuario_solicitante
   ORDER BY ca.fecha_decision DESC;
$$;

CREATE FUNCTION fn_cumplimiento_aprobador_resolutor()
RETURNS TABLE (id_ticket_aprobacion integer, codigo_ticket character varying, titulo character varying, estado_decision character varying,
               fecha_decision timestamp with time zone, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT ta.id_ticket_aprobacion, t.codigo_ticket, t.titulo, ta.estado_decision, ta.fecha_decision, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM ticket_aprobacion ta
    JOIN ticket t ON t.id_ticket = ta.id_ticket
    JOIN usuario u ON u.id_usuario = ta.id_usuario_aprobador
   WHERE ta.estado_registro = true AND t.id_usuario_asignado IS NOT NULL AND ta.id_usuario_aprobador = t.id_usuario_asignado
   ORDER BY ta.fecha_decision DESC;
$$;

CREATE FUNCTION fn_cumplimiento_perfiles_incompatibles()
RETURNS TABLE (id_usuario integer, usuario_nombre text, perfiles character varying[])
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, array_agg(p.nombre ORDER BY p.nombre) AS perfiles
    FROM usuario u
    JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
    JOIN perfiles p ON p.id_perfil = up.id_perfil
   WHERE u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
  HAVING COUNT(*) FILTER (WHERE up.id_perfil IN (2, 7)) > 1 OR COUNT(*) >= 4
   ORDER BY usuario_nombre;
$$;

CREATE FUNCTION fn_cumplimiento_cambios_sin_autorizacion()
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               fecha_creacion timestamp with time zone, solicitante_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso' ELSE 'Otro' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin, c.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_estado IN (5, 6)
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.decision = 'APROBADO' AND ca.estado_registro = true)
   ORDER BY c.id_cambio DESC;
$$;

CREATE FUNCTION fn_cumplimiento_cambios_fuera_ventana()
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               fecha_modificacion timestamp with time zone, motivo text, solicitante_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 3 THEN 'Aprobado' WHEN 4 THEN 'En Planificación' WHEN 6 THEN 'Exitoso' ELSE 'Otro' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin, c.fecha_modificacion,
         CASE WHEN c.id_estado IN (3, 4) AND c.ventana_fin < now() THEN 'Ventana vencida sin ejecutar'
              WHEN c.id_estado = 6 AND c.fecha_modificacion < c.ventana_inicio THEN 'Cerrado antes de la ventana'
              WHEN c.id_estado = 6 AND c.fecha_modificacion > c.ventana_fin + interval '1 day' THEN 'Cerrado fuera de la ventana'
              ELSE 'Irregular' END AS motivo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true
     AND ((c.id_estado IN (3, 4) AND c.ventana_fin < now())
          OR (c.id_estado = 6 AND (c.fecha_modificacion < c.ventana_inicio OR c.fecha_modificacion > c.ventana_fin + interval '1 day')))
   ORDER BY c.ventana_inicio DESC;
$$;

-- ---------------------------------------------------------------------------
-- 8. Escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_acceso_registrar(p_id_usuario INT, p_correo VARCHAR, p_exitoso BOOLEAN, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  -- Se recorta: un correo inventado y muy largo no debe impedir registrar el intento.
  INSERT INTO registro_acceso (id_usuario, correo_intento, exitoso, ip)
  VALUES (p_id_usuario, left(p_correo, 40), p_exitoso, left(p_ip, 45));
END $$;

-- Suma el intento fallido, bloquea al llegar al máximo y lo deja registrado.
-- El contador se incrementa en la base: intentos simultáneos no se pierden.
CREATE PROCEDURE sp_login_fallo(p_id_usuario INT, p_correo VARCHAR, p_ip VARCHAR, p_maximo INT, OUT intentos INT, OUT bloqueado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario AS u
     SET intentos_fallidos = LEAST(u.intentos_fallidos + 1, p_maximo),
         cuenta_bloqueada = u.cuenta_bloqueada OR u.intentos_fallidos + 1 >= p_maximo,
         bloqueado_hasta = CASE WHEN u.intentos_fallidos + 1 >= p_maximo THEN now() ELSE u.bloqueado_hasta END
   WHERE u.id_usuario = p_id_usuario
  RETURNING u.intentos_fallidos, u.intentos_fallidos >= p_maximo
       INTO sp_login_fallo.intentos, sp_login_fallo.bloqueado;

  CALL sp_acceso_registrar(p_id_usuario, p_correo, false, p_ip);
  IF sp_login_fallo.bloqueado THEN
    CALL sp_auditoria_registrar(p_id_usuario, 'SEGURIDAD', 'BLOQUEO_AUTOMATICO_INTENTOS',
         'Usuario bloqueado preventivamente tras 3 intentos fallidos de autenticación',
         jsonb_build_object('correo', p_correo, 'max_intentos', p_maximo), left(p_ip, 45));
  END IF;
END $$;

CREATE PROCEDURE sp_login_exito(p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET intentos_fallidos = 0, cuenta_bloqueada = false, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario;
END $$;

CREATE PROCEDURE sp_usuario_desbloquear(p_id_usuario INT, p_id_usuario_sesion INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario
     SET intentos_fallidos = 0, cuenta_bloqueada = false, bloqueado_hasta = NULL,
         usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now()
   WHERE id_usuario = p_id_usuario;
END $$;

CREATE PROCEDURE sp_usuario_cambiar_foto(p_id_usuario INT, p_foto TEXT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET foto_perfil = p_foto, usuario_modificacion = p_id_usuario, fecha_modificacion = now() WHERE id_usuario = p_id_usuario;
END $$;

-- La clave llega ya cifrada (hash).
CREATE PROCEDURE sp_usuario_cambiar_clave(p_id_usuario INT, p_huella_clave VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET clave = p_huella_clave, usuario_modificacion = p_id_usuario, fecha_modificacion = now() WHERE id_usuario = p_id_usuario;
END $$;

-- Deja al usuario con exactamente los perfiles indicados.
CREATE PROCEDURE sp_usuario_asignar_perfiles(p_id_usuario INT, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario_perfiles SET estado_registro = false WHERE id_usuario = p_id_usuario AND id_perfil <> ALL (p_perfiles);
  INSERT INTO usuario_perfiles (id_usuario, id_perfil, estado_registro)
  SELECT DISTINCT p_id_usuario, x, true FROM unnest(p_perfiles) AS x
  ON CONFLICT (id_usuario, id_perfil) DO UPDATE SET estado_registro = true;
END $$;

CREATE PROCEDURE sp_usuario_crear(
  p_dni VARCHAR, p_nombres VARCHAR, p_paterno VARCHAR, p_materno VARCHAR, p_celular VARCHAR, p_correo_personal VARCHAR,
  p_correo VARCHAR, p_huella_clave VARCHAR, p_id_area INT, p_nivel_prioridad INT, p_id_usuario_sesion INT, p_perfiles INT[],
  OUT id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO usuario AS u
    (dni, nombres, apellido_paterno, apellido_materno, celular, correo_personal, correo_electronico, clave,
     id_departamento_empresa, nivel_prioridad, usuario_creacion, estado_registro, debe_cambiar_clave)
  VALUES (p_dni, p_nombres, p_paterno, p_materno, p_celular, p_correo_personal, p_correo, p_huella_clave,
          p_id_area, p_nivel_prioridad, p_id_usuario_sesion, true, true)
  RETURNING u.id_usuario INTO sp_usuario_crear.id_usuario;
  CALL sp_usuario_asignar_perfiles(sp_usuario_crear.id_usuario, p_perfiles);
END $$;

-- p_huella_clave NULL conserva la clave; p_perfiles NULL conserva los perfiles.
CREATE PROCEDURE sp_usuario_actualizar(
  p_id_usuario INT, p_dni VARCHAR, p_nombres VARCHAR, p_paterno VARCHAR, p_materno VARCHAR, p_celular VARCHAR,
  p_correo_personal VARCHAR, p_correo VARCHAR, p_huella_clave VARCHAR, p_id_area INT, p_nivel_prioridad INT,
  p_id_usuario_sesion INT, p_perfiles INT[], p_accion VARCHAR, p_descripcion TEXT, p_detalles JSONB, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario
     SET dni = p_dni, nombres = p_nombres, apellido_paterno = p_paterno, apellido_materno = p_materno, celular = p_celular,
         correo_personal = p_correo_personal, correo_electronico = p_correo, clave = COALESCE(p_huella_clave, clave),
         id_departamento_empresa = p_id_area, nivel_prioridad = p_nivel_prioridad,
         usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now(),
         debe_cambiar_clave = debe_cambiar_clave OR p_huella_clave IS NOT NULL
   WHERE id_usuario = p_id_usuario;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_usuario_asignar_perfiles(p_id_usuario, p_perfiles);
  END IF;
  -- Los tickets antiguos sin área toman la del solicitante.
  IF p_id_area IS NOT NULL THEN
    UPDATE ticket SET id_departamento_empresa = p_id_area
     WHERE id_usuario_solicitante = p_id_usuario AND id_departamento_empresa IS NULL;
  END IF;
  CALL sp_auditoria_registrar(p_id_usuario_sesion, 'USUARIOS', p_accion, p_descripcion, p_detalles, p_ip);
END $$;

CREATE PROCEDURE sp_usuario_cambiar_estado(p_id_usuario INT, p_estado BOOLEAN, p_id_usuario_sesion INT, p_descripcion TEXT, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE usuario SET estado_registro = p_estado, usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now()
   WHERE id_usuario = p_id_usuario;
  CALL sp_auditoria_registrar(p_id_usuario_sesion, 'USUARIOS',
       (CASE WHEN p_estado THEN 'REACTIVAR_USUARIO' ELSE 'SUSPENDER_USUARIO' END)::varchar, p_descripcion,
       jsonb_build_object('id_usuario_afectado', p_id_usuario, 'nuevo_estado', p_estado), p_ip);
END $$;

-- Asigna las opciones y, con ellas, los menús de los que dependen.
CREATE PROCEDURE sp_perfil_agregar_opciones(p_id_perfil INT, p_opciones INT[])
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO opciones_menu_perfiles (id_opcion_menu, id_perfil, orden, estado_registro)
  SELECT x.id_opcion_menu, p_id_perfil, 1, true FROM fn_menu_opciones_con_padres(p_opciones) x
  ON CONFLICT (id_opcion_menu, id_perfil) DO UPDATE SET estado_registro = true;
END $$;

CREATE PROCEDURE sp_perfil_crear(p_nombre VARCHAR, p_descripcion VARCHAR, p_opciones INT[], OUT id_perfil INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO perfiles AS p (nombre, descripcion, estado_registro) VALUES (p_nombre, p_descripcion, true)
  RETURNING p.id_perfil INTO sp_perfil_crear.id_perfil;
  IF p_opciones IS NOT NULL THEN
    CALL sp_perfil_agregar_opciones(sp_perfil_crear.id_perfil, p_opciones);
  END IF;
END $$;

-- p_opciones NULL conserva el menú. p_vistas: {"id_opcion": ["vista", ...]}; NULL conserva las vistas.
CREATE PROCEDURE sp_perfil_actualizar(p_id_perfil INT, p_nombre VARCHAR, p_descripcion VARCHAR, p_opciones INT[], p_vistas JSONB)
LANGUAGE plpgsql AS $$
DECLARE r RECORD; v_vistas VARCHAR[];
BEGIN
  UPDATE perfiles SET nombre = p_nombre, descripcion = p_descripcion WHERE id_perfil = p_id_perfil;

  IF p_opciones IS NOT NULL THEN
    UPDATE opciones_menu_perfiles o SET estado_registro = false
     WHERE o.id_perfil = p_id_perfil
       AND o.id_opcion_menu NOT IN (SELECT x.id_opcion_menu FROM fn_menu_opciones_con_padres(p_opciones) x);
    CALL sp_perfil_agregar_opciones(p_id_perfil, p_opciones);
  END IF;

  IF p_vistas IS NOT NULL THEN
    FOR r IN SELECT e.key::int AS id_opcion, e.value AS lista FROM jsonb_each(p_vistas) e WHERE jsonb_typeof(e.value) = 'array' LOOP
      SELECT COALESCE(array_agg(x), '{}') INTO v_vistas FROM jsonb_array_elements_text(r.lista) AS x;
      UPDATE opciones_menu_vistas_perfiles v SET estado_registro = false
       WHERE v.id_perfil = p_id_perfil AND v.id_opcion_menu = r.id_opcion AND v.vista <> ALL (v_vistas);
      INSERT INTO opciones_menu_vistas_perfiles (id_opcion_menu, id_perfil, vista, estado_registro)
      SELECT DISTINCT r.id_opcion, p_id_perfil, x, true FROM unnest(v_vistas) AS x
      ON CONFLICT (id_opcion_menu, id_perfil, vista) DO UPDATE SET estado_registro = true;
    END LOOP;
  END IF;
END $$;

-- estado_registro vuelve NULL si el perfil no existe.
CREATE PROCEDURE sp_perfil_alternar_estado(p_id_perfil INT, OUT estado_registro BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE perfiles AS p SET estado_registro = NOT p.estado_registro WHERE p.id_perfil = p_id_perfil
  RETURNING p.estado_registro INTO sp_perfil_alternar_estado.estado_registro;
END $$;

CREATE PROCEDURE sp_notificacion_emitir(p_usuarios INT[], p_evento VARCHAR, p_titulo VARCHAR, p_mensaje TEXT, p_entidad_tipo VARCHAR, p_entidad_id INT, p_url VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO notificaciones (usuario_id, evento, titulo, mensaje, entidad_tipo, entidad_id, url_destino, leida, creada_en)
  SELECT x, p_evento, p_titulo, p_mensaje, p_entidad_tipo, p_entidad_id, p_url, false, CURRENT_TIMESTAMP FROM unnest(p_usuarios) AS x;
END $$;

-- p_id NULL marca todas las del usuario.
CREATE PROCEDURE sp_notificacion_marcar_leida(p_id INT, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE notificaciones SET leida = true, leida_en = CURRENT_TIMESTAMP
   WHERE usuario_id = p_id_usuario AND CASE WHEN p_id IS NULL THEN leida = false ELSE id = p_id END;
END $$;

CREATE PROCEDURE sp_departamento_empresa_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion VARCHAR, OUT id_departamento_empresa INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO departamento_empresa AS d (codigo, nombre, descripcion) VALUES (p_codigo, p_nombre, p_descripcion)
  RETURNING d.id_departamento_empresa INTO sp_departamento_empresa_crear.id_departamento_empresa;
END $$;

CREATE PROCEDURE sp_departamento_empresa_actualizar(p_id INT, p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion VARCHAR, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE departamento_empresa SET codigo = p_codigo, nombre = p_nombre, descripcion = p_descripcion, estado_registro = p_estado
   WHERE id_departamento_empresa = p_id;
END $$;

CREATE PROCEDURE sp_departamento_ti_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion VARCHAR, p_id_supervisor INT, p_ola_horas INT, p_ola_critico INT, OUT id_departamento INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO departamento_ti AS d (codigo, nombre, descripcion, id_supervisor, tiempo_ola_horas, tiempo_ola_critico_hrs, estado_registro)
  VALUES (p_codigo, p_nombre, p_descripcion, p_id_supervisor, p_ola_horas, p_ola_critico, true)
  RETURNING d.id_departamento INTO sp_departamento_ti_crear.id_departamento;
END $$;

CREATE PROCEDURE sp_departamento_ti_actualizar(p_id INT, p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion VARCHAR, p_id_supervisor INT, p_ola_horas INT, p_ola_critico INT, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE departamento_ti
     SET codigo = p_codigo, nombre = p_nombre, descripcion = p_descripcion, id_supervisor = p_id_supervisor,
         tiempo_ola_horas = p_ola_horas, tiempo_ola_critico_hrs = p_ola_critico, estado_registro = p_estado
   WHERE id_departamento = p_id;
END $$;

CREATE PROCEDURE sp_autorizacion_otorgar(p_id_usuario INT, p_tipo VARCHAR, p_otorgado_por INT, OUT id_autorizacion INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO colaborador_autorizacion AS a (id_usuario, tipo, otorgado_por, activo) VALUES (p_id_usuario, p_tipo, p_otorgado_por, true)
  ON CONFLICT (id_usuario, tipo) DO UPDATE SET activo = true, otorgado_por = EXCLUDED.otorgado_por, creado_en = now()
  RETURNING a.id_autorizacion INTO sp_autorizacion_otorgar.id_autorizacion;
END $$;

CREATE PROCEDURE sp_autorizacion_revocar(p_id INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE colaborador_autorizacion SET activo = false WHERE id_autorizacion = p_id;
END $$;

CREATE PROCEDURE sp_tecnico_retirar(p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_detalle SET estado_registro = false, estado_operativo = 'INACTIVO' WHERE id_usuario = p_id_usuario;
END $$;

CREATE PROCEDURE sp_tecnico_actualizar(p_id_usuario INT, p_estado VARCHAR, p_id_departamento INT, p_nivel INT, p_capacidad INT, p_especialidad VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_detalle
     SET estado_operativo = p_estado, id_departamento = p_id_departamento, nivel_soporte = p_nivel,
         capacidad_maxima_tickets = p_capacidad, especialidad_principal = p_especialidad
   WHERE id_usuario = p_id_usuario AND estado_registro = true;
END $$;

-- Da el perfil Técnico (2) y guarda sus datos en una sola operación.
CREATE PROCEDURE sp_tecnico_guardar(p_id_usuario INT, p_id_departamento INT, p_nivel INT, p_capacidad INT, p_estado VARCHAR, p_especialidad VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO usuario_perfiles (id_usuario, id_perfil, estado_registro) VALUES (p_id_usuario, 2, true)
  ON CONFLICT (id_usuario, id_perfil) DO UPDATE SET estado_registro = true;

  INSERT INTO tecnico_detalle (id_usuario, id_departamento, nivel_soporte, capacidad_maxima_tickets, estado_operativo, especialidad_principal, estado_registro)
  VALUES (p_id_usuario, p_id_departamento, p_nivel, p_capacidad, p_estado, p_especialidad, true)
  ON CONFLICT (id_usuario) DO UPDATE
     SET id_departamento = EXCLUDED.id_departamento, nivel_soporte = EXCLUDED.nivel_soporte,
         capacidad_maxima_tickets = EXCLUDED.capacidad_maxima_tickets, estado_operativo = EXCLUDED.estado_operativo,
         especialidad_principal = EXCLUDED.especialidad_principal, estado_registro = true;
END $$;

CREATE PROCEDURE sp_ausencia_crear(p_id_tecnico INT, p_id_reemplazo INT, p_desde TIMESTAMPTZ, p_hasta TIMESTAMPTZ, p_motivo VARCHAR, p_id_usuario INT, OUT id_ausencia INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tecnico_ausencias AS a (id_usuario_tecnico, id_usuario_reemplazo, fecha_desde, fecha_hasta, motivo, registrado_por, fecha_registro, estado_registro)
  VALUES (p_id_tecnico, p_id_reemplazo, p_desde, p_hasta, p_motivo, p_id_usuario, now(), true)
  RETURNING a.id_ausencia INTO sp_ausencia_crear.id_ausencia;
END $$;

CREATE PROCEDURE sp_ausencia_actualizar(p_id INT, p_id_tecnico INT, p_id_reemplazo INT, p_desde TIMESTAMPTZ, p_hasta TIMESTAMPTZ, p_motivo VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_ausencias
     SET id_usuario_tecnico = p_id_tecnico, id_usuario_reemplazo = p_id_reemplazo, fecha_desde = p_desde, fecha_hasta = p_hasta, motivo = p_motivo
   WHERE id_ausencia = p_id AND COALESCE(estado_registro, true) = true;
END $$;

CREATE PROCEDURE sp_ausencia_eliminar(p_id INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_ausencias SET estado_registro = false WHERE id_ausencia = p_id;
END $$;

CREATE PROCEDURE sp_turno_guardar(p_id_tecnico INT, p_fecha DATE, p_turno VARCHAR, p_notas VARCHAR, p_id_usuario INT, OUT id_turno INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tecnico_turnos AS t (id_usuario_tecnico, fecha, turno, notas, registrado_por, fecha_registro, estado_registro)
  VALUES (p_id_tecnico, p_fecha, p_turno, p_notas, p_id_usuario, now(), true)
  ON CONFLICT (id_usuario_tecnico, fecha, turno) DO UPDATE
     SET notas = EXCLUDED.notas, registrado_por = EXCLUDED.registrado_por, fecha_registro = now(), estado_registro = true
  RETURNING t.id_turno INTO sp_turno_guardar.id_turno;
END $$;

CREATE PROCEDURE sp_turno_eliminar(p_id INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_turnos SET estado_registro = false WHERE id_turno = p_id;
END $$;

CREATE PROCEDURE sp_informe_crear(p_titulo VARCHAR, p_periodo VARCHAR, p_hallazgos TEXT, p_recomendaciones TEXT, p_id_auditor INT,
  OUT id_informe INT, OUT codigo_informe VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE v_numero INT;
BEGIN
  -- Dos informes simultáneos no toman el mismo número.
  PERFORM pg_advisory_xact_lock(hashtext('informe_auditoria_codigo'));
  SELECT COUNT(*) + 1 INTO v_numero FROM informe_auditoria i WHERE EXTRACT(YEAR FROM i.fecha_creacion) = EXTRACT(YEAR FROM now());
  INSERT INTO informe_auditoria AS i (codigo_informe, titulo, periodo, hallazgos, recomendaciones, id_auditor)
  VALUES ('AUD-' || to_char(now(), 'YYYY') || '-' || lpad(v_numero::text, GREATEST(4, length(v_numero::text)), '0'),
          p_titulo, p_periodo, p_hallazgos, p_recomendaciones, p_id_auditor)
  RETURNING i.id_informe, i.codigo_informe INTO sp_informe_crear.id_informe, sp_informe_crear.codigo_informe;
END $$;

-- id_informe vuelve NULL si no existe.
CREATE PROCEDURE sp_informe_cambiar_estado(p_id INT, p_estado VARCHAR, OUT id_informe INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE informe_auditoria AS i
     SET estado = p_estado, fecha_cierre = CASE WHEN p_estado = 'CERRADO' THEN now() ELSE i.fecha_cierre END
   WHERE i.id_informe = p_id AND i.estado_registro = true
  RETURNING i.id_informe, i.estado INTO sp_informe_cambiar_estado.id_informe, sp_informe_cambiar_estado.estado;
END $$;

CREATE PROCEDURE sp_evidencia_crear(p_id_informe INT, p_descripcion TEXT, p_contenido TEXT, p_id_usuario INT, OUT id_evidencia INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO informe_evidencia AS e (id_informe, descripcion, contenido, creado_por)
  VALUES (p_id_informe, p_descripcion, p_contenido, p_id_usuario)
  RETURNING e.id_evidencia INTO sp_evidencia_crear.id_evidencia;
END $$;

CREATE PROCEDURE sp_recertificacion_registrar(p_id_usuario INT, p_id_perfil INT, p_decision VARCHAR, p_comentario TEXT, p_id_auditor INT, OUT id_recertificacion INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO recertificacion_acceso AS r (id_usuario, id_perfil, decision, comentario, id_auditor)
  VALUES (p_id_usuario, p_id_perfil, p_decision, p_comentario, p_id_auditor)
  RETURNING r.id_recertificacion INTO sp_recertificacion_registrar.id_recertificacion;
END $$;

-- ---------------------------------------------------------------------------
-- 9. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_login_usuario', 'fn_usuario_perfiles_activos', 'fn_mi_cuenta', 'fn_mi_cuenta_perfiles',
                'fn_mi_cuenta_tecnico', 'fn_usuario_clave', 'fn_usuario_listar', 'fn_usuario_perfiles_todos',
                'fn_usuario_buscar', 'fn_usuario_estado', 'fn_usuario_tiene_perfil', 'fn_usuario_otro_con_perfil',
                'fn_perfil_activos', 'fn_perfil_listar', 'fn_perfil_opciones', 'fn_perfil_por_nombre', 'fn_menu_opciones_con_padres',
                'fn_menu_por_perfil', 'fn_menu_por_usuario', 'fn_menu_vistas_perfil', 'fn_notificacion_contar',
                'fn_notificacion_listar', 'fn_feriado_activos', 'fn_departamento_empresa_activos', 'fn_departamento_empresa_listar',
                'fn_departamento_empresa_fila', 'fn_departamento_empresa_usuarios', 'fn_departamento_ti_listar',
                'fn_departamento_ti_detalle', 'fn_departamento_ti_tecnicos', 'fn_departamento_ti_fila', 'fn_departamento_ti_por_codigo',
                'fn_area_colaboradores', 'fn_usuario_departamento_empresa', 'fn_autorizacion_listar', 'fn_autorizacion_fila',
                'fn_autorizacion_en_area', 'fn_tecnico_del_supervisor', 'fn_tecnico_activo', 'fn_tecnico_fila',
                'fn_tecnico_listar', 'fn_ausencia_listar', 'fn_ausencia_cruzada', 'fn_ausencia_fila', 'fn_turno_en_rango',
                'fn_turno_listar', 'fn_turno_fila', 'fn_auditoria_indicadores', 'fn_auditoria_cambios_irregulares',
                'fn_auditoria_autoaprobaciones', 'fn_auditoria_bajas_sin_motivo', 'fn_auditoria_universo', 'fn_auditoria_muestra_tickets',
                'fn_auditoria_muestra_cambios', 'fn_auditoria_muestra_bajas', 'fn_informe_listar', 'fn_informe_existe',
                'fn_evidencia_listar', 'fn_evidencia_fila', 'fn_recertificacion_listar', 'fn_recertificacion_fila',
                'fn_usuario_perfil_asignado', 'fn_cumplimiento_autoaprobacion_tickets', 'fn_cumplimiento_autoaprobacion_cambios',
                'fn_cumplimiento_aprobador_resolutor', 'fn_cumplimiento_perfiles_incompatibles', 'fn_cumplimiento_cambios_sin_autorizacion',
                'fn_cumplimiento_cambios_fuera_ventana', 'sp_acceso_registrar', 'sp_login_fallo', 'sp_login_exito',
                'sp_usuario_desbloquear', 'sp_usuario_cambiar_foto', 'sp_usuario_cambiar_clave', 'sp_usuario_asignar_perfiles',
                'sp_usuario_crear', 'sp_usuario_actualizar', 'sp_usuario_cambiar_estado', 'sp_perfil_agregar_opciones',
                'sp_perfil_crear', 'sp_perfil_actualizar', 'sp_perfil_alternar_estado', 'sp_notificacion_emitir',
                'sp_notificacion_marcar_leida', 'sp_departamento_empresa_crear', 'sp_departamento_empresa_actualizar',
                'sp_departamento_ti_crear', 'sp_departamento_ti_actualizar', 'sp_autorizacion_otorgar', 'sp_autorizacion_revocar',
                'sp_tecnico_retirar', 'sp_tecnico_actualizar', 'sp_tecnico_guardar', 'sp_ausencia_crear', 'sp_ausencia_actualizar',
                'sp_ausencia_eliminar', 'sp_turno_guardar', 'sp_turno_eliminar', 'sp_informe_crear', 'sp_informe_cambiar_estado',
                'sp_evidencia_crear', 'sp_recertificacion_registrar']))
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.firma);
    FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.firma, rol);
      END IF;
    END LOOP;
  END LOOP;
END $$;



-- ####################  db/21_rutinas_operacion_plataforma.sql  ####################
-- ============================================================================
-- 21 · RUTINAS DE OPERACIÓN Y PLATAFORMA
-- ----------------------------------------------------------------------------
-- Paneles de inicio, contadores, recordatorios, auditoría, registro de accesos,
-- configuración, menú, reglas de notificación y salud del sistema. El código lee
-- con fn_ (FUNCTION) y escribe con sp_ (PROCEDURE).
--
-- Requiere 20 (nombres en español de los registros). Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_panel_admin_indicadores, fn_panel_admin_accesos, fn_panel_admin_auditoria, fn_panel_admin_usuarios_modificados,
  fn_panel_admin_usuarios_sin_perfil, fn_panel_solicitante_indicadores, fn_panel_solicitante_recientes,
  fn_panel_solicitante_articulos, fn_tecnico_contadores, fn_recordatorio_listar, fn_recordatorio_fila,
  fn_auditoria_listar, fn_auditoria_actividad_reciente, fn_acceso_listar, fn_configuracion_listar,
  fn_menu_admin_listar, fn_menu_admin_vistas, fn_menu_nivel, fn_regla_notificacion_listar, fn_regla_notificacion_fila,
  fn_mantenimiento_candidatos, fn_salud_base, fn_salud_conexiones, fn_salud_conteos, fn_tarea_programada_listar,
  sp_recordatorio_crear, sp_recordatorio_completar, sp_configuracion_editar, sp_mantenimiento_archivar_tickets,
  sp_menu_asignar_perfiles, sp_menu_crear, sp_menu_actualizar, sp_menu_alternar_estado, sp_regla_notificacion_crear,
  sp_regla_notificacion_actualizar, sp_tarea_programada_registrar;

-- ---------------------------------------------------------------------------
-- 1. Panel del Administrador
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_panel_admin_indicadores()
RETURNS TABLE (usuarios_activos integer, accesos_fallidos integer, logins_hoy integer, cambios_configuracion_30d integer,
               usuarios_sin_perfil integer, perfiles_activos integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*) FROM usuario u WHERE u.estado_registro = true)::int AS usuarios_activos,
         (SELECT COUNT(*) FROM registro_acceso r WHERE r.exitoso = false AND r.fecha >= now() - interval '7 days')::int AS accesos_fallidos,
         (SELECT COUNT(*) FROM registro_acceso r WHERE r.exitoso = true AND r.fecha >= date_trunc('day', now()))::int AS logins_hoy,
         (SELECT COUNT(*) FROM auditoria_sistema a WHERE a.fecha_creacion >= now() - interval '30 days')::int AS cambios_configuracion_30d,
         (SELECT COUNT(*) FROM usuario u WHERE u.estado_registro = true
             AND NOT EXISTS (SELECT 1 FROM usuario_perfiles up WHERE up.id_usuario = u.id_usuario AND up.estado_registro))::int AS usuarios_sin_perfil,
         (SELECT COUNT(*) FROM perfiles p WHERE p.estado_registro = true)::int AS perfiles_activos;
$$;

CREATE FUNCTION fn_panel_admin_accesos()
RETURNS TABLE (id_registro integer, correo_intento character varying, exitoso boolean, ip character varying,
               fecha timestamp without time zone, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT r.id_registro, r.correo_intento, r.exitoso, r.ip, r.fecha, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM registro_acceso r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario
   ORDER BY r.fecha DESC LIMIT 8;
$$;

CREATE FUNCTION fn_panel_admin_auditoria()
RETURNS TABLE (id_auditoria integer, modulo character varying, accion character varying, descripcion text,
               detalles jsonb, direccion_ip character varying, fecha_creacion timestamp with time zone, admin_nombre text,
               admin_correo character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.id_auditoria, a.modulo, a.accion, a.descripcion, a.detalles, a.direccion_ip, a.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS admin_nombre, u.correo_electronico AS admin_correo
    FROM auditoria_sistema a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
   ORDER BY a.fecha_creacion DESC LIMIT 8;
$$;

CREATE FUNCTION fn_panel_admin_usuarios_modificados()
RETURNS TABLE (id_usuario integer, nombre_completo text, correo_electronico character varying, celular character varying,
               fecha_modificacion timestamp without time zone, fecha_creacion timestamp without time zone,
               modificado_por text, perfiles_asignados text)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno, ' ', COALESCE(u.apellido_materno, '')) AS nombre_completo,
         u.correo_electronico, u.celular, u.fecha_modificacion, u.fecha_creacion, CONCAT(um.nombres, ' ', um.apellido_paterno) AS modificado_por,
         COALESCE((SELECT string_agg(p.nombre, ', ') FROM perfiles p
                     JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
                    WHERE up.id_usuario = u.id_usuario AND up.estado_registro = true), 'Sin perfiles') AS perfiles_asignados
    FROM usuario u
    LEFT JOIN usuario um ON um.id_usuario = u.usuario_modificacion
   WHERE u.estado_registro = true
   ORDER BY COALESCE(u.fecha_modificacion, u.fecha_creacion) DESC LIMIT 6;
$$;

CREATE FUNCTION fn_panel_admin_usuarios_sin_perfil()
RETURNS TABLE (id_usuario integer, nombre text, correo_electronico character varying, fecha_creacion timestamp without time zone)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT_WS(' ', u.nombres, u.apellido_paterno) AS nombre, u.correo_electronico, u.fecha_creacion
    FROM usuario u
   WHERE u.estado_registro = true
     AND NOT EXISTS (SELECT 1 FROM usuario_perfiles up WHERE up.id_usuario = u.id_usuario AND up.estado_registro)
   ORDER BY u.fecha_creacion DESC LIMIT 5;
$$;

-- ---------------------------------------------------------------------------
-- 2. Panel del Solicitante y contadores del Técnico
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_panel_solicitante_indicadores(p_id_usuario INT)
RETURNS TABLE (abiertos integer, en_espera integer, resueltos_30d integer, vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS abiertos,
         COUNT(*) FILTER (WHERE t.id_estado = 4)::int AS en_espera,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND COALESCE(t.fecha_resolucion, t.fecha_cierre) >= now() - interval '30 days')::int AS resueltos_30d,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM ticket t
   WHERE t.estado_registro = true AND t.id_usuario_solicitante = p_id_usuario;
$$;

CREATE FUNCTION fn_panel_solicitante_recientes(p_id_usuario INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, tipo character varying,
               estado character varying, color_estado character varying, fecha_creacion timestamp with time zone,
               fecha_limite_sla timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, tt.nombre AS tipo, et.nombre AS estado, et.color AS color_estado,
         t.fecha_creacion, t.fecha_limite_sla
    FROM ticket t
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    LEFT JOIN estado_ticket et ON et.id_estado = t.id_estado
   WHERE t.estado_registro = true AND t.id_usuario_solicitante = p_id_usuario
   ORDER BY t.fecha_creacion DESC LIMIT 6;
$$;

CREATE FUNCTION fn_panel_solicitante_articulos()
RETURNS TABLE (id_articulo integer, titulo character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.titulo FROM articulo_conocimiento a
   WHERE a.estado_registro = true AND a.estado_editorial = 'PUBLICADO'
   ORDER BY a.visitas DESC NULLS LAST, a.fecha_publicacion DESC NULLS LAST LIMIT 4;
$$;

CREATE FUNCTION fn_tecnico_contadores(p_id_usuario INT)
RETURNS TABLE (asignados integer, asignados_vencidos integer, pendientes integer, pendientes_criticos integer,
               problemas integer, candidatos_problema integer, cambios_implementar integer, cambios_en_ejecucion integer,
               mis_cambios integer, articulos_revision integer)
LANGUAGE sql STABLE AS $$
  WITH grupo AS (
      SELECT (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true) AS id_departamento)
  SELECT (SELECT COUNT(*)::int FROM ticket t WHERE t.id_usuario_asignado = p_id_usuario AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true) AS asignados,
         (SELECT COUNT(*)::int FROM ticket t WHERE t.id_usuario_asignado = p_id_usuario AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true
             AND ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now())) AS asignados_vencidos,
         pen.pendientes, pen.pendientes_criticos,
         (SELECT COUNT(*)::int FROM problema p WHERE p.id_usuario_asignado = p_id_usuario AND p.id_estado NOT IN (5, 6) AND p.estado_registro = true) AS problemas,
         -- Servicios con 3 o más incidentes en los últimos 7 días.
         (SELECT COUNT(*)::int FROM (SELECT t.id_servicio FROM ticket t
              WHERE t.id_tipo_ticket = 1 AND t.id_servicio IS NOT NULL AND t.fecha_creacion >= now() - interval '7 days' AND t.estado_registro = true
              GROUP BY t.id_servicio HAVING COUNT(*) >= 3) s) AS candidatos_problema,
         cam.por_implementar AS cambios_implementar, cam.en_ejecucion AS cambios_en_ejecucion,
         (SELECT COUNT(*)::int FROM cambio c WHERE c.id_usuario_solicitante = p_id_usuario AND c.id_estado NOT IN (6, 7, 8) AND c.estado_registro = true) AS mis_cambios,
         (SELECT COUNT(*)::int FROM articulo_conocimiento a WHERE a.id_autor = p_id_usuario AND a.estado_editorial = 'EN_REVISION' AND a.estado_registro = true) AS articulos_revision
    FROM grupo g
   CROSS JOIN LATERAL (SELECT COUNT(*)::int AS pendientes, COUNT(*) FILTER (WHERE t.id_prioridad IN (1, 2))::int AS pendientes_criticos
                         FROM ticket t
                        WHERE t.id_usuario_asignado IS NULL AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true
                          AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
                                           AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
                          AND (g.id_departamento IS NULL OR t.id_departamento = g.id_departamento)) pen
   CROSS JOIN LATERAL (SELECT COUNT(*)::int AS por_implementar, COUNT(*) FILTER (WHERE c.id_estado = 5)::int AS en_ejecucion
                         FROM cambio c
                        WHERE c.id_usuario_responsable = p_id_usuario AND c.id_estado IN (3, 4, 5) AND c.estado_registro = true) cam;
$$;

CREATE FUNCTION fn_recordatorio_listar(p_id_usuario INT)
RETURNS SETOF tecnico_recordatorios
LANGUAGE sql STABLE AS $$
  SELECT r.* FROM tecnico_recordatorios r WHERE r.id_usuario = p_id_usuario ORDER BY r.fecha_hora ASC;
$$;

CREATE FUNCTION fn_recordatorio_fila(p_id INT, p_id_usuario INT)
RETURNS SETOF tecnico_recordatorios
LANGUAGE sql STABLE AS $$
  SELECT r.* FROM tecnico_recordatorios r WHERE r.id_recordatorio = p_id AND r.id_usuario = p_id_usuario;
$$;

-- ---------------------------------------------------------------------------
-- 3. Auditoría y registro de accesos
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_auditoria_listar(p_modulo VARCHAR, p_accion VARCHAR, p_desde TIMESTAMPTZ, p_hasta DATE, p_buscar VARCHAR)
RETURNS TABLE (id_auditoria integer, id_usuario integer, usuario_nombre text, usuario_correo character varying,
               modulo character varying, accion character varying, descripcion text, detalles jsonb, direccion_ip character varying,
               fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT a.id_auditoria, a.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, u.correo_electronico AS usuario_correo,
         a.modulo, a.accion, a.descripcion, a.detalles, a.direccion_ip, a.fecha_creacion
    FROM auditoria_sistema a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
   WHERE (p_modulo IS NULL OR a.modulo = p_modulo)
     AND (p_accion IS NULL OR a.accion = p_accion)
     AND (p_desde IS NULL OR a.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR a.fecha_creacion <= p_hasta + interval '1 day')
     AND (p_buscar IS NULL OR a.descripcion ILIKE p_buscar OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_buscar
          OR a.modulo ILIKE p_buscar OR a.accion ILIKE p_buscar)
   ORDER BY a.fecha_creacion DESC LIMIT 200;
$$;

CREATE FUNCTION fn_auditoria_actividad_reciente()
RETURNS TABLE (id_auditoria integer, tecnico text, modulo character varying, accion character varying, descripcion text,
               fecha timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT a.id_auditoria, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico, a.modulo, a.accion, a.descripcion, a.fecha_creacion AS fecha
    FROM auditoria_sistema a
    JOIN usuario u ON u.id_usuario = a.id_usuario
   ORDER BY a.fecha_creacion DESC LIMIT 20;
$$;

CREATE FUNCTION fn_acceso_listar(p_exitoso BOOLEAN, p_buscar VARCHAR)
RETURNS TABLE (id_registro integer, id_usuario integer, usuario_nombre text, correo_intento character varying,
               exitoso boolean, ip character varying, fecha timestamp without time zone)
LANGUAGE sql STABLE AS $$
  SELECT r.id_registro, r.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, r.correo_intento, r.exitoso, r.ip, r.fecha
    FROM registro_acceso r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario
   WHERE (p_exitoso IS NULL OR r.exitoso = p_exitoso)
     AND (p_buscar IS NULL OR r.correo_intento ILIKE p_buscar OR r.ip ILIKE p_buscar OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_buscar)
   ORDER BY r.fecha DESC LIMIT 100;
$$;

-- ---------------------------------------------------------------------------
-- 4. Configuración, menú, reglas y salud del sistema
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_configuracion_listar(p_clave VARCHAR, p_categoria VARCHAR)
RETURNS TABLE (clave character varying, categoria character varying, descripcion character varying, valor jsonb,
               fecha_modificacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT c.clave, c.categoria, c.descripcion, c.valor, c.fecha_modificacion
    FROM configuracion_sistema c
   WHERE (p_clave IS NULL OR c.clave = p_clave) AND (p_categoria IS NULL OR c.categoria = p_categoria)
   ORDER BY c.categoria, c.clave;
$$;

CREATE FUNCTION fn_menu_admin_listar()
RETURNS TABLE (id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying,
               id_padre integer, nivel smallint, orden smallint, estado_registro boolean, nombre_padre character varying)
LANGUAGE sql STABLE AS $$
  SELECT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden, om.estado_registro,
         padre.nombre AS nombre_padre
    FROM opciones_menu om
    LEFT JOIN opciones_menu padre ON padre.id_opcion_menu = om.id_padre
   ORDER BY om.nivel ASC, om.orden ASC, om.id_opcion_menu ASC;
$$;

CREATE FUNCTION fn_menu_admin_vistas()
RETURNS TABLE (id_opcion_menu integer, id_perfil integer, vista character varying)
LANGUAGE sql STABLE AS $$
  SELECT v.id_opcion_menu, v.id_perfil, v.vista FROM opciones_menu_vistas_perfiles v
   WHERE v.estado_registro = true ORDER BY v.id_opcion_menu, v.id_perfil, v.vista;
$$;

CREATE FUNCTION fn_menu_nivel(p_id_opcion INT)
RETURNS TABLE (nivel smallint)
LANGUAGE sql STABLE AS $$
  SELECT o.nivel FROM opciones_menu o WHERE o.id_opcion_menu = p_id_opcion;
$$;

CREATE FUNCTION fn_regla_notificacion_listar()
RETURNS TABLE (id_regla integer, codigo_evento character varying, nombre character varying, descripcion text,
               canal character varying, plantilla jsonb, destinatarios text[], activa boolean, fecha_modificacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT r.id_regla, r.codigo_evento, r.nombre, r.descripcion, r.canal, r.plantilla, r.destinatarios, r.activa, r.fecha_modificacion
    FROM regla_notificacion r ORDER BY r.id_regla ASC;
$$;

CREATE FUNCTION fn_regla_notificacion_fila(p_id_regla INT)
RETURNS SETOF regla_notificacion
LANGUAGE sql STABLE AS $$
  SELECT r.* FROM regla_notificacion r WHERE r.id_regla = p_id_regla;
$$;

CREATE FUNCTION fn_mantenimiento_candidatos(p_fecha_corte TIMESTAMPTZ)
RETURNS TABLE (total integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM ticket t
   WHERE t.id_estado IN (6, 7) AND t.fecha_cierre < p_fecha_corte -- Cerrado o Cancelado;
$$;

CREATE FUNCTION fn_salud_base()
RETURNS TABLE (nombre name, version text, tamano text)
LANGUAGE sql STABLE AS $$
  SELECT current_database() AS nombre, version() AS version, pg_size_pretty(pg_database_size(current_database())) AS tamano;
$$;

CREATE FUNCTION fn_salud_conexiones()
RETURNS TABLE (activas integer, totales integer, maximo integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE s.state = 'active')::int AS activas, COUNT(*)::int AS totales,
         current_setting('max_connections')::int AS maximo
    FROM pg_stat_activity s WHERE s.datname = current_database();
$$;

CREATE FUNCTION fn_salud_conteos()
RETURNS TABLE (tabla text, registros integer)
LANGUAGE sql STABLE AS $$
  SELECT 'usuario' AS tabla, COUNT(*)::int AS registros FROM usuario
  UNION ALL SELECT 'ticket', COUNT(*)::int FROM ticket
  UNION ALL SELECT 'cambio', COUNT(*)::int FROM cambio
  UNION ALL SELECT 'problema', COUNT(*)::int FROM problema
  UNION ALL SELECT 'activo', COUNT(*)::int FROM activo
  UNION ALL SELECT 'articulo_conocimiento', COUNT(*)::int FROM articulo_conocimiento;
$$;

CREATE FUNCTION fn_tarea_programada_listar(p_id_tarea INT)
RETURNS TABLE (id_tarea integer, codigo text, nombre text, descripcion text, frecuencia text, ultima_ejecucion timestamp with time zone,
               proxima_ejecucion timestamp with time zone, estado text, duracion_ms integer, ultimo_resultado text,
               activo boolean)
LANGUAGE sql STABLE AS $$
  SELECT t.id_tarea, t.codigo, t.nombre, t.descripcion, t.frecuencia, t.ultima_ejecucion, t.proxima_ejecucion, t.estado,
         t.duracion_ms, t.ultimo_resultado, t.activo
    FROM tarea_programada t
   WHERE p_id_tarea IS NULL OR t.id_tarea = p_id_tarea
   ORDER BY t.nombre ASC;
$$;

-- ---------------------------------------------------------------------------
-- 5. Escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_recordatorio_crear(p_id_usuario INT, p_titulo VARCHAR, p_fecha TIMESTAMPTZ, p_objeto_tipo VARCHAR, p_objeto_id VARCHAR, OUT id_recordatorio INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO tecnico_recordatorios AS r (id_usuario, titulo, fecha_hora, objeto_tipo, objeto_id)
  VALUES (p_id_usuario, p_titulo, p_fecha, p_objeto_tipo, p_objeto_id)
  RETURNING r.id_recordatorio INTO sp_recordatorio_crear.id_recordatorio;
END $$;

CREATE PROCEDURE sp_recordatorio_completar(p_id INT, p_completado BOOLEAN, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tecnico_recordatorios SET completado = p_completado WHERE id_recordatorio = p_id AND id_usuario = p_id_usuario;
END $$;

-- Guarda la configuración y deja el valor anterior y el nuevo en la auditoría.
CREATE PROCEDURE sp_configuracion_editar(p_clave VARCHAR, p_categoria VARCHAR, p_descripcion VARCHAR, p_valor JSONB, p_id_usuario INT, p_texto TEXT, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE v_anterior JSONB; v_categoria VARCHAR;
BEGIN
  SELECT c.valor, c.categoria INTO v_anterior, v_categoria FROM configuracion_sistema c WHERE c.clave = p_clave FOR UPDATE;

  INSERT INTO configuracion_sistema AS c (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES (p_clave, COALESCE(v_categoria, p_categoria, 'GENERAL'), p_descripcion, p_valor, p_id_usuario, now())
  ON CONFLICT (clave) DO UPDATE
     SET valor = EXCLUDED.valor, descripcion = COALESCE(EXCLUDED.descripcion, c.descripcion),
         usuario_modificacion = EXCLUDED.usuario_modificacion, fecha_modificacion = now();

  CALL sp_auditoria_registrar(p_id_usuario, COALESCE(v_categoria, 'CONFIGURACION')::varchar, 'MODIFICAR_CONFIGURACION', p_texto,
       jsonb_build_object('anterior', v_anterior, 'nuevo', p_valor), p_ip);
END $$;

-- Archiva los tickets cerrados o cancelados antes de la fecha y lo deja en la auditoría.
CREATE PROCEDURE sp_mantenimiento_archivar_tickets(p_fecha_corte TIMESTAMPTZ, p_id_usuario INT, p_texto TEXT, p_detalles JSONB, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE ticket
     SET estado_registro = false, motivo_cancelacion = 'PURGA_HISTORICA_AUTOMATIZADA_POLITICA_DATOS'
   WHERE id_estado IN (6, 7) AND fecha_cierre < p_fecha_corte;
  CALL sp_auditoria_registrar(p_id_usuario, 'MANTENIMIENTO', 'PURGA_HISTORICA', p_texto, p_detalles, p_ip);
END $$;

-- Deja la opción visible exactamente para los perfiles indicados.
CREATE PROCEDURE sp_menu_asignar_perfiles(p_id_opcion INT, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE opciones_menu_perfiles SET estado_registro = false WHERE id_opcion_menu = p_id_opcion AND id_perfil <> ALL (p_perfiles);
  INSERT INTO opciones_menu_perfiles (id_opcion_menu, id_perfil, orden, estado_registro)
  SELECT DISTINCT p_id_opcion, x, 1, true FROM unnest(p_perfiles) AS x
  ON CONFLICT (id_opcion_menu, id_perfil) DO UPDATE SET estado_registro = true;
END $$;

CREATE PROCEDURE sp_menu_crear(p_nombre VARCHAR, p_url VARCHAR, p_descripcion VARCHAR, p_id_padre INT, p_nivel INT, p_orden INT, p_perfiles INT[], OUT id_opcion_menu INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO opciones_menu AS o (nombre, url_menu, descripcion, id_padre, nivel, orden, estado_registro)
  VALUES (p_nombre, p_url, p_descripcion, p_id_padre, p_nivel, p_orden, true)
  RETURNING o.id_opcion_menu INTO sp_menu_crear.id_opcion_menu;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_menu_asignar_perfiles(sp_menu_crear.id_opcion_menu, p_perfiles);
  END IF;
END $$;

-- p_perfiles NULL conserva los perfiles.
CREATE PROCEDURE sp_menu_actualizar(p_id_opcion INT, p_nombre VARCHAR, p_url VARCHAR, p_descripcion VARCHAR, p_id_padre INT, p_nivel INT, p_orden INT, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE opciones_menu
     SET nombre = p_nombre, url_menu = p_url, descripcion = p_descripcion, id_padre = p_id_padre, nivel = p_nivel, orden = p_orden
   WHERE id_opcion_menu = p_id_opcion;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_menu_asignar_perfiles(p_id_opcion, p_perfiles);
  END IF;
END $$;

-- estado_registro vuelve NULL si la opción no existe.
CREATE PROCEDURE sp_menu_alternar_estado(p_id_opcion INT, OUT estado_registro BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE opciones_menu AS o SET estado_registro = NOT o.estado_registro WHERE o.id_opcion_menu = p_id_opcion
  RETURNING o.estado_registro INTO sp_menu_alternar_estado.estado_registro;
END $$;

CREATE PROCEDURE sp_regla_notificacion_crear(p_evento VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_canal VARCHAR, p_plantilla JSONB, p_destinatarios TEXT[], p_activa BOOLEAN, p_id_usuario INT, OUT id_regla INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO regla_notificacion AS r (codigo_evento, nombre, descripcion, canal, plantilla, destinatarios, activa, usuario_modificacion, fecha_modificacion)
  VALUES (p_evento, p_nombre, p_descripcion, p_canal, p_plantilla, p_destinatarios, p_activa, p_id_usuario, now())
  RETURNING r.id_regla INTO sp_regla_notificacion_crear.id_regla;
END $$;

-- Los datos NULL conservan su valor.
CREATE PROCEDURE sp_regla_notificacion_actualizar(p_id_regla INT, p_nombre VARCHAR, p_descripcion TEXT, p_canal VARCHAR, p_plantilla JSONB, p_destinatarios TEXT[], p_activa BOOLEAN, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE regla_notificacion r
     SET nombre = COALESCE(p_nombre, r.nombre), descripcion = COALESCE(p_descripcion, r.descripcion), canal = COALESCE(p_canal, r.canal),
         plantilla = COALESCE(p_plantilla, r.plantilla), destinatarios = p_destinatarios, activa = COALESCE(p_activa, r.activa),
         usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE r.id_regla = p_id_regla;
END $$;

CREATE PROCEDURE sp_tarea_programada_registrar(p_id_tarea INT, p_intervalo INTERVAL, p_duracion_ms INT, p_resultado TEXT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE tarea_programada
     SET ultima_ejecucion = now(), proxima_ejecucion = now() + p_intervalo, estado = 'exitoso',
         duracion_ms = p_duracion_ms, ultimo_resultado = p_resultado
   WHERE id_tarea = p_id_tarea;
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
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_panel_admin_indicadores', 'fn_panel_admin_accesos', 'fn_panel_admin_auditoria', 'fn_panel_admin_usuarios_modificados',
                'fn_panel_admin_usuarios_sin_perfil', 'fn_panel_solicitante_indicadores', 'fn_panel_solicitante_recientes',
                'fn_panel_solicitante_articulos', 'fn_tecnico_contadores', 'fn_recordatorio_listar', 'fn_recordatorio_fila',
                'fn_auditoria_listar', 'fn_auditoria_actividad_reciente', 'fn_acceso_listar', 'fn_configuracion_listar',
                'fn_menu_admin_listar', 'fn_menu_admin_vistas', 'fn_menu_nivel', 'fn_regla_notificacion_listar',
                'fn_regla_notificacion_fila', 'fn_mantenimiento_candidatos', 'fn_salud_base', 'fn_salud_conexiones',
                'fn_salud_conteos', 'fn_tarea_programada_listar', 'sp_recordatorio_crear', 'sp_recordatorio_completar',
                'sp_configuracion_editar', 'sp_mantenimiento_archivar_tickets', 'sp_menu_asignar_perfiles',
                'sp_menu_crear', 'sp_menu_actualizar', 'sp_menu_alternar_estado', 'sp_regla_notificacion_crear',
                'sp_regla_notificacion_actualizar', 'sp_tarea_programada_registrar']))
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
       CASE WHEN to_regclass('public.auditoria_sistema') IS NOT NULL AND to_regclass('public.registro_acceso') IS NOT NULL AND to_regclass('public.log_acceso') IS NULL AND to_regclass('public.log_auditoria_sistema') IS NULL THEN 'OK' ELSE 'REVISAR' END AS resultado,
       'auditoria_sistema y registro_acceso' AS detalle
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
(SELECT 'Rutinas de seguridad y usuarios' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 68 AND COUNT(*) FILTER (WHERE prokind = 'p') = 34 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 68 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 34 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_login_usuario', 'fn_usuario_perfiles_activos', 'fn_mi_cuenta', 'fn_mi_cuenta_perfiles',
                'fn_mi_cuenta_tecnico', 'fn_usuario_clave', 'fn_usuario_listar', 'fn_usuario_perfiles_todos',
                'fn_usuario_buscar', 'fn_usuario_estado', 'fn_usuario_tiene_perfil', 'fn_usuario_otro_con_perfil',
                'fn_perfil_activos', 'fn_perfil_listar', 'fn_perfil_opciones', 'fn_perfil_por_nombre', 'fn_menu_opciones_con_padres',
                'fn_menu_por_perfil', 'fn_menu_por_usuario', 'fn_menu_vistas_perfil', 'fn_notificacion_contar',
                'fn_notificacion_listar', 'fn_feriado_activos', 'fn_departamento_empresa_activos', 'fn_departamento_empresa_listar',
                'fn_departamento_empresa_fila', 'fn_departamento_empresa_usuarios', 'fn_departamento_ti_listar',
                'fn_departamento_ti_detalle', 'fn_departamento_ti_tecnicos', 'fn_departamento_ti_fila', 'fn_departamento_ti_por_codigo',
                'fn_area_colaboradores', 'fn_usuario_departamento_empresa', 'fn_autorizacion_listar', 'fn_autorizacion_fila',
                'fn_autorizacion_en_area', 'fn_tecnico_del_supervisor', 'fn_tecnico_activo', 'fn_tecnico_fila',
                'fn_tecnico_listar', 'fn_ausencia_listar', 'fn_ausencia_cruzada', 'fn_ausencia_fila', 'fn_turno_en_rango',
                'fn_turno_listar', 'fn_turno_fila', 'fn_auditoria_indicadores', 'fn_auditoria_cambios_irregulares',
                'fn_auditoria_autoaprobaciones', 'fn_auditoria_bajas_sin_motivo', 'fn_auditoria_universo', 'fn_auditoria_muestra_tickets',
                'fn_auditoria_muestra_cambios', 'fn_auditoria_muestra_bajas', 'fn_informe_listar', 'fn_informe_existe',
                'fn_evidencia_listar', 'fn_evidencia_fila', 'fn_recertificacion_listar', 'fn_recertificacion_fila',
                'fn_usuario_perfil_asignado', 'fn_cumplimiento_autoaprobacion_tickets', 'fn_cumplimiento_autoaprobacion_cambios',
                'fn_cumplimiento_aprobador_resolutor', 'fn_cumplimiento_perfiles_incompatibles', 'fn_cumplimiento_cambios_sin_autorizacion',
                'fn_cumplimiento_cambios_fuera_ventana', 'sp_acceso_registrar', 'sp_login_fallo', 'sp_login_exito',
                'sp_usuario_desbloquear', 'sp_usuario_cambiar_foto', 'sp_usuario_cambiar_clave', 'sp_usuario_asignar_perfiles',
                'sp_usuario_crear', 'sp_usuario_actualizar', 'sp_usuario_cambiar_estado', 'sp_perfil_agregar_opciones',
                'sp_perfil_crear', 'sp_perfil_actualizar', 'sp_perfil_alternar_estado', 'sp_notificacion_emitir',
                'sp_notificacion_marcar_leida', 'sp_departamento_empresa_crear', 'sp_departamento_empresa_actualizar',
                'sp_departamento_ti_crear', 'sp_departamento_ti_actualizar', 'sp_autorizacion_otorgar', 'sp_autorizacion_revocar',
                'sp_tecnico_retirar', 'sp_tecnico_actualizar', 'sp_tecnico_guardar', 'sp_ausencia_crear', 'sp_ausencia_actualizar',
                'sp_ausencia_eliminar', 'sp_turno_guardar', 'sp_turno_eliminar', 'sp_informe_crear', 'sp_informe_cambiar_estado',
                'sp_evidencia_crear', 'sp_recertificacion_registrar']))
UNION ALL
(SELECT 'Rutinas de operación y plataforma' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 25 AND COUNT(*) FILTER (WHERE prokind = 'p') = 11 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 25 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 11 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_panel_admin_indicadores', 'fn_panel_admin_accesos', 'fn_panel_admin_auditoria', 'fn_panel_admin_usuarios_modificados',
                'fn_panel_admin_usuarios_sin_perfil', 'fn_panel_solicitante_indicadores', 'fn_panel_solicitante_recientes',
                'fn_panel_solicitante_articulos', 'fn_tecnico_contadores', 'fn_recordatorio_listar', 'fn_recordatorio_fila',
                'fn_auditoria_listar', 'fn_auditoria_actividad_reciente', 'fn_acceso_listar', 'fn_configuracion_listar',
                'fn_menu_admin_listar', 'fn_menu_admin_vistas', 'fn_menu_nivel', 'fn_regla_notificacion_listar',
                'fn_regla_notificacion_fila', 'fn_mantenimiento_candidatos', 'fn_salud_base', 'fn_salud_conexiones',
                'fn_salud_conteos', 'fn_tarea_programada_listar', 'sp_recordatorio_crear', 'sp_recordatorio_completar',
                'sp_configuracion_editar', 'sp_mantenimiento_archivar_tickets', 'sp_menu_asignar_perfiles',
                'sp_menu_crear', 'sp_menu_actualizar', 'sp_menu_alternar_estado', 'sp_regla_notificacion_crear',
                'sp_regla_notificacion_actualizar', 'sp_tarea_programada_registrar']));
