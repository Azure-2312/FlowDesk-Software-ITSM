-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 27_problemas_conectados_a_catalogos.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/27_problemas_conectados_a_catalogos.sql  ####################
-- ============================================================================
-- 27 · PROBLEMAS CONECTADOS A SUS CATÁLOGOS
-- ----------------------------------------------------------------------------
-- Los problemas guardaban estado, método de análisis y origen sin llave hacia
-- sus catálogos, y el nombre de cada estado estaba escrito a mano en el código.
--
-- 1. problema_estado pasa a tener los 6 estados que usa el flujo (1 Registrado,
--    2 En investigación, 3 Causa raíz identificada, 4 Error conocido (KEDB),
--    5 Resuelto, 6 Cerrado) y problema.id_estado apunta a ella. Las rutinas
--    toman el nombre de la tabla en vez de un CASE fijo.
-- 2. El método de análisis usa los códigos del catálogo (antes había 5_WHYS,
--    5_porques, TIMELINE, COMBINADO...). Se agrega "Combinado" y problema y
--    problema_analisis apuntan a problema_metodo_analisis.
-- 3. problema.origen → problema_origen y elemento_configuracion.tipo_ci → tipo_ci.
-- 4. Borra 8 tablas que nada usa (todas vacías en producción): las 3 de
--    configuración de problemas sin pantalla, tarea_programada, transiciones y
--    reapertura de estados, y motivos de espera y de cancelación (no hay
--    estados de espera ni de cancelación), con sus 8 rutinas.
--
-- Requiere 26. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no usa los motivos.
-- ============================================================================
-- 4. Tablas y rutinas sin uso -------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY['fn_problema_motivo_espera_listar', 'sp_problema_motivo_espera_crear', 'sp_problema_motivo_espera_actualizar', 'sp_problema_motivo_espera_eliminar', 'fn_problema_motivo_cancelacion_listar', 'sp_problema_motivo_cancelacion_crear', 'sp_problema_motivo_cancelacion_actualizar', 'sp_problema_motivo_cancelacion_eliminar'])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

DROP TABLE IF EXISTS problema_config_cmdb;
DROP TABLE IF EXISTS problema_config_conocimiento;
DROP TABLE IF EXISTS problema_config_rfc;
DROP TABLE IF EXISTS tarea_programada;
DROP TABLE IF EXISTS problema_transicion;
DROP TABLE IF EXISTS problema_config_reapertura;
DROP TABLE IF EXISTS problema_motivo_espera;
DROP TABLE IF EXISTS problema_motivo_cancelacion;

-- 1. Estados del problema ------------------------------------------------------
DELETE FROM problema_estado WHERE id_estado > 6;
UPDATE problema_estado SET codigo = 'tmp_' || id_estado WHERE codigo NOT LIKE 'tmp\_%';

INSERT INTO problema_estado (id_estado, codigo, nombre, tipo, color, reloj_diagnostico, reloj_resolucion,
                             cuenta_como_abierto, permite_edicion, descripcion, orden, es_sistema, activo)
VALUES
  (1, 'registrado',              'Registrado',              'inicial',  '#64748b', 'corre',    'corre',    true,  'si', 'Problema registrado, pendiente de investigar.', 1, true, true),
  (2, 'en_investigacion',        'En investigación',        'en_curso', '#d97706', 'corre',    'corre',    true,  'si', 'Se investiga la causa raíz.', 2, true, true),
  (3, 'causa_raiz_identificada', 'Causa raíz identificada', 'en_curso', '#2563eb', 'detenido', 'corre',    true,  'si', 'La causa raíz está documentada.', 3, true, true),
  (4, 'error_conocido',          'Error conocido (KEDB)',   'en_curso', '#7c3aed', 'detenido', 'corre',    true,  'si', 'Publicado en la KEDB con solución temporal.', 4, true, true),
  (5, 'resuelto',                'Resuelto',                'resuelto', '#059669', 'detenido', 'detenido', false, 'solo_comentarios', 'Solución definitiva aplicada, pendiente de cierre.', 5, true, true),
  (6, 'cerrado',                 'Cerrado',                 'final',    '#10b981', 'detenido', 'detenido', false, 'no', 'Problema cerrado.', 6, true, true)
