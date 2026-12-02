-- ============================================================================
-- 31 · PESTAÑA "CAMPOS PERSONALIZADOS" Y "CONFIGURACIÓN DEL FORMULARIO"
-- ----------------------------------------------------------------------------
-- 1. Configuración de cambios y de problemas tienen una pestaña nueva,
--    "Campos personalizados" (vista 'personalizados'), para crear, habilitar o
--    deshabilitar y eliminar sus campos, como en incidentes y solicitudes. La
--    ven los perfiles que ya ven "Campos del formulario" en esa pantalla.
--    Usa la tabla campo_personalizado y sus rutinas de siempre: no crea rutinas.
-- 2. Las opciones de menú que configuran un formulario se llaman
--    "Configuración del formulario": cambios (21191), problemas (21199),
--    incidentes (21240) y solicitudes (21250).
--
-- Idempotente, en una transacción.
-- ============================================================================
BEGIN;

-- 1. Permiso de la pestaña nueva ---------------------------------------------------
INSERT INTO opciones_menu_vistas_perfiles (id_opcion_menu, id_perfil, vista, estado_registro)
SELECT v.id_opcion_menu, v.id_perfil, 'personalizados', true
  FROM opciones_menu_vistas_perfiles v
 WHERE v.id_opcion_menu IN (21191, 21199) AND v.vista = 'campos' AND v.estado_registro
ON CONFLICT (id_opcion_menu, id_perfil, vista) DO NOTHING;

-- 2. Nombres del menú --------------------------------------------------------------
UPDATE opciones_menu SET nombre = 'Configuración del formulario'
 WHERE id_opcion_menu IN (21191, 21199, 21240, 21250)
   AND nombre IS DISTINCT FROM 'Configuración del formulario';

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN (SELECT count(1) FROM opciones_menu
                   WHERE id_opcion_menu IN (21191, 21199, 21240, 21250) AND nombre = 'Configuración del formulario') = 4
             AND NOT EXISTS (SELECT 1 FROM opciones_menu_vistas_perfiles c
                              WHERE c.id_opcion_menu IN (21191, 21199) AND c.vista = 'campos' AND c.estado_registro
                                AND NOT EXISTS (SELECT 1 FROM opciones_menu_vistas_perfiles p
                                                 WHERE p.id_opcion_menu = c.id_opcion_menu AND p.id_perfil = c.id_perfil
                                                   AND p.vista = 'personalizados'))
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
