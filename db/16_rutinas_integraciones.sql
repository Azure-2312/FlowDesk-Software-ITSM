-- ============================================================================
-- 16 · RUTINAS DE INTEGRACIONES API (Equipo 10, API de Solicitantes y bitácora)
-- ----------------------------------------------------------------------------
-- El código de la aplicación ya no lleva consultas de estos módulos: llama a
--   fn_  FUNCTION  para leer (STABLE, no modifica datos)
--   sp_  PROCEDURE para escribir (CALL; devuelve valores en parámetros OUT)
-- Las reglas de permisos, formatos y criptografía siguen en la aplicación: los
-- secretos y tokens llegan aquí solo como huella HMAC y las claves solo como hash.
--
-- Requiere 07 y 14. Idempotente y en una sola transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================
BEGIN;

DO $$
BEGIN
  IF to_regclass('public.api_importacion_usuario') IS NULL OR to_regclass('public.api_token_acceso') IS NULL THEN
    RAISE EXCEPTION 'Ejecute antes db/07_api_integraciones_seguras.sql y db/14_importacion_clientes_externos.sql';
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos, índices, relaciones y
--    triggers se conservan. Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.api_log_auditoria') IS NOT NULL AND to_regclass('public.api_bitacora') IS NULL THEN
    ALTER TABLE api_log_auditoria RENAME TO api_bitacora;
  END IF;
  FOR r IN SELECT * FROM (VALUES
      ('api_bitacora',             'id_log',          'id_bitacora'),
      ('api_importacion_usuario',  'id_log',          'id_bitacora'),
      ('api_credenciales_externas','api_key_hash',    'huella_secreto'),
      ('api_credenciales_externas','api_key_prefijo', 'prefijo_secreto'),
      ('api_credenciales_externas','client_id',       'identificador_cliente'),
      ('api_credenciales_externas','limite_rpm',      'limite_por_minuto'),
      ('api_token_acceso',         'token_hash',      'huella_token')) AS v(tabla, anterior, nuevo)
  LOOP
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = r.tabla AND column_name = r.anterior) THEN
      EXECUTE format('ALTER TABLE public.%I RENAME COLUMN %I TO %I', r.tabla, r.anterior, r.nuevo);
    END IF;
  END LOOP;
END $$;

-- El trigger de inmutabilidad sigue en la tabla; solo se actualiza su mensaje y su nombre.
CREATE OR REPLACE FUNCTION fn_proteger_bitacora() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'VIOLACIÓN DE INTEGRIDAD: la bitácora api_bitacora es inmutable. No se permite UPDATE ni DELETE.';
END $$;
DROP TRIGGER IF EXISTS trg_proteger_log_auditoria ON api_bitacora;
DROP TRIGGER IF EXISTS trg_proteger_bitacora ON api_bitacora;
CREATE TRIGGER trg_proteger_bitacora BEFORE UPDATE OR DELETE ON api_bitacora
  FOR EACH STATEMENT EXECUTE FUNCTION fn_proteger_bitacora();
DROP FUNCTION IF EXISTS fn_prevenir_modificacion_log_auditoria();
DROP FUNCTION IF EXISTS fn_bloquear_modificacion_api_log();

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_configuracion_valor, fn_api_fallos_recientes, fn_api_peticiones_ultimo_minuto,
  fn_api_credencial_por_cliente, fn_api_token_vigente, fn_api_listar_credenciales, fn_api_obtener_credencial,
  fn_api_listar_bitacora, fn_api_resumen_bitacora_24h, fn_api_registro_bitacora, fn_api_detalle_importacion,
  fn_api_contar_solicitantes, fn_api_listar_solicitantes, fn_importacion_usuarios_existentes,
  sp_api_registrar_bitacora, sp_api_emitir_token, sp_api_marcar_acceso, sp_api_crear_credencial,
  sp_api_revocar_credencial, sp_api_rotar_secreto, sp_importacion_bloquear, sp_importar_usuario_externo,
  sp_api_registrar_importacion;

-- ---------------------------------------------------------------------------
-- 1. Seguridad de la API entrante
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_configuracion_valor(p_clave VARCHAR)
RETURNS TABLE (valor JSONB) LANGUAGE sql STABLE AS $$
  SELECT c.valor FROM configuracion_sistema c WHERE c.clave = p_clave;