ON CONFLICT (id_estado) DO UPDATE SET
  codigo = EXCLUDED.codigo, nombre = EXCLUDED.nombre, tipo = EXCLUDED.tipo, color = EXCLUDED.color,
  reloj_diagnostico = EXCLUDED.reloj_diagnostico, reloj_resolucion = EXCLUDED.reloj_resolucion,
  cuenta_como_abierto = EXCLUDED.cuenta_como_abierto, permite_edicion = EXCLUDED.permite_edicion,
  descripcion = EXCLUDED.descripcion, orden = EXCLUDED.orden, es_sistema = true, activo = true;

SELECT setval('problema_estado_id_estado_seq', 6);

ALTER TABLE problema DROP CONSTRAINT IF EXISTS problema_id_estado_fkey;
ALTER TABLE problema ADD CONSTRAINT problema_id_estado_fkey FOREIGN KEY (id_estado) REFERENCES problema_estado(id_estado);

CREATE OR REPLACE FUNCTION fn_problema_estado_listar()
RETURNS TABLE (id_estado INT, codigo VARCHAR, nombre VARCHAR, color VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT e.id_estado, e.codigo, e.nombre, e.color FROM problema_estado e ORDER BY e.orden;
$$;

CREATE OR REPLACE FUNCTION fn_problema_listar_analisis()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, causa_raiz TEXT,
               metodo_analisis VARCHAR, es_error_conocido BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
            p.causa_raiz, p.metodo_analisis, p.es_error_conocido
     FROM problema p
     WHERE p.estado_registro = true
     ORDER BY p.id_problema DESC
     LIMIT 100;
$$;

CREATE OR REPLACE FUNCTION fn_problema_listar_problemas(p_id_estado INT, p_solo_kedb BOOLEAN, p_solo_mios BOOLEAN, p_id_usuario INT, p_id_perfil INT)
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, id_impacto INT,
               impacto_nombre VARCHAR, id_urgencia INT, urgencia_nombre VARCHAR, id_prioridad INT, prioridad_nombre VARCHAR,
               es_mayor BOOLEAN, cierre_autorizado BOOLEAN, ultima_devolucion TEXT, id_estado INT, estado_nombre TEXT,
               causa_raiz TEXT, metodo_analisis VARCHAR, solucion_temporal TEXT, es_error_conocido BOOLEAN,
               id_ci_afectado INT, codigo_ci VARCHAR, ci_nombre VARCHAR, id_usuario_asignado INT,
               tecnico_asignado_nombre TEXT, id_departamento INT, departamento_nombre VARCHAR, solucion_definitiva TEXT,
               fecha_creacion TIMESTAMPTZ, incidentes_asociados JSON)
LANGUAGE sql STABLE AS $$
  SELECT
       p.id_problema,
       p.codigo_problema,
       p.titulo,
       p.descripcion,
       p.id_impacto,
       it.nombre AS impacto_nombre,
       p.id_urgencia,
       ut.nombre AS urgencia_nombre,
       p.id_prioridad,
       pt.nombre AS prioridad_nombre,
       (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor,
       EXISTS (SELECT 1 FROM problema_cierre_aprobacion pca
                WHERE pca.id_problema = p.id_problema AND pca.decision = 'APROBADO') AS cierre_autorizado,
       (SELECT pca.comentario FROM problema_cierre_aprobacion pca
         WHERE pca.id_problema = p.id_problema AND pca.decision = 'RECHAZADO'
         ORDER BY pca.fecha_decision DESC LIMIT 1) AS ultima_devolucion,
       p.id_estado,
       (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
       p.causa_raiz,
       p.metodo_analisis,
       p.solucion_temporal,
       p.es_error_conocido,
       p.id_ci_afectado,
       ci.codigo_ci,
       ci.nombre AS ci_nombre,
       p.id_usuario_asignado,
       CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_asignado_nombre,
       p.id_departamento,
       dep.nombre AS departamento_nombre,
       p.solucion_definitiva,
       p.fecha_creacion,
       COALESCE(
         (SELECT json_agg(json_build_object(
           'id_ticket', t.id_ticket,
           'codigo_ticket', t.codigo_ticket,
           'titulo', t.titulo
         )) FROM problema_incidente pi
         JOIN ticket t ON pi.id_ticket = t.id_ticket
         WHERE pi.id_problema = p.id_problema),
         '[]'::json
       ) AS incidentes_asociados
     FROM problema p
     LEFT JOIN impacto_ticket it ON p.id_impacto = it.id_impacto
     LEFT JOIN urgencia_ticket ut ON p.id_urgencia = ut.id_urgencia
     LEFT JOIN prioridad_ticket pt ON p.id_prioridad = pt.id_prioridad
     LEFT JOIN elemento_configuracion ci ON p.id_ci_afectado = ci.id_ci
     LEFT JOIN usuario u ON p.id_usuario_asignado = u.id_usuario
     LEFT JOIN departamento_ti dep ON p.id_departamento = dep.id_departamento
  WHERE p.estado_registro = true
        AND (p_id_estado::int IS NULL OR p.id_estado = p_id_estado)
        AND (NOT p_solo_kedb::boolean OR p.es_error_conocido = true)
        AND (NOT p_solo_mios::boolean OR p.id_usuario_asignado = p_id_usuario::int)
        AND CASE p_id_perfil::int
              WHEN 2 THEN p.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true)
              WHEN 4 THEN p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_usuario AND d.estado_registro = true)
              ELSE true END
        ORDER BY p.id_problema DESC;
