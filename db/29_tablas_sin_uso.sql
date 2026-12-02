-- ============================================================================
-- 29 · TABLAS SIN USO Y PESTAÑAS QUE NUNCA SE ABRÍAN
-- ----------------------------------------------------------------------------
-- 1. Borra 32 tablas que ninguna rutina en uso lee ni escribe, con las
--    secuencias de sus llaves (creadas aparte con CREATE SEQUENCE).
--    Dos tablas que se quedan tenían una llave foránea hacia una de ellas:
--      ticket_aprobacion.id_paso_workflow -> servicio_workflow_paso
--      ticket_solicitud.id_paso_actual    -> servicio_workflow_paso
--    servicio_workflow_paso nunca tuvo filas: los pasos viven en el flujo de
--    cada servicio. Se quita la llave foránea y la columna se queda.
-- 2. Borra 21 rutinas: las de las pestañas de configuración que ninguna
--    pantalla abría (campos personalizados, matriz de prioridad, plantillas y
--    diseño del ticket de cambios y problemas; tipos, modelos estándar y
--    reglas de clasificación de cambios) y otras sin uso.
-- 3. Borra las versiones guardadas de esas pestañas.
--
-- Requiere 28. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no usa lo que se borra.
-- ============================================================================
BEGIN;

-- 1. Tablas, sus secuencias y las llaves foráneas que llegan a ellas --------------
DO $$
DECLARE
  v_tablas TEXT[] := ARRAY[
    'acuerdo_nivel_operativo', 'api_log_auditoria', 'articulo_conocimiento_feedback',
    'articulo_conocimiento_version', 'articulo_conocimiento_vinculo_ticket', 'cambio_excepcion', 'cliente',
    'codigo_recuperacion', 'cola_correo', 'colaborador_autorizacion', 'equipo_recurso_compartido',
    'evento_servicio', 'informe_evidencia', 'log_acceso', 'log_auditoria_sistema', 'plantilla_problema',
    'preferencia_notificacion', 'problema_config_incidentes_vinculados', 'problema_config_kedb',
    'problema_config_mayor', 'problema_criterio_mayor', 'problema_regla_asignacion',
    'problema_regla_escalamiento', 'problema_relaciones_version', 'problema_tarea_catalogo',
    'problema_tarea_paquete', 'recertificacion_acceso', 'regla_notificacion', 'resiliencia_servicio',
    'respuestas_predefinidas', 'servicio_workflow_paso', 'ticket_lecturas'
  ];
  v_secuencias TEXT[];
  r RECORD;
BEGIN
  -- Llaves foráneas desde tablas que se quedan
  FOR r IN SELECT c.conrelid::regclass AS tabla, c.conname
             FROM pg_constraint c
            WHERE c.contype = 'f'
              AND c.connamespace = 'public'::regnamespace
              AND c.confrelid::regclass::text = ANY (v_tablas)
              AND NOT c.conrelid::regclass::text = ANY (v_tablas)
  LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', r.tabla, r.conname);
  END LOOP;

  -- Secuencias usadas como valor por defecto de esas tablas
  SELECT array_agg(DISTINCT d.refobjid::regclass::text) INTO v_secuencias
    FROM pg_attrdef ad
    JOIN pg_depend d ON d.classid = 'pg_attrdef'::regclass AND d.objid = ad.oid
                    AND d.refclassid = 'pg_class'::regclass
    JOIN pg_class s ON s.oid = d.refobjid AND s.relkind = 'S'
   WHERE ad.adrelid::regclass::text = ANY (v_tablas);

  FOR r IN SELECT x AS tabla FROM unnest(v_tablas) x WHERE to_regclass('public.' || x) IS NOT NULL LOOP
    EXECUTE format('DROP TABLE %I', r.tabla);
  END LOOP;

  -- La secuencia se borra si ya nadie la usa
  FOR r IN SELECT x AS secuencia FROM unnest(coalesce(v_secuencias, '{}')) x
            WHERE to_regclass(x) IS NOT NULL
              AND NOT EXISTS (SELECT 1 FROM pg_depend d
                               WHERE d.refclassid = 'pg_class'::regclass AND d.refobjid = to_regclass(x)
                                 AND d.classid = 'pg_attrdef'::regclass)
  LOOP
    EXECUTE format('DROP SEQUENCE %s', r.secuencia);
  END LOOP;
END $$;

