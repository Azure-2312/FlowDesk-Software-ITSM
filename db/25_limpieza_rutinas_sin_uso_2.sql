-- ============================================================================
-- 25 · LIMPIEZA DE RUTINAS SIN USO (2)
-- ----------------------------------------------------------------------------
-- Borra 14 rutinas (6 funciones fn_ y 8 procedimientos sp_) que el
-- código dejó de llamar al quitar los métodos de API que ninguna pantalla usaba
-- (crear/editar licencias, crear tipo de activo, crear opción de menú,
-- recordatorios, guardar configuración RFC, detalle de categoría, etc.).
--
-- Ninguna otra rutina, trigger ni vista las usa. No toca tablas ni datos.
-- Requiere 24. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no las usa.
-- ============================================================================
BEGIN;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY[
    'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_licencia_software_obtener_licencia_actualizar',
    'fn_menu_nivel', 'fn_recordatorio_fila', 'fn_version_contenido_de_pantalla',
    'sp_configuracion_rfc_guardar', 'sp_licencia_software_actualizar_licencia_actualizar',
    'sp_licencia_software_crear', 'sp_menu_asignar_perfiles', 'sp_menu_crear', 'sp_recordatorio_completar',
    'sp_recordatorio_crear', 'sp_tipo_activo_catalogo_crear'
  ])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

COMMIT;

-- Comprobación: debe decir OK (ninguna de las 14 rutinas queda en la base).
SELECT COUNT(*) AS quedan,
       CASE WHEN COUNT(*) = 0 THEN 'OK' ELSE 'REVISAR' END AS resultado
  FROM pg_proc p
 WHERE p.pronamespace = 'public'::regnamespace
   AND p.proname = ANY (ARRAY[
    'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_licencia_software_obtener_licencia_actualizar',
    'fn_menu_nivel', 'fn_recordatorio_fila', 'fn_version_contenido_de_pantalla',
    'sp_configuracion_rfc_guardar', 'sp_licencia_software_actualizar_licencia_actualizar',
    'sp_licencia_software_crear', 'sp_menu_asignar_perfiles', 'sp_menu_crear', 'sp_recordatorio_completar',
    'sp_recordatorio_crear', 'sp_tipo_activo_catalogo_crear'
  ]);