$$;

CREATE OR REPLACE FUNCTION fn_problema_obtener_problema(p_id_problema INT)
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, id_impacto INT,
               impacto_nombre VARCHAR, id_urgencia INT, urgencia_nombre VARCHAR, id_prioridad INT, prioridad_nombre VARCHAR,
               es_mayor BOOLEAN, cierre_autorizado BOOLEAN, ultima_devolucion TEXT, id_estado INT, estado_nombre TEXT,
               causa_raiz TEXT, metodo_analisis VARCHAR, solucion_temporal TEXT, es_error_conocido BOOLEAN,
               id_ci_afectado INT, codigo_ci VARCHAR, ci_nombre VARCHAR, id_usuario_asignado INT,
               tecnico_asignado_nombre TEXT, id_departamento INT, departamento_nombre VARCHAR, solucion_definitiva TEXT,
               fecha_creacion TIMESTAMPTZ, incidentes_asociados JSON)
LANGUAGE sql STABLE AS $$
  SELECT
       p.id_problema,
       p.codigo_problema,
       p.titulo,
       p.descripcion,
       p.id_impacto,
       it.nombre AS impacto_nombre,
       p.id_urgencia,
       ut.nombre AS urgencia_nombre,
       p.id_prioridad,
       pt.nombre AS prioridad_nombre,
       (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor,
       EXISTS (SELECT 1 FROM problema_cierre_aprobacion pca
                WHERE pca.id_problema = p.id_problema AND pca.decision = 'APROBADO') AS cierre_autorizado,
       (SELECT pca.comentario FROM problema_cierre_aprobacion pca
         WHERE pca.id_problema = p.id_problema AND pca.decision = 'RECHAZADO'
         ORDER BY pca.fecha_decision DESC LIMIT 1) AS ultima_devolucion,
       p.id_estado,
       (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
       p.causa_raiz,
       p.metodo_analisis,
       p.solucion_temporal,
       p.es_error_conocido,
       p.id_ci_afectado,
       ci.codigo_ci,
       ci.nombre AS ci_nombre,
       p.id_usuario_asignado,
       CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_asignado_nombre,
       p.id_departamento,
       dep.nombre AS departamento_nombre,
       p.solucion_definitiva,
       p.fecha_creacion,
       COALESCE(
         (SELECT json_agg(json_build_object(
           'id_ticket', t.id_ticket,
           'codigo_ticket', t.codigo_ticket,
           'titulo', t.titulo
         )) FROM problema_incidente pi
         JOIN ticket t ON pi.id_ticket = t.id_ticket
         WHERE pi.id_problema = p.id_problema),
         '[]'::json
       ) AS incidentes_asociados
     FROM problema p
     LEFT JOIN impacto_ticket it ON p.id_impacto = it.id_impacto
     LEFT JOIN urgencia_ticket ut ON p.id_urgencia = ut.id_urgencia
     LEFT JOIN prioridad_ticket pt ON p.id_prioridad = pt.id_prioridad
     LEFT JOIN elemento_configuracion ci ON p.id_ci_afectado = ci.id_ci
     LEFT JOIN usuario u ON p.id_usuario_asignado = u.id_usuario
     LEFT JOIN departamento_ti dep ON p.id_departamento = dep.id_departamento
  WHERE p.id_problema = p_id_problema AND p.estado_registro = true;
$$;

CREATE OR REPLACE FUNCTION fn_problema_panel_por_vencer()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, prioridad_nombre VARCHAR,
               asignado TEXT, fecha_objetivo TIMESTAMPTZ, horas_restantes INT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
            pr.nombre AS prioridad_nombre,
            TRIM(CONCAT_WS(' ', u.nombres, u.apellido_paterno, u.apellido_materno)) AS asignado,
            (p.fecha_creacion + (o.resolucion_total_horas || ' hours')::interval) AS fecha_objetivo,
            ROUND(EXTRACT(EPOCH FROM ((p.fecha_creacion + (o.resolucion_total_horas || ' hours')::interval) - now()))/3600)::int AS horas_restantes
     FROM problema p
     LEFT JOIN problema_objetivo_tiempo o ON o.id_prioridad = p.id_prioridad
     LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
     LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6) AND o.resolucion_total_horas IS NOT NULL
     ORDER BY fecha_objetivo ASC
     LIMIT 10;
$$;

CREATE OR REPLACE FUNCTION fn_problema_panel_sin_asignar()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, prioridad_nombre VARCHAR, estado_nombre TEXT,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, pr.nombre AS prioridad_nombre,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre, p.fecha_creacion
     FROM problema p
     LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6) AND p.id_usuario_asignado IS NULL
     ORDER BY p.fecha_creacion ASC
     LIMIT 10;
