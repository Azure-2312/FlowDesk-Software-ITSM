-- ============================================================================
-- 33 · CONFIGURACIÓN DEL CATÁLOGO EN SUS PROPIAS OPCIONES DE MENÚ
-- ----------------------------------------------------------------------------
-- "Catálogo de servicios" (21164) queda solo para ver el catálogo y elegir un
-- servicio para abrir un ticket (vista 'explorar'). Lo ven Administrador,
-- Técnico y Solicitante, como hasta ahora.
--
-- La configuración pasa a tres opciones nuevas bajo "Catálogo de Servicios"
-- (21163), para Administrador y Técnico:
--   21279  Servicios del catálogo   /plataforma/servicios/configuracion/servicios
--          vistas: incidentes, solicitudes, nuevo
--   21280  Categorías del catálogo  /plataforma/servicios/configuracion/categorias
--          vista: categorias
--   21281  Asignaciones             /plataforma/servicios/configuracion/asignaciones
--          vistas: categorias-tipo (categoría → incidente o solicitud)
--                  servicios-categoria (servicio → categoría)
-- Las vistas de configuración que tenía 21164 (administrar-incidentes,
-- administrar-solicitudes, crear, categorias) se quitan.
--
-- Rutina nueva sp_categoria_crear: crea la categoría con el tipo de ticket y el
-- SLA elegidos. La que se usaba (sp_categoria_conocimiento_crear) siempre la
-- creaba como incidente con SLA 4/24.
--
-- Idempotente, en una transacción.
-- ============================================================================
BEGIN;

-- 1. Crear categoría con su tipo y su SLA ------------------------------------------
CREATE OR REPLACE PROCEDURE sp_categoria_crear(
  IN  p_id_tipo         integer,
  IN  p_nombre          varchar,
  IN  p_codigo          varchar,
  IN  p_descripcion     varchar,
  IN  p_sla_respuesta   integer,
  IN  p_sla_resolucion  integer,
  OUT id_categoria      integer
)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO categoria_ticket AS c
         (id_tipo_ticket, nombre, codigo_corto, descripcion, estado_registro,
          sla_predeterminado_respuesta, sla_predeterminado_resolucion)
  VALUES (p_id_tipo, p_nombre, p_codigo, p_descripcion, true, p_sla_respuesta, p_sla_resolucion)
  RETURNING c.id_categoria INTO sp_categoria_crear.id_categoria;
END $$;

-- 2. Opciones de menú nuevas -------------------------------------------------------
INSERT INTO opciones_menu (id_opcion_menu, nombre, url_menu, descripcion, id_padre, nivel, orden, estado_registro)
VALUES
  (21279, 'Servicios del catálogo',  '/plataforma/servicios/configuracion/servicios',
          'Crear y editar los servicios de incidentes y de solicitudes', 21163, 2, 2, true),
  (21280, 'Categorías del catálogo', '/plataforma/servicios/configuracion/categorias',
          'Crear y editar las categorías del catálogo', 21163, 2, 3, true),
  (21281, 'Asignaciones',            '/plataforma/servicios/configuracion/asignaciones',
          'Asignar cada categoría a incidentes o solicitudes y cada servicio a una categoría', 21163, 2, 4, true)
ON CONFLICT (id_opcion_menu) DO UPDATE
   SET nombre = EXCLUDED.nombre, url_menu = EXCLUDED.url_menu, descripcion = EXCLUDED.descripcion,
       id_padre = EXCLUDED.id_padre, nivel = EXCLUDED.nivel, orden = EXCLUDED.orden,
       estado_registro = true;

-- "Objetivos SLA y matriz de prioridad" pasa después de las tres nuevas
UPDATE opciones_menu SET orden = 5 WHERE id_opcion_menu = 21167 AND orden <> 5;

-- Que la secuencia no vuelva a entregar estos ids
SELECT setval('opciones_menu_id_opcion_menu_seq',
              GREATEST((SELECT max(id_opcion_menu) FROM opciones_menu),
                       (SELECT last_value FROM opciones_menu_id_opcion_menu_seq)));

-- 3. Perfiles: Administrador (1) y Técnico (2) -------------------------------------
INSERT INTO opciones_menu_perfiles (id_opcion_menu, id_perfil, orden, estado_registro)
SELECT o.id, p.id, o.orden, true
  FROM (VALUES (21279, 2), (21280, 3), (21281, 4)) AS o(id, orden)
 CROSS JOIN (VALUES (1), (2)) AS p(id)
ON CONFLICT (id_opcion_menu, id_perfil) DO UPDATE SET estado_registro = true;

INSERT INTO opciones_menu_vistas_perfiles (id_opcion_menu, id_perfil, vista, estado_registro)
SELECT v.id, p.id, v.vista, true
  FROM (VALUES (21279, 'incidentes'), (21279, 'solicitudes'), (21279, 'nuevo'),
               (21280, 'categorias'),
               (21281, 'categorias-tipo'), (21281, 'servicios-categoria')) AS v(id, vista)
 CROSS JOIN (VALUES (1), (2)) AS p(id)
ON CONFLICT (id_opcion_menu, id_perfil, vista) DO UPDATE SET estado_registro = true;

-- 4. "Catálogo de servicios" queda solo para explorar -----------------------------
DELETE FROM opciones_menu_vistas_perfiles
 WHERE id_opcion_menu = 21164
   AND vista IN ('administrar-incidentes', 'administrar-solicitudes', 'crear', 'categorias');

INSERT INTO opciones_menu_vistas_perfiles (id_opcion_menu, id_perfil, vista, estado_registro)
SELECT 21164, p.id, 'explorar', true FROM (VALUES (1), (2), (3)) AS p(id)
ON CONFLICT (id_opcion_menu, id_perfil, vista) DO UPDATE SET estado_registro = true;

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'sp_categoria_crear')
             AND (SELECT count(1) FROM opciones_menu
                   WHERE id_opcion_menu IN (21279, 21280, 21281) AND id_padre = 21163 AND estado_registro) = 3
             AND (SELECT count(1) FROM opciones_menu_perfiles
                   WHERE id_opcion_menu IN (21279, 21280, 21281) AND id_perfil IN (1, 2) AND estado_registro) = 6
             AND (SELECT count(1) FROM opciones_menu_vistas_perfiles
                   WHERE id_opcion_menu IN (21279, 21280, 21281) AND estado_registro) = 12
             AND NOT EXISTS (SELECT 1 FROM opciones_menu_vistas_perfiles
                              WHERE id_opcion_menu = 21164 AND vista <> 'explorar')
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