$$;

CREATE FUNCTION fn_api_fallos_recientes(p_ip VARCHAR, p_cliente VARCHAR, p_minutos INT)
RETURNS TABLE (por_ip BIGINT, por_cliente BIGINT, ultimo TIMESTAMPTZ) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE l.ip_origen = p_ip),
         COUNT(*) FILTER (WHERE p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente),
         MAX(l.fecha_registro)
    FROM api_bitacora l
   WHERE l.direccion = 'ENTRANTE'
     AND l.codigo_estado = 401
     AND l.fecha_registro > now() - make_interval(mins => p_minutos)
     AND (l.ip_origen = p_ip OR (p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente));
$$;

CREATE FUNCTION fn_api_peticiones_ultimo_minuto(p_id_credencial INT)
RETURNS TABLE (total BIGINT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FROM api_bitacora l
   WHERE l.id_credencial = p_id_credencial AND l.direccion = 'ENTRANTE'
     AND l.fecha_registro > now() - interval '1 minute';
$$;

CREATE FUNCTION fn_api_credencial_por_cliente(p_identificador_cliente VARCHAR)
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, huella_secreto VARCHAR, permisos JSONB, estado BOOLEAN,
               fecha_expiracion TIMESTAMPTZ, ips_permitidas TEXT[], limite_por_minuto INT) LANGUAGE sql STABLE AS $$
  SELECT c.id_credencial, c.nombre_grupo, c.huella_secreto, c.permisos, c.estado,
         c.fecha_expiracion, c.ips_permitidas, c.limite_por_minuto
    FROM api_credenciales_externas c WHERE c.identificador_cliente = p_identificador_cliente;
$$;

CREATE FUNCTION fn_api_token_vigente(p_huella_token VARCHAR)
RETURNS TABLE (id_token BIGINT, id_credencial INT, nombre_grupo VARCHAR, permisos JSONB,
               ips_permitidas TEXT[], limite_por_minuto INT) LANGUAGE sql STABLE AS $$
  SELECT t.id_token, c.id_credencial, c.nombre_grupo, c.permisos, c.ips_permitidas, c.limite_por_minuto
    FROM api_token_acceso t
    JOIN api_credenciales_externas c ON c.id_credencial = t.id_credencial
   WHERE t.huella_token = p_huella_token
     AND t.revocado = false
     AND t.fecha_expiracion > now()
     AND c.estado = true
     AND (c.fecha_expiracion IS NULL OR c.fecha_expiracion > now());
$$;

CREATE PROCEDURE sp_api_registrar_bitacora(
  p_direccion VARCHAR, p_id_credencial INT, p_grupo VARCHAR, p_id_usuario INT, p_metodo VARCHAR, p_ruta VARCHAR,
  p_codigo INT, p_ip VARCHAR, p_tiempo_ms INT, p_error TEXT, p_detalle VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_bitacora
    (direccion, id_credencial, grupo_identificado, id_usuario, metodo, ruta, codigo_estado,
     ip_origen, tiempo_respuesta_ms, mensaje_error, detalle)
  VALUES (p_direccion, p_id_credencial, p_grupo, p_id_usuario, p_metodo, p_ruta, p_codigo,
          p_ip, p_tiempo_ms, p_error, p_detalle);
END $$;

CREATE PROCEDURE sp_api_marcar_acceso(p_id_credencial INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas
     SET ultimo_acceso = now(), total_peticiones = total_peticiones + 1
   WHERE id_credencial = p_id_credencial;
END $$;

CREATE PROCEDURE sp_api_emitir_token(p_id_credencial INT, p_huella_token VARCHAR, p_ip VARCHAR, p_minutos INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_token_acceso (id_credencial, huella_token, ip_origen, fecha_expiracion)
  VALUES (p_id_credencial, p_huella_token, p_ip, now() + make_interval(mins => p_minutos));
  CALL sp_api_marcar_acceso(p_id_credencial);
END $$;

-- ---------------------------------------------------------------------------
-- 2. Credenciales (Administrador)
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_api_listar_credenciales()
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, contacto VARCHAR, identificador_cliente VARCHAR, permisos JSONB,
               limite_por_minuto INT, estado BOOLEAN, fecha_creacion TIMESTAMPTZ, fecha_expiracion TIMESTAMPTZ,
               fecha_rotacion TIMESTAMPTZ, fecha_revocacion TIMESTAMPTZ, ultimo_acceso TIMESTAMPTZ,
               total_peticiones INT, ips_permitidas TEXT[], vigente BOOLEAN, tokens_activos INT, creado_por TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_credencial, c.nombre_grupo, c.contacto, c.identificador_cliente, c.permisos, c.limite_por_minuto,
         c.estado, c.fecha_creacion, c.fecha_expiracion, c.fecha_rotacion, c.fecha_revocacion,
         c.ultimo_acceso, c.total_peticiones, c.ips_permitidas,
         (c.estado AND (c.fecha_expiracion IS NULL OR c.fecha_expiracion > now())),
         (SELECT COUNT(*)::int FROM api_token_acceso t
           WHERE t.id_credencial = c.id_credencial AND t.revocado = false AND t.fecha_expiracion > now()),
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno))
    FROM api_credenciales_externas c
    LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_creacion
   WHERE c.identificador_cliente IS NOT NULL
   ORDER BY c.estado DESC, c.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_api_obtener_credencial(p_id_credencial INT)
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, estado BOOLEAN, identificador_cliente VARCHAR) LANGUAGE sql STABLE AS $$
  SELECT c.id_credencial, c.nombre_grupo, c.estado, c.identificador_cliente
    FROM api_credenciales_externas c
   WHERE c.id_credencial = p_id_credencial AND c.identificador_cliente IS NOT NULL;
