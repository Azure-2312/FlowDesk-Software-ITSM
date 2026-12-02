-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 24_limpieza_rutinas_sin_uso, 25_limpieza_rutinas_sin_uso_2, 26_prioridad_matriz_institucional.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/24_limpieza_rutinas_sin_uso.sql  ####################
-- ============================================================================
-- 24 · LIMPIEZA DE RUTINAS SIN USO
-- ----------------------------------------------------------------------------
-- Borra 163 rutinas (112 funciones fn_ y 51 procedimientos sp_) que el
-- código dejó de llamar al eliminarse las pantallas y API sin uso
-- (relaciones de problemas, agenda CAB, auditoría de CMDB, salud del
-- sistema, reportes gerenciales, etc.).
--
-- Ninguna otra rutina, trigger ni vista las usa. No toca tablas ni datos.
-- Requiere 23. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no las usa.
-- ============================================================================
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY[
    'fn_activo_contar_sin_ci', 'fn_activo_contar_sin_custodio', 'fn_activo_listar_campanas',
    'fn_activo_listar_etiquetas', 'fn_activo_listar_relaciones_problemas', 'fn_activo_listar_resultados_cmdb',
    'fn_area_colaboradores', 'fn_articulo_completo', 'fn_articulo_conocimiento_listar', 'fn_articulo_fila',
    'fn_articulo_historial', 'fn_articulo_listar_todos', 'fn_articulo_tickets_vinculados',
    'fn_articulo_valoraciones', 'fn_articulo_versiones', 'fn_auditoria_muestra_bajas',
    'fn_auditoria_muestra_cambios', 'fn_auditoria_muestra_tickets', 'fn_auditoria_universo',
    'fn_autorizacion_en_area', 'fn_autorizacion_fila', 'fn_autorizacion_listar',
    'fn_cambio_aprobacion_listar_reportes_decisiones', 'fn_cambio_aprobacion_obtener_reportes_decisiones',
    'fn_cambio_conflictos_capacidad', 'fn_cambio_conflictos_ci', 'fn_cambio_conflictos_congelamiento',
    'fn_cambio_conflictos_duracion', 'fn_cambio_conflictos_feriado', 'fn_cambio_excepcion_listar',
    'fn_cambio_listar_avisos_mantenimiento', 'fn_cambio_listar_cambios_derivados',
    'fn_cambio_listar_desde_cambios_generar', 'fn_cambio_modelo_estandar_listar_modelos_cambio',
    'fn_cambio_obtener_excepcion_crear', 'fn_cambio_obtener_reprogramar_cambio',
    'fn_campana_inventario_elemento_listar', 'fn_campana_inventario_listar_campanas',
    'fn_campana_inventario_obtener', 'fn_categoria_ticket_listar', 'fn_cmdb_actualizacion_listar_actualizaciones',
    'fn_cmdb_contar', 'fn_cmdb_inexactitud_listar_auditoria_cmdb', 'fn_cmdb_inexactitud_listar_inexactitudes',
    'fn_cmdb_linea_base_listar_lineas_base', 'fn_configuracion_rfc_obtener_detectar_conflictos',
    'fn_cumplimiento_aprobador_resolutor', 'fn_cumplimiento_autoaprobacion_cambios',
    'fn_cumplimiento_autoaprobacion_tickets', 'fn_cumplimiento_cambios_fuera_ventana',
    'fn_cumplimiento_cambios_sin_autorizacion', 'fn_cumplimiento_perfiles_incompatibles',
    'fn_elemento_configuracion_contar_criticos_sin_relaciones', 'fn_elemento_configuracion_contar_sin_activo',
    'fn_elemento_configuracion_contar_sin_relaciones', 'fn_elemento_configuracion_contar_sin_soporte',
    'fn_elemento_configuracion_linea_base_todos', 'fn_elemento_configuracion_linea_base_uno',
    'fn_elemento_configuracion_listar_auditoria_cmdb', 'fn_elemento_configuracion_listar_inexactitudes',
    'fn_elemento_configuracion_muestra_sin_activo', 'fn_elemento_configuracion_muestra_sin_relaciones',
    'fn_elemento_configuracion_obtener_auditoria_cmdb', 'fn_elemento_configuracion_obtener_inexactitud_crear',
    'fn_evidencia_fila', 'fn_evidencia_listar', 'fn_feriado_activos', 'fn_informe_existe', 'fn_informe_listar',
    'fn_licencia_software_listar_cumplimiento', 'fn_licencia_software_obtener_cumplimiento',
    'fn_mantenimiento_candidatos', 'fn_problema_config_cmdb_listar', 'fn_problema_config_conocimiento_listar',
    'fn_problema_config_incidentes_vinculados_listar', 'fn_problema_config_kedb_listar',
    'fn_problema_config_rfc_listar', 'fn_problema_listar_asignacion', 'fn_problema_listar_cambios_derivados',
    'fn_problema_listar_conocimiento', 'fn_problema_regla_umbral_listar_relaciones_publicar',
    'fn_problema_relaciones_version_listar', 'fn_problema_relaciones_version_maximo',
    'fn_problema_relaciones_version_obtener', 'fn_recepcion_activo_listar', 'fn_recertificacion_fila',
    'fn_recertificacion_listar', 'fn_regla_notificacion_fila', 'fn_regla_notificacion_listar',
    'fn_reporte_departamentos', 'fn_reporte_gerencial_departamentos', 'fn_reporte_gerencial_estados',
    'fn_reporte_gerencial_indicadores', 'fn_reporte_gerencial_meses', 'fn_reporte_gerencial_prioridades',
    'fn_salud_base', 'fn_salud_conexiones', 'fn_salud_conteos', 'fn_servicio_catalogo_listar_relaciones_problemas',
    'fn_supervision_alcanza_problema', 'fn_supervision_cambios_programables', 'fn_supervision_problemas',
    'fn_supervision_recurso', 'fn_supervision_recursos', 'fn_tarea_programada_listar', 'fn_tipo_ci_listar',
    'fn_turno_fila', 'fn_turno_listar', 'fn_usuario_departamento_empresa', 'fn_usuario_listar_asignacion',
    'fn_usuario_listar_campanas', 'fn_usuario_perfil_asignado', 'sp_activo_crear_recepcion_crear',
    'sp_articulo_actualizar', 'sp_articulo_cambiar_estado', 'sp_articulo_conocimiento_crear',
    'sp_autorizacion_otorgar', 'sp_autorizacion_revocar', 'sp_cambio_actualizar_excepcion_crear',
    'sp_cambio_actualizar_reprogramar_cambio', 'sp_cambio_crear_cambio_desde_problema_crear',
    'sp_cambio_excepcion_crear', 'sp_campana_inventario_cambiar_estado', 'sp_campana_inventario_crear',
    'sp_campana_inventario_elemento_crear', 'sp_cmdb_actualizacion_actualizar',
    'sp_cmdb_actualizacion_crear_desde_cambios_generar', 'sp_cmdb_inexactitud_actualizar',
    'sp_cmdb_inexactitud_crear', 'sp_cmdb_linea_base_crear', 'sp_equipo_recurso_crear', 'sp_equipo_recurso_eliminar',
    'sp_evidencia_crear', 'sp_informe_cambiar_estado', 'sp_informe_crear', 'sp_mantenimiento_archivar_tickets',
    'sp_menu_actualizar', 'sp_menu_alternar_estado', 'sp_notificacion_emitir',
    'sp_problema_actualizar_problema_asignar', 'sp_problema_config_cmdb_actualizar_borrador_relaciones',
    'sp_problema_config_cmdb_actualizar_fabrica_relaciones', 'sp_problema_config_conocimiento_actualizar',
    'sp_problema_config_incidentes_vinculados_actualizar',
    'sp_problema_config_incidentes_vinculados_actualizar_fabrica',
    'sp_problema_config_incidentes_vinculados_restaurar', 'sp_problema_config_kedb_actualizar_borrador_relaciones',
    'sp_problema_config_kedb_actualizar_fabrica_relaciones', 'sp_problema_config_rfc_actualizar_borrador_relaciones',
    'sp_problema_config_rfc_actualizar_fabrica_relaciones',
    'sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar',
    'sp_problema_regla_umbral_eliminar_fabrica_relaciones', 'sp_problema_relaciones_version_crear',
    'sp_recepcion_activo_crear', 'sp_recertificacion_registrar', 'sp_regla_notificacion_actualizar',
    'sp_regla_notificacion_crear', 'sp_supervision_asignar_problema', 'sp_tarea_programada_registrar',
    'sp_ticket_tomar', 'sp_tipo_ci_crear', 'sp_turno_eliminar', 'sp_turno_guardar'
  ])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

