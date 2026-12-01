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
BEGIN;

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

-- Comprobación: debe decir OK.
SELECT 'Rutinas de operación y plataforma' AS parte,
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
                'sp_regla_notificacion_actualizar', 'sp_tarea_programada_registrar']);
