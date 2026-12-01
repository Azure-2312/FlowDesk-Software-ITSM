-- ============================================================================
-- 17 · RUTINAS DE TICKETS, SOLICITUDES Y APROBACIONES
-- ----------------------------------------------------------------------------
-- El código ya no lleva consultas de estos módulos: lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). Los permisos por perfil y las validaciones de
-- datos siguen en la aplicación.
--
-- Requiere 02, 10 y 11. Idempotente y en una sola transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================
BEGIN;

-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos y relaciones se conservan.
--    Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.servicio_workflow_paso') IS NOT NULL AND to_regclass('public.servicio_flujo_paso') IS NULL THEN
    ALTER TABLE servicio_workflow_paso RENAME TO servicio_flujo_paso;
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns
              WHERE table_schema = 'public' AND table_name = 'ticket_aprobacion' AND column_name = 'id_paso_workflow') THEN
    ALTER TABLE ticket_aprobacion RENAME COLUMN id_paso_workflow TO id_paso_flujo;
  END IF;
  -- Restricciones, secuencia e índices que conservaban el nombre anterior.
  FOR r IN SELECT c.conname, c.conrelid::regclass::text AS tabla FROM pg_constraint c
            WHERE c.connamespace = 'public'::regnamespace AND (c.conname LIKE '%servicio\_workflow\_paso%' OR c.conname LIKE '%id\_paso\_workflow%')
  LOOP
    EXECUTE format('ALTER TABLE %s RENAME CONSTRAINT %I TO %I', r.tabla, r.conname,
                   replace(replace(r.conname, 'servicio_workflow_paso', 'servicio_flujo_paso'), 'id_paso_workflow', 'id_paso_flujo'));
  END LOOP;
  FOR r IN SELECT c.relname, c.relkind FROM pg_class c
            WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('i', 'S')
              AND (c.relname LIKE '%servicio\_workflow\_paso%' OR c.relname LIKE '%id\_paso\_workflow%')
  LOOP
    EXECUTE format('ALTER %s public.%I RENAME TO %I', CASE r.relkind WHEN 'S' THEN 'SEQUENCE' ELSE 'INDEX' END, r.relname,
                   replace(replace(r.relname, 'servicio_workflow_paso', 'servicio_flujo_paso'), 'id_paso_workflow', 'id_paso_flujo'));
  END LOOP;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_ticket_catalogo_tipos, fn_ticket_catalogo_impactos, fn_ticket_catalogo_urgencias, fn_ticket_catalogo_prioridades,
  fn_ticket_catalogo_estados, fn_ticket_catalogo_motivos_espera, fn_ticket_catalogo_categorias,
  fn_ticket_catalogo_servicios, fn_ticket_catalogo_departamentos, fn_ticket_catalogo_ci, fn_ticket_catalogo_tecnicos,
  fn_ticket_matriz_prioridad, fn_ticket_prioridad_por_matriz, fn_ticket_prioridad_por_codigo,
  fn_ticket_clasificacion, fn_ticket_tipo_por_codigo, fn_ticket_servicio_activo, fn_ticket_servicio_primer_paso,
  fn_tecnico_departamento, fn_supervisor_tiene_departamento, fn_usuario_area, fn_usuario_nivel_prioridad,
  fn_tecnico_carga, fn_ticket_listar, fn_ticket_detalle, fn_ticket_obtener, fn_ticket_tipo, fn_ticket_para_comentar,
  fn_ticket_comentarios, fn_ticket_comentario, fn_ticket_aprobaciones, fn_ticket_adjuntos, fn_aprobacion_listar,
  fn_aprobacion_solicitud, fn_area_de_usuario, fn_area_indicadores, fn_area_cambios, fn_area_aprobaciones_negocio,
  fn_area_historial_decisiones, fn_area_activos, fn_area_licencias, fn_area_tickets_por_servicio,
  fn_area_resumen, fn_area_costo_licencias, sp_ticket_adjuntar_archivo, sp_ticket_comentar, sp_ticket_tomar;

-- ---------------------------------------------------------------------------
-- 1. Reglas y catálogos
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_ticket_catalogo_tipos()
RETURNS SETOF tipo_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM tipo_ticket x WHERE x.estado_registro = true ORDER BY x.id_tipo_ticket;
$$;

CREATE FUNCTION fn_ticket_catalogo_impactos()
RETURNS SETOF impacto_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM impacto_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_urgencias()
RETURNS SETOF urgencia_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM urgencia_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_prioridades()
RETURNS SETOF prioridad_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM prioridad_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_estados()
RETURNS SETOF estado_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM estado_ticket x WHERE x.estado_registro = true ORDER BY x.orden;
$$;

CREATE FUNCTION fn_ticket_catalogo_motivos_espera()
RETURNS SETOF motivo_espera_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM motivo_espera_ticket x WHERE x.estado_registro = true ORDER BY x.id_motivo_espera;
$$;

CREATE FUNCTION fn_ticket_catalogo_categorias()
RETURNS SETOF categoria_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM categoria_ticket x WHERE x.estado_registro = true ORDER BY x.id_categoria;
$$;

CREATE FUNCTION fn_ticket_catalogo_servicios()
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s LEFT JOIN categoria_ticket c ON c.id_categoria = s.id_categoria
   WHERE s.estado_registro = true AND (s.id_categoria IS NULL OR c.estado_registro = true)
   ORDER BY s.codigo_servicio;
$$;

