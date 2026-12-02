-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 28_sin_calendario_ni_candidatos.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/28_sin_calendario_ni_candidatos.sql  ####################
-- ============================================================================
-- 28 · MENOS REGLAS AUTOMÁTICAS: CALENDARIO DE CAMBIOS Y CANDIDATOS A PROBLEMA
-- ----------------------------------------------------------------------------
-- Se dejan a criterio de las personas:
--   - Cambios: períodos de congelamiento, feriados y ventanas de mantenimiento.
--     Al programar un cambio solo se avisa si se cruza con otro cambio; las
--     fechas las decide quien programa.
--   - Problemas: reglas de umbral y "Candidatos a problema". Los problemas los
--     detectan y registran las personas.
-- Borra sus 4 tablas, 23 rutinas (13 fn_ y 10 sp_), la opción de menú
-- "Candidatos a problema" (21095), las pestañas "Ventanas y congelamientos"
-- (Configuración de cambios) y "Umbral de recurrencia" (Configuración de
-- problemas), y las versiones guardadas de esa configuración de cambios.
--
-- Además: el problema guarda la categoría de su causa raíz
-- (problema.id_causa_categoria → problema_causa_raiz_categoria). Se elige al
-- registrar la causa raíz.
--
-- Requiere 27. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no usa lo que se borra.
-- ============================================================================
-- 1. Rutinas y tablas ------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY[
    'fn_calendario_feriados_listar_feriados_csv_exportar',
    'fn_calendario_feriados_listar_programacion_validar', 'fn_elemento_configuracion_listar_configuracion',
    'fn_periodos_congelamiento_listar_congelamiento_csv_exportar',
    'fn_periodos_congelamiento_listar_programacion_validar', 'fn_prioridad_ticket_listar_asignacion',
    'fn_problema_listar_candidatos', 'fn_problema_regla_umbral_listar_candidatos',
    'fn_problema_regla_umbral_listar_detectar_candidatos',
    'fn_problema_regla_umbral_listar_relaciones_problemas', 'fn_problema_regla_umbral_maximo',
    'fn_problema_regla_umbral_obtener', 'fn_servicio_catalogo_listar_configuracion_notificaciones',
    'sp_calendario_feriados_actualizar', 'sp_calendario_feriados_crear',
    'sp_periodos_congelamiento_actualizar', 'sp_periodos_congelamiento_crear_configuracion',
    'sp_periodos_congelamiento_crear_congelamiento_csv_importar', 'sp_problema_crear_convertir_candidato',
    'sp_problema_regla_umbral_actualizar', 'sp_problema_regla_umbral_crear_regla_umbral_crear',
    'sp_problema_regla_umbral_eliminar_regla_umbral_eliminar', 'sp_ventanas_mantenimiento_guardar'
  ])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

DROP TABLE IF EXISTS problema_regla_umbral_ejecucion;
DROP TABLE IF EXISTS periodos_congelamiento;
DROP TABLE IF EXISTS calendario_feriados;
DROP TABLE IF EXISTS ventanas_mantenimiento;
DROP TABLE IF EXISTS problema_regla_umbral;

-- 2. Menú, pestañas y versiones de configuración ---------------------------------
DELETE FROM opciones_menu_vistas_perfiles WHERE id_opcion_menu = 21095;
DELETE FROM opciones_menu_perfiles WHERE id_opcion_menu = 21095;
DELETE FROM opciones_menu WHERE id_opcion_menu = 21095;

DELETE FROM opciones_menu_vistas_perfiles v
 USING opciones_menu o
 WHERE o.id_opcion_menu = v.id_opcion_menu
   AND ((o.url_menu = '/plataforma/cambios/configuracion' AND v.vista = 'calendario')
     OR (o.url_menu = '/plataforma/problemas/configuracion' AND v.vista = 'umbral'));

DELETE FROM configuracion_modulo_versiones WHERE modulo = 'gestion_de_cambios' AND pantalla = '1.3.3.4';