$$;

CREATE OR REPLACE FUNCTION fn_problema_reporte_estados()
RETURNS TABLE (estado TEXT, total INT)
LANGUAGE sql STABLE AS $$
  SELECT e.nombre::text AS estado, COUNT(*)::int AS total
     FROM problema p
     JOIN problema_estado e ON e.id_estado = p.id_estado
    WHERE p.estado_registro = true
    GROUP BY e.nombre, e.orden
    ORDER BY 2 DESC, e.orden;
$$;

-- 2. Método de análisis --------------------------------------------------------
INSERT INTO problema_metodo_analisis (codigo, nombre, descripcion, color, orden, activo, es_sistema)
SELECT v.codigo, v.nombre, v.descripcion, '#6366f1', COALESCE((SELECT MAX(orden) FROM problema_metodo_analisis), 0) + v.n, true, false
  FROM (VALUES ('metodo_5_porques', '5 porqués', 'Preguntar por qué hasta llegar a la causa raíz.', 1),
               ('metodo_cronologico', 'Línea de tiempo', 'Reconstruir los eventos en orden.', 2),
               ('metodo_combinado', 'Combinado', '5 porqués y línea de tiempo en el mismo análisis.', 3),
               ('metodo_otro', 'Otro', 'Análisis técnico libre.', 4)) AS v(codigo, nombre, descripcion, n)
ON CONFLICT (codigo) DO NOTHING;

ALTER TABLE problema ALTER COLUMN metodo_analisis TYPE VARCHAR(60);
ALTER TABLE problema_analisis ALTER COLUMN metodo TYPE VARCHAR(60);

UPDATE problema SET metodo_analisis = CASE upper(metodo_analisis)
    WHEN '5_WHYS' THEN 'metodo_5_porques' WHEN '5_PORQUES' THEN 'metodo_5_porques'
    WHEN 'TIMELINE' THEN 'metodo_cronologico' WHEN 'LINEA_TIEMPO' THEN 'metodo_cronologico'
    WHEN 'COMBINADO' THEN 'metodo_combinado' WHEN 'ISHIKAWA' THEN 'metodo_ishikawa'
    WHEN 'ARBOL_FALLAS' THEN 'metodo_arbol_fallas' ELSE 'metodo_otro' END
 WHERE metodo_analisis IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM problema_metodo_analisis m WHERE m.codigo = problema.metodo_analisis);