-- Comprobación: debe decir OK (ninguna de las 163 rutinas queda en la base).
SELECT COUNT(*) AS quedan,
       CASE WHEN COUNT(*) = 0 THEN 'OK' ELSE 'REVISAR' END AS resultado
  FROM pg_proc p
 WHERE p.pronamespace = 'public'::regnamespace
   AND p.proname = ANY (ARRAY[
    'fn_activo_contar_sin_ci', 'fn_activo_contar_sin_custodio', 'fn_activo_listar_campanas',
    'fn_activo_listar_etiquetas', 'fn_activo_listar_relaciones_problemas', 'fn_activo_listar_resultados_cmdb',
    'fn_area_colaboradores', 'fn_articulo_completo', 'fn_articulo_conocimiento_listar', 'fn_articulo_fila',
    'fn_articulo_historial', 'fn_articulo_listar_todos', 'fn_articulo_tickets_vinculados',
    'fn_articulo_valoraciones', 'fn_articulo_versiones', 'fn_auditoria_muestra_bajas',
    'fn_auditoria_muestra_cambios', 'fn_auditoria_muestra_tickets', 'fn_auditoria_universo',
    'fn_autorizacion_en_area', 'fn_autorizacion_fila', 'fn_autorizacion_listar',
    'fn_cambio_aprobacion_listar_reportes_decisiones', 'fn_cambio_aprobacion_obtener_reportes_decisiones',
    'fn_cambio_conflictos_capacidad', 'fn_cambio_conflictos_ci', 'fn_cambio_conflictos_congelamiento',
    'fn_cambio_conflictos_duracion', 'fn_cambio_conflictos_feriado', 'fn_cambio_excepcion_listar',
    'fn_cambio_listar_avisos_mantenimiento', 'fn_cambio_listar_cambios_derivados',
    'fn_cambio_listar_desde_cambios_generar', 'fn_cambio_modelo_estandar_listar_modelos_cambio',
    'fn_cambio_obtener_excepcion_crear', 'fn_cambio_obtener_reprogramar_cambio',
    'fn_campana_inventario_elemento_listar', 'fn_campana_inventario_listar_campanas',
    'fn_campana_inventario_obtener', 'fn_categoria_ticket_listar', 'fn_cmdb_actualizacion_listar_actualizaciones',
    'fn_cmdb_contar', 'fn_cmdb_inexactitud_listar_auditoria_cmdb', 'fn_cmdb_inexactitud_listar_inexactitudes',
    'fn_cmdb_linea_base_listar_lineas_base', 'fn_configuracion_rfc_obtener_detectar_conflictos',
    'fn_cumplimiento_aprobador_resolutor', 'fn_cumplimiento_autoaprobacion_cambios',
    'fn_cumplimiento_autoaprobacion_tickets', 'fn_cumplimiento_cambios_fuera_ventana',
    'fn_cumplimiento_cambios_sin_autorizacion', 'fn_cumplimiento_perfiles_incompatibles',
    'fn_elemento_configuracion_contar_criticos_sin_relaciones', 'fn_elemento_configuracion_contar_sin_activo',
    'fn_elemento_configuracion_contar_sin_relaciones', 'fn_elemento_configuracion_contar_sin_soporte',
    'fn_elemento_configuracion_linea_base_todos', 'fn_elemento_configuracion_linea_base_uno',
    'fn_elemento_configuracion_listar_auditoria_cmdb', 'fn_elemento_configuracion_listar_inexactitudes',
    'fn_elemento_configuracion_muestra_sin_activo', 'fn_elemento_configuracion_muestra_sin_relaciones',
    'fn_elemento_configuracion_obtener_auditoria_cmdb', 'fn_elemento_configuracion_obtener_inexactitud_crear',
    'fn_evidencia_fila', 'fn_evidencia_listar', 'fn_feriado_activos', 'fn_informe_existe', 'fn_informe_listar',
    'fn_licencia_software_listar_cumplimiento', 'fn_licencia_software_obtener_cumplimiento',
    'fn_mantenimiento_candidatos', 'fn_problema_config_cmdb_listar', 'fn_problema_config_conocimiento_listar',
    'fn_problema_config_incidentes_vinculados_listar', 'fn_problema_config_kedb_listar',
    'fn_problema_config_rfc_listar', 'fn_problema_listar_asignacion', 'fn_problema_listar_cambios_derivados',
    'fn_problema_listar_conocimiento', 'fn_problema_regla_umbral_listar_relaciones_publicar',
    'fn_problema_relaciones_version_listar', 'fn_problema_relaciones_version_maximo',
    'fn_problema_relaciones_version_obtener', 'fn_recepcion_activo_listar', 'fn_recertificacion_fila',
    'fn_recertificacion_listar', 'fn_regla_notificacion_fila', 'fn_regla_notificacion_listar',
    'fn_reporte_departamentos', 'fn_reporte_gerencial_departamentos', 'fn_reporte_gerencial_estados',
    'fn_reporte_gerencial_indicadores', 'fn_reporte_gerencial_meses', 'fn_reporte_gerencial_prioridades',
    'fn_salud_base', 'fn_salud_conexiones', 'fn_salud_conteos', 'fn_servicio_catalogo_listar_relaciones_problemas',
    'fn_supervision_alcanza_problema', 'fn_supervision_cambios_programables', 'fn_supervision_problemas',
    'fn_supervision_recurso', 'fn_supervision_recursos', 'fn_tarea_programada_listar', 'fn_tipo_ci_listar',
    'fn_turno_fila', 'fn_turno_listar', 'fn_usuario_departamento_empresa', 'fn_usuario_listar_asignacion',
    'fn_usuario_listar_campanas', 'fn_usuario_perfil_asignado', 'sp_activo_crear_recepcion_crear',
    'sp_articulo_actualizar', 'sp_articulo_cambiar_estado', 'sp_articulo_conocimiento_crear',
    'sp_autorizacion_otorgar', 'sp_autorizacion_revocar', 'sp_cambio_actualizar_excepcion_crear',
    'sp_cambio_actualizar_reprogramar_cambio', 'sp_cambio_crear_cambio_desde_problema_crear',
    'sp_cambio_excepcion_crear', 'sp_campana_inventario_cambiar_estado', 'sp_campana_inventario_crear',
    'sp_campana_inventario_elemento_crear', 'sp_cmdb_actualizacion_actualizar',
    'sp_cmdb_actualizacion_crear_desde_cambios_generar', 'sp_cmdb_inexactitud_actualizar',
    'sp_cmdb_inexactitud_crear', 'sp_cmdb_linea_base_crear', 'sp_equipo_recurso_crear', 'sp_equipo_recurso_eliminar',
    'sp_evidencia_crear', 'sp_informe_cambiar_estado', 'sp_informe_crear', 'sp_mantenimiento_archivar_tickets',
    'sp_menu_actualizar', 'sp_menu_alternar_estado', 'sp_notificacion_emitir',
    'sp_problema_actualizar_problema_asignar', 'sp_problema_config_cmdb_actualizar_borrador_relaciones',
    'sp_problema_config_cmdb_actualizar_fabrica_relaciones', 'sp_problema_config_conocimiento_actualizar',
    'sp_problema_config_incidentes_vinculados_actualizar',
    'sp_problema_config_incidentes_vinculados_actualizar_fabrica',
    'sp_problema_config_incidentes_vinculados_restaurar', 'sp_problema_config_kedb_actualizar_borrador_relaciones',
    'sp_problema_config_kedb_actualizar_fabrica_relaciones', 'sp_problema_config_rfc_actualizar_borrador_relaciones',
    'sp_problema_config_rfc_actualizar_fabrica_relaciones',
    'sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar',
    'sp_problema_regla_umbral_eliminar_fabrica_relaciones', 'sp_problema_relaciones_version_crear',
    'sp_recepcion_activo_crear', 'sp_recertificacion_registrar', 'sp_regla_notificacion_actualizar',
    'sp_regla_notificacion_crear', 'sp_supervision_asignar_problema', 'sp_tarea_programada_registrar',
    'sp_ticket_tomar', 'sp_tipo_ci_crear', 'sp_turno_eliminar', 'sp_turno_guardar'
  ]);