-- 3. Categoría de la causa raíz en el problema -----------------------------------
ALTER TABLE problema ADD COLUMN IF NOT EXISTS id_causa_categoria INTEGER;
ALTER TABLE problema DROP CONSTRAINT IF EXISTS problema_id_causa_categoria_fkey;
ALTER TABLE problema ADD CONSTRAINT problema_id_causa_categoria_fkey FOREIGN KEY (id_causa_categoria)
  REFERENCES problema_causa_raiz_categoria(id_causa_categoria);

CREATE OR REPLACE PROCEDURE sp_problema_causa_categoria_asignar(p_id_problema INT, p_id_causa_categoria INT, p_id_usuario INT)
LANGUAGE sql AS $$
  UPDATE problema
     SET id_causa_categoria = p_id_causa_categoria, usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_problema = p_id_problema;
$$;

CREATE OR REPLACE FUNCTION fn_problema_causa_categoria(p_id_problema INT)
RETURNS TABLE (id_causa_categoria INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT p.id_causa_categoria, c.nombre
    FROM problema p
    LEFT JOIN problema_causa_raiz_categoria c ON c.id_causa_categoria = p.id_causa_categoria
   WHERE p.id_problema = p_id_problema;
$$;

-- Un origen, método o categoría de causa raíz en uso no se borra (solo se desactiva).
CREATE OR REPLACE FUNCTION fn_problema_catalogo_en_uso(p_catalogo VARCHAR, p_id INT)
RETURNS TABLE (en_uso BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT CASE p_catalogo
    WHEN 'origenes' THEN EXISTS (SELECT 1 FROM problema p JOIN problema_origen o ON o.codigo = p.origen WHERE o.id_origen = p_id)
    WHEN 'metodos_analisis' THEN
      EXISTS (SELECT 1 FROM problema p JOIN problema_metodo_analisis m ON m.codigo = p.metodo_analisis WHERE m.id_metodo = p_id)
      OR EXISTS (SELECT 1 FROM problema_analisis a JOIN problema_metodo_analisis m ON m.codigo = a.metodo WHERE m.id_metodo = p_id)
    WHEN 'causas_raiz' THEN EXISTS (SELECT 1 FROM problema p WHERE p.id_causa_categoria = p_id)
    ELSE false END;
$$;

-- Comprobación: debe decir OK.
SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
                              AND c.relname IN ('problema_regla_umbral_ejecucion', 'periodos_congelamiento', 'calendario_feriados', 'ventanas_mantenimiento', 'problema_regla_umbral'))
             AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
                              AND p.proname IN ('fn_calendario_feriados_listar_feriados_csv_exportar', 'fn_calendario_feriados_listar_programacion_validar', 'fn_elemento_configuracion_listar_configuracion', 'fn_periodos_congelamiento_listar_congelamiento_csv_exportar', 'fn_periodos_congelamiento_listar_programacion_validar', 'fn_prioridad_ticket_listar_asignacion', 'fn_problema_listar_candidatos', 'fn_problema_regla_umbral_listar_candidatos', 'fn_problema_regla_umbral_listar_detectar_candidatos', 'fn_problema_regla_umbral_listar_relaciones_problemas', 'fn_problema_regla_umbral_maximo', 'fn_problema_regla_umbral_obtener', 'fn_servicio_catalogo_listar_configuracion_notificaciones', 'sp_calendario_feriados_actualizar', 'sp_calendario_feriados_crear', 'sp_periodos_congelamiento_actualizar', 'sp_periodos_congelamiento_crear_configuracion', 'sp_periodos_congelamiento_crear_congelamiento_csv_importar', 'sp_problema_crear_convertir_candidato', 'sp_problema_regla_umbral_actualizar', 'sp_problema_regla_umbral_crear_regla_umbral_crear', 'sp_problema_regla_umbral_eliminar_regla_umbral_eliminar', 'sp_ventanas_mantenimiento_guardar'))
             AND NOT EXISTS (SELECT 1 FROM opciones_menu WHERE id_opcion_menu = 21095)
             AND EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'problema_id_causa_categoria_fkey')
            THEN 'OK' ELSE 'REVISAR' END AS resultado;

COMMIT;