$$;

CREATE PROCEDURE sp_api_crear_credencial(
  p_nombre VARCHAR, p_contacto VARCHAR, p_identificador_cliente VARCHAR, p_prefijo VARCHAR, p_huella_secreto VARCHAR, p_permisos JSONB,
  p_limite_por_minuto INT, p_dias INT, p_ips TEXT[], p_id_usuario INT,
  OUT id_credencial INT, OUT fecha_expiracion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_credenciales_externas AS c
    (nombre_grupo, contacto, identificador_cliente, prefijo_secreto, huella_secreto, permisos, limite_por_minuto, estado,
     fecha_expiracion, ips_permitidas, id_usuario_creacion)
  VALUES (p_nombre, p_contacto, p_identificador_cliente, p_prefijo, p_huella_secreto, p_permisos, p_limite_por_minuto, true,
          now() + make_interval(days => p_dias), p_ips, p_id_usuario)
  RETURNING c.id_credencial, c.fecha_expiracion
       INTO sp_api_crear_credencial.id_credencial, sp_api_crear_credencial.fecha_expiracion;
END $$;

CREATE PROCEDURE sp_api_revocar_credencial(p_id_credencial INT, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas
     SET estado = false, fecha_revocacion = now(), id_usuario_revocacion = p_id_usuario
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $$;

CREATE PROCEDURE sp_api_rotar_secreto(p_id_credencial INT, p_huella_secreto VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas SET huella_secreto = p_huella_secreto, fecha_rotacion = now()
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $$;

-- ---------------------------------------------------------------------------
-- 3. Bitácora
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_api_listar_bitacora(p_direccion VARCHAR, p_resultado VARCHAR)
RETURNS TABLE (id_bitacora BIGINT, direccion VARCHAR, grupo_identificado VARCHAR, metodo VARCHAR, ruta VARCHAR,
               codigo_estado INT, ip_origen VARCHAR, tiempo_respuesta_ms INT, mensaje_error TEXT, detalle VARCHAR,
               fecha_registro TIMESTAMPTZ, usuario TEXT) LANGUAGE sql STABLE AS $$
  SELECT l.id_bitacora, l.direccion, l.grupo_identificado, l.metodo, l.ruta, l.codigo_estado, l.ip_origen,
         l.tiempo_respuesta_ms, l.mensaje_error, l.detalle, l.fecha_registro,
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno))
    FROM api_bitacora l
    LEFT JOIN usuario u ON u.id_usuario = l.id_usuario
   WHERE (p_direccion IS NULL OR l.direccion = p_direccion)
     AND (p_resultado IS NULL
          OR (p_resultado = 'exito' AND l.codigo_estado < 400)
          OR (p_resultado = 'error' AND l.codigo_estado >= 400))
   ORDER BY l.fecha_registro DESC
   LIMIT 300;
$$;

CREATE FUNCTION fn_api_resumen_bitacora_24h()
RETURNS TABLE (exitosas INT, rechazadas INT, bloqueadas INT, extracciones INT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE l.codigo_estado < 400)::int,
         COUNT(*) FILTER (WHERE l.codigo_estado IN (401, 403))::int,
         COUNT(*) FILTER (WHERE l.codigo_estado = 429)::int,
         COUNT(*) FILTER (WHERE l.direccion = 'SALIENTE')::int
    FROM api_bitacora l
   WHERE l.fecha_registro > now() - interval '24 hours';
$$;

CREATE FUNCTION fn_api_registro_bitacora(p_id_bitacora BIGINT)
RETURNS TABLE (id_bitacora BIGINT, direccion VARCHAR, grupo_identificado VARCHAR, metodo VARCHAR, ruta VARCHAR,
               codigo_estado INT, ip_origen VARCHAR, tiempo_respuesta_ms INT, mensaje_error TEXT, detalle VARCHAR,
               fecha_registro TIMESTAMPTZ, usuario TEXT, usuario_correo VARCHAR) LANGUAGE sql STABLE AS $$
  SELECT l.id_bitacora, l.direccion, l.grupo_identificado, l.metodo, l.ruta, l.codigo_estado, l.ip_origen,
         l.tiempo_respuesta_ms, l.mensaje_error, l.detalle, l.fecha_registro,
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)), u.correo_electronico
    FROM api_bitacora l
    LEFT JOIN usuario u ON u.id_usuario = l.id_usuario
   WHERE l.id_bitacora = p_id_bitacora;