-- ####################  db/25_limpieza_rutinas_sin_uso_2.sql  ####################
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

-- ####################  db/26_prioridad_matriz_institucional.sql  ####################
-- ============================================================================
-- 26 · PRIORIDAD DE TICKETS SEGÚN LA MATRIZ INSTITUCIONAL
-- ----------------------------------------------------------------------------
-- sp_crear_ticket calculaba la prioridad con la matriz ITIL fija y no con la
-- que el administrador configura en Servicios → Configuración SLA → Matriz
-- (tabla matriz_prioridad_institucional). Ahora fn_calcular_prioridad_itil
-- usa primero la celda configurada y solo si no existe aplica la matriz fija.
--
-- Además borra 2 rutinas que el código dejó de llamar al quitar ese cálculo
-- duplicado: fn_ticket_prioridad_por_codigo y fn_ticket_servicio_primer_paso
-- (sp_crear_ticket ya resuelve el SLA y el primer paso del flujo).
--
-- No toca tablas ni datos. Requiere 25. Idempotente, en una transacción.
-- Se puede ejecutar antes o después de publicar el código.
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_calcular_prioridad_itil(p_impacto INT, p_urgencia INT)
RETURNS VARCHAR(10)
LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_imp_nivel INT;
    v_urg_nivel INT;
    v_codigo VARCHAR;