CREATE FUNCTION fn_ticket_catalogo_departamentos(p_id_supervisor INT)
RETURNS SETOF departamento_ti
LANGUAGE sql STABLE AS $$
  SELECT d.* FROM departamento_ti d
   WHERE d.estado_registro = true AND d.id_supervisor = p_id_supervisor ORDER BY d.id_departamento;
$$;

CREATE FUNCTION fn_ticket_catalogo_ci()
RETURNS TABLE (id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, tipo_ci FROM elemento_configuracion WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_ticket_catalogo_tecnicos(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, nombre text, correo character varying, id_departamento integer, departamento_nombre character varying,
               nivel_soporte smallint, estado_operativo character varying, capacidad_maxima_tickets integer,
               tickets_activos integer)
LANGUAGE sql STABLE AS $$
  SELECT DISTINCT u.id_usuario,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo,
         td.id_departamento,
         dep.nombre AS departamento_nombre,
         td.nivel_soporte,
         COALESCE(td.estado_operativo, 'DISPONIBLE') AS estado_operativo,
         COALESCE(td.capacidad_maxima_tickets, 8) AS capacidad_maxima_tickets,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos
    FROM usuario u
    INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
    LEFT JOIN tecnico_detalle td ON td.id_usuario = u.id_usuario AND td.estado_registro = true
    LEFT JOIN departamento_ti dep ON dep.id_departamento = td.id_departamento
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario
   WHERE up.id_perfil = 2
     AND up.estado_registro = true
     AND u.estado_registro = true
     AND td.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, td.id_departamento, dep.nombre, td.nivel_soporte, td.estado_operativo, td.capacidad_maxima_tickets
   ORDER BY nombre;
$$;

CREATE FUNCTION fn_ticket_matriz_prioridad()
RETURNS TABLE (nivel_impacto integer, nivel_urgencia integer, codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT m.nivel_impacto, m.nivel_urgencia, p.codigo
    FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida';
$$;

CREATE FUNCTION fn_ticket_prioridad_por_matriz(p_nivel_impacto INT, p_nivel_urgencia INT)
RETURNS TABLE (codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT p.codigo FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida' AND m.nivel_impacto = p_nivel_impacto AND m.nivel_urgencia = p_nivel_urgencia;
$$;

CREATE FUNCTION fn_ticket_prioridad_por_codigo(p_codigo VARCHAR)
RETURNS TABLE (id_prioridad integer, tiempo_resolucion_horas integer, tiempo_primera_respuesta_hrs integer)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, tiempo_resolucion_horas, tiempo_primera_respuesta_hrs FROM prioridad_ticket WHERE codigo = p_codigo;
$$;

CREATE FUNCTION fn_ticket_clasificacion(p_id_impacto INT, p_id_urgencia INT, p_id_tipo_ticket INT, p_id_categoria INT)
RETURNS TABLE (nivel_impacto smallint, nivel_urgencia smallint, prefijo_codigo character varying, id_tipo_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT i.nivel FROM impacto_ticket i WHERE i.id_impacto = p_id_impacto) AS nivel_impacto,
         (SELECT u.nivel FROM urgencia_ticket u WHERE u.id_urgencia = p_id_urgencia) AS nivel_urgencia,
         (SELECT tt.prefijo_codigo FROM tipo_ticket tt WHERE tt.id_tipo_ticket = p_id_tipo_ticket) AS prefijo_codigo,
         (SELECT c.id_tipo_ticket FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true) AS id_tipo_categoria;
$$;

CREATE FUNCTION fn_ticket_tipo_por_codigo(p_codigo VARCHAR)
RETURNS TABLE (id_tipo_ticket integer)
LANGUAGE sql STABLE AS $$
  SELECT id_tipo_ticket FROM tipo_ticket WHERE codigo = p_codigo AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_servicio_activo(p_id_servicio INT)
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_servicio_primer_paso(p_id_servicio INT)
RETURNS TABLE (id_paso integer)
LANGUAGE sql STABLE AS $$
  SELECT id_paso FROM servicio_flujo_paso WHERE id_servicio = p_id_servicio AND estado_registro = true ORDER BY orden ASC LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- 2. Alcance del usuario
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_tecnico_departamento(p_id_usuario INT)
RETURNS TABLE (id_departamento integer)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM tecnico_detalle WHERE id_usuario = p_id_usuario AND estado_registro = true;
$$;

CREATE FUNCTION fn_supervisor_tiene_departamento(p_id_departamento INT, p_id_supervisor INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d
          WHERE d.id_departamento = p_id_departamento AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_usuario_area(p_id_usuario INT, p_solo_activo BOOLEAN)
RETURNS TABLE (id_departamento_empresa integer)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento_empresa FROM usuario
   WHERE id_usuario = p_id_usuario AND (NOT p_solo_activo OR estado_registro = true);
$$;

CREATE FUNCTION fn_usuario_nivel_prioridad(p_id_usuario INT)
RETURNS TABLE (nivel_prioridad integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(nivel_prioridad, 5) AS nivel_prioridad FROM usuario WHERE id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_tecnico_carga(p_id_tecnico INT, p_id_ticket_excluir INT)
RETURNS TABLE (total bigint)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(t.id_ticket) AS total
    FROM ticket t
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
   WHERE t.id_usuario_asignado = p_id_tecnico
     AND t.estado_registro = true
     AND t.id_estado IN (1, 2, 3, 4) -- en atención
     AND (p_id_ticket_excluir IS NULL OR t.id_ticket <> p_id_ticket_excluir);
$$;

-- ---------------------------------------------------------------------------
-- 3. Bandejas y detalle del ticket
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_ticket_listar(p_id_usuario INT, p_id_perfil INT, p_vista VARCHAR, p_id_tipo INT, p_id_prioridad INT, p_id_estado INT,
  p_id_departamento INT, p_id_servicio INT, p_estado_aprobacion VARCHAR, p_sla_vencido BOOLEAN,
  p_solicitante VARCHAR, p_tecnico VARCHAR, p_solo_asignados BOOLEAN, p_buscar VARCHAR)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer,
               categoria_nombre character varying, id_servicio integer, servicio_nombre character varying,
               servicio_codigo character varying, id_departamento integer, departamento_nombre character varying,
               departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying,
               id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying,
               impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint,
               id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying,
               estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean,
               id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer,
               solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer,
               tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text,
               fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone,
               fecha_modificacion timestamp with time zone, campos_adicionales jsonb, estado_registro boolean,
               comentarios_cantidad integer, adjuntos_cantidad integer)
LANGUAGE sql STABLE AS $$
  SELECT
      t.id_ticket,
      t.codigo_ticket,
      t.titulo,
      t.descripcion,
      t.id_tipo_ticket,
      tt.nombre as tipo_nombre,
      tt.codigo as tipo_codigo,
      t.id_categoria,
      cat.nombre as categoria_nombre,
      t.id_servicio,
      s.nombre as servicio_nombre,
      s.codigo_servicio as servicio_codigo,
      t.id_departamento,
      dep.nombre as departamento_nombre,
      dep.codigo as departamento_codigo,
      t.canal_comunicacion,
      t.estado_aprobacion,
      t.id_paso_actual,
      swp.nombre_paso as paso_actual_nombre,
      t.categoria_resolucion,
      t.calificacion_csat,
      t.comentario_csat,
      t.fecha_csat,
      t.tiempo_pausado_minutos,
      t.fecha_ultima_pausa,
      t.id_impacto,
      imp.nombre as impacto_nombre,
      imp.nivel as impacto_nivel,
      t.id_urgencia,
      urg.nombre as urgencia_nombre,
      urg.nivel as urgencia_nivel,
      t.id_prioridad,
      prio.codigo as prioridad_codigo,
      prio.nombre as prioridad_nombre,
      prio.color as prioridad_color,
      prio.tiempo_resolucion_horas,
      t.id_estado,
      et.codigo as estado_codigo,
      et.nombre as estado_nombre,
      et.color as estado_color,
      et.pausa_sla,
      et.es_terminal,
      t.id_motivo_espera,
      me.nombre as motivo_espera_nombre,
      t.id_usuario_solicitante,
      CONCAT(us.nombres, ' ', us.apellido_paterno) as solicitante_nombre,
      us.correo_electronico as solicitante_correo,
      t.id_usuario_asignado,
      CONCAT(ua.nombres, ' ', ua.apellido_paterno) as tecnico_nombre,
      ua.correo_electronico as tecnico_correo,
      t.solucion_aplicada,
      t.motivo_cancelacion,
      t.fecha_limite_sla,
      t.fecha_limite_respuesta_sla,
      t.fecha_primera_respuesta,
      t.fecha_resolucion,
      t.fecha_cierre,
      t.sla_cumplido,
      t.fecha_creacion,
      t.fecha_modificacion,
      t.campos_adicionales,
      t.estado_registro,
      (SELECT COUNT(*) FROM comentario_ticket c WHERE c.id_ticket = t.id_ticket AND c.estado_registro = true)::int as comentarios_cantidad,
      (SELECT COUNT(*) FROM adjunto_ticket a WHERE a.id_ticket = t.id_ticket AND a.estado_registro = true)::int as adjuntos_cantidad
    FROM vista_ticket t
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = t.id_categoria
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
      LEFT JOIN departamento_ti dep ON dep.id_departamento = t.id_departamento
    LEFT JOIN servicio_flujo_paso swp ON swp.id_paso = t.id_paso_actual
    INNER JOIN impacto_ticket imp ON imp.id_impacto = t.id_impacto
    INNER JOIN urgencia_ticket urg ON urg.id_urgencia = t.id_urgencia
    INNER JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN motivo_espera_ticket me ON me.id_motivo_espera = t.id_motivo_espera
    INNER JOIN usuario us ON us.id_usuario = t.id_usuario_solicitante
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true
     -- Técnico: solo su departamento resolutor (salvo en "mios")
     AND (p_id_perfil IS DISTINCT FROM 2 OR p_vista = 'mios'
          OR t.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true))
     -- Gestor de Área: solo su área de negocio
     AND (p_id_perfil IS DISTINCT FROM 5
          OR t.id_departamento_empresa = (SELECT u1.id_departamento_empresa FROM usuario u1 WHERE u1.id_usuario = p_id_usuario)
          OR t.id_usuario_solicitante IN (SELECT u2.id_usuario FROM usuario u2
               WHERE u2.id_departamento_empresa = (SELECT u3.id_departamento_empresa FROM usuario u3 WHERE u3.id_usuario = p_id_usuario)))
     -- Supervisor: solo los grupos de TI que supervisa (salvo en "mios")
     AND (p_id_perfil IS DISTINCT FROM 4 OR p_vista = 'mios'
          OR t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_usuario AND d.estado_registro = true))
     -- Solicitante: solo sus propios tickets
     AND (p_id_perfil IS DISTINCT FROM 3 OR t.id_usuario_solicitante = p_id_usuario OR t.usuario_creacion = p_id_usuario)
     -- Vista
     AND CASE p_vista
           WHEN 'mios' THEN (t.id_usuario_solicitante = p_id_usuario OR t.usuario_creacion = p_id_usuario)
           WHEN 'asignados' THEN t.id_usuario_asignado = p_id_usuario AND (t.id_estado IN (1, 2, 3, 4))
           WHEN 'bandeja' THEN t.id_usuario_asignado IS NULL AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
           WHEN 'en_atencion' THEN (t.id_estado IN (1, 2, 3, 4))
           WHEN 'resueltos' THEN t.id_estado IN (5, 6)
           WHEN 'aprobaciones' THEN t.estado_aprobacion = 'PENDIENTE_APROBACION'
                AND (p_id_perfil IS DISTINCT FROM 5
                     OR t.id_departamento_empresa = (SELECT u4.id_departamento_empresa FROM usuario u4 WHERE u4.id_usuario = p_id_usuario))
           WHEN 'departamento' THEN p_id_departamento IS NULL OR t.id_departamento = p_id_departamento
           ELSE true
         END
     -- Filtros opcionales
     AND (p_id_tipo IS NULL OR t.id_tipo_ticket = p_id_tipo)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
     AND (p_id_estado IS NULL OR t.id_estado = p_id_estado)
     AND (p_id_departamento IS NULL OR p_vista = 'departamento' OR p_id_perfil IN (2, 5) OR t.id_departamento = p_id_departamento)
     AND (p_id_servicio IS NULL OR t.id_servicio = p_id_servicio)
     AND (p_estado_aprobacion IS NULL OR t.estado_aprobacion = p_estado_aprobacion)
     AND (p_sla_vencido IS NULL OR CASE WHEN p_sla_vencido THEN ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) ELSE NOT ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) END)
     AND (p_solicitante IS NULL OR CONCAT(us.nombres, ' ', us.apellido_paterno) ILIKE p_solicitante OR us.correo_electronico ILIKE p_solicitante)
     AND (p_tecnico IS NULL OR CONCAT(ua.nombres, ' ', ua.apellido_paterno) ILIKE p_tecnico OR ua.correo_electronico ILIKE p_tecnico)
     AND (NOT p_solo_asignados OR t.id_usuario_asignado = p_id_usuario)
     AND (p_buscar IS NULL OR t.codigo_ticket ILIKE p_buscar OR t.titulo ILIKE p_buscar OR t.descripcion ILIKE p_buscar)
   ORDER BY CASE WHEN p_vista = 'mios' THEN t.fecha_creacion END DESC,
            prio.nivel ASC, t.fecha_limite_sla ASC, t.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_ticket_detalle(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer,
               categoria_nombre character varying, id_servicio integer, servicio_nombre character varying,
               servicio_codigo character varying, servicio_requiere_aprobacion boolean, id_departamento integer,
               id_departamento_empresa integer, departamento_empresa_nombre character varying, departamento_nombre character varying,
               departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying,
               id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying,
               impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint,
               id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying,
               estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean,
               id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer,
               solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer,
               tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text,
               fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone,
               fecha_modificacion timestamp with time zone, campos_adicionales jsonb, id_problema integer,
               es_incidente_mayor boolean, cambios_vinculados json, codigo_problema character varying, problema_titulo character varying,
               id_ci integer, codigo_ci character varying, ci_nombre character varying, fecha_reapertura timestamp with time zone,
               motivo_reapertura text, conteo_reaperturas integer, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT
      t.id_ticket,
      t.codigo_ticket,
      t.titulo,
      t.descripcion,
      t.id_tipo_ticket,
      tt.nombre as tipo_nombre,
      tt.codigo as tipo_codigo,
      t.id_categoria,
      cat.nombre as categoria_nombre,
      t.id_servicio,
      s.nombre as servicio_nombre,
      s.codigo_servicio as servicio_codigo,
      s.requiere_aprobacion as servicio_requiere_aprobacion,
      t.id_departamento,
      t.id_departamento_empresa,
      de.nombre as departamento_empresa_nombre,
      dep.nombre as departamento_nombre,
      dep.codigo as departamento_codigo,
      t.canal_comunicacion,
      t.estado_aprobacion,
      t.id_paso_actual,
      swp.nombre_paso as paso_actual_nombre,
      t.categoria_resolucion,
      t.calificacion_csat,
      t.comentario_csat,
      t.fecha_csat,
      t.tiempo_pausado_minutos,
      t.fecha_ultima_pausa,
      t.id_impacto,
      imp.nombre as impacto_nombre,
      imp.nivel as impacto_nivel,
      t.id_urgencia,
      urg.nombre as urgencia_nombre,
      urg.nivel as urgencia_nivel,
      t.id_prioridad,
      prio.codigo as prioridad_codigo,
      prio.nombre as prioridad_nombre,
      prio.color as prioridad_color,
      prio.tiempo_resolucion_horas,
      t.id_estado,
      et.codigo as estado_codigo,
      et.nombre as estado_nombre,
      et.color as estado_color,
      et.pausa_sla,
      et.es_terminal,
      t.id_motivo_espera,
      me.nombre as motivo_espera_nombre,
      t.id_usuario_solicitante,
      CONCAT(us.nombres, ' ', us.apellido_paterno) as solicitante_nombre,
      us.correo_electronico as solicitante_correo,
      t.id_usuario_asignado,
      CONCAT(ua.nombres, ' ', ua.apellido_paterno) as tecnico_nombre,
      ua.correo_electronico as tecnico_correo,
      t.solucion_aplicada,
      t.motivo_cancelacion,
      t.fecha_limite_sla,
      t.fecha_limite_respuesta_sla,
      t.fecha_primera_respuesta,
      t.fecha_resolucion,
      t.fecha_cierre,
      t.sla_cumplido,
      t.fecha_creacion,
      t.fecha_modificacion,
      t.campos_adicionales,
      t.id_problema,
      t.es_incidente_mayor,
      (SELECT COALESCE(json_agg(json_build_object(
                'id_cambio', c.id_cambio, 'codigo_cambio', c.codigo_cambio, 'titulo', c.titulo,
                'estado', CASE c.id_estado WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
                          WHEN 4 THEN 'En planificación' WHEN 5 THEN 'En ejecución' WHEN 6 THEN 'Exitoso'
                          WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' END)
              ORDER BY c.id_cambio), '[]'::json)
         FROM cambio c
        WHERE c.estado_registro = true
          AND (c.id_solicitud_origen = t.id_ticket OR c.id_incidente_origen = t.id_ticket)) AS cambios_vinculados,
      p.codigo_problema,
      p.titulo as problema_titulo,
      t.id_ci,
      ci.codigo_ci,
      ci.nombre as ci_nombre,
      t.fecha_reapertura,
      t.motivo_reapertura,
      COALESCE(t.conteo_reaperturas, 0) as conteo_reaperturas,
      t.estado_registro
    FROM vista_ticket t
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = t.id_categoria
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
    LEFT JOIN departamento_ti dep ON dep.id_departamento = t.id_departamento
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = t.id_departamento_empresa
    LEFT JOIN servicio_flujo_paso swp ON swp.id_paso = t.id_paso_actual
    INNER JOIN impacto_ticket imp ON imp.id_impacto = t.id_impacto
    INNER JOIN urgencia_ticket urg ON urg.id_urgencia = t.id_urgencia
    INNER JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN motivo_espera_ticket me ON me.id_motivo_espera = t.id_motivo_espera
    INNER JOIN usuario us ON us.id_usuario = t.id_usuario_solicitante
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
    LEFT JOIN problema p ON p.id_problema = t.id_problema
    LEFT JOIN elemento_configuracion ci ON ci.id_ci = t.id_ci
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_obtener(p_id_ticket INT, p_solo_activo BOOLEAN)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer,
               id_estado integer, id_motivo_espera integer, id_usuario_solicitante integer, id_usuario_asignado integer,
               solucion_aplicada text, motivo_cancelacion text, fecha_limite_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, usuario_creacion integer, fecha_creacion timestamp with time zone,
               usuario_modificacion integer, fecha_modificacion timestamp with time zone, estado_registro boolean,
               id_servicio integer, id_departamento integer, canal_comunicacion character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, campos_adicionales jsonb, id_ci integer, fecha_reapertura timestamp with time zone,
               motivo_reapertura text, conteo_reaperturas integer, id_departamento_empresa integer, fecha_limite_respuesta_sla timestamp with time zone,
               id_problema integer, es_incidente_mayor boolean, estado_aprobacion character varying, id_paso_actual integer)
LANGUAGE sql STABLE AS $$
  SELECT v.* FROM vista_ticket v WHERE v.id_ticket = p_id_ticket AND (NOT p_solo_activo OR v.estado_registro = true);
$$;

CREATE FUNCTION fn_ticket_tipo(p_id_ticket INT)
RETURNS TABLE (id_tipo_ticket integer)
LANGUAGE sql STABLE AS $$
  SELECT id_tipo_ticket FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_para_comentar(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, id_usuario_solicitante integer, id_usuario_asignado integer, id_departamento integer,
               id_departamento_empresa integer, id_estado integer)
LANGUAGE sql STABLE AS $$
  SELECT id_ticket, id_usuario_solicitante, id_usuario_asignado, id_departamento, id_departamento_empresa, id_estado
    FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_comentarios(p_id_ticket INT, p_con_internos BOOLEAN)
RETURNS TABLE (id_comentario integer, id_ticket integer, id_usuario integer, usuario_nombre text, usuario_correo character varying,
               comentario text, es_interno boolean, id_estado_cambiado integer, estado_nombre character varying,
               fecha_creacion timestamp with time zone, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT
      c.id_comentario,
      c.id_ticket,
      c.id_usuario,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as usuario_nombre,
      u.correo_electronico as usuario_correo,
      c.comentario,
      c.es_interno,
      c.id_estado_cambiado,
      et.nombre as estado_nombre,
      c.fecha_creacion,
      c.estado_registro
    FROM comentario_ticket c
    INNER JOIN usuario u ON u.id_usuario = c.id_usuario
    LEFT JOIN estado_ticket et ON et.id_estado = c.id_estado_cambiado
   WHERE c.id_ticket = p_id_ticket AND c.estado_registro = true
     AND (p_con_internos OR c.es_interno = false)
   ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_ticket_comentario(p_id_comentario INT)
RETURNS SETOF comentario_ticket
LANGUAGE sql STABLE AS $$
  SELECT c.* FROM comentario_ticket c WHERE c.id_comentario = p_id_comentario;
$$;

CREATE FUNCTION fn_ticket_aprobaciones(p_id_ticket INT)
RETURNS TABLE (id_ticket_aprobacion integer, id_ticket integer, id_usuario_aprobador integer, aprobador_nombre text,
               aprobador_correo character varying, id_paso_flujo integer, estado_decision character varying,
               comentario text, fecha_decision timestamp with time zone, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT
      ta.id_ticket_aprobacion,
      ta.id_ticket,
      ta.id_usuario_aprobador,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as aprobador_nombre,
      u.correo_electronico as aprobador_correo,
      ta.id_paso_flujo,
      ta.estado_decision,
      ta.comentario,
      ta.fecha_decision,
      ta.estado_registro
    FROM ticket_aprobacion ta
    INNER JOIN usuario u ON u.id_usuario = ta.id_usuario_aprobador
    WHERE ta.id_ticket = p_id_ticket AND ta.estado_registro = true
    ORDER BY ta.fecha_decision ASC;
$$;

CREATE FUNCTION fn_ticket_adjuntos(p_id_ticket INT)
RETURNS TABLE (id_adjunto integer, id_ticket integer, nombre_archivo character varying, tipo_mime character varying,
               tamano_bytes integer, datos_base64 text, id_usuario_subio integer, usuario_nombre text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT
      a.id_adjunto,
      a.id_ticket,
      a.nombre_archivo,
      a.tipo_mime,
      a.tamano_bytes,
      a.datos_base64,
      a.id_usuario_subio,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as usuario_nombre,
      a.fecha_creacion
    FROM adjunto_ticket a
    INNER JOIN usuario u ON u.id_usuario = a.id_usuario_subio
    WHERE a.id_ticket = p_id_ticket AND a.estado_registro = true
    ORDER BY a.fecha_creacion ASC;
$$;

-- ---------------------------------------------------------------------------
-- 4. Aprobaciones de solicitudes
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_aprobacion_listar(p_id_usuario INT, p_solo_su_area BOOLEAN, p_historial BOOLEAN)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer,
               id_estado integer, id_usuario_solicitante integer, id_departamento integer, id_departamento_empresa integer,
               fecha_creacion timestamp with time zone, fecha_limite_sla timestamp with time zone, estado_aprobacion character varying,
               id_paso_actual integer, solicitante_nombre text, solicitante_correo character varying, categoria_nombre character varying,
               prioridad_codigo character varying, estado_nombre character varying, estado_color character varying,
               estado_decision character varying, comentario_decision text, fecha_decision timestamp with time zone,
               aprobador_nombre text, es_solicitante_propietario boolean, puede_dictaminar boolean)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.descripcion, t.id_tipo_ticket, t.id_categoria, t.id_impacto, t.id_urgencia,
         t.id_prioridad, t.id_estado, t.id_usuario_solicitante, t.id_departamento, t.id_departamento_empresa, t.fecha_creacion,
         t.fecha_limite_sla, ts.estado_aprobacion, ts.id_paso_actual,
         u.nombres || ' ' || u.apellido_paterno AS solicitante_nombre,
         u.correo_electronico AS solicitante_correo,
         c.nombre AS categoria_nombre, p.codigo AS prioridad_codigo, et.nombre AS estado_nombre, et.color AS estado_color,
         ult_ap.estado_decision, ult_ap.comentario AS comentario_decision, ult_ap.fecha_decision, ult_ap.aprobador_nombre,
         (t.id_usuario_solicitante = p_id_usuario) AS es_solicitante_propietario,
         (t.id_usuario_solicitante <> p_id_usuario) AS puede_dictaminar
    FROM ticket t
    INNER JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket
    INNER JOIN usuario u ON u.id_usuario = t.id_usuario_solicitante
    INNER JOIN categoria_ticket c ON c.id_categoria = t.id_categoria
    INNER JOIN prioridad_ticket p ON p.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN LATERAL (
      SELECT ta.estado_decision, ta.comentario, ta.fecha_decision,
             CONCAT(uap.nombres, ' ', uap.apellido_paterno) AS aprobador_nombre
        FROM ticket_aprobacion ta
        LEFT JOIN usuario uap ON uap.id_usuario = ta.id_usuario_aprobador
       WHERE ta.id_ticket = t.id_ticket AND ta.estado_registro = true
       ORDER BY ta.fecha_decision DESC
       LIMIT 1
    ) ult_ap ON true
   WHERE t.estado_registro = true
     AND CASE WHEN p_historial THEN ts.estado_aprobacion IN ('APROBADO', 'RECHAZADO') ELSE ts.estado_aprobacion = 'PENDIENTE_APROBACION' END
     AND (NOT p_solo_su_area
          OR t.id_departamento_empresa = (SELECT ux.id_departamento_empresa FROM usuario ux WHERE ux.id_usuario = p_id_usuario))
   ORDER BY CASE WHEN p_historial THEN COALESCE(ult_ap.fecha_decision, t.fecha_modificacion, t.fecha_creacion) END DESC,
            CASE WHEN NOT p_historial THEN p.nivel END ASC,
            CASE WHEN NOT p_historial THEN t.fecha_creacion END ASC
   LIMIT CASE WHEN p_historial THEN 100 END;
$$;

CREATE FUNCTION fn_aprobacion_solicitud(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, id_tipo_ticket integer,
               id_usuario_solicitante integer, id_departamento_empresa integer, id_estado integer, estado_aprobacion character varying,
               id_paso_actual integer)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_tipo_ticket, t.id_usuario_solicitante, t.id_departamento_empresa,
         t.id_estado, ts.estado_aprobacion, ts.id_paso_actual
    FROM ticket t
    INNER JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$$;

-- ---------------------------------------------------------------------------
-- 5. Portal del Gestor de Área
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_area_de_usuario(p_id_usuario INT)
RETURNS TABLE (id_departamento_empresa integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_departamento_empresa, d.nombre
    FROM usuario u
    JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.id_usuario = p_id_usuario AND d.estado_registro = true;
$$;

CREATE FUNCTION fn_area_indicadores(p_id_area INT)
RETURNS TABLE (abiertos integer, cerrados integer, aprobaciones_pendientes integer, vencidos integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE NOT (t.id_estado IN (1, 2, 3, 4)))::int AS cerrados,
         COUNT(*) FILTER (WHERE t.estado_aprobacion = 'PENDIENTE_APROBACION')::int AS aprobaciones_pendientes,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM vista_ticket t
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area;
$$;

CREATE FUNCTION fn_area_cambios(p_id_area INT, p_dias_atras INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               impacto_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 3 THEN 'Aprobado' WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' ELSE 'Programado' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin, it.nombre AS impacto_nombre
    FROM cambio c
    LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
   WHERE c.estado_registro = true AND c.id_estado IN (3, 4, 5)
     AND c.ventana_fin >= now() - make_interval(days => p_dias_atras)
     AND (c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento_empresa = p_id_area)
            OR c.id_incidente_origen IN (SELECT t.id_ticket FROM ticket t WHERE t.id_departamento_empresa = p_id_area))
   ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_area_aprobaciones_negocio(p_id_area INT, p_id_usuario INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               justificacion text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               fecha_creacion timestamp with time zone, solicitante_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.justificacion,
         c.ventana_inicio, c.ventana_fin, c.fecha_creacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_estado = 2
     AND (c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento_empresa = p_id_area)
            OR c.id_incidente_origen IN (SELECT t.id_ticket FROM ticket t WHERE t.id_departamento_empresa = p_id_area))
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
          WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario AND ca.estado_registro = true)
   ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_area_historial_decisiones(p_id_usuario INT)
RETURNS TABLE (id_cambio_aprobacion integer, id_cambio integer, decision character varying, comentario text,
               fecha_decision timestamp with time zone, codigo_cambio character varying, titulo character varying,
               tipo_cambio character varying)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_cambio_aprobacion, ca.id_cambio, ca.decision, ca.comentario, ca.fecha_decision,
         c.codigo_cambio, c.titulo, c.tipo_cambio
    FROM cambio_aprobacion ca
    JOIN cambio c ON c.id_cambio = ca.id_cambio
   WHERE ca.id_usuario_aprobador = p_id_usuario AND ca.estado_registro = true
   ORDER BY ca.fecha_decision DESC;
$$;

CREATE FUNCTION fn_area_activos(p_id_area INT)
RETURNS TABLE (id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying,
               modelo character varying, estado_activo character varying, fecha_adquisicion date, fecha_fin_garantia date,
               custodio_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.estado_activo, a.fecha_adquisicion, a.fecha_fin_garantia,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS custodio_nombre
    FROM activo a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario_custodio
   WHERE a.estado_registro = true
     AND a.id_usuario_custodio IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY a.codigo_patrimonial ASC;
$$;

CREATE FUNCTION fn_area_licencias(p_id_area INT)
RETURNS TABLE (id_asignacion integer, id_licencia integer, nombre_software character varying, fabricante character varying,
               tipo_licencia character varying, fecha_vencimiento date, cantidad_adquirida integer, cantidad_en_uso integer,
               fecha_asignacion date, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT la.id_asignacion, ls.id_licencia, ls.nombre_software, ls.fabricante, ls.tipo_licencia,
         ls.fecha_vencimiento, ls.cantidad_adquirida, ls.cantidad_en_uso, la.fecha_asignacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
    LEFT JOIN usuario u ON u.id_usuario = la.id_usuario
   WHERE ls.estado_registro = true AND la.fecha_devolucion IS NULL
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY ls.nombre_software ASC;
$$;

CREATE FUNCTION fn_area_tickets_por_servicio(p_id_area INT)
RETURNS TABLE (servicio character varying, tickets integer, abiertos integer, vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(s.nombre, 'Sin servicio') AS servicio,
         COUNT(*)::int AS tickets,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM ticket t
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area
   GROUP BY s.nombre
   ORDER BY tickets DESC;
$$;

CREATE FUNCTION fn_area_resumen(p_id_area INT)
RETURNS TABLE (total integer, sla_cumplidos integer, evaluados integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.sla_cumplido = true)::int AS sla_cumplidos,
         COUNT(*) FILTER (WHERE t.calificacion_csat IS NOT NULL)::int AS evaluados,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM vista_ticket t
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area;
$$;

CREATE FUNCTION fn_area_costo_licencias(p_id_area INT)
RETURNS TABLE (costo_referencial numeric)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(SUM(DISTINCT ls.costo_anual), 0) AS costo_referencial
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
   WHERE la.fecha_devolucion IS NULL AND ls.estado_registro = true
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area);
$$;

-- ---------------------------------------------------------------------------
-- 6. Escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_ticket_adjuntar_archivo(p_id_ticket INT, p_nombre VARCHAR, p_tipo VARCHAR, p_tamano INT, p_contenido TEXT, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO adjunto_ticket (id_ticket, nombre_archivo, tipo_mime, tamano_bytes, datos_base64, id_usuario_subio)
  VALUES (p_id_ticket, p_nombre, p_tipo, p_tamano, p_contenido, p_id_usuario);
END $$;

CREATE PROCEDURE sp_ticket_comentar(p_id_ticket INT, p_id_usuario INT, p_comentario TEXT, p_es_interno BOOLEAN, OUT id_comentario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO comentario_ticket AS c (id_ticket, id_usuario, comentario, es_interno)
  VALUES (p_id_ticket, p_id_usuario, p_comentario, p_es_interno)
  RETURNING c.id_comentario INTO sp_ticket_comentar.id_comentario;
END $$;

-- Toma atómica: si otro técnico la ganó o no está disponible, id_ticket vuelve NULL y no se cambia nada.
CREATE PROCEDURE sp_ticket_tomar(p_id_ticket INT, p_id_tecnico INT, p_id_departamento INT, p_comentario TEXT,
  OUT id_ticket INT, OUT codigo_ticket VARCHAR, OUT titulo VARCHAR, OUT id_estado INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE ticket AS t
     SET id_usuario_asignado = p_id_tecnico,
         id_estado = CASE WHEN t.id_estado = 1 THEN 2 ELSE t.id_estado END,
         usuario_modificacion = p_id_tecnico,
         fecha_modificacion = now()
   WHERE t.id_ticket = p_id_ticket
     AND t.id_usuario_asignado IS NULL
     AND t.id_departamento = p_id_departamento
     AND t.estado_registro = true
     AND (t.id_estado IN (1, 2, 3, 4))
     AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
             AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
  RETURNING t.id_ticket, t.codigo_ticket, t.titulo, t.id_estado
       INTO sp_ticket_tomar.id_ticket, sp_ticket_tomar.codigo_ticket, sp_ticket_tomar.titulo, sp_ticket_tomar.id_estado;

  IF sp_ticket_tomar.id_ticket IS NOT NULL THEN
    INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
    VALUES (p_id_ticket, p_id_tecnico, p_comentario, false, sp_ticket_tomar.id_estado);
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 7. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_ticket_catalogo_tipos', 'fn_ticket_catalogo_impactos', 'fn_ticket_catalogo_urgencias', 'fn_ticket_catalogo_prioridades',
                'fn_ticket_catalogo_estados', 'fn_ticket_catalogo_motivos_espera', 'fn_ticket_catalogo_categorias',
                'fn_ticket_catalogo_servicios', 'fn_ticket_catalogo_departamentos', 'fn_ticket_catalogo_ci',
                'fn_ticket_catalogo_tecnicos', 'fn_ticket_matriz_prioridad', 'fn_ticket_prioridad_por_matriz',
                'fn_ticket_prioridad_por_codigo', 'fn_ticket_clasificacion', 'fn_ticket_tipo_por_codigo', 'fn_ticket_servicio_activo',
                'fn_ticket_servicio_primer_paso', 'fn_tecnico_departamento', 'fn_supervisor_tiene_departamento',
                'fn_usuario_area', 'fn_usuario_nivel_prioridad', 'fn_tecnico_carga', 'fn_ticket_listar', 'fn_ticket_detalle',
                'fn_ticket_obtener', 'fn_ticket_tipo', 'fn_ticket_para_comentar', 'fn_ticket_comentarios', 'fn_ticket_comentario',
                'fn_ticket_aprobaciones', 'fn_ticket_adjuntos', 'fn_aprobacion_listar', 'fn_aprobacion_solicitud',
                'fn_area_de_usuario', 'fn_area_indicadores', 'fn_area_cambios', 'fn_area_aprobaciones_negocio',
                'fn_area_historial_decisiones', 'fn_area_activos', 'fn_area_licencias', 'fn_area_tickets_por_servicio',
                'fn_area_resumen', 'fn_area_costo_licencias', 'sp_ticket_adjuntar_archivo', 'sp_ticket_comentar',
                'sp_ticket_tomar']))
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

-- Comprobación: debe decir OK.
SELECT 'Rutinas de tickets y solicitudes' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 44 AND COUNT(*) FILTER (WHERE prokind = 'p') = 3 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 44 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 3 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_ticket_catalogo_tipos', 'fn_ticket_catalogo_impactos', 'fn_ticket_catalogo_urgencias', 'fn_ticket_catalogo_prioridades',
                'fn_ticket_catalogo_estados', 'fn_ticket_catalogo_motivos_espera', 'fn_ticket_catalogo_categorias',
                'fn_ticket_catalogo_servicios', 'fn_ticket_catalogo_departamentos', 'fn_ticket_catalogo_ci',
                'fn_ticket_catalogo_tecnicos', 'fn_ticket_matriz_prioridad', 'fn_ticket_prioridad_por_matriz',
                'fn_ticket_prioridad_por_codigo', 'fn_ticket_clasificacion', 'fn_ticket_tipo_por_codigo', 'fn_ticket_servicio_activo',
                'fn_ticket_servicio_primer_paso', 'fn_tecnico_departamento', 'fn_supervisor_tiene_departamento',
                'fn_usuario_area', 'fn_usuario_nivel_prioridad', 'fn_tecnico_carga', 'fn_ticket_listar', 'fn_ticket_detalle',
                'fn_ticket_obtener', 'fn_ticket_tipo', 'fn_ticket_para_comentar', 'fn_ticket_comentarios', 'fn_ticket_comentario',
                'fn_ticket_aprobaciones', 'fn_ticket_adjuntos', 'fn_aprobacion_listar', 'fn_aprobacion_solicitud',
                'fn_area_de_usuario', 'fn_area_indicadores', 'fn_area_cambios', 'fn_area_aprobaciones_negocio',
                'fn_area_historial_decisiones', 'fn_area_activos', 'fn_area_licencias', 'fn_area_tickets_por_servicio',
                'fn_area_resumen', 'fn_area_costo_licencias', 'sp_ticket_adjuntar_archivo', 'sp_ticket_comentar',
                'sp_ticket_tomar']);
