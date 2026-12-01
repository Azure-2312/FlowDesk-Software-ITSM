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
BEGIN;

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

-- Comprobación: debe decir OK.
SELECT 'Rutinas de conocimiento' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 14 AND COUNT(*) FILTER (WHERE prokind = 'p') = 9 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 14 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 9 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_articulo_listar', 'fn_articulo_acceso', 'fn_articulo_detalle', 'fn_articulo_fila', 'fn_articulo_resumen',
                'fn_articulo_listar_todos', 'fn_articulo_completo', 'fn_articulo_historial', 'fn_articulo_versiones',
                'fn_articulo_valoraciones', 'fn_articulo_tickets_vinculados', 'fn_categoria_conocimiento_listar',
                'fn_categoria_articulos_activos', 'fn_perfil_listar_activos', 'sp_articulo_crear', 'sp_articulo_sumar_visita',
                'sp_articulo_valorar', 'sp_articulo_actualizar', 'sp_articulo_cambiar_estado', 'sp_articulo_aprobar',
                'sp_articulo_publicar', 'sp_categoria_conocimiento_crear', 'sp_categoria_conocimiento_actualizar']);