BEGIN
    SELECT nivel INTO v_imp_nivel FROM impacto_ticket WHERE id_impacto = p_impacto;
    SELECT nivel INTO v_urg_nivel FROM urgencia_ticket WHERE id_urgencia = p_urgencia;

    IF v_imp_nivel IS NULL THEN v_imp_nivel := 1; END IF;
    IF v_urg_nivel IS NULL THEN v_urg_nivel := 1; END IF;

    -- 1. Matriz institucional configurada por el administrador
    SELECT m.codigo INTO v_codigo FROM fn_ticket_prioridad_por_matriz(v_imp_nivel, v_urg_nivel) m;
    IF v_codigo IS NOT NULL THEN
        RETURN v_codigo;
    END IF;

    -- 2. Celda sin configurar: matriz ITIL fija (3=Alto, 2=Medio, 1=Bajo)
    IF v_imp_nivel = 3 AND v_urg_nivel = 3 THEN
        RETURN 'P1';
    ELSIF (v_imp_nivel = 3 AND v_urg_nivel = 2) OR (v_imp_nivel = 2 AND v_urg_nivel = 3) THEN
        RETURN 'P2';
    ELSIF (v_imp_nivel = 3 AND v_urg_nivel = 1) OR (v_imp_nivel = 2 AND v_urg_nivel = 2) OR (v_imp_nivel = 1 AND v_urg_nivel = 3) THEN
        RETURN 'P3';
    ELSE
        RETURN 'P4';
    END IF;
END;
$$;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY['fn_ticket_prioridad_por_codigo', 'fn_ticket_servicio_primer_paso'])
  LOOP
    EXECUTE format('DROP FUNCTION IF EXISTS %s', r.firma);
  END LOOP;
END $$;

-- Comprobación: debe decir OK (la función usa la matriz y las 2 rutinas ya no existen).
SELECT CASE WHEN position('fn_ticket_prioridad_por_matriz' IN pg_get_functiondef('fn_calcular_prioridad_itil(int,int)'::regprocedure)) > 0
             AND NOT EXISTS (SELECT 1 FROM pg_proc p
                              WHERE p.pronamespace = 'public'::regnamespace
                                AND p.proname IN ('fn_ticket_prioridad_por_codigo', 'fn_ticket_servicio_primer_paso'))
            THEN 'OK' ELSE 'REVISAR' END AS resultado;

COMMIT;