-- 2. Rutinas (después de las tablas: un trigger de api_log_auditoria usa una) ----
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY[
    'fn_campo_personalizado_obtener_campo_personalizado_cambio', 'fn_campo_personalizado_usos_en_cambios',
    'fn_configuracion_sistema_obtener_matriz_prioridad', 'fn_matriz_prioridad_compartida',
    'fn_matriz_prioridad_de_problemas', 'fn_plantilla_problema_listar',
    'fn_plantilla_problema_obtener_plantilla_actualizar', 'fn_plantilla_problema_obtener_plantilla_crear',
    'fn_plantilla_problema_obtener_plantilla_eliminar', 'fn_plantilla_problema_obtener_plantillas',
    'fn_prevenir_modificacion_log_auditoria', 'fn_version_borrador_diferencias',
    'sp_campo_personalizado_actualizar_campo_personalizado',
    'sp_campo_personalizado_crear_campo_personalizado_cambio', 'sp_campo_personalizado_desactivar',
    'sp_configuracion_sistema_guardar', 'sp_matriz_prioridad_guardar_compartida',
    'sp_matriz_prioridad_guardar_problemas', 'sp_plantilla_problema_actualizar',
    'sp_plantilla_problema_crear', 'sp_plantilla_problema_eliminar'
  ])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

-- 3. Versiones guardadas de las pestañas quitadas ---------------------------------
DELETE FROM configuracion_modulo_versiones
 WHERE (modulo = 'gestion_de_cambios' AND pantalla = '1.3.3.1'
        AND pestana IN ('campos_personalizados', 'prioridad', 'plantillas', 'vista_ticket'))
    OR (modulo = 'gestion_de_cambios' AND pantalla = '1.3.3.2'
        AND pestana IN ('tipos', 'modelos_estandar', 'reglas_clasificacion'))
    OR (modulo = 'problemas'
        AND pestana IN ('campos_personalizados', 'matriz_prioridad', 'plantillas', 'vista_ticket'));

DELETE FROM configuracion_sistema WHERE clave = 'matriz_problemas_config';

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
                              AND c.relname IN ('acuerdo_nivel_operativo', 'api_log_auditoria', 'articulo_conocimiento_feedback', 'articulo_conocimiento_version', 'articulo_conocimiento_vinculo_ticket', 'cambio_excepcion', 'cliente', 'codigo_recuperacion', 'cola_correo', 'colaborador_autorizacion', 'equipo_recurso_compartido', 'evento_servicio', 'informe_evidencia', 'log_acceso', 'log_auditoria_sistema', 'plantilla_problema', 'preferencia_notificacion', 'problema_config_incidentes_vinculados', 'problema_config_kedb', 'problema_config_mayor', 'problema_criterio_mayor', 'problema_regla_asignacion', 'problema_regla_escalamiento', 'problema_relaciones_version', 'problema_tarea_catalogo', 'problema_tarea_paquete', 'recertificacion_acceso', 'regla_notificacion', 'resiliencia_servicio', 'respuestas_predefinidas', 'servicio_workflow_paso', 'ticket_lecturas'))
             AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
                              AND p.proname IN ('fn_campo_personalizado_obtener_campo_personalizado_cambio', 'fn_campo_personalizado_usos_en_cambios', 'fn_configuracion_sistema_obtener_matriz_prioridad', 'fn_matriz_prioridad_compartida', 'fn_matriz_prioridad_de_problemas', 'fn_plantilla_problema_listar', 'fn_plantilla_problema_obtener_plantilla_actualizar', 'fn_plantilla_problema_obtener_plantilla_crear', 'fn_plantilla_problema_obtener_plantilla_eliminar', 'fn_plantilla_problema_obtener_plantillas', 'fn_prevenir_modificacion_log_auditoria', 'fn_version_borrador_diferencias', 'sp_campo_personalizado_actualizar_campo_personalizado', 'sp_campo_personalizado_crear_campo_personalizado_cambio', 'sp_campo_personalizado_desactivar', 'sp_configuracion_sistema_guardar', 'sp_matriz_prioridad_guardar_compartida', 'sp_matriz_prioridad_guardar_problemas', 'sp_plantilla_problema_actualizar', 'sp_plantilla_problema_crear', 'sp_plantilla_problema_eliminar'))
             AND NOT EXISTS (SELECT 1 FROM configuracion_modulo_versiones
                              WHERE modulo = 'problemas' AND pestana IN ('vista_ticket', 'matriz_prioridad', 'plantillas'))
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
