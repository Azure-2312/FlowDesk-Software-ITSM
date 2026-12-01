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
BEGIN;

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

COMMIT;

-- Comprobación: debe decir OK.
SELECT 'Rutinas de seguridad y usuarios' AS parte,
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
                'sp_evidencia_crear', 'sp_recertificacion_registrar']);