$$;

CREATE FUNCTION fn_api_detalle_importacion(p_id_bitacora BIGINT)
RETURNS TABLE (fila INT, id_externo VARCHAR, dni VARCHAR, nombres VARCHAR, apellidos VARCHAR, correo_personal VARCHAR,
               telefono VARCHAR, resultado VARCHAR, motivo VARCHAR, id_usuario INT, correo_corporativo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT i.fila, COALESCE(i.id_externo, ''), COALESCE(i.dni, ''), i.nombres, i.apellidos,
         COALESCE(i.correo_personal, ''), COALESCE(i.telefono, ''),
         i.resultado, i.motivo, i.id_usuario, i.correo_corporativo
    FROM api_importacion_usuario i
   WHERE i.id_bitacora = p_id_bitacora
   ORDER BY CASE i.resultado WHEN 'INSERTADO' THEN 1 WHEN 'YA_EXISTE' THEN 2 WHEN 'DUPLICADO_LOTE' THEN 3 ELSE 4 END,
            i.fila;
$$;

-- ---------------------------------------------------------------------------
-- 4. API de Solicitantes (lo que se entrega a otros equipos)
-- ---------------------------------------------------------------------------

-- El filtro va una sola vez, en esta función; el conteo se apoya en ella.
CREATE FUNCTION fn_api_listar_solicitantes(p_correo VARCHAR, p_limite INT, p_desde INT)
RETURNS TABLE (id_usuario INT, dni VARCHAR, nombres VARCHAR, apellido_paterno VARCHAR, apellido_materno VARCHAR,
               correo_electronico VARCHAR, celular VARCHAR, departamento VARCHAR, fecha_creacion TIMESTAMP)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno,
         u.correo_electronico, u.celular, d.nombre, u.fecha_creacion
    FROM usuario u
    LEFT JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.estado_registro = true
     AND u.cuenta_bloqueada = false
     -- Los que importamos del Equipo 10 no se les devuelven (evita que "reboten").
     AND COALESCE(u.creado_por_grupo, 'SISTEMA_LOCAL') <> 'EQUIPO10'
     AND EXISTS (SELECT 1 FROM usuario_perfiles up
                  WHERE up.id_usuario = u.id_usuario AND up.id_perfil = 3 AND up.estado_registro = true)
     AND (p_correo IS NULL OR lower(u.correo_electronico) = p_correo)
   ORDER BY u.id_usuario
   LIMIT p_limite OFFSET p_desde;
$$;

CREATE FUNCTION fn_api_contar_solicitantes(p_correo VARCHAR)
RETURNS TABLE (total BIGINT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FROM fn_api_listar_solicitantes(p_correo, NULL, 0);
$$;

-- ---------------------------------------------------------------------------
-- 5. Importación de los clientes del Equipo 10
-- ---------------------------------------------------------------------------

-- Se libera solo al terminar la transacción de la importación.
CREATE PROCEDURE sp_importacion_bloquear()
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('importacion_usuarios_externos'));
END $$;

CREATE FUNCTION fn_importacion_usuarios_existentes()
RETURNS TABLE (id_usuario INT, dni VARCHAR, correo_electronico VARCHAR, correo_personal VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.dni, u.correo_electronico, u.correo_personal FROM usuario u;
$$;

CREATE PROCEDURE sp_importar_usuario_externo(
  p_dni VARCHAR, p_nombres VARCHAR, p_paterno VARCHAR, p_materno VARCHAR, p_celular VARCHAR, p_correo_personal VARCHAR,
  p_correo VARCHAR, p_huella_clave VARCHAR, p_id_usuario_creacion INT, p_grupo VARCHAR, p_id_perfil INT,
  OUT id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO usuario AS u
    (dni, nombres, apellido_paterno, apellido_materno, celular, correo_personal, correo_electronico,
     clave, nivel_prioridad, usuario_creacion, estado_registro, debe_cambiar_clave, creado_por_grupo)
  VALUES (p_dni, p_nombres, p_paterno, p_materno, p_celular, p_correo_personal, p_correo,
          p_huella_clave, 5, p_id_usuario_creacion, true, true, p_grupo)
  RETURNING u.id_usuario INTO sp_importar_usuario_externo.id_usuario;

  INSERT INTO usuario_perfiles AS up (id_usuario, id_perfil, estado_registro)
  VALUES (sp_importar_usuario_externo.id_usuario, p_id_perfil, true)
  ON CONFLICT ON CONSTRAINT usuario_perfiles_pkey DO UPDATE SET estado_registro = true;
END $$;

-- Registra la importación en la bitácora y una línea por cada fila recibida.
CREATE PROCEDURE sp_api_registrar_importacion(
  p_grupo VARCHAR, p_id_usuario INT, p_ip VARCHAR, p_tiempo_ms INT, p_detalle VARCHAR, p_filas JSONB,
  OUT id_bitacora BIGINT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_bitacora AS l
    (direccion, grupo_identificado, id_usuario, metodo, ruta, codigo_estado, ip_origen, tiempo_respuesta_ms, detalle)
  VALUES ('SALIENTE', p_grupo, p_id_usuario, 'POST', 'equipo10:/api/clientes -> usuarios', 201, p_ip, p_tiempo_ms, p_detalle)
  RETURNING l.id_bitacora INTO sp_api_registrar_importacion.id_bitacora;

  INSERT INTO api_importacion_usuario
    (id_bitacora, fila, id_externo, dni, nombres, apellidos, correo_personal, telefono,
     resultado, motivo, id_usuario, correo_corporativo)
  SELECT sp_api_registrar_importacion.id_bitacora, f.fila, f.id_externo, f.dni, f.nombres, f.apellidos, f.correo_personal,
         f.telefono, f.resultado, f.motivo, f.id_usuario, f.correo_corporativo
    FROM jsonb_to_recordset(p_filas) AS f(fila INT, id_externo VARCHAR, dni VARCHAR, nombres VARCHAR, apellidos VARCHAR,
         correo_personal VARCHAR, telefono VARCHAR, resultado VARCHAR, motivo VARCHAR, id_usuario INT,
         correo_corporativo VARCHAR)
   ORDER BY f.fila;
END $$;

-- ---------------------------------------------------------------------------
-- 6. Solo la aplicación puede ejecutarlas. Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^(fn|sp)_(api|importacion|importar)_' OR p.proname = 'fn_configuracion_valor')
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

-- Comprobación: deben salir 14 funciones y 9 procedimientos.
SELECT CASE prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END AS tipo, COUNT(*) AS cantidad
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND (proname ~ '^(fn|sp)_(api|importacion|importar)_' OR proname = 'fn_configuracion_valor')
 GROUP BY 1 ORDER BY 1;