UPDATE problema_analisis SET metodo = CASE upper(metodo)
    WHEN '5_WHYS' THEN 'metodo_5_porques' WHEN '5_PORQUES' THEN 'metodo_5_porques'
    WHEN 'TIMELINE' THEN 'metodo_cronologico' WHEN 'LINEA_TIEMPO' THEN 'metodo_cronologico'
    WHEN 'COMBINADO' THEN 'metodo_combinado' WHEN 'ISHIKAWA' THEN 'metodo_ishikawa'
    WHEN 'ARBOL_FALLAS' THEN 'metodo_arbol_fallas' ELSE 'metodo_otro' END
 WHERE NOT EXISTS (SELECT 1 FROM problema_metodo_analisis m WHERE m.codigo = problema_analisis.metodo);

ALTER TABLE problema ALTER COLUMN metodo_analisis SET DEFAULT 'metodo_5_porques';
ALTER TABLE problema_analisis ALTER COLUMN metodo SET DEFAULT 'metodo_5_porques';

ALTER TABLE problema DROP CONSTRAINT IF EXISTS problema_metodo_analisis_fkey;
ALTER TABLE problema ADD CONSTRAINT problema_metodo_analisis_fkey FOREIGN KEY (metodo_analisis)
  REFERENCES problema_metodo_analisis(codigo) ON UPDATE CASCADE;
ALTER TABLE problema_analisis DROP CONSTRAINT IF EXISTS problema_analisis_metodo_fkey;
ALTER TABLE problema_analisis ADD CONSTRAINT problema_analisis_metodo_fkey FOREIGN KEY (metodo)
  REFERENCES problema_metodo_analisis(codigo) ON UPDATE CASCADE;

-- 3. Origen y tipo de CI -------------------------------------------------------
ALTER TABLE problema DROP CONSTRAINT IF EXISTS problema_origen_fkey;
ALTER TABLE problema ADD CONSTRAINT problema_origen_fkey FOREIGN KEY (origen)
  REFERENCES problema_origen(codigo) ON UPDATE CASCADE;
ALTER TABLE elemento_configuracion DROP CONSTRAINT IF EXISTS elemento_configuracion_tipo_ci_fkey;
ALTER TABLE elemento_configuracion ADD CONSTRAINT elemento_configuracion_tipo_ci_fkey FOREIGN KEY (tipo_ci)
  REFERENCES tipo_ci(codigo) ON UPDATE CASCADE;

-- Un origen o método en uso no se borra (el código avisa antes de intentarlo).
CREATE OR REPLACE FUNCTION fn_problema_catalogo_en_uso(p_catalogo VARCHAR, p_id INT)
RETURNS TABLE (en_uso BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT CASE p_catalogo
    WHEN 'origenes' THEN EXISTS (SELECT 1 FROM problema p JOIN problema_origen o ON o.codigo = p.origen WHERE o.id_origen = p_id)
    WHEN 'metodos_analisis' THEN
      EXISTS (SELECT 1 FROM problema p JOIN problema_metodo_analisis m ON m.codigo = p.metodo_analisis WHERE m.id_metodo = p_id)
      OR EXISTS (SELECT 1 FROM problema_analisis a JOIN problema_metodo_analisis m ON m.codigo = a.metodo WHERE m.id_metodo = p_id)
    ELSE false END;
$$;

-- Comprobación: debe decir OK.
SELECT CASE WHEN (SELECT COUNT(*) FROM problema_estado) = 6
             AND (SELECT COUNT(*) FROM pg_constraint
                   WHERE conname IN ('problema_id_estado_fkey', 'problema_metodo_analisis_fkey', 'problema_analisis_metodo_fkey',
                                     'problema_origen_fkey', 'elemento_configuracion_tipo_ci_fkey')) = 5
             AND NOT EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
                              AND c.relname IN ('problema_config_cmdb', 'problema_config_conocimiento', 'problema_config_rfc', 'tarea_programada', 'problema_transicion', 'problema_config_reapertura', 'problema_motivo_espera', 'problema_motivo_cancelacion'))
             AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
                              AND p.proname LIKE 'fn_problema%' AND pg_get_functiondef(p.oid) LIKE '%CASE p.id_estado%')
            THEN 'OK' ELSE 'REVISAR' END AS resultado;

COMMIT;
