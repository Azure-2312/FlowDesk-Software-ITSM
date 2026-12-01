-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 23_rutinas_cmdb_activos_cambios_problemas.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/23_rutinas_cmdb_activos_cambios_problemas.sql  ####################
-- ============================================================================
-- 23 · RUTINAS DE CMDB, ACTIVOS, CAMBIOS Y PROBLEMAS
-- ----------------------------------------------------------------------------
-- Con este script ningún módulo escribe SQL en el código: se lee con fn_
-- (FUNCTION) y se escribe con sp_ (PROCEDURE).
--
-- Requiere 22. Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos y relaciones se conservan.
--    Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; v RECORD;
BEGIN
  -- Tablas (con su columna identificadora, índices, secuencias y restricciones)
  FOR v IN SELECT * FROM (VALUES ('cambio_catalogo_item', 'cambio_catalogo_elemento'),
                                 ('campana_inventario_item', 'campana_inventario_elemento')) AS x(anterior, nuevo)
  LOOP
    IF to_regclass('public.' || v.anterior) IS NOT NULL AND to_regclass('public.' || v.nuevo) IS NULL THEN
      EXECUTE format('ALTER TABLE public.%I RENAME TO %I', v.anterior, v.nuevo);
      EXECUTE format('ALTER TABLE public.%I RENAME COLUMN id_item TO id_elemento', v.nuevo);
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
                     replace(replace(r.relname, v.anterior, v.nuevo), 'id_item', 'id_elemento'));
    END LOOP;
  END LOOP;

  -- Columnas
  FOR v IN SELECT * FROM (VALUES
      ('problema', 'workaround', 'solucion_temporal'),
      ('error_conocido', 'workaround', 'solucion_temporal'),
      ('problema_config_kedb', 'req_workaround', 'req_solucion_temporal'),
      ('problema_config_incidentes_vinculados', 'audiencia_workaround_mesa', 'audiencia_solucion_temporal_mesa'),
      ('problema_config_incidentes_vinculados', 'audiencia_workaround_tecnicos', 'audiencia_solucion_temporal_tecnicos'),
      ('problema_config_incidentes_vinculados', 'audiencia_workaround_solicitante', 'audiencia_solucion_temporal_solicitante'),
      ('problema_config_incidentes_vinculados', 'mostrar_workaround_incidente', 'mostrar_solucion_temporal_incidente'),
      ('problema_config_incidentes_vinculados', 'mostrar_banner_incidente', 'mostrar_aviso_incidente'),
      ('problema_tarea_catalogo', 'checklist', 'lista_verificacion'),
      ('problema_tarea_catalogo', 'offset_dias_vencimiento', 'dias_hasta_vencimiento'),
      ('cambio', 'plan_rollback', 'plan_reversion'),
      ('configuracion_rfc', 'exige_rollback', 'exige_reversion'),
      ('cambio_modelo_estandar', 'checklist_items', 'lista_verificacion'),
      ('cambio_catalogo_elemento', 'usos_count', 'cantidad_usos'),
      ('recepcion_activo', 'total_items', 'total_elementos'),
      ('cmdb_linea_base', 'snapshot', 'instantanea'),
      ('configuracion_modulo_versiones', 'snapshot', 'instantanea'),
      ('configuracion_modulo_versiones', 'diff', 'diferencias')) AS x(tabla, anterior, nuevo)
  LOOP
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = v.tabla AND column_name = v.anterior)
       AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = v.tabla AND column_name = v.nuevo) THEN
      EXECUTE format('ALTER TABLE public.%I RENAME COLUMN %I TO %I', v.tabla, v.anterior, v.nuevo);
    END IF;
  END LOOP;

  -- Configuraciones guardadas que mencionan esos campos por su nombre
  FOR r IN SELECT c.table_name, c.column_name FROM information_schema.columns c
             JOIN information_schema.tables t ON t.table_schema = c.table_schema AND t.table_name = c.table_name AND t.table_type = 'BASE TABLE'
            WHERE c.table_schema = 'public' AND c.data_type = 'jsonb' AND c.table_name ~ '^(cambio|problema|configuracion_)'
  LOOP
    EXECUTE format(
      $q$UPDATE public.%1$I SET %2$I = replace(replace(replace(%2$I::text, '"plan_rollback"', '"plan_reversion"'), '"exige_rollback"', '"exige_reversion"'), '"workaround"', '"solucion_temporal"')::jsonb
          WHERE %2$I::text ~ '"(plan_rollback|exige_rollback|workaround)"'$q$, r.table_name, r.column_name);
  END LOOP;
END $$;

-- Los catálogos de Problemas cuentan sus usos por estas columnas.
ALTER TABLE problema ADD COLUMN IF NOT EXISTS id_categoria INTEGER REFERENCES problema_categoria(id_categoria);
ALTER TABLE problema ADD COLUMN IF NOT EXISTS origen VARCHAR(50);

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_acta_entrega_obtener, fn_activo_contar, fn_activo_contar_configuracion_ciclos_vida_transiciones,
  fn_activo_contar_panel_activos, fn_activo_contar_sin_ci, fn_activo_contar_sin_custodio,
  fn_activo_existe_baja_decidir, fn_activo_existe_contrato_crear, fn_activo_existe_historial_activo,
  fn_activo_existe_software_crear, fn_activo_garantias_por_vencer, fn_activo_historial_listar,
  fn_activo_listar_activos, fn_activo_listar_asignaciones, fn_activo_listar_bajas_disposicion,
  fn_activo_listar_campanas, fn_activo_listar_etiquetas, fn_activo_listar_mantenimiento,
  fn_activo_listar_panel_activos, fn_activo_listar_reconciliacion, fn_activo_listar_relaciones_problemas,
  fn_activo_listar_reportes_activos, fn_activo_listar_resultados_cmdb, fn_activo_obtener_activo_actualizar,
  fn_activo_obtener_baja_solicitar, fn_activo_obtener_mantenimiento_crear,
  fn_activo_obtener_movimiento_activo_registrar, fn_activo_obtener_reportes_activos,
  fn_activo_reporte_antiguedad, fn_activo_reporte_garantias, fn_aprobacion_monto_listar,
  fn_articulo_conocimiento_listar, fn_cab_reunion_listar, fn_cab_reunion_obtener_panel_aprobador,
  fn_cab_reunion_obtener_reunion_actualizar, fn_calendario_feriados_listar_feriados_csv_exportar,
  fn_calendario_feriados_listar_programacion_validar, fn_cambio_aprobacion_conteo_cab,
  fn_cambio_aprobacion_listar_autorizaciones, fn_cambio_aprobacion_listar_detalle_cambio,
  fn_cambio_aprobacion_listar_panel_aprobador, fn_cambio_aprobacion_listar_reportes_decisiones,
  fn_cambio_aprobacion_obtener_reportes_decisiones, fn_cambio_aprobacion_obtener_voto_cab_registrar,
  fn_cambio_catalogo_elemento_con_padre, fn_cambio_catalogo_elemento_listar_catalogos_cambio,
  fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear,
  fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar, fn_cambio_catalogo_elemento_por_codigo,
  fn_cambio_conflictos_capacidad, fn_cambio_conflictos_ci, fn_cambio_conflictos_congelamiento,
  fn_cambio_conflictos_duracion, fn_cambio_conflictos_feriado, fn_cambio_contar_cambio_crear,
  fn_cambio_contar_colisiones, fn_cambio_contar_configuracion_flujo_evaluacion,
  fn_cambio_contar_configuracion_formulario_publicar, fn_cambio_contar_emergencias, fn_cambio_contar_en_cab,
  fn_cambio_contar_hoy, fn_cambio_contar_panel_aprobador, fn_cambio_contar_panel_gestion,
  fn_cambio_contar_por_votar_proximos, fn_cambio_contar_sin_pir, fn_cambio_es_del_supervisor,
  fn_cambio_excepcion_listar, fn_cambio_existe_aprobacion_negocio_resolver, fn_cambio_existe_detalle_cambio,
  fn_cambio_existe_emergencia_resolver, fn_cambio_existe_proponer_modelo, fn_cambio_listar_autorizaciones,
  fn_cambio_listar_avisos_mantenimiento, fn_cambio_listar_cambios, fn_cambio_listar_cambios_derivados,
  fn_cambio_listar_cambios_para_agenda, fn_cambio_listar_cambios_pendientes,
  fn_cambio_listar_cambios_sin_asignar, fn_cambio_listar_datos_equipo_trabajo,
  fn_cambio_listar_desde_cambios_generar, fn_cambio_listar_ejecucion, fn_cambio_listar_emergencias,
  fn_cambio_listar_evaluacion, fn_cambio_listar_historial_decisiones, fn_cambio_listar_impacto_analizar,
  fn_cambio_listar_panel_gestion, fn_cambio_listar_pir, fn_cambio_listar_programacion,
  fn_cambio_listar_programacion_validar, fn_cambio_listar_reportes_cambios,
  fn_cambio_listar_todos_los_equipos_trabajo, fn_cambio_modelo_estandar_listar_modelos,
  fn_cambio_modelo_estandar_listar_modelos_cambio, fn_cambio_modelo_estandar_listar_modelos_estandar,
  fn_cambio_modelo_estandar_obtener_cambio_crear, fn_cambio_modelo_estandar_obtener_modelo_estandar_crear,
  fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar,
  fn_cambio_modelo_estandar_obtener_modelos_estandar, fn_cambio_obtener_cambio_actualizar,
  fn_cambio_obtener_cambio_crear, fn_cambio_obtener_datos_equipo_trabajo, fn_cambio_obtener_detalle_cambio,
  fn_cambio_obtener_emergencia_resolver, fn_cambio_obtener_evaluador_asignar, fn_cambio_obtener_excepcion_crear,
  fn_cambio_obtener_extender_ventana, fn_cambio_obtener_recordatorio_registrar,
  fn_cambio_obtener_reportes_cambios, fn_cambio_obtener_reprogramar_cambio,
  fn_cambio_obtener_voto_cab_registrar, fn_cambio_reporte_ventanas, fn_campana_inventario_contar,
  fn_campana_inventario_elemento_listar, fn_campana_inventario_listar_campanas,
  fn_campana_inventario_listar_panel_activos, fn_campana_inventario_obtener, fn_campo_personalizado_contar,
  fn_campo_personalizado_listar_campos_personalizados,
  fn_campo_personalizado_listar_campos_personalizados_cambio,
  fn_campo_personalizado_obtener_campo_personalizado, fn_campo_personalizado_obtener_campo_personalizado_cambio,
  fn_campo_personalizado_obtener_campo_personalizado_crear,
  fn_campo_personalizado_obtener_campo_personalizado_eliminar, fn_campo_personalizado_usos_en_cambios,
  fn_categoria_ticket_listar, fn_ci_relacion_listar_cmdb, fn_ci_relacion_listar_topologia,
  fn_cmdb_actualizacion_listar_actualizaciones, fn_cmdb_actualizacion_listar_historial_ci, fn_cmdb_afectados,
  fn_cmdb_contar, fn_cmdb_inexactitud_contar, fn_cmdb_inexactitud_listar_auditoria_cmdb,
  fn_cmdb_inexactitud_listar_historial_ci, fn_cmdb_inexactitud_listar_inexactitudes,
  fn_cmdb_linea_base_listar_historial_ci, fn_cmdb_linea_base_listar_lineas_base, fn_cmdb_listar_topologia,
  fn_cmdb_obtener, fn_cmdb_origenes, fn_configuracion_limite_campos, fn_configuracion_limite_campos_problema,
  fn_configuracion_rfc_obtener_cambio_crear, fn_configuracion_rfc_obtener_detectar_conflictos,
  fn_configuracion_sistema_obtener_matriz_prioridad, fn_contrato_catalogo_por_nombre,
  fn_contrato_listar_contratos, fn_contrato_listar_renovaciones, fn_contrato_obtener,
  fn_departamento_empresa_listar_configuracion_flujo,
  fn_departamento_empresa_listar_configuracion_tipos_modelos, fn_departamento_listar_asignaciones,
  fn_departamento_listar_catalogos_problemas, fn_departamento_listar_problema_crear,
  fn_departamento_listar_todos_los_equipos_trabajo, fn_departamento_obtener_problema_crear,
  fn_departamento_primero, fn_ecab_decision_listar, fn_edicion_bloqueo, fn_edicion_bloqueo_detalle,
  fn_edicion_usuario_vigente, fn_edicion_usuario_y_expiracion, fn_edicion_vigente,
  fn_elemento_configuracion_contar_configuracion_cmdb, fn_elemento_configuracion_contar_criticos_sin_relaciones,
  fn_elemento_configuracion_contar_sin_activo, fn_elemento_configuracion_contar_sin_relaciones,
  fn_elemento_configuracion_contar_sin_soporte, fn_elemento_configuracion_linea_base_todos,
  fn_elemento_configuracion_linea_base_uno, fn_elemento_configuracion_listar_auditoria_cmdb,
  fn_elemento_configuracion_listar_cmdb, fn_elemento_configuracion_listar_configuracion,
  fn_elemento_configuracion_listar_inexactitudes, fn_elemento_configuracion_muestra_sin_activo,
  fn_elemento_configuracion_muestra_sin_relaciones, fn_elemento_configuracion_obtener_auditoria_cmdb,
  fn_elemento_configuracion_obtener_cambio_crear, fn_elemento_configuracion_obtener_ci_actualizar,
  fn_elemento_configuracion_obtener_inexactitud_crear, fn_elemento_configuracion_obtener_reportes_activos,
  fn_elemento_configuracion_obtener_topologia, fn_elemento_configuracion_sin_activo,
  fn_elemento_configuracion_sin_relaciones, fn_elemento_configuracion_sin_soporte, fn_error_conocido_contar,
  fn_error_conocido_listar_panel_problemas, fn_error_conocido_listar_problema, fn_importacion_activos_listar,
  fn_importacion_activos_obtener, fn_incidente_mayor_contar, fn_incidente_mayor_obtener,
  fn_licencia_asignacion_listar, fn_licencia_asignacion_obtener, fn_licencia_software_contar,
  fn_licencia_software_listar_cumplimiento, fn_licencia_software_listar_licencias,
  fn_licencia_software_listar_renovaciones, fn_licencia_software_obtener_asignacion_licencia_crear,
  fn_licencia_software_obtener_cumplimiento, fn_licencia_software_obtener_licencia_actualizar,
  fn_licencia_software_obtener_renovacion_resolver, fn_licencia_software_renovacion_en_ventana,
  fn_mantenimiento_activo_listar, fn_matriz_prioridad_compartida, fn_matriz_prioridad_de_problemas,
  fn_modelo_activo_listar, fn_periodos_congelamiento_listar_congelamiento_csv_exportar,
  fn_periodos_congelamiento_listar_programacion_validar, fn_plantilla_problema_listar,
  fn_plantilla_problema_obtener_plantilla_actualizar, fn_plantilla_problema_obtener_plantilla_crear,
  fn_plantilla_problema_obtener_plantilla_eliminar, fn_plantilla_problema_obtener_plantillas,
  fn_prioridad_ticket_listar_asignacion, fn_prioridad_ticket_listar_objetivos, fn_problema_analisis_listar,
  fn_problema_categoria_contar, fn_problema_categoria_listar, fn_problema_categoria_obtener,
  fn_problema_causa_raiz_categoria_activas, fn_problema_causa_raiz_categoria_listar_catalogos_problemas,
  fn_problema_causa_raiz_categoria_obtener, fn_problema_cierre_aprobacion_listar,
  fn_problema_codigo_cierre_activos, fn_problema_codigo_cierre_listar_catalogos_problemas,
  fn_problema_codigo_cierre_obtener, fn_problema_config_cmdb_listar, fn_problema_config_conocimiento_listar,
  fn_problema_config_incidentes_vinculados_listar, fn_problema_config_kedb_listar,
  fn_problema_config_rfc_listar, fn_problema_contar_panel_aprobador, fn_problema_contar_problema_crear,
  fn_problema_contar_valor_catalogo_eliminar, fn_problema_es_del_supervisor, fn_problema_existe_problema,
  fn_problema_existe_problema_actualizar, fn_problema_existe_problema_crear, fn_problema_listar_analisis,
  fn_problema_listar_asignacion, fn_problema_listar_cambios_derivados, fn_problema_listar_candidatos,
  fn_problema_listar_conocimiento, fn_problema_listar_de_tecnicos, fn_problema_listar_del_departamento,
  fn_problema_listar_impacto_analizar, fn_problema_listar_problemas, fn_problema_listar_problemas_mayores,
  fn_problema_listar_problemas_sin_asignar, fn_problema_listar_todos_los_equipos_problemas,
  fn_problema_mayor_y_autorizado, fn_problema_metodo_analisis_activos,
  fn_problema_metodo_analisis_listar_catalogos_problemas, fn_problema_mismo_grupo_que_ticket,
  fn_problema_motivo_cancelacion_listar, fn_problema_motivo_espera_listar, fn_problema_objetivo_tiempo_listar,
  fn_problema_obtener_panel_problemas, fn_problema_obtener_problema, fn_problema_obtener_problema_actualizar,
  fn_problema_obtener_problema_resolver, fn_problema_obtener_reportes_problemas, fn_problema_origen_listar,
  fn_problema_origen_obtener, fn_problema_panel_por_vencer, fn_problema_panel_sin_asignar,
  fn_problema_regla_umbral_listar_candidatos, fn_problema_regla_umbral_listar_detectar_candidatos,
  fn_problema_regla_umbral_listar_relaciones_problemas, fn_problema_regla_umbral_listar_relaciones_publicar,
  fn_problema_regla_umbral_maximo, fn_problema_regla_umbral_obtener, fn_problema_relaciones_version_listar,
  fn_problema_relaciones_version_maximo, fn_problema_relaciones_version_obtener, fn_problema_reporte_estados,
  fn_problema_reporte_prioridades, fn_problema_titulo, fn_proveedor_listar_contratos,
  fn_recepcion_activo_listar, fn_renovacion_contrato_listar, fn_servicio_catalogo_listar_catalogos_problemas,
  fn_servicio_catalogo_listar_configuracion_notificaciones, fn_servicio_catalogo_listar_relaciones_problemas,
  fn_servicio_catalogo_obtener, fn_software_autorizado_listar, fn_solicitud_baja_activo_contar_panel_activos,
  fn_solicitud_baja_activo_contar_panel_aprobador, fn_solicitud_baja_activo_listar_bajas,
  fn_solicitud_baja_activo_listar_bajas_aprobaciones, fn_solicitud_baja_activo_listar_bajas_por_monto,
  fn_solicitud_baja_activo_obtener_baja_decidir, fn_solicitud_baja_activo_obtener_baja_solicitar,
  fn_ticket_listar_impacto_analizar, fn_ticket_listar_incidentes_cargar,
  fn_ticket_listar_incidentes_para_relacion, fn_ticket_listar_solicitudes_para_relacion,
  fn_ticket_obtener_problema_crear, fn_ticket_obtener_solicitud_origen_validar, fn_tipo_activo_catalogo_listar,
  fn_tipo_ci_listar, fn_transicion_activo_obtener, fn_ubicacion_listar,
  fn_usuario_listar_aprobadores_emergencia, fn_usuario_listar_asignacion, fn_usuario_listar_asignaciones,
  fn_usuario_listar_campanas, fn_usuario_listar_configuracion_flujo_evaluacion,
  fn_usuario_listar_configuracion_tipos_modelos_atributos, fn_usuario_listar_datos_equipo_trabajo,
  fn_usuario_listar_departamentos_y_tecnicos, fn_usuario_listar_evaluadores,
  fn_usuario_listar_tecnicos_disponibles, fn_usuario_listar_todos_los_equipos_trabajo,
  fn_usuario_obtener_alcance_perfil, fn_usuario_obtener_cambio_crear, fn_usuario_obtener_datos_equipo_trabajo,
  fn_usuario_perfiles_contar, fn_version_borrador, fn_version_borrador_con_autor, fn_version_borrador_contenido,
  fn_version_borrador_detalle, fn_version_borrador_diferencias, fn_version_borrador_id, fn_version_contenido,
  fn_version_contenido_de_pantalla, fn_version_contenido_y_numero, fn_version_historial,
  fn_version_historial_con_autor, fn_version_historial_publicadas, fn_version_publicada,
  fn_version_publicada_con_autor, fn_version_publicada_contenido, fn_version_publicada_detalle,
  fn_version_publicada_numero, fn_version_publicada_resumen, fn_version_ultimo_numero,
  fn_version_vigente_contenido, sp_acta_entrega_cambiar_estado_acta_firmada_registrar,
  sp_acta_entrega_cambiar_estado_anular_actas_pendientes, sp_acta_entrega_cambiar_estado_baja_decidir,
  sp_acta_entrega_crear, sp_activo_actualizar_activo_actualizar, sp_activo_actualizar_baja_decidir,
  sp_activo_actualizar_movimiento_activo_registrar, sp_activo_asignar_custodio, sp_activo_crear_activo_crear,
  sp_activo_crear_importacion_aplicar, sp_activo_crear_recepcion_crear, sp_activo_desactivar,
  sp_activo_historial_crear_acta_firmada_registrar, sp_activo_historial_crear_activo_actualizar,
  sp_activo_historial_crear_activo_crear, sp_activo_historial_crear_asignacion,
  sp_activo_historial_crear_baja_decidir, sp_activo_historial_crear_movimiento_activo_registrar,
  sp_aprobacion_monto_crear_baja_decidir, sp_aprobacion_monto_crear_renovacion_resolver,
  sp_articulo_conocimiento_crear, sp_cab_reunion_cambiar_estado, sp_cab_reunion_crear,
  sp_calendario_feriados_actualizar, sp_calendario_feriados_crear,
  sp_cambio_actualizar_aprobacion_tecnica_resolver, sp_cambio_actualizar_cambio_actualizar,
  sp_cambio_actualizar_cambio_programar, sp_cambio_actualizar_evaluador_asignar,
  sp_cambio_actualizar_excepcion_crear, sp_cambio_actualizar_extender_ventana,
  sp_cambio_actualizar_pir_registrar, sp_cambio_actualizar_reprogramar_cambio,
  sp_cambio_actualizar_responsable_cambio_asignar, sp_cambio_actualizar_voto_cab_registrar,
  sp_cambio_aprobacion_crear_aprobacion_negocio_resolver, sp_cambio_aprobacion_crear_voto_cab_registrar,
  sp_cambio_aprobar_emergencia, sp_cambio_cambiar_estado_ejecucion_resolver,
  sp_cambio_cambiar_estado_enviar_a_autorizacion, sp_cambio_catalogo_elemento_actualizar_catalogo_cambio,
  sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear, sp_cambio_catalogo_elemento_crear,
  sp_cambio_catalogo_elemento_desactivar_catalogo_cambio,
  sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear, sp_cambio_catalogo_elemento_eliminar,
  sp_cambio_catalogo_elemento_sumar_usos, sp_cambio_crear_cambio_crear,
  sp_cambio_crear_cambio_desde_problema_crear, sp_cambio_enterado_crear, sp_cambio_excepcion_crear,
  sp_cambio_modelo_estandar_actualizar_modelo_estandar, sp_cambio_modelo_estandar_cambiar_estado,
  sp_cambio_modelo_estandar_crear_modelo_estandar_crear, sp_cambio_modelo_estandar_crear_proponer_modelo,
  sp_cambio_modelo_estandar_editar, sp_cambio_modelo_estandar_eliminar, sp_cambio_rechazar_emergencia,
  sp_campana_inventario_cambiar_estado, sp_campana_inventario_crear, sp_campana_inventario_elemento_crear,
  sp_campo_personalizado_actualizar_campo_personalizado,
  sp_campo_personalizado_crear_campo_personalizado_cambio,
  sp_campo_personalizado_crear_campo_personalizado_crear, sp_campo_personalizado_desactivar,
  sp_campo_personalizado_editar, sp_campo_personalizado_editar_en_uso, sp_campo_personalizado_eliminar,
  sp_ci_relacion_crear, sp_ci_relacion_eliminar, sp_ci_relacion_guardar, sp_cmdb_actualizacion_actualizar,
  sp_cmdb_actualizacion_crear_cambio_crear, sp_cmdb_actualizacion_crear_desde_cambios_generar,
  sp_cmdb_inexactitud_actualizar, sp_cmdb_inexactitud_crear, sp_cmdb_linea_base_crear,
  sp_comentario_ticket_crear, sp_configuracion_rfc_guardar, sp_configuracion_sistema_guardar,
  sp_contrato_actualizar, sp_contrato_cambiar_estado, sp_contrato_crear, sp_departamento_crear,
  sp_ecab_decision_crear, sp_edicion_extender, sp_edicion_liberar, sp_edicion_liberar_propia,
  sp_edicion_liberar_vencida, sp_edicion_renovar, sp_edicion_tomar, sp_edicion_traspasar,
  sp_elemento_configuracion_actualizar, sp_elemento_configuracion_crear, sp_error_conocido_crear,
  sp_importacion_activos_cambiar_estado_importacion_aplicar,
  sp_importacion_activos_cambiar_estado_revertir_importacion, sp_importacion_activos_crear,
  sp_licencia_asignacion_actualizar, sp_licencia_asignacion_crear,
  sp_licencia_software_actualizar_asignacion_licencia_crear,
  sp_licencia_software_actualizar_licencia_actualizar, sp_licencia_software_actualizar_renovacion_resolver,
  sp_licencia_software_actualizar_revocar_asignacion_licencia, sp_licencia_software_crear,
  sp_mantenimiento_activo_actualizar, sp_mantenimiento_activo_crear, sp_matriz_prioridad_guardar_compartida,
  sp_matriz_prioridad_guardar_problemas, sp_modelo_activo_crear, sp_periodos_congelamiento_actualizar,
  sp_periodos_congelamiento_crear_configuracion, sp_periodos_congelamiento_crear_congelamiento_csv_importar,
  sp_plantilla_problema_actualizar, sp_plantilla_problema_crear, sp_plantilla_problema_eliminar,
  sp_problema_actualizar_analisis_guardar, sp_problema_actualizar_equipo_y_tecnico_problema_asignar,
  sp_problema_actualizar_problema_actualizar, sp_problema_actualizar_problema_asignar,
  sp_problema_actualizar_valor_catalogo_fusionar, sp_problema_analisis_crear, sp_problema_cambiar_estado,
  sp_problema_categoria_actualizar, sp_problema_categoria_crear, sp_problema_categoria_desactivar,
  sp_problema_categoria_eliminar, sp_problema_causa_raiz_categoria_actualizar,
  sp_problema_causa_raiz_categoria_crear, sp_problema_causa_raiz_categoria_eliminar,
  sp_problema_cierre_aprobacion_crear, sp_problema_codigo_cierre_actualizar, sp_problema_codigo_cierre_crear,
  sp_problema_codigo_cierre_eliminar, sp_problema_config_cmdb_actualizar_borrador_relaciones,
  sp_problema_config_cmdb_actualizar_fabrica_relaciones, sp_problema_config_conocimiento_actualizar,
  sp_problema_config_incidentes_vinculados_actualizar,
  sp_problema_config_incidentes_vinculados_actualizar_fabrica,
  sp_problema_config_incidentes_vinculados_restaurar, sp_problema_config_kedb_actualizar_borrador_relaciones,
  sp_problema_config_kedb_actualizar_fabrica_relaciones, sp_problema_config_rfc_actualizar_borrador_relaciones,
  sp_problema_config_rfc_actualizar_fabrica_relaciones, sp_problema_crear_convertir_candidato,
  sp_problema_crear_problema_crear, sp_problema_incidente_crear, sp_problema_marcar_error_conocido,
  sp_problema_metodo_analisis_actualizar, sp_problema_metodo_analisis_crear,
  sp_problema_metodo_analisis_eliminar, sp_problema_motivo_cancelacion_actualizar,
  sp_problema_motivo_cancelacion_crear, sp_problema_motivo_cancelacion_eliminar,
  sp_problema_motivo_espera_actualizar, sp_problema_motivo_espera_crear, sp_problema_motivo_espera_eliminar,
  sp_problema_objetivo_tiempo_actualizar, sp_problema_origen_actualizar, sp_problema_origen_crear,
  sp_problema_origen_eliminar, sp_problema_regla_umbral_actualizar,
  sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar,
  sp_problema_regla_umbral_crear_regla_umbral_crear, sp_problema_regla_umbral_eliminar_fabrica_relaciones,
  sp_problema_regla_umbral_eliminar_regla_umbral_eliminar, sp_problema_relaciones_version_crear,
  sp_recepcion_activo_crear, sp_renovacion_contrato_cambiar_estado, sp_renovacion_contrato_crear,
  sp_software_autorizado_cambiar_estado, sp_software_autorizado_crear,
  sp_solicitud_baja_activo_actualizar_baja_decidir, sp_solicitud_baja_activo_actualizar_disposicion_registrar,
  sp_solicitud_baja_activo_crear, sp_ticket_incidente_actualizar, sp_tipo_activo_catalogo_crear,
  sp_tipo_ci_crear, sp_ventanas_mantenimiento_guardar, sp_version_actualizar_borrador,
  sp_version_descartar_borrador, sp_version_eliminar, sp_version_registrar, sp_version_retirar,
  sp_version_retirar_publicada;

-- ---------------------------------------------------------------------------
-- 1. CMDB: consultas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_activo_contar_sin_ci()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM activo a
  WHERE a.estado_registro = true
    AND NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo AND ci.estado_registro = true);
$$;

CREATE FUNCTION fn_activo_contar_sin_custodio()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM activo WHERE estado_registro = true AND id_usuario_custodio IS NULL AND estado_activo = 'EN_OPERACION';
$$;

CREATE FUNCTION fn_activo_listar_reconciliacion()
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               estado_activo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.estado_activo
  FROM activo a
  WHERE NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo)
  ORDER BY a.codigo_patrimonial ASC
  LIMIT 100;
$$;

CREATE FUNCTION fn_activo_listar_resultados_cmdb()
RETURNS TABLE (codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo
  FROM activo a
  WHERE a.estado_registro = true
    AND NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo AND ci.estado_registro = true)
  ORDER BY a.codigo_patrimonial LIMIT 10;
$$;

CREATE FUNCTION fn_cambio_listar_desde_cambios_generar()
RETURNS TABLE (id_cambio INT, id_ci_afectado INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.id_ci_afectado
  FROM cambio c
  WHERE c.estado_registro = true AND c.id_estado = 6 AND c.id_ci_afectado IS NOT NULL
    AND NOT EXISTS (
      SELECT 1 FROM cmdb_actualizacion u WHERE u.id_cambio = c.id_cambio AND u.estado_registro = true
    );
$$;

CREATE FUNCTION fn_cambio_listar_impacto_analizar(p_id_ci_afectado INT[])
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, id_ci_afectado INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.id_ci_afectado, c.fecha_creacion
  FROM cambio c
  WHERE c.estado_registro = true AND c.id_ci_afectado = ANY(p_id_ci_afectado::int[])
  ORDER BY c.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_ci_relacion_listar_cmdb()
RETURNS TABLE (id_ci_padre INT, padre_codigo VARCHAR, padre_nombre VARCHAR, id_ci_hijo INT, hijo_codigo VARCHAR,
               hijo_nombre VARCHAR, tipo_relacion VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT
    cr.id_ci_padre,
    p.codigo_ci AS padre_codigo,
    p.nombre AS padre_nombre,
    cr.id_ci_hijo,
    h.codigo_ci AS hijo_codigo,
    h.nombre AS hijo_nombre,
    cr.tipo_relacion
  FROM ci_relacion cr
  JOIN elemento_configuracion p ON cr.id_ci_padre = p.id_ci
  JOIN elemento_configuracion h ON cr.id_ci_hijo = h.id_ci;
$$;

CREATE FUNCTION fn_ci_relacion_listar_topologia(p_id_ci_padre INT, p_nivel INT)
RETURNS TABLE (id_ci_padre INT, id_ci_hijo INT, tipo_relacion VARCHAR)
LANGUAGE sql STABLE AS $$
  WITH RECURSIVE descendientes AS (
     SELECT cr.id_ci_hijo AS id_ci, 1 AS nivel
     FROM ci_relacion cr WHERE cr.id_ci_padre = p_id_ci_padre
     UNION
     SELECT cr.id_ci_hijo, d.nivel + 1
     FROM ci_relacion cr JOIN descendientes d ON cr.id_ci_padre = d.id_ci
     WHERE d.nivel < p_nivel
  ),
  ascendientes AS (
     SELECT cr.id_ci_padre AS id_ci, 1 AS nivel
     FROM ci_relacion cr WHERE cr.id_ci_hijo = p_id_ci_padre
     UNION
     SELECT cr.id_ci_padre, a.nivel + 1
     FROM ci_relacion cr JOIN ascendientes a ON cr.id_ci_hijo = a.id_ci
     WHERE a.nivel < p_nivel
  ),
  alcance AS (
     SELECT p_id_ci_padre::int AS id_ci
     UNION SELECT id_ci FROM descendientes
     UNION SELECT id_ci FROM ascendientes
  )
  SELECT cr.id_ci_padre, cr.id_ci_hijo, cr.tipo_relacion
  FROM ci_relacion cr
  WHERE cr.id_ci_padre IN (SELECT id_ci FROM alcance)
    AND cr.id_ci_hijo IN (SELECT id_ci FROM alcance);
$$;

CREATE FUNCTION fn_cmdb_actualizacion_listar_actualizaciones()
RETURNS TABLE (id_actualizacion INT, tipo_operacion VARCHAR, detalle TEXT, estado VARCHAR, fecha_creacion TIMESTAMPTZ,
               fecha_aplicacion TIMESTAMPTZ, codigo_cambio VARCHAR, cambio_titulo VARCHAR, codigo_ci VARCHAR,
               ci_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_actualizacion, u.tipo_operacion, u.detalle, u.estado, u.fecha_creacion, u.fecha_aplicacion,
         c.codigo_cambio, c.titulo AS cambio_titulo,
         ci.codigo_ci, ci.nombre AS ci_nombre
  FROM cmdb_actualizacion u
  LEFT JOIN cambio c ON c.id_cambio = u.id_cambio
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = u.id_ci
  WHERE u.estado_registro = true
  ORDER BY (u.estado = 'PENDIENTE') DESC, u.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_cmdb_actualizacion_listar_historial_ci(p_id_ci INT)
RETURNS TABLE (id_actualizacion INT, tipo_operacion VARCHAR, detalle TEXT, estado VARCHAR, fecha_creacion TIMESTAMPTZ,
               fecha_aplicacion TIMESTAMPTZ, codigo_cambio VARCHAR, cambio_titulo VARCHAR, usuario TEXT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_actualizacion, u.tipo_operacion, u.detalle, u.estado,
         u.fecha_creacion, u.fecha_aplicacion,
         c.codigo_cambio, c.titulo AS cambio_titulo,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS usuario
  FROM cmdb_actualizacion u
  LEFT JOIN cambio c ON c.id_cambio = u.id_cambio
  LEFT JOIN usuario us ON us.id_usuario = u.id_usuario_aplica
  WHERE u.id_ci = p_id_ci AND u.estado_registro = true
  ORDER BY u.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_cmdb_afectados(p_id_ci_padre INT)
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  WITH RECURSIVE afectados AS (
     SELECT cr.id_ci_hijo AS id_ci FROM ci_relacion cr WHERE cr.id_ci_padre = p_id_ci_padre
     UNION
     SELECT cr.id_ci_hijo
     FROM ci_relacion cr JOIN afectados a ON cr.id_ci_padre = a.id_ci
  )
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.ambiente, ci.criticidad
  FROM afectados a
  JOIN elemento_configuracion ci ON ci.id_ci = a.id_ci
  WHERE ci.estado_registro = true
  ORDER BY ci.criticidad ASC, ci.codigo_ci ASC
  LIMIT 200;
$$;

CREATE FUNCTION fn_cmdb_contar()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM (
    SELECT numero_serie FROM activo
    WHERE estado_registro = true AND numero_serie IS NOT NULL AND btrim(numero_serie) <> ''
    GROUP BY numero_serie HAVING COUNT(*) > 1
  ) d;
$$;

CREATE FUNCTION fn_cmdb_inexactitud_listar_auditoria_cmdb()
RETURNS TABLE (id_inexactitud INT, descripcion TEXT, estado VARCHAR, fecha_creacion TIMESTAMPTZ, codigo_ci VARCHAR,
               ci_nombre VARCHAR, reporta_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT i.id_inexactitud, i.descripcion, i.estado, i.fecha_creacion,
         ci.codigo_ci, ci.nombre AS ci_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS reporta_nombre
  FROM cmdb_inexactitud i
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = i.id_ci
  LEFT JOIN usuario u ON u.id_usuario = i.id_usuario_reporta
  WHERE i.estado_registro = true AND i.estado <> 'RESUELTA'
  ORDER BY i.fecha_creacion DESC LIMIT 20;
$$;

CREATE FUNCTION fn_cmdb_inexactitud_listar_historial_ci(p_id_ci INT)
RETURNS TABLE (id_inexactitud INT, descripcion TEXT, estado VARCHAR, fecha_creacion TIMESTAMPTZ, fecha_resolucion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT i.id_inexactitud, i.descripcion, i.estado, i.fecha_creacion, i.fecha_resolucion
  FROM cmdb_inexactitud i
  WHERE i.id_ci = p_id_ci AND i.estado_registro = true
  ORDER BY i.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_cmdb_inexactitud_listar_inexactitudes()
RETURNS TABLE (id_inexactitud INT, descripcion TEXT, estado VARCHAR, fecha_creacion TIMESTAMPTZ,
               fecha_resolucion TIMESTAMPTZ, codigo_ci VARCHAR, ci_nombre VARCHAR, reporta_nombre TEXT, asigna_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT i.id_inexactitud, i.descripcion, i.estado, i.fecha_creacion, i.fecha_resolucion,
         ci.codigo_ci, ci.nombre AS ci_nombre,
         CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS reporta_nombre,
         CONCAT(ua.nombres, ' ', ua.apellido_paterno) AS asigna_nombre
  FROM cmdb_inexactitud i
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = i.id_ci
  LEFT JOIN usuario ur ON ur.id_usuario = i.id_usuario_reporta
  LEFT JOIN usuario ua ON ua.id_usuario = i.id_usuario_asigna
  WHERE i.estado_registro = true
  ORDER BY (i.estado <> 'RESUELTA') DESC, i.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_cmdb_linea_base_listar_historial_ci(p_id_ci INT)
RETURNS TABLE (id_linea_base INT, nombre VARCHAR, descripcion TEXT, total_elementos INT, fecha_creacion TIMESTAMPTZ,
               usuario TEXT)
LANGUAGE sql STABLE AS $$
  SELECT lb.id_linea_base, lb.nombre, lb.descripcion, lb.total_elementos, lb.fecha_creacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS usuario
  FROM cmdb_linea_base lb
  LEFT JOIN usuario us ON us.id_usuario = lb.id_usuario_creacion
  WHERE lb.id_ci = p_id_ci AND lb.estado_registro = true
  ORDER BY lb.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_cmdb_linea_base_listar_lineas_base()
RETURNS TABLE (id_linea_base INT, nombre VARCHAR, descripcion TEXT, total_elementos INT, fecha_creacion TIMESTAMPTZ,
               codigo_ci VARCHAR, ci_nombre VARCHAR, creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT l.id_linea_base, l.nombre, l.descripcion, l.total_elementos, l.fecha_creacion,
         ci.codigo_ci, ci.nombre AS ci_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS creador_nombre
  FROM cmdb_linea_base l
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = l.id_ci
  LEFT JOIN usuario u ON u.id_usuario = l.id_usuario_creacion
  WHERE l.estado_registro = true
  ORDER BY l.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_cmdb_listar_topologia(p_id_ci_padre INT, p_nivel INT)
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, criticidad VARCHAR,
               es_raiz BOOLEAN, nivel_desc INT, nivel_asc INT)
LANGUAGE sql STABLE AS $$
  WITH RECURSIVE descendientes AS (
     SELECT cr.id_ci_hijo AS id_ci, 1 AS nivel
     FROM ci_relacion cr WHERE cr.id_ci_padre = p_id_ci_padre
     UNION
     SELECT cr.id_ci_hijo, d.nivel + 1
     FROM ci_relacion cr JOIN descendientes d ON cr.id_ci_padre = d.id_ci
     WHERE d.nivel < p_nivel
  ),
  ascendientes AS (
     SELECT cr.id_ci_padre AS id_ci, 1 AS nivel
     FROM ci_relacion cr WHERE cr.id_ci_hijo = p_id_ci_padre
     UNION
     SELECT cr.id_ci_padre, a.nivel + 1
     FROM ci_relacion cr JOIN ascendientes a ON cr.id_ci_hijo = a.id_ci
     WHERE a.nivel < p_nivel
  ),
  alcance AS (
     SELECT p_id_ci_padre::int AS id_ci
     UNION SELECT id_ci FROM descendientes
     UNION SELECT id_ci FROM ascendientes
  )
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.ambiente, ci.criticidad,
         (ci.id_ci = p_id_ci_padre) AS es_raiz,
         (SELECT MIN(nivel) FROM descendientes d WHERE d.id_ci = ci.id_ci) AS nivel_desc,
         (SELECT MIN(nivel) FROM ascendientes a WHERE a.id_ci = ci.id_ci) AS nivel_asc
  FROM alcance x
  JOIN elemento_configuracion ci ON ci.id_ci = x.id_ci
  ORDER BY es_raiz DESC, ci.criticidad ASC, ci.codigo_ci ASC
  LIMIT 30;
$$;

CREATE FUNCTION fn_cmdb_obtener()
RETURNS TABLE (total_ci INT, total_activos INT, total_relaciones INT)
LANGUAGE sql STABLE AS $$
  SELECT
  (SELECT COUNT(*) FROM elemento_configuracion WHERE estado_registro = true)::int AS total_ci,
  (SELECT COUNT(*) FROM activo)::int AS total_activos,
  (SELECT COUNT(*) FROM ci_relacion)::int AS total_relaciones;
$$;

CREATE FUNCTION fn_cmdb_origenes(p_id_ci_hijo INT)
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  WITH RECURSIVE origenes AS (
     SELECT cr.id_ci_padre AS id_ci FROM ci_relacion cr WHERE cr.id_ci_hijo = p_id_ci_hijo
     UNION
     SELECT cr.id_ci_padre
     FROM ci_relacion cr JOIN origenes o ON cr.id_ci_hijo = o.id_ci
  )
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.ambiente, ci.criticidad
  FROM origenes o
  JOIN elemento_configuracion ci ON ci.id_ci = o.id_ci
  WHERE ci.estado_registro = true
  ORDER BY ci.criticidad ASC, ci.codigo_ci ASC
  LIMIT 200;
$$;

CREATE FUNCTION fn_elemento_configuracion_contar_configuracion_cmdb()
RETURNS TABLE (total BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as total FROM elemento_configuracion WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_elemento_configuracion_contar_criticos_sin_relaciones()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.criticidad = 'CRITICA'
    AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci);
$$;

CREATE FUNCTION fn_elemento_configuracion_contar_sin_activo()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM elemento_configuracion ci WHERE ci.estado_registro = true AND ci.id_activo IS NULL;
$$;

CREATE FUNCTION fn_elemento_configuracion_contar_sin_relaciones()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM elemento_configuracion ci
  WHERE ci.estado_registro = true
    AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci);
$$;

CREATE FUNCTION fn_elemento_configuracion_contar_sin_soporte()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total FROM elemento_configuracion WHERE estado_registro = true AND id_departamento_soporte IS NULL;
$$;

CREATE FUNCTION fn_elemento_configuracion_linea_base_todos()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, ip_principal VARCHAR,
               version_software VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, tipo_ci, ambiente, ip_principal, version_software, criticidad
  FROM elemento_configuracion WHERE estado_registro = true ORDER BY codigo_ci;
$$;

CREATE FUNCTION fn_elemento_configuracion_linea_base_uno(p_id_ci INT)
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, ip_principal VARCHAR,
               version_software VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, tipo_ci, ambiente, ip_principal, version_software, criticidad
  FROM elemento_configuracion WHERE id_ci = p_id_ci AND estado_registro = true;
$$;

CREATE FUNCTION fn_elemento_configuracion_listar_auditoria_cmdb()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.ambiente
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true
    AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci)
  ORDER BY ci.codigo_ci LIMIT 20;
$$;

CREATE FUNCTION fn_elemento_configuracion_listar_cmdb(p_estado_registro BOOLEAN, p_tipo_ci VARCHAR, p_criticidad VARCHAR)
RETURNS TABLE (id_ci INT, id_activo INT, activo_codigo VARCHAR, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR,
               ambiente VARCHAR, ip_principal VARCHAR, version_software VARCHAR, criticidad VARCHAR,
               id_departamento_soporte INT, departamento_soporte_nombre VARCHAR, fecha_creacion TIMESTAMPTZ,
               estado_registro BOOLEAN, motivo_inactivacion TEXT, fecha_inactivacion TIMESTAMPTZ, usuario_inactivacion INT,
               usuario_inactivacion_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT
    ci.id_ci,
    ci.id_activo,
    a.codigo_patrimonial AS activo_codigo,
    ci.codigo_ci,
    ci.nombre,
    ci.tipo_ci,
    ci.ambiente,
    ci.ip_principal,
    ci.version_software,
    ci.criticidad,
    ci.id_departamento_soporte,
    dep.nombre AS departamento_soporte_nombre,
    ci.fecha_creacion,
    ci.estado_registro,
    ci.motivo_inactivacion,
    ci.fecha_inactivacion,
    ci.usuario_inactivacion,
    CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre
  FROM elemento_configuracion ci
  LEFT JOIN activo a ON ci.id_activo = a.id_activo
  LEFT JOIN departamento_ti dep ON ci.id_departamento_soporte = dep.id_departamento
  LEFT JOIN usuario u_inact ON ci.usuario_inactivacion = u_inact.id_usuario
  WHERE (p_estado_registro::boolean IS NULL OR ci.estado_registro = p_estado_registro)
    AND (p_tipo_ci::varchar IS NULL OR ci.tipo_ci = p_tipo_ci)
    AND (p_criticidad::varchar IS NULL OR ci.criticidad = p_criticidad)
  ORDER BY ci.id_ci ASC;
$$;

CREATE FUNCTION fn_elemento_configuracion_listar_inexactitudes()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre FROM elemento_configuracion WHERE estado_registro = true ORDER BY codigo_ci;
$$;

CREATE FUNCTION fn_elemento_configuracion_muestra_sin_activo()
RETURNS TABLE (codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.id_activo IS NULL
  ORDER BY ci.codigo_ci LIMIT 10;
$$;

CREATE FUNCTION fn_elemento_configuracion_muestra_sin_relaciones()
RETURNS TABLE (codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true
    AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci)
  ORDER BY ci.criticidad, ci.codigo_ci LIMIT 10;
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_auditoria_cmdb()
RETURNS TABLE (total_ci INT, sin_ip INT, sin_version INT, sin_departamento INT, criticos INT, sin_activo INT)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*)::int AS total_ci,
    COUNT(*) FILTER (WHERE ip_principal IS NULL)::int AS sin_ip,
    COUNT(*) FILTER (WHERE version_software IS NULL)::int AS sin_version,
    COUNT(*) FILTER (WHERE id_departamento_soporte IS NULL)::int AS sin_departamento,
    COUNT(*) FILTER (WHERE criticidad = 'CRITICA')::int AS criticos,
    COUNT(*) FILTER (WHERE id_activo IS NULL)::int AS sin_activo
  FROM elemento_configuracion WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_ci_actualizar(p_id_ci INT)
RETURNS SETOF elemento_configuracion
LANGUAGE sql STABLE AS $$
  SELECT * FROM elemento_configuracion WHERE id_ci = p_id_ci;
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_inexactitud_crear(p_id_ci INT)
RETURNS TABLE (id_ci INT)
LANGUAGE sql STABLE AS $$
  SELECT id_ci FROM elemento_configuracion WHERE id_ci = p_id_ci AND estado_registro = true;
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_topologia(p_id_ci INT)
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, ambiente VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, tipo_ci, ambiente, criticidad
  FROM elemento_configuracion WHERE id_ci = p_id_ci;
$$;

CREATE FUNCTION fn_elemento_configuracion_sin_activo()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.id_activo IS NULL
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$$;

CREATE FUNCTION fn_elemento_configuracion_sin_relaciones()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true
    AND NOT EXISTS (
      SELECT 1 FROM ci_relacion r
      WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci
    )
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$$;

CREATE FUNCTION fn_elemento_configuracion_sin_soporte()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, tipo_ci VARCHAR, criticidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.id_departamento_soporte IS NULL
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$$;

CREATE FUNCTION fn_problema_listar_impacto_analizar(p_id_ci_afectado INT[])
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, id_ci_afectado INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.id_ci_afectado, p.fecha_creacion
  FROM problema p
  WHERE p.estado_registro = true AND p.id_ci_afectado = ANY(p_id_ci_afectado::int[])
  ORDER BY p.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_ticket_listar_impacto_analizar(p_id_ci INT[])
RETURNS TABLE (id_ticket INT, codigo_ticket VARCHAR, titulo VARCHAR, id_ci INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_ci, t.fecha_creacion
  FROM ticket t
  WHERE t.estado_registro = true AND t.id_ci = ANY(p_id_ci::int[])
  ORDER BY t.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_tipo_ci_listar()
RETURNS TABLE (id_tipo_ci INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, categoria VARCHAR, icono VARCHAR,
               atributos_requeridos JSONB, reglas_impacto JSONB, estado_registro BOOLEAN, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
    id_tipo_ci,
    codigo,
    nombre,
    descripcion,
    categoria,
    icono,
    atributos_requeridos,
    reglas_impacto,
    estado_registro,
    fecha_creacion
  FROM tipo_ci
  ORDER BY id_tipo_ci ASC;
$$;

-- ---------------------------------------------------------------------------
-- 2. CMDB: escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_ci_relacion_crear(p_id_ci_padre INT, p_id_ci_hijo INT, p_tipo_relacion VARCHAR)
LANGUAGE sql AS $$
  INSERT INTO ci_relacion (id_ci_padre, id_ci_hijo, tipo_relacion)
  VALUES (p_id_ci_padre, p_id_ci_hijo, p_tipo_relacion) ON CONFLICT DO NOTHING;
$$;

CREATE PROCEDURE sp_ci_relacion_eliminar(p_id_ci_padre INT, p_id_ci_hijo INT)
LANGUAGE sql AS $$
  DELETE FROM ci_relacion WHERE id_ci_padre = p_id_ci_padre AND id_ci_hijo = p_id_ci_hijo;
$$;

CREATE PROCEDURE sp_ci_relacion_guardar(p_id_ci_padre INT, p_id_ci_hijo INT, p_tipo_relacion VARCHAR)
LANGUAGE sql AS $$
  INSERT INTO ci_relacion (id_ci_padre, id_ci_hijo, tipo_relacion)
  VALUES (p_id_ci_padre, p_id_ci_hijo, p_tipo_relacion)
  ON CONFLICT (id_ci_padre, id_ci_hijo) DO UPDATE SET tipo_relacion = EXCLUDED.tipo_relacion;
$$;

CREATE PROCEDURE sp_cmdb_actualizacion_actualizar(p_estado VARCHAR, p_id_usuario_aplica INT, p_id_actualizacion INT, OUT id_actualizacion INT,
  OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cmdb_actualizacion
  SET estado = p_estado::varchar, fecha_aplicacion = CASE WHEN p_estado::varchar = 'APLICADO' THEN now() ELSE fecha_aplicacion END,
      id_usuario_aplica = p_id_usuario_aplica
  WHERE id_actualizacion = p_id_actualizacion AND estado = 'PENDIENTE' AND estado_registro = true
  RETURNING id_actualizacion, estado
  INTO sp_cmdb_actualizacion_actualizar.id_actualizacion, sp_cmdb_actualizacion_actualizar.estado;
END $$;

CREATE PROCEDURE sp_cmdb_actualizacion_crear_desde_cambios_generar(p_id_cambio INT, p_id_ci INT, p_id_usuario_aplica INT)
LANGUAGE sql AS $$
  INSERT INTO cmdb_actualizacion (id_cambio, id_ci, tipo_operacion, detalle, estado, id_usuario_aplica)
  VALUES (p_id_cambio, p_id_ci, 'MODIFICACION', 'Actualización pendiente generada desde RFC cerrada', 'PENDIENTE', p_id_usuario_aplica);
$$;

CREATE PROCEDURE sp_cmdb_inexactitud_actualizar(p_estado VARCHAR, p_id_usuario INT, p_id_inexactitud INT, OUT id_inexactitud INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cmdb_inexactitud
  SET estado = p_estado::varchar, id_usuario_asigna = COALESCE(id_usuario_asigna, p_id_usuario),
      fecha_resolucion = CASE WHEN p_estado::varchar = 'RESUELTA' THEN now() ELSE fecha_resolucion END
  WHERE id_inexactitud = p_id_inexactitud AND estado_registro = true
  RETURNING id_inexactitud, estado
  INTO sp_cmdb_inexactitud_actualizar.id_inexactitud, sp_cmdb_inexactitud_actualizar.estado;
END $$;

CREATE PROCEDURE sp_cmdb_inexactitud_crear(p_id_ci INT, p_descripcion TEXT, p_id_usuario_reporta INT, p_id_usuario_asigna INT, OUT id_inexactitud INT,
  OUT estado VARCHAR, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cmdb_inexactitud (id_ci, descripcion, id_usuario_reporta, estado, id_usuario_asigna)
  VALUES (p_id_ci, p_descripcion, p_id_usuario_reporta, 'REPORTADA', p_id_usuario_asigna)
  RETURNING id_inexactitud, estado, fecha_creacion
  INTO sp_cmdb_inexactitud_crear.id_inexactitud, sp_cmdb_inexactitud_crear.estado,
       sp_cmdb_inexactitud_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_cmdb_linea_base_crear(p_nombre VARCHAR, p_descripcion TEXT, p_id_ci INT, p_instantanea JSONB, p_total_elementos INT,
  p_id_usuario_creacion INT, OUT id_linea_base INT, OUT nombre VARCHAR, OUT total_elementos INT,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cmdb_linea_base (nombre, descripcion, id_ci, instantanea, total_elementos, id_usuario_creacion)
  VALUES (p_nombre, p_descripcion, p_id_ci, p_instantanea, p_total_elementos, p_id_usuario_creacion)
  RETURNING id_linea_base, nombre, total_elementos, fecha_creacion
  INTO sp_cmdb_linea_base_crear.id_linea_base, sp_cmdb_linea_base_crear.nombre,
       sp_cmdb_linea_base_crear.total_elementos, sp_cmdb_linea_base_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_elemento_configuracion_actualizar(p_codigo_ci VARCHAR, p_nombre VARCHAR, p_tipo_ci VARCHAR, p_ambiente VARCHAR, p_ip_principal VARCHAR,
  p_version_software VARCHAR, p_criticidad VARCHAR, p_id_departamento_soporte INT, p_estado_registro BOOLEAN,
  p_motivo_inactivacion TEXT, p_fecha_inactivacion TIMESTAMPTZ, p_usuario_inactivacion INT, p_id_ci INT,
  OUT id_ci INT, OUT id_activo INT, OUT codigo_ci VARCHAR, OUT nombre VARCHAR, OUT tipo_ci VARCHAR,
  OUT ambiente VARCHAR, OUT ip_principal VARCHAR, OUT version_software VARCHAR, OUT criticidad VARCHAR,
  OUT id_departamento_soporte INT, OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ,
  OUT estado_registro BOOLEAN, OUT motivo_inactivacion TEXT, OUT fecha_inactivacion TIMESTAMPTZ,
  OUT usuario_inactivacion INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE elemento_configuracion SET
    codigo_ci = p_codigo_ci,
    nombre = p_nombre,
    tipo_ci = p_tipo_ci,
    ambiente = p_ambiente,
    ip_principal = p_ip_principal,
    version_software = p_version_software,
    criticidad = p_criticidad,
    id_departamento_soporte = p_id_departamento_soporte,
    estado_registro = p_estado_registro,
    motivo_inactivacion = p_motivo_inactivacion,
    fecha_inactivacion = p_fecha_inactivacion,
    usuario_inactivacion = p_usuario_inactivacion
  WHERE id_ci = p_id_ci
  RETURNING id_ci, id_activo, codigo_ci, nombre, tipo_ci, ambiente, ip_principal, version_software, criticidad,
       id_departamento_soporte, usuario_creacion, fecha_creacion, estado_registro,
       motivo_inactivacion, fecha_inactivacion, usuario_inactivacion
  INTO sp_elemento_configuracion_actualizar.id_ci, sp_elemento_configuracion_actualizar.id_activo,
       sp_elemento_configuracion_actualizar.codigo_ci, sp_elemento_configuracion_actualizar.nombre,
       sp_elemento_configuracion_actualizar.tipo_ci, sp_elemento_configuracion_actualizar.ambiente,
       sp_elemento_configuracion_actualizar.ip_principal, sp_elemento_configuracion_actualizar.version_software,
       sp_elemento_configuracion_actualizar.criticidad, sp_elemento_configuracion_actualizar.id_departamento_soporte,
       sp_elemento_configuracion_actualizar.usuario_creacion, sp_elemento_configuracion_actualizar.fecha_creacion,
       sp_elemento_configuracion_actualizar.estado_registro,
       sp_elemento_configuracion_actualizar.motivo_inactivacion,
       sp_elemento_configuracion_actualizar.fecha_inactivacion,
       sp_elemento_configuracion_actualizar.usuario_inactivacion;
END $$;

CREATE PROCEDURE sp_elemento_configuracion_crear(p_codigo_ci VARCHAR, p_nombre VARCHAR, p_tipo_ci VARCHAR, p_ambiente VARCHAR, p_ip_principal VARCHAR,
  p_version_software VARCHAR, p_criticidad VARCHAR, p_id_activo INT, p_id_departamento_soporte INT,
  p_usuario_creacion INT, OUT id_ci INT, OUT codigo_ci VARCHAR, OUT nombre VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO elemento_configuracion (
    codigo_ci,
    nombre,
    tipo_ci,
    ambiente,
    ip_principal,
    version_software,
    criticidad,
    id_activo,
    id_departamento_soporte,
    usuario_creacion
  ) VALUES (p_codigo_ci, p_nombre, p_tipo_ci, p_ambiente, p_ip_principal, p_version_software, p_criticidad, p_id_activo, p_id_departamento_soporte, p_usuario_creacion)
  RETURNING id_ci, codigo_ci, nombre
  INTO sp_elemento_configuracion_crear.id_ci, sp_elemento_configuracion_crear.codigo_ci,
       sp_elemento_configuracion_crear.nombre;
END $$;

CREATE PROCEDURE sp_tipo_ci_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_categoria VARCHAR, p_icono VARCHAR,
  p_atributos_requeridos JSONB, p_reglas_impacto JSONB, OUT id_tipo_ci INT, OUT codigo VARCHAR,
  OUT nombre VARCHAR, OUT descripcion TEXT, OUT categoria VARCHAR, OUT icono VARCHAR,
  OUT atributos_requeridos JSONB, OUT reglas_impacto JSONB, OUT estado_registro BOOLEAN,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO tipo_ci (codigo, nombre, descripcion, categoria, icono, atributos_requeridos, reglas_impacto)
  VALUES (p_codigo, p_nombre, p_descripcion, p_categoria, p_icono, p_atributos_requeridos, p_reglas_impacto)
  RETURNING id_tipo_ci, codigo, nombre, descripcion, categoria, icono, atributos_requeridos, reglas_impacto,
      estado_registro, fecha_creacion
  INTO sp_tipo_ci_crear.id_tipo_ci, sp_tipo_ci_crear.codigo, sp_tipo_ci_crear.nombre, sp_tipo_ci_crear.descripcion,
       sp_tipo_ci_crear.categoria, sp_tipo_ci_crear.icono, sp_tipo_ci_crear.atributos_requeridos,
       sp_tipo_ci_crear.reglas_impacto, sp_tipo_ci_crear.estado_registro, sp_tipo_ci_crear.fecha_creacion;
END $$;

-- ---------------------------------------------------------------------------
-- 3. Activos: consultas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_acta_entrega_obtener(p_id_activo INT)
RETURNS TABLE (id_acta INT, id_usuario INT, estado_activo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ae.id_acta, ae.id_usuario, a.estado_activo
   FROM acta_entrega ae JOIN activo a ON a.id_activo = ae.id_activo
  WHERE ae.id_activo = p_id_activo AND ae.estado = 'PENDIENTE' AND ae.id_usuario = a.id_usuario_custodio
  ORDER BY ae.creado_en DESC LIMIT 1;
$$;

CREATE FUNCTION fn_activo_contar()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM activo WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_activo_contar_configuracion_ciclos_vida_transiciones()
RETURNS TABLE (total BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as total FROM activo WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_activo_contar_panel_activos(p_dias_aviso_garantia TEXT)
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM activo
  WHERE estado_registro = true AND fecha_fin_garantia IS NOT NULL
    AND fecha_fin_garantia BETWEEN CURRENT_DATE AND CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval;
$$;

CREATE FUNCTION fn_activo_existe_baja_decidir(p_id_departamento INT, p_id_supervisor INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM departamento_ti WHERE id_departamento = p_id_departamento AND id_supervisor = p_id_supervisor AND estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_activo_existe_contrato_crear(p_codigo TEXT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM contrato_ti WHERE codigo = p_codigo) AS existe;
$$;

CREATE FUNCTION fn_activo_existe_historial_activo(p_id_usuario INT, p_id_activo INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
  SELECT 1 FROM activo a
    JOIN usuario uc ON uc.id_usuario = a.id_usuario_custodio
    JOIN usuario ug ON ug.id_usuario = p_id_usuario
   WHERE a.id_activo = p_id_activo AND uc.id_departamento_empresa IS NOT NULL
     AND uc.id_departamento_empresa = ug.id_departamento_empresa) AS existe;
$$;

CREATE FUNCTION fn_activo_existe_software_crear(p_nombre TEXT, p_version TEXT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM software_autorizado
    WHERE estado_registro = true AND lower(nombre) = lower(p_nombre) AND COALESCE(version, '') = COALESCE(p_version, '')
  ) AS existe;
$$;

CREATE FUNCTION fn_activo_garantias_por_vencer(p_dias_aviso_garantia TEXT)
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               fecha_fin_garantia DATE, dias_restantes INT)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.fecha_fin_garantia,
         (a.fecha_fin_garantia - CURRENT_DATE) AS dias_restantes
  FROM activo a
  WHERE a.estado_registro = true AND a.fecha_fin_garantia IS NOT NULL
    AND a.fecha_fin_garantia <= CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval
  ORDER BY a.fecha_fin_garantia ASC;
$$;

CREATE FUNCTION fn_activo_historial_listar(p_id_activo INT)
RETURNS TABLE (id_historial INT, id_activo INT, estado_anterior VARCHAR, estado_nuevo VARCHAR, custodio_anterior INT,
               custodio_anterior_nombre TEXT, custodio_nuevo INT, custodio_nuevo_nombre TEXT, motivo TEXT, id_usuario INT,
               usuario_registro_nombre TEXT, fecha TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
   h.id_historial,
   h.id_activo,
   h.estado_anterior,
   h.estado_nuevo,
   h.custodio_anterior,
   CONCAT(u_ca.nombres, ' ', u_ca.apellido_paterno) AS custodio_anterior_nombre,
   h.custodio_nuevo,
   CONCAT(u_cn.nombres, ' ', u_cn.apellido_paterno) AS custodio_nuevo_nombre,
   h.motivo,
   h.id_usuario,
   CONCAT(u_reg.nombres, ' ', u_reg.apellido_paterno) AS usuario_registro_nombre,
   h.fecha
  FROM activo_historial h
  LEFT JOIN usuario u_ca ON h.custodio_anterior = u_ca.id_usuario
  LEFT JOIN usuario u_cn ON h.custodio_nuevo = u_cn.id_usuario
  LEFT JOIN usuario u_reg ON h.id_usuario = u_reg.id_usuario
  WHERE h.id_activo = p_id_activo
  ORDER BY h.fecha DESC, h.id_historial DESC;
$$;

CREATE FUNCTION fn_activo_listar_activos(p_id_usuario_area INT, p_tipo VARCHAR, p_estado VARCHAR)
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, numero_serie VARCHAR, tipo_activo VARCHAR, marca VARCHAR,
               modelo VARCHAR, id_departamento INT, departamento_nombre VARCHAR, id_usuario_custodio INT,
               custodio_nombre TEXT, estado_activo VARCHAR, fecha_adquisicion DATE, fecha_fin_garantia DATE,
               costo_compra NUMERIC, id_modelo INT, nombre_modelo VARCHAR, modelo_fabricante VARCHAR, atributos JSONB,
               valor_residual NUMERIC, vida_util_meses SMALLINT, fecha_creacion TIMESTAMPTZ, motivo_inactivacion TEXT,
               fecha_inactivacion TIMESTAMPTZ, usuario_inactivacion INT)
LANGUAGE sql STABLE AS $$
  SELECT
    a.id_activo,
    a.codigo_patrimonial,
    a.numero_serie,
    a.tipo_activo,
    a.marca,
    a.modelo,
    a.id_departamento,
    dep.nombre AS departamento_nombre,
    a.id_usuario_custodio,
    CONCAT(u.nombres, ' ', u.apellido_paterno) AS custodio_nombre,
    a.estado_activo,
    a.fecha_adquisicion,
    a.fecha_fin_garantia,
    a.costo_compra,
    a.id_modelo,
    m.nombre_modelo,
    m.fabricante AS modelo_fabricante,
    a.atributos,
    a.valor_residual,
    a.vida_util_meses,
    a.fecha_creacion,
    a.motivo_inactivacion,
    a.fecha_inactivacion,
    a.usuario_inactivacion
  FROM activo a
  LEFT JOIN departamento_ti dep ON a.id_departamento = dep.id_departamento
  LEFT JOIN usuario u ON a.id_usuario_custodio = u.id_usuario
  LEFT JOIN modelo_activo m ON a.id_modelo = m.id_modelo
  WHERE a.estado_registro = true
    AND (p_id_usuario_area::int IS NULL OR u.id_departamento_empresa = (SELECT ug.id_departamento_empresa FROM usuario ug WHERE ug.id_usuario = p_id_usuario_area))
    AND (p_tipo::varchar IS NULL OR a.tipo_activo = p_tipo)
    AND (p_estado::varchar IS NULL OR a.estado_activo = p_estado)
  ORDER BY a.id_activo ASC;
$$;

CREATE FUNCTION fn_activo_listar_asignaciones()
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               estado_activo VARCHAR, acta_pendiente TEXT, id_departamento INT, departamento_nombre VARCHAR,
               custodio_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.estado_activo,
         (SELECT ae.observaciones FROM acta_entrega ae
           WHERE ae.id_activo = a.id_activo AND ae.estado = 'PENDIENTE' AND ae.id_usuario = a.id_usuario_custodio
           ORDER BY ae.creado_en DESC LIMIT 1) AS acta_pendiente,
         a.id_departamento,
         d.nombre AS departamento_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS custodio_nombre
  FROM activo a
  LEFT JOIN departamento_ti d ON d.id_departamento = a.id_departamento
  LEFT JOIN usuario u ON u.id_usuario = a.id_usuario_custodio
  WHERE a.estado_registro = true
  ORDER BY a.codigo_patrimonial;
$$;

CREATE FUNCTION fn_activo_listar_bajas_disposicion()
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               motivo_inactivacion TEXT, fecha_inactivacion TIMESTAMPTZ, responsable_nombre TEXT, ci_activos INT,
               motivo_historial TEXT)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.motivo_inactivacion, a.fecha_inactivacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable_nombre,
         (SELECT COUNT(*) FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo AND ci.estado_registro = true)::int AS ci_activos,
         (SELECT ah.motivo FROM activo_historial ah
           WHERE ah.id_activo = a.id_activo AND ah.estado_nuevo = 'BAJA'
           ORDER BY ah.fecha DESC LIMIT 1) AS motivo_historial
  FROM activo a
  LEFT JOIN usuario u ON u.id_usuario = a.usuario_inactivacion
  WHERE a.estado_registro = true AND a.estado_activo = 'BAJA'
  ORDER BY a.fecha_inactivacion DESC NULLS LAST;
$$;

CREATE FUNCTION fn_activo_listar_campanas()
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         d.nombre AS departamento_nombre
  FROM activo a LEFT JOIN departamento_ti d ON d.id_departamento = a.id_departamento
  WHERE a.estado_registro = true ORDER BY a.codigo_patrimonial;
$$;

CREATE FUNCTION fn_activo_listar_etiquetas(p_id_activo INT[])
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               numero_serie VARCHAR, departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.numero_serie,
         d.nombre AS departamento_nombre
  FROM activo a
  LEFT JOIN departamento_ti d ON d.id_departamento = a.id_departamento
  WHERE a.estado_registro = true AND a.id_activo = ANY(p_id_activo::int[])
  ORDER BY a.codigo_patrimonial;
$$;

CREATE FUNCTION fn_activo_listar_mantenimiento()
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_activo, codigo_patrimonial, tipo_activo, marca, modelo FROM activo WHERE estado_registro = true ORDER BY codigo_patrimonial;
$$;

CREATE FUNCTION fn_activo_listar_panel_activos(p_dias_aviso_garantia TEXT)
RETURNS TABLE (id_activo INT, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               fecha_fin_garantia DATE, dias_restantes INT)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.fecha_fin_garantia,
         (a.fecha_fin_garantia - CURRENT_DATE) AS dias_restantes
  FROM activo a
  WHERE a.estado_registro = true AND a.fecha_fin_garantia IS NOT NULL
    AND a.fecha_fin_garantia <= CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval
  ORDER BY a.fecha_fin_garantia ASC LIMIT 10;
$$;

CREATE FUNCTION fn_activo_listar_reportes_activos()
RETURNS TABLE (tipo_activo VARCHAR, total INT, costo NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT tipo_activo, COUNT(*)::int AS total, COALESCE(SUM(costo_compra), 0)::numeric AS costo
  FROM activo WHERE estado_registro = true GROUP BY tipo_activo ORDER BY total DESC;
$$;

CREATE FUNCTION fn_activo_obtener_activo_actualizar(p_id_activo INT)
RETURNS SETOF activo
LANGUAGE sql STABLE AS $$
  SELECT * FROM activo WHERE id_activo = p_id_activo;
$$;

CREATE FUNCTION fn_activo_obtener_baja_solicitar(p_id_activo INT)
RETURNS TABLE (estado_activo VARCHAR, codigo_patrimonial VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT estado_activo, codigo_patrimonial FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$$;

CREATE FUNCTION fn_activo_obtener_mantenimiento_crear(p_id_activo INT)
RETURNS TABLE (id_activo INT)
LANGUAGE sql STABLE AS $$
  SELECT id_activo FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$$;

CREATE FUNCTION fn_activo_obtener_movimiento_activo_registrar(p_id_activo INT)
RETURNS TABLE (id_activo INT, estado_activo VARCHAR, id_usuario_custodio INT)
LANGUAGE sql STABLE AS $$
  SELECT id_activo, estado_activo, id_usuario_custodio FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$$;

CREATE FUNCTION fn_activo_obtener_reportes_activos()
RETURNS TABLE (total INT, en_operacion INT, en_stock INT, en_reparacion INT, en_baja INT, costo_total NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*)::int AS total,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_OPERACION')::int AS en_operacion,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_STOCK')::int AS en_stock,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_REPARACION')::int AS en_reparacion,
    COUNT(*) FILTER (WHERE estado_activo = 'BAJA')::int AS en_baja,
    COALESCE(SUM(costo_compra), 0)::numeric AS costo_total
  FROM activo WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_activo_reporte_antiguedad()
RETURNS TABLE (rango TEXT, total INT)
LANGUAGE sql STABLE AS $$
  SELECT CASE
           WHEN fecha_adquisicion IS NULL THEN 'Sin dato'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '1 year' THEN 'Menos de 1 año'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '3 years' THEN '1 a 3 años'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '5 years' THEN '3 a 5 años'
           ELSE 'Más de 5 años'
         END AS rango,
         COUNT(*)::int AS total
  FROM activo WHERE estado_registro = true GROUP BY 1 ORDER BY 1;
$$;

CREATE FUNCTION fn_activo_reporte_garantias()
RETURNS TABLE (vigentes INT, vencidas INT, sin_dato INT)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NOT NULL AND fecha_fin_garantia >= CURRENT_DATE)::int AS vigentes,
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NOT NULL AND fecha_fin_garantia < CURRENT_DATE)::int AS vencidas,
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NULL)::int AS sin_dato
  FROM activo WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_aprobacion_monto_listar()
RETURNS TABLE (id_aprobacion_monto INT, decision VARCHAR, comentario TEXT, monto NUMERIC, fecha_decision TIMESTAMPTZ,
               id_licencia INT, nombre_software VARCHAR, fabricante VARCHAR, aprobador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT am.id_aprobacion_monto, am.decision, am.comentario, am.monto, am.fecha_decision,
        ls.id_licencia, ls.nombre_software, ls.fabricante,
        CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
   FROM aprobacion_monto am
   JOIN licencia_software ls ON ls.id_licencia = am.id_referencia
   LEFT JOIN usuario u ON u.id_usuario = am.id_aprobador
  WHERE am.tipo = 'RENOVACION'
  ORDER BY am.fecha_decision DESC
  LIMIT 30;
$$;

CREATE FUNCTION fn_campana_inventario_contar()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM campana_inventario WHERE estado_registro = true AND estado = 'ABIERTA';
$$;

CREATE FUNCTION fn_campana_inventario_elemento_listar(p_id_campana INT)
RETURNS TABLE (id_elemento INT, estado_verificacion VARCHAR, fecha_verificacion TIMESTAMPTZ, observacion TEXT,
               codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR, departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT i.id_elemento, i.estado_verificacion, i.fecha_verificacion, i.observacion,
         a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         d.nombre AS departamento_nombre
  FROM campana_inventario_elemento i
  JOIN activo a ON a.id_activo = i.id_activo
  LEFT JOIN departamento_ti d ON d.id_departamento = a.id_departamento
  WHERE i.id_campana = p_id_campana AND i.estado_registro = true
  ORDER BY i.estado_verificacion, a.codigo_patrimonial;
$$;

CREATE FUNCTION fn_campana_inventario_listar_campanas()
RETURNS TABLE (id_campana INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, alcance VARCHAR, fecha_inicio DATE,
               fecha_fin DATE, estado VARCHAR, responsable_nombre TEXT, items INT, pendientes INT, discrepancias INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_campana, c.codigo, c.nombre, c.descripcion, c.alcance, c.fecha_inicio, c.fecha_fin, c.estado,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable_nombre,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true) AS items,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true AND i.estado_verificacion = 'PENDIENTE') AS pendientes,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true AND i.estado_verificacion = 'DISCREPANCIA') AS discrepancias
  FROM campana_inventario c
  LEFT JOIN usuario u ON u.id_usuario = c.id_responsable
  WHERE c.estado_registro = true
  ORDER BY (c.estado = 'ABIERTA') DESC, c.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_campana_inventario_listar_panel_activos()
RETURNS TABLE (id_campana INT, codigo VARCHAR, nombre VARCHAR, alcance VARCHAR, fecha_fin DATE, estado VARCHAR, items INT,
               verificados INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_campana, c.codigo, c.nombre, c.alcance, c.fecha_fin, c.estado,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true) AS items,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true AND i.estado_verificacion <> 'PENDIENTE') AS verificados
  FROM campana_inventario c
  WHERE c.estado_registro = true AND c.estado = 'ABIERTA'
  ORDER BY c.fecha_fin ASC;
$$;

CREATE FUNCTION fn_campana_inventario_obtener(p_id_campana INT)
RETURNS TABLE (id_campana INT, codigo VARCHAR, nombre VARCHAR, estado VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_campana, codigo, nombre, estado FROM campana_inventario WHERE id_campana = p_id_campana AND estado_registro = true;
$$;

CREATE FUNCTION fn_cmdb_inexactitud_contar()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cmdb_inexactitud WHERE estado_registro = true AND estado <> 'RESUELTA';
$$;

CREATE FUNCTION fn_contrato_catalogo_por_nombre()
RETURNS TABLE (id_contrato INT, codigo VARCHAR, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_contrato, codigo, nombre FROM contrato_ti WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_contrato_listar_contratos()
RETURNS TABLE (id_contrato INT, codigo VARCHAR, nombre VARCHAR, tipo VARCHAR, descripcion TEXT, fecha_inicio DATE,
               fecha_fin DATE, monto NUMERIC, moneda VARCHAR, cobertura TEXT, renovacion_automatica BOOLEAN, dias_aviso INT,
               estado VARCHAR, proveedor_nombre VARCHAR, dias_para_vencer INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_contrato, c.codigo, c.nombre, c.tipo, c.descripcion, c.fecha_inicio, c.fecha_fin,
         c.monto, c.moneda, c.cobertura, c.renovacion_automatica, c.dias_aviso, c.estado,
         p.nombre AS proveedor_nombre,
         (c.fecha_fin - CURRENT_DATE) AS dias_para_vencer
  FROM contrato_ti c
  LEFT JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
  WHERE c.estado_registro = true
  ORDER BY c.fecha_fin ASC NULLS LAST;
$$;

CREATE FUNCTION fn_contrato_listar_renovaciones()
RETURNS TABLE (id_contrato INT, codigo VARCHAR, nombre VARCHAR, fecha_fin DATE, monto NUMERIC, moneda VARCHAR,
               renovacion_automatica BOOLEAN, dias_aviso INT, proveedor_nombre VARCHAR, dias_para_vencer INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_contrato, c.codigo, c.nombre, c.fecha_fin, c.monto, c.moneda, c.renovacion_automatica,
         c.dias_aviso, p.nombre AS proveedor_nombre,
         (c.fecha_fin - CURRENT_DATE) AS dias_para_vencer
  FROM contrato_ti c
  LEFT JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
  WHERE c.estado_registro = true AND c.fecha_fin IS NOT NULL
    AND c.fecha_fin <= CURRENT_DATE + (c.dias_aviso || ' days')::interval
  ORDER BY c.fecha_fin ASC;
$$;

CREATE FUNCTION fn_contrato_obtener(p_id_contrato INT)
RETURNS TABLE (id_contrato INT)
LANGUAGE sql STABLE AS $$
  SELECT id_contrato FROM contrato_ti WHERE id_contrato = p_id_contrato AND estado_registro = true;
$$;

CREATE FUNCTION fn_departamento_empresa_listar_configuracion_tipos_modelos()
RETURNS TABLE (id_departamento INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento_empresa as id_departamento, nombre
  FROM departamento_empresa
  WHERE estado_registro = true
  ORDER BY nombre ASC;
$$;

CREATE FUNCTION fn_departamento_listar_asignaciones()
RETURNS TABLE (id_departamento INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento, nombre FROM departamento_ti WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_edicion_bloqueo(p_recurso TEXT)
RETURNS TABLE (id_bloqueo INT, id_usuario INT, fecha_expiracion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_bloqueo, id_usuario, fecha_expiracion FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso;
$$;

CREATE FUNCTION fn_edicion_bloqueo_detalle(p_recurso TEXT)
RETURNS TABLE (id_bloqueo INT, id_usuario INT, fecha_bloqueo TIMESTAMPTZ, fecha_expiracion TIMESTAMPTZ, nombre_completo TEXT,
               correo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT b.id_bloqueo, b.id_usuario, b.fecha_bloqueo, b.fecha_expiracion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico as correo
  FROM bloqueo_edicion_concurrente b
  LEFT JOIN usuario u ON b.id_usuario = u.id_usuario
  WHERE b.recurso = p_recurso AND b.fecha_expiracion > NOW();
$$;

CREATE FUNCTION fn_edicion_usuario_y_expiracion(p_recurso TEXT)
RETURNS TABLE (id_usuario INT, fecha_expiracion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_usuario, fecha_expiracion FROM bloqueo_edicion_concurrente
  WHERE recurso = p_recurso AND fecha_expiracion > NOW();
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_reportes_activos()
RETURNS TABLE (total_ci INT, incompletos INT, sin_relaciones INT, inexactitudes INT)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*)::int AS total_ci,
    COUNT(*) FILTER (WHERE ip_principal IS NULL OR version_software IS NULL)::int AS incompletos,
    (SELECT COUNT(*)::int FROM elemento_configuracion c
     WHERE c.estado_registro = true
       AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = c.id_ci OR r.id_ci_hijo = c.id_ci))::int AS sin_relaciones,
    (SELECT COUNT(*)::int FROM cmdb_inexactitud i WHERE i.estado_registro = true AND i.estado <> 'RESUELTA')::int AS inexactitudes
  FROM elemento_configuracion WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_importacion_activos_listar()
RETURNS TABLE (id_importacion INT, nombre_archivo VARCHAR, total_filas INT, filas_validas INT, filas_invalidas INT,
               estado VARCHAR, fecha_creacion TIMESTAMPTZ, fecha_aplicacion TIMESTAMPTZ, usuario_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT i.id_importacion, i.nombre_archivo, i.total_filas, i.filas_validas, i.filas_invalidas,
         i.estado, i.fecha_creacion, i.fecha_aplicacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
  FROM importacion_activos i
  LEFT JOIN usuario u ON u.id_usuario = i.id_usuario
  WHERE i.estado_registro = true
  ORDER BY i.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_importacion_activos_obtener(p_id_importacion INT)
RETURNS TABLE (estado VARCHAR, detalle JSONB)
LANGUAGE sql STABLE AS $$
  SELECT estado, detalle FROM importacion_activos WHERE id_importacion = p_id_importacion AND estado_registro = true;
$$;

CREATE FUNCTION fn_licencia_asignacion_listar(p_id_licencia INT, p_valor_2 BOOLEAN)
RETURNS TABLE (id_asignacion INT, id_licencia INT, nombre_software VARCHAR, fabricante VARCHAR, tipo_licencia VARCHAR,
               id_usuario INT, usuario_nombre TEXT, usuario_correo VARCHAR, id_activo INT, activo_codigo VARCHAR,
               activo_modelo VARCHAR, fecha_asignacion DATE, fecha_devolucion DATE, motivo_devolucion TEXT,
               usuario_registro_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT
   la.id_asignacion,
   la.id_licencia,
   ls.nombre_software,
   ls.fabricante,
   ls.tipo_licencia,
   la.id_usuario,
   CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre,
   u.correo_electronico AS usuario_correo,
   la.id_activo,
   a.codigo_patrimonial AS activo_codigo,
   a.modelo AS activo_modelo,
   la.fecha_asignacion,
   la.fecha_devolucion,
   la.motivo_devolucion,
   CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS usuario_registro_nombre
  FROM licencia_asignacion la
  JOIN licencia_software ls ON la.id_licencia = ls.id_licencia
  LEFT JOIN usuario u ON la.id_usuario = u.id_usuario
  LEFT JOIN activo a ON la.id_activo = a.id_activo
  LEFT JOIN usuario ur ON la.id_usuario_registro = ur.id_usuario
  WHERE (p_id_licencia::int IS NULL OR la.id_licencia = p_id_licencia)
   AND (NOT p_valor_2::boolean OR la.fecha_devolucion IS NULL)
  ORDER BY la.fecha_devolucion IS NULL DESC, la.fecha_asignacion DESC;
$$;

CREATE FUNCTION fn_licencia_asignacion_obtener(p_id_asignacion INT)
RETURNS TABLE (id_asignacion INT, id_licencia INT, fecha_devolucion DATE)
LANGUAGE sql STABLE AS $$
  SELECT id_asignacion, id_licencia, fecha_devolucion FROM licencia_asignacion WHERE id_asignacion = p_id_asignacion;
$$;

CREATE FUNCTION fn_licencia_software_contar()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM licencia_software
  WHERE estado_registro = true AND cantidad_en_uso > cantidad_adquirida;
$$;

CREATE FUNCTION fn_licencia_software_listar_cumplimiento()
RETURNS TABLE (id_licencia INT, nombre_software VARCHAR, fabricante VARCHAR, tipo_licencia VARCHAR, cantidad_adquirida INT,
               cantidad_en_uso INT, fecha_vencimiento DATE, costo_anual NUMERIC, exceso INT, disponibles INT,
               vencida BOOLEAN, asignadas_activas INT)
LANGUAGE sql STABLE AS $$
  SELECT l.id_licencia, l.nombre_software, l.fabricante, l.tipo_licencia,
         l.cantidad_adquirida, l.cantidad_en_uso, l.fecha_vencimiento, l.costo_anual,
         (l.cantidad_en_uso - l.cantidad_adquirida) AS exceso,
         (l.cantidad_adquirida - l.cantidad_en_uso) AS disponibles,
         (l.fecha_vencimiento IS NOT NULL AND l.fecha_vencimiento < CURRENT_DATE) AS vencida,
         (SELECT COUNT(*)::int FROM licencia_asignacion a
          WHERE a.id_licencia = l.id_licencia AND a.fecha_devolucion IS NULL) AS asignadas_activas
  FROM licencia_software l
  WHERE l.estado_registro = true
  ORDER BY (l.cantidad_en_uso > l.cantidad_adquirida) DESC, l.nombre_software;
$$;

CREATE FUNCTION fn_licencia_software_listar_licencias()
RETURNS TABLE (id_licencia INT, nombre_software VARCHAR, fabricante VARCHAR, tipo_licencia VARCHAR, cantidad_adquirida INT,
               cantidad_en_uso INT, licencias_disponibles INT, porcentaje_uso NUMERIC, fecha_vencimiento DATE,
               estado_cumplimiento TEXT, costo_anual NUMERIC, fecha_creacion TIMESTAMPTZ, estado_registro BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT
    id_licencia,
    nombre_software,
    fabricante,
    tipo_licencia,
    cantidad_adquirida,
    cantidad_en_uso,
    (cantidad_adquirida - cantidad_en_uso) AS licencias_disponibles,
    ROUND((cantidad_en_uso::numeric / NULLIF(cantidad_adquirida, 0)) * 100, 1) AS porcentaje_uso,
    fecha_vencimiento,
    CASE
      WHEN fecha_vencimiento IS NOT NULL AND fecha_vencimiento < CURRENT_DATE THEN 'VENCIDA'
      WHEN fecha_vencimiento IS NOT NULL AND fecha_vencimiento <= CURRENT_DATE + INTERVAL '30 days' THEN 'POR_VENCER'
      ELSE 'VIGENTE'
    END AS estado_cumplimiento,
    costo_anual,
    fecha_creacion,
    estado_registro
  FROM licencia_software
  WHERE estado_registro = true
  ORDER BY id_licencia ASC;
$$;

CREATE FUNCTION fn_licencia_software_listar_renovaciones(p_umbral_monto NUMERIC)
RETURNS TABLE (id_licencia INT, nombre_software VARCHAR, fabricante VARCHAR, tipo_licencia VARCHAR, cantidad_adquirida INT,
               cantidad_en_uso INT, fecha_vencimiento DATE, costo_anual NUMERIC, dias_restantes INT)
LANGUAGE sql STABLE AS $$
  SELECT ls.id_licencia, ls.nombre_software, ls.fabricante, ls.tipo_licencia,
              ls.cantidad_adquirida, ls.cantidad_en_uso, ls.fecha_vencimiento,
              COALESCE(ls.costo_anual, 0) AS costo_anual,
              (ls.fecha_vencimiento - CURRENT_DATE) AS dias_restantes
       FROM licencia_software ls
       WHERE ls.estado_registro = true
         AND COALESCE(ls.costo_anual, 0) >= p_umbral_monto
         AND ls.fecha_vencimiento IS NOT NULL
         AND ls.fecha_vencimiento <= CURRENT_DATE + INTERVAL '90 days'
         AND NOT EXISTS (
    SELECT 1 FROM aprobacion_monto am
     WHERE am.tipo = 'RENOVACION' AND am.id_referencia = ls.id_licencia
       AND am.fecha_decision >= ls.fecha_vencimiento - INTERVAL '1 year'
  )
       ORDER BY ls.fecha_vencimiento ASC;
$$;

CREATE FUNCTION fn_licencia_software_obtener_asignacion_licencia_crear(p_id_licencia INT)
RETURNS TABLE (id_licencia INT, cantidad_adquirida INT, cantidad_en_uso INT)
LANGUAGE sql STABLE AS $$
  SELECT id_licencia, cantidad_adquirida, cantidad_en_uso FROM licencia_software WHERE id_licencia = p_id_licencia AND estado_registro = true;
$$;

CREATE FUNCTION fn_licencia_software_obtener_cumplimiento()
RETURNS TABLE (total_licencias INT, total_adquiridas INT, total_en_uso INT, en_sobreuso INT, vencidas INT,
               costo_anual NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*)::int AS total_licencias,
    COALESCE(SUM(cantidad_adquirida), 0)::int AS total_adquiridas,
    COALESCE(SUM(cantidad_en_uso), 0)::int AS total_en_uso,
    COUNT(*) FILTER (WHERE cantidad_en_uso > cantidad_adquirida)::int AS en_sobreuso,
    COUNT(*) FILTER (WHERE fecha_vencimiento IS NOT NULL AND fecha_vencimiento < CURRENT_DATE)::int AS vencidas,
    COALESCE(SUM(costo_anual), 0)::numeric AS costo_anual
  FROM licencia_software WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_licencia_software_obtener_licencia_actualizar(p_id_licencia INT)
RETURNS SETOF licencia_software
LANGUAGE sql STABLE AS $$
  SELECT * FROM licencia_software WHERE id_licencia = p_id_licencia;
$$;

CREATE FUNCTION fn_licencia_software_obtener_renovacion_resolver(p_id_licencia INT)
RETURNS TABLE (id_licencia INT, costo_anual NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT id_licencia, COALESCE(costo_anual, 0) AS costo_anual FROM licencia_software
  WHERE id_licencia = p_id_licencia AND estado_registro = true;
$$;

CREATE FUNCTION fn_licencia_software_renovacion_en_ventana(p_id_licencia INT)
RETURNS TABLE (en_ventana BOOLEAN, decidida BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT (ls.fecha_vencimiento IS NOT NULL AND ls.fecha_vencimiento <= CURRENT_DATE + INTERVAL '90 days') AS en_ventana,
              EXISTS (
    SELECT 1 FROM aprobacion_monto am
     WHERE am.tipo = 'RENOVACION' AND am.id_referencia = ls.id_licencia
       AND am.fecha_decision >= ls.fecha_vencimiento - INTERVAL '1 year'
  ) AS decidida
         FROM licencia_software ls WHERE ls.id_licencia = p_id_licencia;
$$;

CREATE FUNCTION fn_mantenimiento_activo_listar()
RETURNS TABLE (id_mantenimiento INT, tipo VARCHAR, descripcion TEXT, proveedor VARCHAR, fecha_programada DATE,
               fecha_ejecucion DATE, costo NUMERIC, estado VARCHAR, codigo_patrimonial VARCHAR, tipo_activo VARCHAR,
               marca VARCHAR, modelo VARCHAR, responsable_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT m.id_mantenimiento, m.tipo, m.descripcion, m.proveedor, m.fecha_programada, m.fecha_ejecucion,
         m.costo, m.estado, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable_nombre
  FROM mantenimiento_activo m
  JOIN activo a ON a.id_activo = m.id_activo
  LEFT JOIN usuario u ON u.id_usuario = m.id_usuario_responsable
  WHERE m.estado_registro = true
  ORDER BY (m.estado = 'PROGRAMADO') DESC, m.fecha_programada ASC NULLS LAST;
$$;

CREATE FUNCTION fn_modelo_activo_listar()
RETURNS TABLE (id_modelo INT, id_tipo_activo INT, tipo_codigo VARCHAR, tipo_nombre VARCHAR, tipo_clase VARCHAR,
               fabricante VARCHAR, nombre_modelo VARCHAR, atributos JSONB, vida_util_meses SMALLINT,
               metodo_depreciacion VARCHAR, valor_residual_pct NUMERIC, estado_registro BOOLEAN,
               fecha_modificacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
   m.id_modelo,
   m.id_tipo_activo,
   t.codigo AS tipo_codigo,
   t.nombre AS tipo_nombre,
   t.clase AS tipo_clase,
   m.fabricante,
   m.nombre_modelo,
   m.atributos,
   m.vida_util_meses,
   m.metodo_depreciacion,
   m.valor_residual_pct,
   m.estado_registro,
   m.fecha_modificacion
  FROM modelo_activo m
  JOIN tipo_activo_catalogo t ON m.id_tipo_activo = t.id_tipo_activo
  WHERE m.estado_registro = true
  ORDER BY t.nombre ASC, m.fabricante ASC, m.nombre_modelo ASC;
$$;

CREATE FUNCTION fn_proveedor_listar_contratos()
RETURNS TABLE (id_proveedor INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_proveedor, nombre FROM proveedor_ti WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_recepcion_activo_listar()
RETURNS TABLE (id_recepcion INT, codigo VARCHAR, documento VARCHAR, fecha_recepcion DATE, total_elementos INT,
               estado VARCHAR, proveedor_nombre VARCHAR, usuario_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recepcion, r.codigo, r.documento, r.fecha_recepcion, r.total_elementos, r.estado,
         p.nombre AS proveedor_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
  FROM recepcion_activo r
  LEFT JOIN proveedor_ti p ON p.id_proveedor = r.id_proveedor
  LEFT JOIN usuario u ON u.id_usuario = r.id_usuario
  WHERE r.estado_registro = true
  ORDER BY r.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_renovacion_contrato_listar()
RETURNS TABLE (id_renovacion INT, fecha_solicitud TIMESTAMPTZ, monto_propuesto NUMERIC, estado VARCHAR, comentario TEXT,
               contrato_codigo VARCHAR, contrato_nombre VARCHAR, solicita_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT r.id_renovacion, r.fecha_solicitud, r.monto_propuesto, r.estado, r.comentario,
         c.codigo AS contrato_codigo, c.nombre AS contrato_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicita_nombre
  FROM renovacion_contrato r
  JOIN contrato_ti c ON c.id_contrato = r.id_contrato
  LEFT JOIN usuario u ON u.id_usuario = r.id_usuario_solicita
  WHERE r.estado_registro = true
  ORDER BY r.fecha_solicitud DESC;
$$;

CREATE FUNCTION fn_software_autorizado_listar()
RETURNS TABLE (id_software INT, nombre VARCHAR, fabricante VARCHAR, version VARCHAR, categoria VARCHAR,
               licencia_requerida BOOLEAN, estado VARCHAR, fecha_aprobacion TIMESTAMPTZ, aprueba_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT s.id_software, s.nombre, s.fabricante, s.version, s.categoria, s.licencia_requerida,
         s.estado, s.fecha_aprobacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprueba_nombre
  FROM software_autorizado s
  LEFT JOIN usuario u ON u.id_usuario = s.id_usuario_aprueba
  WHERE s.estado_registro = true
  ORDER BY s.estado, s.nombre;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_contar_panel_activos()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM solicitud_baja_activo WHERE estado_registro = true AND estado = 'APROBADA' AND acta IS NULL;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_listar_bajas()
RETURNS TABLE (id_solicitud INT, motivo TEXT, estado VARCHAR, fecha_solicitud TIMESTAMPTZ, comentario_resolucion TEXT,
               destino_final VARCHAR, borrado_seguro BOOLEAN, acta TEXT, fecha_disposicion TIMESTAMPTZ, id_activo INT,
               codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR, solicitante_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT s.id_solicitud, s.motivo, s.estado, s.fecha_solicitud, s.comentario_resolucion,
         s.destino_final, s.borrado_seguro, s.acta, s.fecha_disposicion,
         a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
  FROM solicitud_baja_activo s
  JOIN activo a ON a.id_activo = s.id_activo
  LEFT JOIN usuario u ON u.id_usuario = s.id_usuario_solicita
  WHERE s.estado_registro = true
  ORDER BY (s.estado = 'PENDIENTE') DESC, s.fecha_solicitud DESC;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_listar_bajas_aprobaciones(p_historial NUMERIC, p_umbral BOOLEAN, p_alcance VARCHAR, p_id_departamento_empresa INT, p_id_supervisor INT)
RETURNS TABLE (id_solicitud INT, id_activo INT, motivo TEXT, estado VARCHAR, comentario_resolucion TEXT,
               fecha_solicitud TIMESTAMPTZ, fecha_resolucion TIMESTAMPTZ, destino_final VARCHAR,
               fecha_disposicion TIMESTAMPTZ, codigo_patrimonial VARCHAR, tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR,
               costo_compra NUMERIC, requiere_aprobador BOOLEAN, solicitante_nombre TEXT, custodio_nombre TEXT,
               resolutor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT s.id_solicitud, s.id_activo, s.motivo, s.estado, s.comentario_resolucion,
        s.fecha_solicitud, s.fecha_resolucion, s.destino_final, s.fecha_disposicion,
        a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
        COALESCE(a.costo_compra, 0) AS costo_compra,
        (COALESCE(a.costo_compra, 0) >= p_historial::numeric) AS requiere_aprobador,
        CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre,
        CONCAT(uc.nombres, ' ', uc.apellido_paterno) AS custodio_nombre,
        CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS resolutor_nombre
   FROM solicitud_baja_activo s
   JOIN activo a ON a.id_activo = s.id_activo
   LEFT JOIN usuario us ON us.id_usuario = s.id_usuario_solicita
   LEFT JOIN usuario uc ON uc.id_usuario = a.id_usuario_custodio
   LEFT JOIN usuario ur ON ur.id_usuario = s.id_usuario_resuelve
  WHERE s.estado_registro = true
    AND ((p_umbral::boolean AND s.estado IN ('APROBADA', 'RECHAZADA')) OR (NOT p_umbral AND s.estado = 'PENDIENTE'))
    AND CASE p_alcance::varchar
          WHEN 'todas' THEN true
          WHEN 'por_monto' THEN COALESCE(a.costo_compra, 0) >= p_historial
          WHEN 'bajo_monto' THEN COALESCE(a.costo_compra, 0) < p_historial
          WHEN 'area' THEN (uc.id_departamento_empresa = p_id_departamento_empresa::int OR us.id_departamento_empresa = p_id_departamento_empresa) AND COALESCE(a.costo_compra, 0) < p_historial
          WHEN 'supervisor' THEN a.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d
                                   WHERE d.id_supervisor = p_id_supervisor::int AND d.estado_registro = true) AND COALESCE(a.costo_compra, 0) < p_historial
          ELSE s.id_usuario_solicita = p_id_supervisor OR a.id_usuario_custodio = p_id_supervisor END
  ORDER BY CASE WHEN p_umbral THEN s.fecha_resolucion END DESC NULLS LAST, CASE WHEN p_umbral THEN s.fecha_solicitud END DESC, s.fecha_solicitud ASC;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_listar_bajas_por_monto(p_umbral_monto NUMERIC)
RETURNS TABLE (id_solicitud INT, id_activo INT, motivo TEXT, fecha_solicitud TIMESTAMPTZ, codigo_patrimonial VARCHAR,
               tipo_activo VARCHAR, marca VARCHAR, modelo VARCHAR, costo_compra NUMERIC, solicitante_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT s.id_solicitud, s.id_activo, s.motivo, s.fecha_solicitud,
         a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         COALESCE(a.costo_compra, 0) AS costo_compra,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
  FROM solicitud_baja_activo s
  JOIN activo a ON a.id_activo = s.id_activo
  LEFT JOIN usuario u ON u.id_usuario = s.id_usuario_solicita
  WHERE s.estado_registro = true AND s.estado = 'PENDIENTE'
    AND COALESCE(a.costo_compra, 0) >= p_umbral_monto
  ORDER BY a.costo_compra DESC NULLS LAST;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_obtener_baja_decidir(p_id_solicitud INT)
RETURNS TABLE (id_solicitud INT, id_activo INT, estado VARCHAR, id_usuario_solicita INT, motivo TEXT, costo NUMERIC,
               estado_activo VARCHAR, id_usuario_custodio INT, id_departamento INT, area_custodio INT, area_solicitante INT)
LANGUAGE sql STABLE AS $$
  SELECT s.id_solicitud, s.id_activo, s.estado, s.id_usuario_solicita, s.motivo,
        COALESCE(a.costo_compra, 0) AS costo, a.estado_activo, a.id_usuario_custodio, a.id_departamento,
        uc.id_departamento_empresa AS area_custodio, us.id_departamento_empresa AS area_solicitante
   FROM solicitud_baja_activo s
   JOIN activo a ON a.id_activo = s.id_activo
   LEFT JOIN usuario uc ON uc.id_usuario = a.id_usuario_custodio
   LEFT JOIN usuario us ON us.id_usuario = s.id_usuario_solicita
  WHERE s.id_solicitud = p_id_solicitud AND s.estado_registro = true;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_obtener_baja_solicitar(p_id_activo INT)
RETURNS TABLE (id_solicitud INT)
LANGUAGE sql STABLE AS $$
  SELECT id_solicitud FROM solicitud_baja_activo
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE' AND estado_registro = true;
$$;

CREATE FUNCTION fn_tipo_activo_catalogo_listar()
RETURNS SETOF tipo_activo_catalogo
LANGUAGE sql STABLE AS $$
  SELECT * FROM tipo_activo_catalogo WHERE estado_registro = true ORDER BY clase ASC, nombre ASC;
$$;

CREATE FUNCTION fn_transicion_activo_obtener(p_estado_origen TEXT, p_estado_destino TEXT)
RETURNS TABLE (requiere_motivo BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT requiere_motivo FROM transicion_activo WHERE estado_origen = p_estado_origen AND estado_destino = p_estado_destino AND estado_registro = true;
$$;

CREATE FUNCTION fn_ubicacion_listar()
RETURNS TABLE (id_ubicacion INT, codigo VARCHAR, nombre VARCHAR, tipo_nivel VARCHAR, ruta_completa TEXT, capacidad_u INT)
LANGUAGE sql STABLE AS $$
  SELECT id_ubicacion, codigo, nombre, tipo_nivel, ruta_completa, capacidad_u
  FROM ubicacion
  WHERE activo = true
  ORDER BY ruta_completa ASC;
$$;

CREATE FUNCTION fn_usuario_listar_asignaciones()
RETURNS TABLE (id_usuario INT, nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre
  FROM usuario u WHERE u.estado_registro = true ORDER BY u.apellido_paterno, u.nombres;
$$;

CREATE FUNCTION fn_usuario_listar_campanas()
RETURNS TABLE (id_usuario INT, nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT id_usuario, CONCAT(nombres, ' ', apellido_paterno) AS nombre FROM usuario WHERE estado_registro = true ORDER BY apellido_paterno;
$$;

CREATE FUNCTION fn_usuario_listar_configuracion_tipos_modelos_atributos()
RETURNS TABLE (id_usuario INT, nombre_completo TEXT, correo_electronico VARCHAR, perfil VARCHAR, id_perfil INT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico,
         p.nombre as perfil, p.id_perfil
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres ASC;
$$;

CREATE FUNCTION fn_usuario_obtener_alcance_perfil(p_id_usuario INT)
RETURNS TABLE (id_departamento_empresa INT)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento_empresa FROM usuario WHERE id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_version_borrador(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, instantanea JSONB, diferencias JSONB, fecha_creacion TIMESTAMPTZ,
               motivo TEXT, id_usuario_creacion INT)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, instantanea, diferencias, fecha_creacion, motivo, id_usuario_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true
  ORDER BY id_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_version_borrador_contenido(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, instantanea JSONB)
LANGUAGE sql STABLE AS $$
  SELECT id_version, instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$$;

CREATE FUNCTION fn_version_borrador_diferencias(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, instantanea JSONB, diferencias JSONB)
LANGUAGE sql STABLE AS $$
  SELECT id_version, instantanea, diferencias FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true
  ORDER BY id_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_version_contenido(p_id_version INT)
RETURNS TABLE (instantanea JSONB)
LANGUAGE sql STABLE AS $$
  SELECT instantanea FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$$;

CREATE FUNCTION fn_version_historial(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, es_publicada BOOLEAN, es_borrador BOOLEAN, fecha_creacion TIMESTAMPTZ,
               motivo TEXT, impacto_resumen TEXT, id_usuario_creacion INT, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT cmv.id_version, cmv.numero_version, cmv.es_publicada, cmv.es_borrador, cmv.fecha_creacion, cmv.motivo, cmv.impacto_resumen, cmv.id_usuario_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones cmv
  LEFT JOIN usuario u ON u.id_usuario = cmv.id_usuario_creacion
  WHERE cmv.modulo = p_modulo AND cmv.pantalla = p_pantalla AND cmv.pestana = p_pestana
  ORDER BY cmv.id_version DESC LIMIT 20;
$$;

CREATE FUNCTION fn_version_publicada(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, instantanea JSONB, fecha_creacion TIMESTAMPTZ, motivo TEXT,
               impacto_resumen TEXT, id_usuario_creacion INT)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, instantanea, fecha_creacion, motivo, impacto_resumen, id_usuario_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_version_publicada_contenido(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (instantanea JSONB, numero_version INT)
LANGUAGE sql STABLE AS $$
  SELECT instantanea, numero_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_version_publicada_numero(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (numero_version INT)
LANGUAGE sql STABLE AS $$
  SELECT numero_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_version_publicada_resumen(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, instantanea JSONB)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- 4. Activos: escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_acta_entrega_cambiar_estado_acta_firmada_registrar(p_id_acta INT)
LANGUAGE sql AS $$
  UPDATE acta_entrega SET estado = 'ACEPTADA', aceptado_en = now(),
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' [Acta firmada por el custodio; firma registrada en FlowDesk]'))
  WHERE id_acta = p_id_acta;
$$;

CREATE PROCEDURE sp_acta_entrega_cambiar_estado_anular_actas_pendientes(p_valor_1 TEXT, p_id_activo INT)
LANGUAGE sql AS $$
  UPDATE acta_entrega
    SET estado = 'ANULADA',
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' ', p_valor_1::text))
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE';
$$;

CREATE PROCEDURE sp_acta_entrega_cambiar_estado_baja_decidir(p_id_activo INT)
LANGUAGE sql AS $$
  UPDATE acta_entrega SET estado = 'ANULADA',
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' [Anulada: el activo fue dado de baja]'))
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE';
$$;

CREATE PROCEDURE sp_acta_entrega_crear(p_id_activo INT, p_id_usuario INT, p_tipo TEXT, p_observaciones TEXT)
LANGUAGE sql AS $$
  INSERT INTO acta_entrega (id_activo, id_usuario, tipo, estado, observaciones)
  VALUES (p_id_activo, p_id_usuario, p_tipo, 'PENDIENTE', p_observaciones);
$$;

CREATE PROCEDURE sp_activo_actualizar_activo_actualizar(p_codigo_patrimonial VARCHAR, p_numero_serie VARCHAR, p_tipo_activo VARCHAR, p_marca VARCHAR,
  p_modelo VARCHAR, p_id_modelo INT, p_atributos JSONB, p_valor_residual NUMERIC, p_vida_util_meses SMALLINT,
  p_id_departamento INT, p_id_usuario_custodio INT, p_estado_activo VARCHAR, p_fecha_adquisicion DATE,
  p_fecha_fin_garantia DATE, p_costo_compra NUMERIC, p_motivo_inactivacion TEXT,
  p_fecha_inactivacion TIMESTAMPTZ, p_usuario_inactivacion INT, p_usuario_modificacion INT, p_id_activo INT,
  OUT id_activo INT, OUT codigo_patrimonial VARCHAR, OUT numero_serie VARCHAR, OUT tipo_activo VARCHAR,
  OUT marca VARCHAR, OUT modelo VARCHAR, OUT id_departamento INT, OUT id_usuario_custodio INT,
  OUT estado_activo VARCHAR, OUT fecha_adquisicion DATE, OUT fecha_fin_garantia DATE, OUT costo_compra NUMERIC,
  OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ, OUT usuario_modificacion INT,
  OUT fecha_modificacion TIMESTAMPTZ, OUT estado_registro BOOLEAN, OUT motivo_inactivacion TEXT,
  OUT fecha_inactivacion TIMESTAMPTZ, OUT usuario_inactivacion INT, OUT id_modelo INT, OUT atributos JSONB,
  OUT valor_residual NUMERIC, OUT vida_util_meses SMALLINT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE activo SET
    codigo_patrimonial = p_codigo_patrimonial,
    numero_serie = p_numero_serie,
    tipo_activo = p_tipo_activo,
    marca = p_marca,
    modelo = p_modelo,
    id_modelo = p_id_modelo,
    atributos = p_atributos,
    valor_residual = p_valor_residual,
    vida_util_meses = p_vida_util_meses,
    id_departamento = p_id_departamento,
    id_usuario_custodio = p_id_usuario_custodio,
    estado_activo = p_estado_activo,
    fecha_adquisicion = p_fecha_adquisicion,
    fecha_fin_garantia = p_fecha_fin_garantia,
    costo_compra = p_costo_compra,
    motivo_inactivacion = p_motivo_inactivacion,
    fecha_inactivacion = p_fecha_inactivacion,
    usuario_inactivacion = p_usuario_inactivacion,
    usuario_modificacion = p_usuario_modificacion,
    fecha_modificacion = now()
  WHERE id_activo = p_id_activo
  RETURNING id_activo, codigo_patrimonial, numero_serie, tipo_activo, marca, modelo, id_departamento,
       id_usuario_custodio, estado_activo, fecha_adquisicion, fecha_fin_garantia, costo_compra,
       usuario_creacion, fecha_creacion, usuario_modificacion, fecha_modificacion, estado_registro,
       motivo_inactivacion, fecha_inactivacion, usuario_inactivacion, id_modelo, atributos,
       valor_residual, vida_util_meses
  INTO sp_activo_actualizar_activo_actualizar.id_activo, sp_activo_actualizar_activo_actualizar.codigo_patrimonial,
       sp_activo_actualizar_activo_actualizar.numero_serie, sp_activo_actualizar_activo_actualizar.tipo_activo,
       sp_activo_actualizar_activo_actualizar.marca, sp_activo_actualizar_activo_actualizar.modelo,
       sp_activo_actualizar_activo_actualizar.id_departamento,
       sp_activo_actualizar_activo_actualizar.id_usuario_custodio,
       sp_activo_actualizar_activo_actualizar.estado_activo,
       sp_activo_actualizar_activo_actualizar.fecha_adquisicion,
       sp_activo_actualizar_activo_actualizar.fecha_fin_garantia,
       sp_activo_actualizar_activo_actualizar.costo_compra, sp_activo_actualizar_activo_actualizar.usuario_creacion,
       sp_activo_actualizar_activo_actualizar.fecha_creacion,
       sp_activo_actualizar_activo_actualizar.usuario_modificacion,
       sp_activo_actualizar_activo_actualizar.fecha_modificacion,
       sp_activo_actualizar_activo_actualizar.estado_registro,
       sp_activo_actualizar_activo_actualizar.motivo_inactivacion,
       sp_activo_actualizar_activo_actualizar.fecha_inactivacion,
       sp_activo_actualizar_activo_actualizar.usuario_inactivacion, sp_activo_actualizar_activo_actualizar.id_modelo,
       sp_activo_actualizar_activo_actualizar.atributos, sp_activo_actualizar_activo_actualizar.valor_residual,
       sp_activo_actualizar_activo_actualizar.vida_util_meses;
END $$;

CREATE PROCEDURE sp_activo_actualizar_baja_decidir(p_motivo_inactivacion TEXT, p_usuario_inactivacion INT, p_id_activo INT)
LANGUAGE sql AS $$
  UPDATE activo
    SET estado_activo = 'BAJA', id_usuario_custodio = NULL,
        motivo_inactivacion = p_motivo_inactivacion, fecha_inactivacion = now(), usuario_inactivacion = p_usuario_inactivacion,
        fecha_modificacion = now(), usuario_modificacion = p_usuario_inactivacion
  WHERE id_activo = p_id_activo;
$$;

CREATE PROCEDURE sp_activo_actualizar_movimiento_activo_registrar(p_usuario_modificacion INT, p_id_activo INT)
LANGUAGE sql AS $$
  UPDATE activo SET id_usuario_custodio = NULL, estado_activo = 'EN_STOCK', fecha_modificacion = now(), usuario_modificacion = p_usuario_modificacion
  WHERE id_activo = p_id_activo;
$$;

CREATE PROCEDURE sp_activo_asignar_custodio(p_id_usuario_custodio INT, p_id_departamento INT, p_usuario_modificacion INT, p_id_activo INT)
LANGUAGE sql AS $$
  UPDATE activo
  SET id_usuario_custodio = p_id_usuario_custodio, id_departamento = COALESCE(p_id_departamento, id_departamento), estado_activo = 'EN_OPERACION',
      fecha_modificacion = now(), usuario_modificacion = p_usuario_modificacion
  WHERE id_activo = p_id_activo;
$$;

CREATE PROCEDURE sp_activo_crear_activo_crear(p_codigo_patrimonial VARCHAR, p_numero_serie VARCHAR, p_tipo_activo VARCHAR, p_marca VARCHAR,
  p_modelo VARCHAR, p_id_modelo INT, p_atributos JSONB, p_valor_residual NUMERIC, p_vida_util_meses SMALLINT,
  p_id_departamento INT, p_id_usuario_custodio INT, p_estado_activo VARCHAR, p_fecha_adquisicion DATE,
  p_fecha_fin_garantia DATE, p_costo_compra NUMERIC, p_usuario_creacion INT, OUT id_activo INT,
  OUT codigo_patrimonial VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO activo (
    codigo_patrimonial,
    numero_serie,
    tipo_activo,
    marca,
    modelo,
    id_modelo,
    atributos,
    valor_residual,
    vida_util_meses,
    id_departamento,
    id_usuario_custodio,
    estado_activo,
    fecha_adquisicion,
    fecha_fin_garantia,
    costo_compra,
    usuario_creacion
  ) VALUES (p_codigo_patrimonial, p_numero_serie, p_tipo_activo, p_marca, p_modelo, p_id_modelo, p_atributos, p_valor_residual, p_vida_util_meses, p_id_departamento, p_id_usuario_custodio, p_estado_activo, p_fecha_adquisicion, p_fecha_fin_garantia, p_costo_compra, p_usuario_creacion)
  RETURNING id_activo, codigo_patrimonial
  INTO sp_activo_crear_activo_crear.id_activo, sp_activo_crear_activo_crear.codigo_patrimonial;
END $$;

CREATE PROCEDURE sp_activo_crear_importacion_aplicar(p_codigo_patrimonial VARCHAR, p_numero_serie VARCHAR, p_tipo_activo VARCHAR, p_marca VARCHAR,
  p_modelo VARCHAR, p_id_departamento INT, p_fecha_adquisicion DATE, p_fecha_fin_garantia DATE,
  p_costo_compra NUMERIC, p_usuario_creacion INT, OUT id_activo INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO activo (codigo_patrimonial, numero_serie, tipo_activo, marca, modelo, id_departamento,
                      estado_activo, fecha_adquisicion, fecha_fin_garantia, costo_compra, usuario_creacion)
  VALUES (p_codigo_patrimonial, p_numero_serie, p_tipo_activo, p_marca, p_modelo, p_id_departamento, 'EN_STOCK', p_fecha_adquisicion, p_fecha_fin_garantia, p_costo_compra, p_usuario_creacion)
  ON CONFLICT (codigo_patrimonial) DO NOTHING
  RETURNING id_activo
  INTO sp_activo_crear_importacion_aplicar.id_activo;
END $$;

CREATE PROCEDURE sp_activo_crear_recepcion_crear(p_codigo_patrimonial VARCHAR, p_numero_serie VARCHAR, p_tipo_activo VARCHAR, p_marca VARCHAR,
  p_modelo VARCHAR, p_id_departamento INT, p_fecha_fin_garantia DATE, p_costo_compra NUMERIC,
  p_usuario_creacion INT)
LANGUAGE sql AS $$
  INSERT INTO activo (codigo_patrimonial, numero_serie, tipo_activo, marca, modelo, id_departamento,
                      estado_activo, fecha_adquisicion, fecha_fin_garantia, costo_compra, usuario_creacion)
  VALUES (p_codigo_patrimonial, p_numero_serie, p_tipo_activo, p_marca, p_modelo, p_id_departamento, 'EN_STOCK', CURRENT_DATE, p_fecha_fin_garantia, p_costo_compra, p_usuario_creacion);
$$;

CREATE PROCEDURE sp_activo_desactivar(p_usuario_modificacion INT, p_id_activo INT[])
LANGUAGE sql AS $$
  UPDATE activo SET estado_registro = false, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_activo = ANY(p_id_activo::int[]);
$$;

CREATE PROCEDURE sp_activo_historial_crear_acta_firmada_registrar(p_id_activo INT, p_estado_anterior VARCHAR, p_custodio_anterior INT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, p_estado_anterior, p_custodio_anterior, p_custodio_anterior, 'Acta de entrega firmada por el custodio', p_id_usuario);
$$;

CREATE PROCEDURE sp_activo_historial_crear_activo_actualizar(p_id_activo INT, p_estado_anterior VARCHAR, p_estado_nuevo VARCHAR, p_custodio_anterior INT,
  p_custodio_nuevo INT, p_motivo TEXT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario, fecha)
  VALUES (p_id_activo, p_estado_anterior, p_estado_nuevo, p_custodio_anterior, p_custodio_nuevo, p_motivo, p_id_usuario, now());
$$;

CREATE PROCEDURE sp_activo_historial_crear_activo_crear(p_id_activo INT, p_estado_nuevo VARCHAR, p_custodio_nuevo INT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario, fecha)
  VALUES (p_id_activo, null, p_estado_nuevo, null, p_custodio_nuevo, 'Alta inicial de activo en el sistema', p_id_usuario, now());
$$;

CREATE PROCEDURE sp_activo_historial_crear_asignacion(p_id_activo INT, p_estado_anterior VARCHAR, p_custodio_anterior INT, p_custodio_nuevo INT, p_motivo TEXT,
  p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'EN_OPERACION', p_custodio_anterior, p_custodio_nuevo, p_motivo, p_id_usuario);
$$;

CREATE PROCEDURE sp_activo_historial_crear_baja_decidir(p_id_activo INT, p_estado_anterior VARCHAR, p_custodio_anterior INT, p_motivo TEXT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'BAJA', p_custodio_anterior, NULL, p_motivo, p_id_usuario);
$$;

CREATE PROCEDURE sp_activo_historial_crear_movimiento_activo_registrar(p_id_activo INT, p_estado_anterior VARCHAR, p_custodio_anterior INT, p_motivo TEXT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'EN_STOCK', p_custodio_anterior, NULL, p_motivo, p_id_usuario);
$$;

CREATE PROCEDURE sp_aprobacion_monto_crear_baja_decidir(p_id_referencia INT, p_monto NUMERIC, p_decision VARCHAR, p_comentario TEXT, p_id_aprobador INT)
LANGUAGE sql AS $$
  INSERT INTO aprobacion_monto (tipo, id_referencia, monto, decision, comentario, id_aprobador)
  VALUES ('BAJA', p_id_referencia, p_monto, p_decision, p_comentario, p_id_aprobador);
$$;

CREATE PROCEDURE sp_aprobacion_monto_crear_renovacion_resolver(p_id_referencia INT, p_monto NUMERIC, p_decision VARCHAR, p_comentario TEXT, p_id_aprobador INT)
LANGUAGE sql AS $$
  INSERT INTO aprobacion_monto (tipo, id_referencia, monto, decision, comentario, id_aprobador)
  VALUES ('RENOVACION', p_id_referencia, p_monto, p_decision, p_comentario, p_id_aprobador);
$$;

CREATE PROCEDURE sp_campana_inventario_cambiar_estado(p_id_campana INT, OUT id_campana INT, OUT codigo VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE campana_inventario SET estado = 'CERRADA' WHERE id_campana = p_id_campana AND estado = 'ABIERTA' AND estado_registro = true
  RETURNING id_campana, codigo, estado
  INTO sp_campana_inventario_cambiar_estado.id_campana, sp_campana_inventario_cambiar_estado.codigo,
       sp_campana_inventario_cambiar_estado.estado;
END $$;

CREATE PROCEDURE sp_campana_inventario_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_alcance VARCHAR, p_fecha_inicio DATE,
  p_fecha_fin DATE, p_id_responsable INT, OUT id_campana INT, OUT codigo VARCHAR, OUT nombre VARCHAR,
  OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO campana_inventario (codigo, nombre, descripcion, alcance, fecha_inicio, fecha_fin, id_responsable, usuario_creacion)
  VALUES (p_codigo, p_nombre, p_descripcion, p_alcance, p_fecha_inicio, p_fecha_fin, p_id_responsable, p_id_responsable)
  RETURNING id_campana, codigo, nombre, estado
  INTO sp_campana_inventario_crear.id_campana, sp_campana_inventario_crear.codigo,
       sp_campana_inventario_crear.nombre, sp_campana_inventario_crear.estado;
END $$;

CREATE PROCEDURE sp_campana_inventario_elemento_crear(p_id_campana INT, p_id_activo INT)
LANGUAGE sql AS $$
  INSERT INTO campana_inventario_elemento (id_campana, id_activo) VALUES (p_id_campana, p_id_activo);
$$;

CREATE PROCEDURE sp_contrato_actualizar(p_estado VARCHAR, p_cobertura TEXT, p_monto NUMERIC, p_fecha_fin DATE, p_renovacion_automatica BOOLEAN,
  p_dias_aviso INT, p_id_contrato INT, OUT id_contrato INT, OUT codigo VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE contrato_ti
  SET estado = COALESCE(p_estado, estado),
      cobertura = COALESCE(p_cobertura, cobertura),
      monto = COALESCE(p_monto, monto),
      fecha_fin = COALESCE(p_fecha_fin, fecha_fin),
      renovacion_automatica = COALESCE(p_renovacion_automatica, renovacion_automatica),
      dias_aviso = COALESCE(p_dias_aviso, dias_aviso)
  WHERE id_contrato = p_id_contrato AND estado_registro = true
  RETURNING id_contrato, codigo, estado
  INTO sp_contrato_actualizar.id_contrato, sp_contrato_actualizar.codigo, sp_contrato_actualizar.estado;
END $$;

CREATE PROCEDURE sp_contrato_cambiar_estado(p_id_contrato INT)
LANGUAGE sql AS $$
  UPDATE contrato_ti SET estado = 'RENOVADO' WHERE id_contrato = p_id_contrato;
$$;

CREATE PROCEDURE sp_contrato_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_id_proveedor INT, p_tipo VARCHAR, p_descripcion TEXT,
  p_fecha_inicio DATE, p_fecha_fin DATE, p_monto NUMERIC, p_moneda VARCHAR, p_cobertura TEXT,
  p_renovacion_automatica BOOLEAN, p_dias_aviso INT, p_usuario_creacion INT, OUT id_contrato INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO contrato_ti (codigo, nombre, id_proveedor, tipo, descripcion, fecha_inicio, fecha_fin,
                           monto, moneda, cobertura, renovacion_automatica, dias_aviso, usuario_creacion)
  VALUES (p_codigo, p_nombre, p_id_proveedor, p_tipo, p_descripcion, p_fecha_inicio, p_fecha_fin, p_monto, p_moneda, p_cobertura, p_renovacion_automatica, p_dias_aviso, p_usuario_creacion)
  RETURNING id_contrato, codigo, nombre, estado
  INTO sp_contrato_crear.id_contrato, sp_contrato_crear.codigo, sp_contrato_crear.nombre, sp_contrato_crear.estado;
END $$;

CREATE PROCEDURE sp_edicion_extender(p_recurso VARCHAR, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET fecha_expiracion = NOW() + INTERVAL '15 minutes';
$$;

CREATE PROCEDURE sp_edicion_liberar(p_recurso TEXT)
LANGUAGE sql AS $$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso;
$$;

CREATE PROCEDURE sp_edicion_liberar_propia(p_recurso TEXT, p_id_usuario INT)
LANGUAGE sql AS $$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso AND id_usuario = p_id_usuario;
$$;

CREATE PROCEDURE sp_edicion_liberar_vencida(p_recurso TEXT)
LANGUAGE sql AS $$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso AND fecha_expiracion <= NOW();
$$;

CREATE PROCEDURE sp_edicion_tomar(p_recurso VARCHAR, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET
    id_usuario = EXCLUDED.id_usuario,
    fecha_bloqueo = NOW(),
    fecha_expiracion = NOW() + INTERVAL '15 minutes';
$$;

CREATE PROCEDURE sp_importacion_activos_cambiar_estado_importacion_aplicar(p_insertados JSONB, p_id_importacion INT)
LANGUAGE sql AS $$
  UPDATE importacion_activos
  SET estado = 'APLICADO', fecha_aplicacion = now(),
      detalle = jsonb_set(COALESCE(detalle, '{}'::jsonb), '{insertados}', p_insertados::jsonb)
  WHERE id_importacion = p_id_importacion;
$$;

CREATE PROCEDURE sp_importacion_activos_cambiar_estado_revertir_importacion(p_id_importacion INT)
LANGUAGE sql AS $$
  UPDATE importacion_activos SET estado = 'REVERTIDO' WHERE id_importacion = p_id_importacion;
$$;

CREATE PROCEDURE sp_importacion_activos_crear(p_nombre_archivo VARCHAR, p_total_filas INT, p_filas_validas INT, p_filas_invalidas INT, p_detalle JSONB,
  p_id_usuario INT, OUT id_importacion INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO importacion_activos (nombre_archivo, total_filas, filas_validas, filas_invalidas, estado, detalle, id_usuario)
  VALUES (p_nombre_archivo, p_total_filas, p_filas_validas, p_filas_invalidas, 'VALIDADO', p_detalle, p_id_usuario)
  RETURNING id_importacion, estado
  INTO sp_importacion_activos_crear.id_importacion, sp_importacion_activos_crear.estado;
END $$;

CREATE PROCEDURE sp_licencia_asignacion_actualizar(p_motivo_devolucion TEXT, p_id_asignacion INT, OUT id_asignacion INT, OUT id_licencia INT, OUT id_usuario INT,
  OUT id_activo INT, OUT fecha_asignacion DATE, OUT fecha_devolucion DATE, OUT motivo_devolucion TEXT,
  OUT id_usuario_registro INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE licencia_asignacion SET
   fecha_devolucion = CURRENT_DATE,
   motivo_devolucion = p_motivo_devolucion
  WHERE id_asignacion = p_id_asignacion
  RETURNING id_asignacion, id_licencia, id_usuario, id_activo, fecha_asignacion, fecha_devolucion,
        motivo_devolucion, id_usuario_registro
  INTO sp_licencia_asignacion_actualizar.id_asignacion, sp_licencia_asignacion_actualizar.id_licencia,
       sp_licencia_asignacion_actualizar.id_usuario, sp_licencia_asignacion_actualizar.id_activo,
       sp_licencia_asignacion_actualizar.fecha_asignacion, sp_licencia_asignacion_actualizar.fecha_devolucion,
       sp_licencia_asignacion_actualizar.motivo_devolucion, sp_licencia_asignacion_actualizar.id_usuario_registro;
END $$;

CREATE PROCEDURE sp_licencia_asignacion_crear(p_id_licencia INT, p_id_usuario INT, p_id_activo INT, p_fecha_asignacion DATE, p_id_usuario_registro INT,
  OUT id_asignacion INT, OUT id_licencia INT, OUT id_usuario INT, OUT id_activo INT, OUT fecha_asignacion DATE,
  OUT fecha_devolucion DATE, OUT motivo_devolucion TEXT, OUT id_usuario_registro INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO licencia_asignacion (
    id_licencia,
    id_usuario,
    id_activo,
    fecha_asignacion,
    id_usuario_registro
  ) VALUES (p_id_licencia, p_id_usuario, p_id_activo, COALESCE(p_fecha_asignacion, CURRENT_DATE), p_id_usuario_registro)
  RETURNING id_asignacion, id_licencia, id_usuario, id_activo, fecha_asignacion, fecha_devolucion,
       motivo_devolucion, id_usuario_registro
  INTO sp_licencia_asignacion_crear.id_asignacion, sp_licencia_asignacion_crear.id_licencia,
       sp_licencia_asignacion_crear.id_usuario, sp_licencia_asignacion_crear.id_activo,
       sp_licencia_asignacion_crear.fecha_asignacion, sp_licencia_asignacion_crear.fecha_devolucion,
       sp_licencia_asignacion_crear.motivo_devolucion, sp_licencia_asignacion_crear.id_usuario_registro;
END $$;

CREATE PROCEDURE sp_licencia_software_actualizar_asignacion_licencia_crear(p_id_licencia INT)
LANGUAGE sql AS $$
  UPDATE licencia_software SET cantidad_en_uso = cantidad_en_uso + 1 WHERE id_licencia = p_id_licencia;
$$;

CREATE PROCEDURE sp_licencia_software_actualizar_licencia_actualizar(p_nombre_software VARCHAR, p_fabricante VARCHAR, p_clave_licencia VARCHAR, p_tipo_licencia VARCHAR,
  p_cantidad_adquirida INT, p_cantidad_en_uso INT, p_fecha_vencimiento DATE, p_costo_anual NUMERIC,
  p_estado_registro BOOLEAN, p_id_licencia INT, OUT id_licencia INT, OUT nombre_software VARCHAR,
  OUT fabricante VARCHAR, OUT clave_licencia VARCHAR, OUT tipo_licencia VARCHAR, OUT cantidad_adquirida INT,
  OUT cantidad_en_uso INT, OUT fecha_vencimiento DATE, OUT costo_anual NUMERIC, OUT usuario_creacion INT,
  OUT fecha_creacion TIMESTAMPTZ, OUT estado_registro BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE licencia_software SET
    nombre_software = p_nombre_software,
    fabricante = p_fabricante,
    clave_licencia = p_clave_licencia,
    tipo_licencia = p_tipo_licencia,
    cantidad_adquirida = p_cantidad_adquirida,
    cantidad_en_uso = p_cantidad_en_uso,
    fecha_vencimiento = p_fecha_vencimiento,
    costo_anual = p_costo_anual,
    estado_registro = p_estado_registro
  WHERE id_licencia = p_id_licencia
  RETURNING id_licencia, nombre_software, fabricante, clave_licencia, tipo_licencia, cantidad_adquirida,
         cantidad_en_uso, fecha_vencimiento, costo_anual, usuario_creacion, fecha_creacion,
         estado_registro
  INTO sp_licencia_software_actualizar_licencia_actualizar.id_licencia,
       sp_licencia_software_actualizar_licencia_actualizar.nombre_software,
       sp_licencia_software_actualizar_licencia_actualizar.fabricante,
       sp_licencia_software_actualizar_licencia_actualizar.clave_licencia,
       sp_licencia_software_actualizar_licencia_actualizar.tipo_licencia,
       sp_licencia_software_actualizar_licencia_actualizar.cantidad_adquirida,
       sp_licencia_software_actualizar_licencia_actualizar.cantidad_en_uso,
       sp_licencia_software_actualizar_licencia_actualizar.fecha_vencimiento,
       sp_licencia_software_actualizar_licencia_actualizar.costo_anual,
       sp_licencia_software_actualizar_licencia_actualizar.usuario_creacion,
       sp_licencia_software_actualizar_licencia_actualizar.fecha_creacion,
       sp_licencia_software_actualizar_licencia_actualizar.estado_registro;
END $$;

CREATE PROCEDURE sp_licencia_software_actualizar_renovacion_resolver(p_id_licencia INT)
LANGUAGE sql AS $$
  UPDATE licencia_software SET fecha_vencimiento = fecha_vencimiento + INTERVAL '1 year'
  WHERE id_licencia = p_id_licencia;
$$;

CREATE PROCEDURE sp_licencia_software_actualizar_revocar_asignacion_licencia(p_id_licencia INT)
LANGUAGE sql AS $$
  UPDATE licencia_software SET cantidad_en_uso = GREATEST(cantidad_en_uso - 1, 0) WHERE id_licencia = p_id_licencia;
$$;

CREATE PROCEDURE sp_licencia_software_crear(p_nombre_software VARCHAR, p_fabricante VARCHAR, p_clave_licencia VARCHAR, p_tipo_licencia VARCHAR,
  p_cantidad_adquirida INT, p_cantidad_en_uso INT, p_fecha_vencimiento DATE, p_costo_anual NUMERIC,
  p_usuario_creacion INT, OUT id_licencia INT, OUT nombre_software VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO licencia_software (
    nombre_software,
    fabricante,
    clave_licencia,
    tipo_licencia,
    cantidad_adquirida,
    cantidad_en_uso,
    fecha_vencimiento,
    costo_anual,
    usuario_creacion
  ) VALUES (p_nombre_software, p_fabricante, p_clave_licencia, p_tipo_licencia, p_cantidad_adquirida, p_cantidad_en_uso, p_fecha_vencimiento, p_costo_anual, p_usuario_creacion)
  RETURNING id_licencia, nombre_software
  INTO sp_licencia_software_crear.id_licencia, sp_licencia_software_crear.nombre_software;
END $$;

CREATE PROCEDURE sp_mantenimiento_activo_actualizar(p_estado VARCHAR, p_fecha_ejecucion DATE, p_costo NUMERIC, p_id_mantenimiento INT, OUT id_mantenimiento INT,
  OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE mantenimiento_activo
  SET estado = COALESCE(p_estado, estado),
      fecha_ejecucion = COALESCE(p_fecha_ejecucion, fecha_ejecucion),
      costo = COALESCE(p_costo, costo)
  WHERE id_mantenimiento = p_id_mantenimiento AND estado_registro = true
  RETURNING id_mantenimiento, estado
  INTO sp_mantenimiento_activo_actualizar.id_mantenimiento, sp_mantenimiento_activo_actualizar.estado;
END $$;

CREATE PROCEDURE sp_mantenimiento_activo_crear(p_id_activo INT, p_tipo VARCHAR, p_descripcion TEXT, p_proveedor VARCHAR, p_fecha_programada DATE,
  p_costo NUMERIC, p_id_usuario_responsable INT, OUT id_mantenimiento INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO mantenimiento_activo (id_activo, tipo, descripcion, proveedor, fecha_programada, costo, id_usuario_responsable, usuario_creacion)
  VALUES (p_id_activo, p_tipo, p_descripcion, p_proveedor, p_fecha_programada, p_costo, p_id_usuario_responsable, p_id_usuario_responsable)
  RETURNING id_mantenimiento, estado
  INTO sp_mantenimiento_activo_crear.id_mantenimiento, sp_mantenimiento_activo_crear.estado;
END $$;

CREATE PROCEDURE sp_modelo_activo_crear(p_id_tipo_activo INT, p_fabricante VARCHAR, p_nombre_modelo VARCHAR, p_atributos JSONB,
  p_vida_util_meses SMALLINT, p_metodo_depreciacion VARCHAR, p_valor_residual_pct NUMERIC,
  p_usuario_modificacion INT, OUT id_modelo INT, OUT id_tipo_activo INT, OUT fabricante VARCHAR,
  OUT nombre_modelo VARCHAR, OUT atributos JSONB, OUT vida_util_meses SMALLINT, OUT metodo_depreciacion VARCHAR,
  OUT valor_residual_pct NUMERIC, OUT estado_registro BOOLEAN, OUT usuario_modificacion INT,
  OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO modelo_activo (
    id_tipo_activo,
    fabricante,
    nombre_modelo,
    atributos,
    vida_util_meses,
    metodo_depreciacion,
    valor_residual_pct,
    usuario_modificacion,
    fecha_modificacion
  ) VALUES (p_id_tipo_activo, p_fabricante, p_nombre_modelo, p_atributos, p_vida_util_meses, p_metodo_depreciacion, p_valor_residual_pct, p_usuario_modificacion, now())
  RETURNING id_modelo, id_tipo_activo, fabricante, nombre_modelo, atributos, vida_util_meses, metodo_depreciacion,
       valor_residual_pct, estado_registro, usuario_modificacion, fecha_modificacion
  INTO sp_modelo_activo_crear.id_modelo, sp_modelo_activo_crear.id_tipo_activo, sp_modelo_activo_crear.fabricante,
       sp_modelo_activo_crear.nombre_modelo, sp_modelo_activo_crear.atributos,
       sp_modelo_activo_crear.vida_util_meses, sp_modelo_activo_crear.metodo_depreciacion,
       sp_modelo_activo_crear.valor_residual_pct, sp_modelo_activo_crear.estado_registro,
       sp_modelo_activo_crear.usuario_modificacion, sp_modelo_activo_crear.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_recepcion_activo_crear(p_codigo VARCHAR, p_id_proveedor INT, p_documento VARCHAR, p_id_solicitud_origen INT, p_total_elementos INT,
  p_id_usuario INT, p_detalle JSONB, OUT id_recepcion INT, OUT codigo VARCHAR, OUT total_elementos INT,
  OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO recepcion_activo (codigo, id_proveedor, documento, id_solicitud_origen, fecha_recepcion, total_elementos, id_usuario, detalle)
  VALUES (p_codigo, p_id_proveedor, p_documento, p_id_solicitud_origen, CURRENT_DATE, p_total_elementos, p_id_usuario, p_detalle)
  RETURNING id_recepcion, codigo, total_elementos, estado
  INTO sp_recepcion_activo_crear.id_recepcion, sp_recepcion_activo_crear.codigo,
       sp_recepcion_activo_crear.total_elementos, sp_recepcion_activo_crear.estado;
END $$;

CREATE PROCEDURE sp_renovacion_contrato_cambiar_estado(p_estado VARCHAR, p_comentario TEXT, p_id_renovacion INT, OUT id_renovacion INT, OUT id_contrato INT,
  OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE renovacion_contrato SET estado = p_estado, comentario = COALESCE(p_comentario, comentario)
  WHERE id_renovacion = p_id_renovacion AND estado_registro = true
  RETURNING id_renovacion, id_contrato, estado
  INTO sp_renovacion_contrato_cambiar_estado.id_renovacion, sp_renovacion_contrato_cambiar_estado.id_contrato,
       sp_renovacion_contrato_cambiar_estado.estado;
END $$;

CREATE PROCEDURE sp_renovacion_contrato_crear(p_id_contrato INT, p_monto_propuesto NUMERIC, p_id_usuario_solicita INT, p_comentario TEXT,
  OUT id_renovacion INT, OUT estado VARCHAR, OUT fecha_solicitud TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO renovacion_contrato (id_contrato, monto_propuesto, estado, id_usuario_solicita, comentario)
  VALUES (p_id_contrato, p_monto_propuesto, 'SOLICITADA', p_id_usuario_solicita, p_comentario)
  RETURNING id_renovacion, estado, fecha_solicitud
  INTO sp_renovacion_contrato_crear.id_renovacion, sp_renovacion_contrato_crear.estado,
       sp_renovacion_contrato_crear.fecha_solicitud;
END $$;

CREATE PROCEDURE sp_software_autorizado_cambiar_estado(p_estado VARCHAR, p_id_software INT, OUT id_software INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE software_autorizado SET estado = p_estado WHERE id_software = p_id_software AND estado_registro = true
  RETURNING id_software, estado
  INTO sp_software_autorizado_cambiar_estado.id_software, sp_software_autorizado_cambiar_estado.estado;
END $$;

CREATE PROCEDURE sp_software_autorizado_crear(p_nombre VARCHAR, p_fabricante VARCHAR, p_version VARCHAR, p_categoria VARCHAR, p_licencia_requerida BOOLEAN,
  p_id_usuario_aprueba INT, OUT id_software INT, OUT nombre VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO software_autorizado (nombre, fabricante, version, categoria, licencia_requerida, estado, id_usuario_aprueba, fecha_aprobacion, usuario_creacion)
  VALUES (p_nombre, p_fabricante, p_version, p_categoria, p_licencia_requerida, 'AUTORIZADO', p_id_usuario_aprueba, now(), p_id_usuario_aprueba)
  RETURNING id_software, nombre, estado
  INTO sp_software_autorizado_crear.id_software, sp_software_autorizado_crear.nombre,
       sp_software_autorizado_crear.estado;
END $$;

CREATE PROCEDURE sp_solicitud_baja_activo_actualizar_baja_decidir(p_estado VARCHAR, p_id_usuario_resuelve INT, p_comentario_resolucion TEXT, p_id_solicitud INT,
  OUT id_solicitud INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE solicitud_baja_activo
      SET estado = p_estado, id_usuario_resuelve = p_id_usuario_resuelve, comentario_resolucion = p_comentario_resolucion, fecha_resolucion = now()
    WHERE id_solicitud = p_id_solicitud AND estado = 'PENDIENTE'
  RETURNING id_solicitud
  INTO sp_solicitud_baja_activo_actualizar_baja_decidir.id_solicitud;
END $$;

CREATE PROCEDURE sp_solicitud_baja_activo_actualizar_disposicion_registrar(p_destino_final VARCHAR, p_borrado_seguro BOOLEAN, p_acta TEXT, p_id_solicitud INT, OUT id_solicitud INT,
  OUT destino_final VARCHAR, OUT borrado_seguro BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE solicitud_baja_activo
  SET destino_final = p_destino_final, borrado_seguro = p_borrado_seguro, acta = p_acta, fecha_disposicion = now()
  WHERE id_solicitud = p_id_solicitud AND estado = 'APROBADA' AND destino_final IS NULL AND estado_registro = true
  RETURNING id_solicitud, destino_final, borrado_seguro
  INTO sp_solicitud_baja_activo_actualizar_disposicion_registrar.id_solicitud,
       sp_solicitud_baja_activo_actualizar_disposicion_registrar.destino_final,
       sp_solicitud_baja_activo_actualizar_disposicion_registrar.borrado_seguro;
END $$;

CREATE PROCEDURE sp_solicitud_baja_activo_crear(p_id_activo INT, p_motivo TEXT, p_id_usuario_solicita INT, OUT id_solicitud INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO solicitud_baja_activo (id_activo, motivo, estado, id_usuario_solicita)
  VALUES (p_id_activo, p_motivo, 'PENDIENTE', p_id_usuario_solicita)
  RETURNING id_solicitud
  INTO sp_solicitud_baja_activo_crear.id_solicitud;
END $$;

CREATE PROCEDURE sp_tipo_activo_catalogo_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_clase VARCHAR, p_atributos JSONB, p_usuario_modificacion INT,
  OUT id_tipo_activo INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT clase VARCHAR, OUT atributos JSONB,
  OUT estado_registro BOOLEAN, OUT usuario_modificacion INT, OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO tipo_activo_catalogo (codigo, nombre, clase, atributos, usuario_modificacion, fecha_modificacion)
  VALUES (p_codigo, p_nombre, p_clase, p_atributos, p_usuario_modificacion, now())
  RETURNING id_tipo_activo, codigo, nombre, clase, atributos, estado_registro, usuario_modificacion,
      fecha_modificacion
  INTO sp_tipo_activo_catalogo_crear.id_tipo_activo, sp_tipo_activo_catalogo_crear.codigo,
       sp_tipo_activo_catalogo_crear.nombre, sp_tipo_activo_catalogo_crear.clase,
       sp_tipo_activo_catalogo_crear.atributos, sp_tipo_activo_catalogo_crear.estado_registro,
       sp_tipo_activo_catalogo_crear.usuario_modificacion, sp_tipo_activo_catalogo_crear.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_version_descartar_borrador(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
LANGUAGE sql AS $$
  DELETE FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$$;

CREATE PROCEDURE sp_version_eliminar(p_id_version INT)
LANGUAGE sql AS $$
  DELETE FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$$;

CREATE PROCEDURE sp_version_registrar(p_modulo VARCHAR, p_pantalla VARCHAR, p_pestana VARCHAR, p_numero_version INT, p_es_publicada BOOLEAN,
  p_es_borrador BOOLEAN, p_instantanea JSONB, p_diferencias JSONB, p_motivo TEXT, p_impacto_resumen TEXT,
  p_id_usuario_creacion INT, OUT id_version INT, OUT numero_version INT, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO configuracion_modulo_versiones (modulo, pantalla, pestana, numero_version, es_publicada, es_borrador,
    instantanea, diferencias, motivo, impacto_resumen, id_usuario_creacion)
  VALUES (p_modulo, p_pantalla, p_pestana, p_numero_version, p_es_publicada, p_es_borrador, p_instantanea, p_diferencias, p_motivo, p_impacto_resumen, p_id_usuario_creacion)
  RETURNING id_version, numero_version, fecha_creacion
  INTO sp_version_registrar.id_version, sp_version_registrar.numero_version, sp_version_registrar.fecha_creacion;
END $$;

CREATE PROCEDURE sp_version_retirar(p_id_version INT)
LANGUAGE sql AS $$
  UPDATE configuracion_modulo_versiones
  SET es_publicada = false
  WHERE id_version = p_id_version;
$$;

CREATE PROCEDURE sp_version_retirar_publicada(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
LANGUAGE sql AS $$
  UPDATE configuracion_modulo_versiones
  SET es_publicada = false
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana;
$$;

-- ---------------------------------------------------------------------------
-- 5. Cambios: consultas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_cab_reunion_listar()
RETURNS TABLE (id_reunion INT, titulo VARCHAR, fecha_reunion TIMESTAMPTZ, tipo VARCHAR, estado VARCHAR, agenda JSONB,
               acta TEXT, fecha_creacion TIMESTAMPTZ, convocante_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT r.id_reunion, r.titulo, r.fecha_reunion, r.tipo, r.estado, r.agenda, r.acta, r.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS convocante_nombre
  FROM cab_reunion r
  LEFT JOIN usuario u ON u.id_usuario = r.id_convocante
  WHERE r.estado_registro = true
  ORDER BY r.fecha_reunion DESC;
$$;

CREATE FUNCTION fn_cab_reunion_obtener_panel_aprobador()
RETURNS TABLE (id_reunion INT, titulo VARCHAR, fecha_reunion TIMESTAMPTZ, tipo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_reunion, titulo, fecha_reunion, tipo FROM cab_reunion
  WHERE estado_registro = true AND estado = 'PROGRAMADA' AND fecha_reunion >= now()
  ORDER BY fecha_reunion ASC LIMIT 1;
$$;

CREATE FUNCTION fn_cab_reunion_obtener_reunion_actualizar(p_id_reunion INT)
RETURNS TABLE (id_reunion INT)
LANGUAGE sql STABLE AS $$
  SELECT id_reunion FROM cab_reunion WHERE id_reunion = p_id_reunion AND estado_registro = true;
$$;

CREATE FUNCTION fn_calendario_feriados_listar_feriados_csv_exportar()
RETURNS TABLE (fecha_inicio DATE, fecha_fin DATE, nombre VARCHAR, tipo VARCHAR, alcance VARCHAR, recurrente_anual BOOLEAN,
               activo BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT fecha_inicio, fecha_fin, nombre, tipo, alcance, recurrente_anual, activo
  FROM calendario_feriados
  ORDER BY fecha_inicio ASC;
$$;

CREATE FUNCTION fn_calendario_feriados_listar_programacion_validar(p_fecha_inicio DATE, p_inicio DATE)
RETURNS TABLE (nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT nombre FROM calendario_feriados
  WHERE activo = true AND fecha_inicio <= p_fecha_inicio AND p_inicio <= fecha_fin;
$$;

CREATE FUNCTION fn_cambio_aprobacion_conteo_cab(p_id_cambio INT)
RETURNS TABLE (aprobados INT, rechazados INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE ca.decision = 'APROBADO')::int AS aprobados,
        COUNT(*) FILTER (WHERE ca.decision = 'RECHAZADO')::int AS rechazados
   FROM cambio_aprobacion ca
  WHERE ca.id_cambio = p_id_cambio AND ca.estado_registro = true AND EXISTS (SELECT 1 FROM usuario_perfiles upv
                                 WHERE upv.id_usuario = ca.id_usuario_aprobador
                                   AND upv.id_perfil = 7 AND upv.estado_registro = true);
$$;

CREATE FUNCTION fn_cambio_aprobacion_listar_autorizaciones()
RETURNS TABLE (id_cambio INT, decision VARCHAR, comentario TEXT, fecha_decision TIMESTAMPTZ, aprobador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_cambio, ca.decision, ca.comentario, ca.fecha_decision,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
  FROM cambio_aprobacion ca
  LEFT JOIN usuario u ON u.id_usuario = ca.id_usuario_aprobador
  WHERE ca.estado_registro = true
  ORDER BY ca.fecha_decision DESC;
$$;

CREATE FUNCTION fn_cambio_aprobacion_listar_detalle_cambio(p_id_cambio INT)
RETURNS TABLE (id_cambio_aprobacion INT, id_cambio INT, id_usuario_aprobador INT, aprobador_nombre TEXT, decision VARCHAR,
               comentario TEXT, fecha_decision TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
    ca.id_cambio_aprobacion,
    ca.id_cambio,
    ca.id_usuario_aprobador,
    CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre,
    ca.decision,
    ca.comentario,
    ca.fecha_decision
  FROM cambio_aprobacion ca
  JOIN usuario u ON ca.id_usuario_aprobador = u.id_usuario
  WHERE ca.id_cambio = p_id_cambio AND ca.estado_registro = true
  ORDER BY ca.fecha_decision DESC;
$$;

CREATE FUNCTION fn_cambio_aprobacion_listar_panel_aprobador(p_id_usuario_aprobador INT)
RETURNS TABLE (id_cambio_aprobacion INT, decision VARCHAR, fecha_decision TIMESTAMPTZ, codigo_cambio VARCHAR, titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_cambio_aprobacion, ca.decision, ca.fecha_decision,
         c.codigo_cambio, c.titulo
  FROM cambio_aprobacion ca
  JOIN cambio c ON c.id_cambio = ca.id_cambio
  WHERE ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true
  ORDER BY ca.fecha_decision DESC LIMIT 5;
$$;

CREATE FUNCTION fn_cambio_aprobacion_listar_reportes_decisiones(p_id_usuario_aprobador INT)
RETURNS TABLE (mes TEXT, total INT, aprobadas INT, rechazadas INT)
LANGUAGE sql STABLE AS $$
  SELECT to_char(date_trunc('month', ca.fecha_decision), 'YYYY-MM') AS mes,
         COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE ca.decision = 'APROBADO')::int AS aprobadas,
         COUNT(*) FILTER (WHERE ca.decision = 'RECHAZADO')::int AS rechazadas
  FROM cambio_aprobacion ca
  WHERE ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true
    AND ca.fecha_decision >= now() - interval '6 months'
  GROUP BY 1 ORDER BY 1;
$$;

CREATE FUNCTION fn_cambio_aprobacion_obtener_reportes_decisiones(p_id_usuario_aprobador INT)
RETURNS TABLE (total INT, aprobadas INT, rechazadas INT, observadas INT, horas_promedio NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE ca.decision = 'APROBADO')::int AS aprobadas,
         COUNT(*) FILTER (WHERE ca.decision = 'RECHAZADO')::int AS rechazadas,
         COUNT(*) FILTER (WHERE ca.decision = 'OBSERVADO')::int AS observadas,
         ROUND(AVG(EXTRACT(EPOCH FROM (ca.fecha_decision - c.fecha_creacion)) / 3600)::numeric, 1) AS horas_promedio
  FROM cambio_aprobacion ca
  JOIN cambio c ON c.id_cambio = ca.id_cambio
  WHERE ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_aprobacion_obtener_voto_cab_registrar(p_id_cambio INT, p_id_usuario_aprobador INT)
RETURNS TABLE (id_cambio_aprobacion INT)
LANGUAGE sql STABLE AS $$
  SELECT id_cambio_aprobacion FROM cambio_aprobacion WHERE id_cambio = p_id_cambio AND id_usuario_aprobador = p_id_usuario_aprobador AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_catalogo_elemento_con_padre()
RETURNS TABLE (id_elemento INT, catalogo VARCHAR, id_padre INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT,
               color VARCHAR, orden INT, activo BOOLEAN, es_sistema BOOLEAN, atributos JSONB, cantidad_usos INT,
               usuario_creacion INT, fecha_creacion TIMESTAMPTZ, usuario_modificacion INT, fecha_modificacion TIMESTAMPTZ,
               padre_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT c.id_elemento, c.catalogo, c.id_padre, c.codigo, c.nombre, c.descripcion, c.color, c.orden, c.activo,
       c.es_sistema, c.atributos, c.cantidad_usos, c.usuario_creacion, c.fecha_creacion,
       c.usuario_modificacion, c.fecha_modificacion, p.nombre as padre_nombre
  FROM cambio_catalogo_elemento c
  LEFT JOIN cambio_catalogo_elemento p ON p.id_elemento = c.id_padre
  ORDER BY c.catalogo, c.orden, c.id_elemento;
$$;

CREATE FUNCTION fn_cambio_catalogo_elemento_listar_catalogos_cambio(p_catalogo TEXT)
RETURNS TABLE (id_elemento INT, catalogo VARCHAR, id_padre INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT,
               color VARCHAR, orden INT, activo BOOLEAN, es_sistema BOOLEAN, atributos JSONB, cantidad_usos INT,
               usuario_creacion INT, fecha_creacion TIMESTAMPTZ, usuario_modificacion INT, fecha_modificacion TIMESTAMPTZ,
               padre_nombre VARCHAR, creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_elemento, c.catalogo, c.id_padre, c.codigo, c.nombre, c.descripcion, c.color, c.orden, c.activo,
     c.es_sistema, c.atributos, c.cantidad_usos, c.usuario_creacion, c.fecha_creacion,
     c.usuario_modificacion, c.fecha_modificacion, p.nombre as padre_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM cambio_catalogo_elemento c
  LEFT JOIN cambio_catalogo_elemento p ON p.id_elemento = c.id_padre
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.catalogo = p_catalogo
  ORDER BY c.orden, c.id_elemento;
$$;

CREATE FUNCTION fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear(p_id_elemento INT)
RETURNS SETOF cambio_catalogo_elemento
LANGUAGE sql STABLE AS $$
  SELECT * FROM cambio_catalogo_elemento WHERE id_elemento = p_id_elemento;
$$;

CREATE FUNCTION fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar(p_id_padre INT)
RETURNS TABLE (id_elemento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_elemento FROM cambio_catalogo_elemento WHERE id_padre = p_id_padre LIMIT 1;
$$;

CREATE FUNCTION fn_cambio_catalogo_elemento_por_codigo(p_catalogo TEXT, p_codigo TEXT)
RETURNS TABLE (id_elemento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_elemento FROM cambio_catalogo_elemento WHERE catalogo = p_catalogo AND codigo = p_codigo;
$$;

CREATE FUNCTION fn_cambio_conflictos_capacidad(p_valor_1 BIGINT)
RETURNS TABLE (dia DATE, total INT)
LANGUAGE sql STABLE AS $$
  SELECT date_trunc('day', ventana_inicio)::date AS dia, COUNT(*)::int AS total
  FROM cambio
  WHERE estado_registro = true AND id_estado IN (3, 4, 5) AND ventana_inicio IS NOT NULL
  GROUP BY 1 HAVING COUNT(*) > p_valor_1 ORDER BY 1;
$$;

CREATE FUNCTION fn_cambio_conflictos_ci()
RETURNS TABLE (id_a INT, id_b INT, codigo_a VARCHAR, codigo_b VARCHAR, titulo_a VARCHAR, titulo_b VARCHAR,
               inicio_a TIMESTAMPTZ, fin_a TIMESTAMPTZ, inicio_b TIMESTAMPTZ, fin_b TIMESTAMPTZ, mismo_ci BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT a.id_cambio AS id_a, b.id_cambio AS id_b,
         a.codigo_cambio AS codigo_a, b.codigo_cambio AS codigo_b,
         a.titulo AS titulo_a, b.titulo AS titulo_b,
         a.ventana_inicio AS inicio_a, a.ventana_fin AS fin_a,
         b.ventana_inicio AS inicio_b, b.ventana_fin AS fin_b,
         (a.id_ci_afectado IS NOT NULL AND a.id_ci_afectado = b.id_ci_afectado) AS mismo_ci
  FROM cambio a
  JOIN cambio b ON a.id_cambio < b.id_cambio
  WHERE a.estado_registro = true AND b.estado_registro = true
    AND a.id_estado IN (3, 4, 5) AND b.id_estado IN (3, 4, 5)
    AND a.ventana_inicio IS NOT NULL AND a.ventana_fin IS NOT NULL
    AND b.ventana_inicio IS NOT NULL AND b.ventana_fin IS NOT NULL
    AND a.ventana_inicio < b.ventana_fin AND b.ventana_inicio < a.ventana_fin
  ORDER BY a.ventana_inicio;
$$;

CREATE FUNCTION fn_cambio_conflictos_congelamiento()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ,
               congelamiento VARCHAR, severidad VARCHAR, congela_desde TIMESTAMPTZ, congela_hasta TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.ventana_inicio, c.ventana_fin,
         p.nombre AS congelamiento, p.severidad, p.fecha_inicio AS congela_desde, p.fecha_fin AS congela_hasta
  FROM cambio c
  JOIN periodos_congelamiento p ON c.ventana_inicio < p.fecha_fin AND p.fecha_inicio < c.ventana_fin
  WHERE c.estado_registro = true AND c.id_estado IN (3, 4, 5) AND p.activo = true
  ORDER BY c.ventana_inicio;
$$;

CREATE FUNCTION fn_cambio_conflictos_duracion(p_3600 NUMERIC)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ,
               horas NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT id_cambio, codigo_cambio, titulo, ventana_inicio, ventana_fin,
         EXTRACT(EPOCH FROM (ventana_fin - ventana_inicio)) / 3600 AS horas
  FROM cambio
  WHERE estado_registro = true AND id_estado IN (3, 4, 5)
    AND ventana_inicio IS NOT NULL AND ventana_fin IS NOT NULL
    AND EXTRACT(EPOCH FROM (ventana_fin - ventana_inicio)) / 3600 > p_3600
  ORDER BY horas DESC;
$$;

CREATE FUNCTION fn_cambio_conflictos_feriado()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ,
               feriado VARCHAR, feriado_inicio DATE, feriado_fin DATE)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.ventana_inicio, c.ventana_fin,
         f.nombre AS feriado, f.fecha_inicio AS feriado_inicio, f.fecha_fin AS feriado_fin
  FROM cambio c
  JOIN calendario_feriados f ON c.ventana_inicio <= f.fecha_fin AND f.fecha_inicio <= c.ventana_fin
  WHERE c.estado_registro = true AND c.id_estado IN (3, 4, 5) AND f.activo = true
  ORDER BY c.ventana_inicio;
$$;

CREATE FUNCTION fn_cambio_contar_cambio_crear(p_year NUMERIC)
RETURNS TABLE (c BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as c FROM cambio WHERE EXTRACT(YEAR FROM fecha_creacion) = p_year;
$$;

CREATE FUNCTION fn_cambio_contar_colisiones()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio a
  JOIN cambio b ON a.id_cambio < b.id_cambio
  WHERE a.estado_registro = true AND b.estado_registro = true
    AND a.id_estado IN (3, 4, 5) AND b.id_estado IN (3, 4, 5)
    AND a.ventana_inicio IS NOT NULL AND a.ventana_fin IS NOT NULL
    AND b.ventana_inicio IS NOT NULL AND b.ventana_fin IS NOT NULL
    AND a.ventana_inicio < b.ventana_fin AND b.ventana_inicio < a.ventana_fin;
$$;

CREATE FUNCTION fn_cambio_contar_configuracion_flujo_evaluacion()
RETURNS TABLE (total BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as total FROM cambio
  WHERE estado_registro = true AND (id_estado IS NULL OR id_estado NOT IN (10, 11, 12));
$$;

CREATE FUNCTION fn_cambio_contar_configuracion_formulario_publicar()
RETURNS TABLE (total BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as total FROM cambio
  WHERE id_estado NOT IN (10, 11, 12) -- No estados finales: Cerrado, Rechazado, Cancelado;
$$;

CREATE FUNCTION fn_cambio_contar_emergencias()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND tipo_cambio = 'EMERGENCIA' AND id_estado NOT IN (6, 7, 8);
$$;

CREATE FUNCTION fn_cambio_contar_en_cab()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio WHERE estado_registro = true AND id_estado = 2;
$$;

CREATE FUNCTION fn_cambio_contar_hoy()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND id_estado IN (4, 5) AND ventana_inicio::date = CURRENT_DATE;
$$;

CREATE FUNCTION fn_cambio_contar_panel_aprobador(p_id_usuario_aprobador INT)
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio c
  WHERE c.estado_registro = true AND c.id_estado = 2
    AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
                    WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true);
$$;

CREATE FUNCTION fn_cambio_contar_panel_gestion()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio WHERE estado_registro = true AND id_estado = 1;
$$;

CREATE FUNCTION fn_cambio_contar_por_votar_proximos(p_id_usuario_aprobador INT)
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio c
  WHERE c.estado_registro = true AND c.id_estado = 2
    AND c.ventana_inicio <= now() + interval '48 hours'
    AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
                    WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true);
$$;

CREATE FUNCTION fn_cambio_contar_sin_pir(p_plazo_pir_dias TEXT)
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND id_estado IN (6, 7) AND resultado_pir IS NULL
    AND COALESCE(fecha_modificacion, fecha_creacion) < now() - (p_plazo_pir_dias || ' days')::interval;
$$;

CREATE FUNCTION fn_cambio_es_del_supervisor(p_id_cambio INT, p_id_supervisor INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM cambio c
    JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
    JOIN departamento_ti d ON d.id_departamento = u.id_departamento
    WHERE c.id_cambio = p_id_cambio AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true
  ) AS existe;
$$;

CREATE FUNCTION fn_cambio_excepcion_listar()
RETURNS TABLE (id_excepcion INT, tipo VARCHAR, motivo TEXT, fecha_creacion TIMESTAMPTZ, codigo_cambio VARCHAR,
               titulo VARCHAR, autoriza_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT e.id_excepcion, e.tipo, e.motivo, e.fecha_creacion,
         c.codigo_cambio, c.titulo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS autoriza_nombre
  FROM cambio_excepcion e
  JOIN cambio c ON c.id_cambio = e.id_cambio
  LEFT JOIN usuario u ON u.id_usuario = e.id_usuario_autoriza
  WHERE e.estado_registro = true
  ORDER BY e.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_cambio_existe_aprobacion_negocio_resolver(p_id_cambio INT, p_id_departamento_empresa INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
         SELECT 1 FROM cambio c
         WHERE c.id_cambio = p_id_cambio AND c.estado_registro = true AND (
    c.id_usuario_solicitante IN (SELECT id_usuario FROM usuario WHERE id_departamento_empresa = p_id_departamento_empresa)
    OR c.id_incidente_origen IN (SELECT id_ticket FROM ticket WHERE id_departamento_empresa = p_id_departamento_empresa)
  )
       ) AS existe;
$$;

CREATE FUNCTION fn_cambio_existe_detalle_cambio(p_id_usuario INT, p_id_cambio INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM cambio c
      JOIN usuario ug ON ug.id_usuario = p_id_usuario AND ug.id_departamento_empresa IS NOT NULL
     WHERE c.id_cambio = p_id_cambio
       AND (c.id_usuario_solicitante IN (SELECT id_usuario FROM usuario WHERE id_departamento_empresa = ug.id_departamento_empresa)
            OR c.id_incidente_origen IN (SELECT id_ticket FROM ticket WHERE id_departamento_empresa = ug.id_departamento_empresa))
  ) AS existe;
$$;

CREATE FUNCTION fn_cambio_existe_emergencia_resolver(p_id_cambio INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM ecab_decision WHERE id_cambio = p_id_cambio AND estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_cambio_existe_proponer_modelo(p_codigo TEXT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM cambio_modelo_estandar WHERE codigo = p_codigo) AS existe;
$$;

CREATE FUNCTION fn_cambio_listar_autorizaciones()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, estado_nombre TEXT,
               fecha_creacion TIMESTAMPTZ, fecha_modificacion TIMESTAMPTZ, ventana_inicio TIMESTAMPTZ,
               ventana_fin TIMESTAMPTZ, impacto_nombre VARCHAR, dias_pendiente NUMERIC, aprobados INT, rechazados INT,
               observados INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.fecha_creacion, c.fecha_modificacion, c.ventana_inicio, c.ventana_fin,
            it.nombre AS impacto_nombre,
            EXTRACT(EPOCH FROM (now() - COALESCE(c.fecha_modificacion, c.fecha_creacion))) / 86400 AS dias_pendiente,
            (SELECT COUNT(*)::int FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.estado_registro = true AND ca.decision = 'APROBADO') AS aprobados,
            (SELECT COUNT(*)::int FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.estado_registro = true AND ca.decision = 'RECHAZADO') AS rechazados,
            (SELECT COUNT(*)::int FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.estado_registro = true AND ca.decision = 'OBSERVADO') AS observados
     FROM cambio c
     LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
     WHERE c.estado_registro = true AND c.id_estado = 2
     ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_cambio_listar_avisos_mantenimiento()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_estado INT,
               estado_nombre TEXT, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, impacto_nombre VARCHAR,
               codigo_ci VARCHAR, ci_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT
    c.id_cambio,
    c.codigo_cambio,
    c.titulo,
    c.descripcion,
    c.tipo_cambio,
    c.id_estado,
    CASE c.id_estado
      WHEN 3 THEN 'Aprobado'
      WHEN 4 THEN 'En Planificación'
      WHEN 5 THEN 'En Ejecución'
      ELSE 'Programado'
    END AS estado_nombre,
    c.ventana_inicio,
    c.ventana_fin,
    it.nombre AS impacto_nombre,
    ci.codigo_ci,
    ci.nombre AS ci_nombre
  FROM cambio c
  LEFT JOIN impacto_ticket it ON c.id_impacto = it.id_impacto
  LEFT JOIN elemento_configuracion ci ON c.id_ci_afectado = ci.id_ci
  WHERE c.estado_registro = true
    AND c.id_estado IN (3, 4, 5)
    AND c.ventana_fin >= now() - interval '1 day'
  ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_cambio_listar_cambios(p_estados INT[], p_sin_asignar BOOLEAN, p_solo_propios BOOLEAN, p_id_usuario INT, p_solo_su_area BOOLEAN,
  p_solo_sus_departamentos BOOLEAN, p_tipo_cambio VARCHAR, p_id_estado INT)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_impacto INT,
               impacto_nombre VARCHAR, id_urgencia INT, urgencia_nombre VARCHAR, id_prioridad INT, prioridad_nombre VARCHAR,
               id_estado INT, estado_nombre TEXT, justificacion TEXT, plan_implementacion TEXT, plan_reversion TEXT,
               plan_pruebas TEXT, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, id_ci_afectado INT, codigo_ci VARCHAR,
               ci_nombre VARCHAR, id_problema_origen INT, codigo_problema VARCHAR, id_incidente_origen INT,
               incidente_codigo VARCHAR, id_solicitud_origen INT, solicitud_codigo VARCHAR, solicitud_titulo VARCHAR,
               id_usuario_solicitante INT, solicitante_nombre TEXT, solicitante_email VARCHAR, id_usuario_responsable INT,
               responsable_nombre TEXT, resultado_pir TEXT, incidentes_inducidos INT, campos_adicionales JSONB,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
    c.id_cambio,
    c.codigo_cambio,
    c.titulo,
    c.descripcion,
    c.tipo_cambio,
    c.id_impacto,
    it.nombre AS impacto_nombre,
    c.id_urgencia,
    ut.nombre AS urgencia_nombre,
    c.id_prioridad,
    pt.nombre AS prioridad_nombre,
    c.id_estado,
    CASE c.id_estado
      WHEN 1 THEN 'Registrado'
      WHEN 2 THEN 'Evaluación CAB'
      WHEN 3 THEN 'Aprobado'
      WHEN 4 THEN 'En Planificación'
      WHEN 5 THEN 'En Ejecución'
      WHEN 6 THEN 'Exitoso'
      WHEN 7 THEN 'Fallido'
      WHEN 8 THEN 'Cancelado'
      ELSE 'Desconocido'
    END AS estado_nombre,
    c.justificacion,
    c.plan_implementacion,
    c.plan_reversion,
    c.plan_pruebas,
    c.ventana_inicio,
    c.ventana_fin,
    c.id_ci_afectado,
    ci.codigo_ci,
    ci.nombre AS ci_nombre,
    c.id_problema_origen,
    p.codigo_problema,
    c.id_incidente_origen,
    t.codigo_ticket AS incidente_codigo,
    c.id_solicitud_origen,
    sol.codigo_ticket AS solicitud_codigo,
    sol.titulo AS solicitud_titulo,
    c.id_usuario_solicitante,
    CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre,
    us.correo_electronico AS solicitante_email,
    c.id_usuario_responsable,
    CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable_nombre,
    c.resultado_pir,
    c.incidentes_inducidos,
    c.campos_adicionales,
    c.fecha_creacion
  FROM cambio c
  LEFT JOIN impacto_ticket it ON c.id_impacto = it.id_impacto
  LEFT JOIN urgencia_ticket ut ON c.id_urgencia = ut.id_urgencia
  LEFT JOIN prioridad_ticket pt ON c.id_prioridad = pt.id_prioridad
  LEFT JOIN elemento_configuracion ci ON c.id_ci_afectado = ci.id_ci
  LEFT JOIN problema p ON c.id_problema_origen = p.id_problema
  LEFT JOIN ticket t ON c.id_incidente_origen = t.id_ticket
  LEFT JOIN ticket sol ON c.id_solicitud_origen = sol.id_ticket
  LEFT JOIN usuario us ON c.id_usuario_solicitante = us.id_usuario
  LEFT JOIN usuario ur ON c.id_usuario_responsable = ur.id_usuario
  WHERE c.estado_registro = true
    AND (p_estados::int[] IS NULL OR c.id_estado = ANY(p_estados))
    AND (NOT p_sin_asignar::boolean OR c.id_usuario_responsable IS NULL)
    AND (NOT p_solo_propios::boolean OR c.id_usuario_solicitante = p_id_usuario::int OR c.id_usuario_responsable = p_id_usuario)
    AND (NOT p_solo_su_area::boolean OR EXISTS (
          SELECT 1 FROM usuario ug
           WHERE ug.id_usuario = p_id_usuario AND ug.id_departamento_empresa IS NOT NULL
             AND (c.id_usuario_solicitante IN (SELECT id_usuario FROM usuario WHERE id_departamento_empresa = ug.id_departamento_empresa)
                  OR c.id_incidente_origen IN (SELECT id_ticket FROM ticket WHERE id_departamento_empresa = ug.id_departamento_empresa))))
    AND (NOT p_solo_sus_departamentos::boolean OR c.id_usuario_solicitante IN (
          SELECT u.id_usuario FROM usuario u
           WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_usuario AND d.estado_registro = true)))
    AND (p_tipo_cambio::varchar IS NULL OR c.tipo_cambio = p_tipo_cambio)
    AND (p_id_estado::int IS NULL OR c.id_estado = p_id_estado)
  ORDER BY c.id_cambio DESC;
$$;

CREATE FUNCTION fn_cambio_listar_cambios_para_agenda()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, ventana_inicio TIMESTAMPTZ,
               ventana_fin TIMESTAMPTZ, impacto_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.ventana_inicio, c.ventana_fin,
         it.nombre AS impacto_nombre
  FROM cambio c
  LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
  WHERE c.estado_registro = true AND c.id_estado IN (2, 3)
  ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_cambio_listar_cambios_pendientes(p_id_usuario_solicitante INT)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, estado_nombre TEXT,
               justificacion TEXT, plan_implementacion TEXT, plan_reversion TEXT, ventana_inicio TIMESTAMPTZ,
               ventana_fin TIMESTAMPTZ, fecha_creacion TIMESTAMPTZ, impacto_nombre VARCHAR, impacto_nivel SMALLINT,
               prioridad_nombre VARCHAR, prioridad_nivel SMALLINT, ci_codigo VARCHAR, ci_nombre VARCHAR,
               solicitante_nombre TEXT, es_excepcion BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio,
            CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.justificacion, c.plan_implementacion, c.plan_reversion,
            c.ventana_inicio, c.ventana_fin, c.fecha_creacion,
            it.nombre AS impacto_nombre, it.nivel AS impacto_nivel,
            pt.nombre AS prioridad_nombre, pt.nivel AS prioridad_nivel,
            ci.codigo_ci AS ci_codigo, ci.nombre AS ci_nombre,
            CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre,
            (c.tipo_cambio = 'NORMAL' AND it.nivel = 3) AS es_excepcion
     FROM cambio c
     LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
     LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = c.id_prioridad
     LEFT JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
     LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
     WHERE c.estado_registro = true AND c.id_estado = 2
       AND c.id_usuario_solicitante <> p_id_usuario_solicitante
       AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
                       WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario_solicitante AND ca.estado_registro = true)
     ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_cambio_listar_cambios_sin_asignar()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_estado INT,
               fecha_creacion TIMESTAMPTZ, impacto_nombre VARCHAR, prioridad_nombre VARCHAR, solicitante_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.descripcion, c.tipo_cambio,
         c.id_estado, c.fecha_creacion,
         it.nombre AS impacto_nombre,
         pt.nombre AS prioridad_nombre,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre
  FROM cambio c
  LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
  LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = c.id_prioridad
  LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
  WHERE c.estado_registro = true
    AND c.id_usuario_responsable IS NULL
  ORDER BY c.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_cambio_listar_datos_equipo_trabajo(p_id_usuario_responsable INT, p_id_departamento INT)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_estado INT,
               ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, plan_implementacion TEXT, plan_reversion TEXT,
               codigo_ci VARCHAR, nombre_ci VARCHAR, solicitante TEXT, responsable TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.descripcion, c.tipo_cambio, c.id_estado,
         c.ventana_inicio, c.ventana_fin, c.plan_implementacion, c.plan_reversion,
         ci.codigo_ci, ci.nombre AS nombre_ci,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante,
         CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable
  FROM cambio c
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
  LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
  LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
  WHERE c.estado_registro = true
    AND (
      c.id_usuario_responsable = p_id_usuario_responsable
      OR c.id_usuario_solicitante = p_id_usuario_responsable
      OR (p_id_departamento::int IS NOT NULL AND c.id_usuario_responsable IN (SELECT u2.id_usuario FROM usuario u2 WHERE u2.id_departamento = p_id_departamento))
    )
    AND c.id_estado IN (5, 6, 7)
  ORDER BY c.fecha_creacion DESC
  LIMIT 8;
$$;

CREATE FUNCTION fn_cambio_listar_ejecucion()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, estado_nombre TEXT,
               ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, ventana_excedida BOOLEAN, responsable_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.ventana_inicio, c.ventana_fin,
            (now() > c.ventana_fin) AS ventana_excedida,
            CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable_nombre
     FROM cambio c
     LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
     WHERE c.estado_registro = true AND c.id_estado = 5
     ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_cambio_listar_emergencias()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, justificacion TEXT,
               ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, fecha_creacion TIMESTAMPTZ, impacto_nombre VARCHAR,
               solicitante_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.justificacion,
         c.ventana_inicio, c.ventana_fin, c.fecha_creacion,
         it.nombre AS impacto_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
  FROM cambio c
  LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
  LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
  WHERE c.estado_registro = true AND c.tipo_cambio = 'EMERGENCIA' AND c.id_estado = 2
    AND NOT EXISTS (SELECT 1 FROM ecab_decision e WHERE e.id_cambio = c.id_cambio AND e.estado_registro = true)
  ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_cambio_listar_evaluacion()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR,
               estado_nombre TEXT, justificacion TEXT, fecha_creacion TIMESTAMPTZ, impacto_nombre VARCHAR,
               impacto_nivel SMALLINT, prioridad_nombre VARCHAR, prioridad_nivel SMALLINT, codigo_ci VARCHAR,
               ci_nombre VARCHAR, solicitante_nombre TEXT, evaluador_nombre TEXT, votos INT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.descripcion, c.tipo_cambio,
            CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre, c.justificacion, c.fecha_creacion,
            it.nombre AS impacto_nombre, it.nivel AS impacto_nivel,
            pt.nombre AS prioridad_nombre, pt.nivel AS prioridad_nivel,
            ci.codigo_ci, ci.nombre AS ci_nombre,
            CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre,
            CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS evaluador_nombre,
            (SELECT COUNT(*)::int FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.estado_registro = true) AS votos
     FROM cambio c
     LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
     LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = c.id_prioridad
     LEFT JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
     LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
     LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
     WHERE c.estado_registro = true AND c.id_estado = 1
     ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_cambio_listar_historial_decisiones(p_id_usuario_aprobador INT)
RETURNS TABLE (tipo TEXT, referencia VARCHAR, codigo_cambio VARCHAR, id_cambio INT, tipo_cambio VARCHAR, titulo VARCHAR,
               decision VARCHAR, comentario TEXT, fecha_decision TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT tipo, referencia, codigo_cambio, id_cambio, tipo_cambio, titulo, decision, comentario, fecha_decision FROM (
    SELECT 'RFC' AS tipo, c.codigo_cambio AS referencia, c.codigo_cambio, c.id_cambio, c.tipo_cambio, c.titulo, ca.decision, ca.comentario, ca.fecha_decision
    FROM cambio_aprobacion ca JOIN cambio c ON c.id_cambio = ca.id_cambio
    WHERE ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true
    UNION ALL
    SELECT 'ECAB' AS tipo, c.codigo_cambio AS referencia, c.codigo_cambio, c.id_cambio, c.tipo_cambio, c.titulo, e.decision, e.condiciones AS comentario, e.fecha_decision
    FROM ecab_decision e JOIN cambio c ON c.id_cambio = e.id_cambio
    WHERE e.id_aprobador = p_id_usuario_aprobador AND e.estado_registro = true
    UNION ALL
    SELECT 'MONTO' AS tipo,
           CASE am.tipo WHEN 'BAJA' THEN 'Baja activo #' || am.id_referencia ELSE 'Renovación licencia #' || am.id_referencia END AS referencia,
           NULL AS codigo_cambio, NULL::int AS id_cambio, NULL AS tipo_cambio,
           am.tipo AS titulo, am.decision, am.comentario, am.fecha_decision
    FROM aprobacion_monto am
    WHERE am.id_aprobador = p_id_usuario_aprobador
    UNION ALL
    SELECT 'PROBLEMA' AS tipo, p.codigo_problema AS referencia,
           p.codigo_problema AS codigo_cambio, NULL::int AS id_cambio, NULL AS tipo_cambio,
           p.titulo, pc.decision, pc.comentario, pc.fecha_decision
    FROM problema_cierre_aprobacion pc JOIN problema p ON p.id_problema = pc.id_problema
    WHERE pc.id_aprobador = p_id_usuario_aprobador
  ) d
  ORDER BY fecha_decision DESC;
$$;

CREATE FUNCTION fn_cambio_listar_panel_gestion()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, estado_nombre TEXT, ventana_inicio TIMESTAMPTZ,
               ventana_fin TIMESTAMPTZ, tipo_cambio VARCHAR, responsable_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.ventana_inicio, c.ventana_fin, c.tipo_cambio,
            CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable_nombre
     FROM cambio c
     LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_responsable
     WHERE c.estado_registro = true AND c.id_estado IN (3, 4, 5) AND c.ventana_inicio >= now()
     ORDER BY c.ventana_inicio ASC LIMIT 8;
$$;

CREATE FUNCTION fn_cambio_listar_pir()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, estado_nombre TEXT,
               resultado_pir TEXT, incidentes_inducidos INT, fecha_modificacion TIMESTAMPTZ, fecha_creacion TIMESTAMPTZ,
               dias_desde_cierre NUMERIC, responsable_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.resultado_pir, c.incidentes_inducidos, c.fecha_modificacion, c.fecha_creacion,
            EXTRACT(EPOCH FROM (now() - COALESCE(c.fecha_modificacion, c.fecha_creacion))) / 86400 AS dias_desde_cierre,
            CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable_nombre
     FROM cambio c
     LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
     WHERE c.estado_registro = true AND c.id_estado IN (6, 7)
     ORDER BY c.fecha_modificacion DESC NULLS LAST;
$$;

CREATE FUNCTION fn_cambio_listar_programacion()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, estado_nombre TEXT,
               ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, fecha_creacion TIMESTAMPTZ, codigo_ci VARCHAR,
               ci_nombre VARCHAR, responsable_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, CASE c.id_estado
  WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
  WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' WHEN 6 THEN 'Exitoso'
  WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' ELSE 'Desconocido' END AS estado_nombre,
            c.ventana_inicio, c.ventana_fin, c.fecha_creacion,
            ci.codigo_ci, ci.nombre AS ci_nombre,
            CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable_nombre
     FROM cambio c
     LEFT JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
     LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
     WHERE c.estado_registro = true AND c.id_estado IN (3, 4)
     ORDER BY c.ventana_inicio ASC NULLS LAST, c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_cambio_listar_programacion_validar(p_id_cambio INT, p_ventana_inicio TIMESTAMPTZ, p_inicio TIMESTAMPTZ)
RETURNS TABLE (codigo_cambio VARCHAR, titulo VARCHAR, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, mismo_ci BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT c.codigo_cambio, c.titulo, c.ventana_inicio, c.ventana_fin,
         (c.id_ci_afectado IS NOT NULL AND c.id_ci_afectado = x.id_ci_afectado) AS mismo_ci
  FROM cambio c
  JOIN cambio x ON x.id_cambio = p_id_cambio
  WHERE c.id_cambio <> p_id_cambio AND c.estado_registro = true AND c.id_estado IN (3, 4, 5)
    AND c.ventana_inicio IS NOT NULL AND c.ventana_fin IS NOT NULL
    AND c.ventana_inicio < p_ventana_inicio AND p_inicio < c.ventana_fin;
$$;

CREATE FUNCTION fn_cambio_listar_reportes_cambios()
RETURNS TABLE (tipo_cambio VARCHAR, total INT, exitosos INT, fallidos INT)
LANGUAGE sql STABLE AS $$
  SELECT tipo_cambio, COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE id_estado = 6)::int AS exitosos,
         COUNT(*) FILTER (WHERE id_estado = 7)::int AS fallidos
  FROM cambio WHERE estado_registro = true
  GROUP BY tipo_cambio ORDER BY total DESC;
$$;

CREATE FUNCTION fn_cambio_listar_todos_los_equipos_trabajo()
RETURNS TABLE (id_departamento INT, total INT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_departamento, COUNT(c.id_cambio)::int AS total
  FROM cambio c
  JOIN usuario u ON u.id_usuario = c.id_usuario_responsable
  WHERE c.estado_registro = true AND c.id_estado IN (2, 3, 4)
  GROUP BY u.id_departamento;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_listar_modelos()
RETURNS TABLE (id_modelo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, estado VARCHAR, version_modelo INT,
               riesgo_fijo VARCHAR, autorizacion_automatica BOOLEAN, veces_usado INT, veces_exitoso INT, veces_fallido INT,
               umbral_tasa_fallo_pct NUMERIC, umbral_fallos_consecutivos INT, ultimo_uso TIMESTAMPTZ,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_modelo, codigo, nombre, descripcion, estado, version_modelo,
         riesgo_fijo, autorizacion_automatica, veces_usado, veces_exitoso, veces_fallido,
         umbral_tasa_fallo_pct, umbral_fallos_consecutivos, ultimo_uso, fecha_creacion
  FROM cambio_modelo_estandar
  ORDER BY nombre;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_listar_modelos_cambio()
RETURNS TABLE (id_modelo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, estado VARCHAR, version_modelo INT,
               riesgo_fijo VARCHAR, autorizacion_automatica BOOLEAN, veces_usado INT, veces_exitoso INT, veces_fallido INT,
               ultimo_uso TIMESTAMPTZ, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_modelo, codigo, nombre, descripcion, estado, version_modelo,
         riesgo_fijo, autorizacion_automatica, veces_usado, veces_exitoso, veces_fallido,
         ultimo_uso, fecha_creacion
  FROM cambio_modelo_estandar
  WHERE estado <> 'ARCHIVADO'
  ORDER BY nombre;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_listar_modelos_estandar(p_solo_aprobados BOOLEAN, p_estado VARCHAR, p_categoria_id INT, p_nombre VARCHAR)
RETURNS TABLE (id_modelo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, categoria_id INT, estado VARCHAR,
               version_modelo INT, propietario_id INT, vigencia_desde DATE, vigencia_hasta DATE, servicios_aplicables JSONB,
               clases_ci_aplicables JSONB, entornos_permitidos JSONB, riesgo_fijo VARCHAR, autorizacion_automatica BOOLEAN,
               etapa_minima_id VARCHAR, lista_elegibilidad JSONB, contenido_prellenado JSONB, campos_bloqueados JSONB,
               ventanas_permitidas JSONB, anticipacion_horas INT, limite_frecuencia_ci INT, paquete_tareas JSONB,
               lista_verificacion JSONB, control_calidad_activo BOOLEAN, umbral_tasa_fallo_pct NUMERIC,
               umbral_fallos_consecutivos INT, dias_observacion_calidad INT, revision_periodica_meses INT,
               fecha_ultima_revision TIMESTAMPTZ, veces_usado INT, veces_exitoso INT, veces_fallido INT,
               incidentes_asociados INT, ultimo_uso TIMESTAMPTZ, usuario_creacion INT, fecha_creacion TIMESTAMPTZ,
               usuario_modificacion INT, fecha_modificacion TIMESTAMPTZ, categoria_nombre VARCHAR, propietario_nombre TEXT,
               creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT m.id_modelo, m.codigo, m.nombre, m.descripcion, m.categoria_id, m.estado, m.version_modelo,
       m.propietario_id, m.vigencia_desde, m.vigencia_hasta, m.servicios_aplicables, m.clases_ci_aplicables,
       m.entornos_permitidos, m.riesgo_fijo, m.autorizacion_automatica, m.etapa_minima_id,
       m.lista_elegibilidad, m.contenido_prellenado, m.campos_bloqueados, m.ventanas_permitidas,
       m.anticipacion_horas, m.limite_frecuencia_ci, m.paquete_tareas, m.lista_verificacion,
       m.control_calidad_activo, m.umbral_tasa_fallo_pct, m.umbral_fallos_consecutivos,
       m.dias_observacion_calidad, m.revision_periodica_meses, m.fecha_ultima_revision, m.veces_usado,
       m.veces_exitoso, m.veces_fallido, m.incidentes_asociados, m.ultimo_uso, m.usuario_creacion,
       m.fecha_creacion, m.usuario_modificacion, m.fecha_modificacion,
         c.nombre as categoria_nombre,
         TRIM(CONCAT(u_prop.nombres, ' ', u_prop.apellido_paterno)) as propietario_nombre,
         TRIM(CONCAT(u_crea.nombres, ' ', u_crea.apellido_paterno)) as creador_nombre
  FROM cambio_modelo_estandar m
  LEFT JOIN cambio_catalogo_elemento c ON m.categoria_id = c.id_elemento
  LEFT JOIN usuario u_prop ON m.propietario_id = u_prop.id_usuario
  LEFT JOIN usuario u_crea ON m.usuario_creacion = u_crea.id_usuario
  WHERE (NOT p_solo_aprobados::boolean OR (m.estado = 'APROBADO' AND (m.vigencia_hasta IS NULL OR m.vigencia_hasta >= CURRENT_DATE)))
    AND (p_estado::varchar IS NULL OR m.estado = p_estado)
    AND (p_categoria_id::int IS NULL OR m.categoria_id = p_categoria_id)
    AND (p_nombre::varchar IS NULL OR m.nombre ILIKE p_nombre OR m.codigo ILIKE p_nombre OR m.descripcion ILIKE p_nombre)
  ORDER BY m.id_modelo DESC;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_obtener_cambio_crear(p_id_modelo INT)
RETURNS SETOF cambio_modelo_estandar
LANGUAGE sql STABLE AS $$
  SELECT * FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_obtener_modelo_estandar_crear(p_codigo TEXT)
RETURNS TABLE (id_modelo INT)
LANGUAGE sql STABLE AS $$
  SELECT id_modelo FROM cambio_modelo_estandar WHERE codigo = p_codigo;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar(p_id_modelo INT)
RETURNS TABLE (id_modelo INT, veces_usado INT, codigo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_modelo, veces_usado, codigo FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;
$$;

CREATE FUNCTION fn_cambio_modelo_estandar_obtener_modelos_estandar(p_id_modelo INT)
RETURNS TABLE (id_modelo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, categoria_id INT, estado VARCHAR,
               version_modelo INT, propietario_id INT, vigencia_desde DATE, vigencia_hasta DATE, servicios_aplicables JSONB,
               clases_ci_aplicables JSONB, entornos_permitidos JSONB, riesgo_fijo VARCHAR, autorizacion_automatica BOOLEAN,
               etapa_minima_id VARCHAR, lista_elegibilidad JSONB, contenido_prellenado JSONB, campos_bloqueados JSONB,
               ventanas_permitidas JSONB, anticipacion_horas INT, limite_frecuencia_ci INT, paquete_tareas JSONB,
               lista_verificacion JSONB, control_calidad_activo BOOLEAN, umbral_tasa_fallo_pct NUMERIC,
               umbral_fallos_consecutivos INT, dias_observacion_calidad INT, revision_periodica_meses INT,
               fecha_ultima_revision TIMESTAMPTZ, veces_usado INT, veces_exitoso INT, veces_fallido INT,
               incidentes_asociados INT, ultimo_uso TIMESTAMPTZ, usuario_creacion INT, fecha_creacion TIMESTAMPTZ,
               usuario_modificacion INT, fecha_modificacion TIMESTAMPTZ, categoria_nombre VARCHAR, propietario_nombre TEXT,
               creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT m.id_modelo, m.codigo, m.nombre, m.descripcion, m.categoria_id, m.estado, m.version_modelo,
     m.propietario_id, m.vigencia_desde, m.vigencia_hasta, m.servicios_aplicables, m.clases_ci_aplicables,
     m.entornos_permitidos, m.riesgo_fijo, m.autorizacion_automatica, m.etapa_minima_id,
     m.lista_elegibilidad, m.contenido_prellenado, m.campos_bloqueados, m.ventanas_permitidas,
     m.anticipacion_horas, m.limite_frecuencia_ci, m.paquete_tareas, m.lista_verificacion,
     m.control_calidad_activo, m.umbral_tasa_fallo_pct, m.umbral_fallos_consecutivos,
     m.dias_observacion_calidad, m.revision_periodica_meses, m.fecha_ultima_revision, m.veces_usado,
     m.veces_exitoso, m.veces_fallido, m.incidentes_asociados, m.ultimo_uso, m.usuario_creacion,
     m.fecha_creacion, m.usuario_modificacion, m.fecha_modificacion,
         c.nombre as categoria_nombre,
         TRIM(CONCAT(u_prop.nombres, ' ', u_prop.apellido_paterno)) as propietario_nombre,
         TRIM(CONCAT(u_crea.nombres, ' ', u_crea.apellido_paterno)) as creador_nombre
  FROM cambio_modelo_estandar m
  LEFT JOIN cambio_catalogo_elemento c ON m.categoria_id = c.id_elemento
  LEFT JOIN usuario u_prop ON m.propietario_id = u_prop.id_usuario
  LEFT JOIN usuario u_crea ON m.usuario_creacion = u_crea.id_usuario
  WHERE m.id_modelo = p_id_modelo;
$$;

CREATE FUNCTION fn_cambio_obtener_cambio_actualizar(p_id_cambio INT)
RETURNS TABLE (id_cambio INT, id_usuario_solicitante INT, id_usuario_responsable INT, id_estado INT, codigo_cambio VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_cambio, id_usuario_solicitante, id_usuario_responsable, id_estado, codigo_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_cambio_crear(p_id_ci_afectado INT, p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo
  FROM cambio c
  WHERE c.estado_registro = true
    AND c.id_ci_afectado = p_id_ci_afectado
    AND c.id_estado IN (3, 4, 5)
    AND c.ventana_inicio < p_ventana_inicio
    AND c.ventana_fin > p_ventana_fin
  LIMIT 1;
$$;

CREATE FUNCTION fn_cambio_obtener_datos_equipo_trabajo(p_id_usuario_responsable INT, p_id_departamento INT)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_estado INT,
               ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, plan_implementacion TEXT, plan_reversion TEXT,
               codigo_ci VARCHAR, nombre_ci VARCHAR, solicitante TEXT, responsable TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.descripcion, c.tipo_cambio, c.id_estado,
         c.ventana_inicio, c.ventana_fin, c.plan_implementacion, c.plan_reversion,
         ci.codigo_ci, ci.nombre AS nombre_ci,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante,
         CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable
  FROM cambio c
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
  LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
  LEFT JOIN usuario ur ON ur.id_usuario = c.id_usuario_responsable
  WHERE c.estado_registro = true
    AND (
      c.id_usuario_responsable = p_id_usuario_responsable
      OR c.id_usuario_solicitante = p_id_usuario_responsable
      OR (p_id_departamento::int IS NOT NULL AND c.id_usuario_responsable IN (SELECT u2.id_usuario FROM usuario u2 WHERE u2.id_departamento = p_id_departamento))
    )
    AND c.id_estado IN (2, 3, 4)
  ORDER BY c.id_estado DESC, c.fecha_creacion DESC
  LIMIT 1;
$$;

CREATE FUNCTION fn_cambio_obtener_detalle_cambio(p_id_cambio INT)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, descripcion TEXT, tipo_cambio VARCHAR, id_impacto INT,
               impacto_nombre VARCHAR, id_urgencia INT, urgencia_nombre VARCHAR, id_prioridad INT, prioridad_nombre VARCHAR,
               id_estado INT, estado_nombre TEXT, justificacion TEXT, plan_implementacion TEXT, plan_reversion TEXT,
               plan_pruebas TEXT, ventana_inicio TIMESTAMPTZ, ventana_fin TIMESTAMPTZ, id_ci_afectado INT, codigo_ci VARCHAR,
               ci_nombre VARCHAR, id_problema_origen INT, codigo_problema VARCHAR, id_incidente_origen INT,
               incidente_codigo VARCHAR, id_solicitud_origen INT, solicitud_codigo VARCHAR, solicitud_titulo VARCHAR,
               id_usuario_solicitante INT, solicitante_nombre TEXT, solicitante_email VARCHAR, id_usuario_responsable INT,
               responsable_nombre TEXT, resultado_pir TEXT, incidentes_inducidos INT, campos_adicionales JSONB,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT
    c.id_cambio,
    c.codigo_cambio,
    c.titulo,
    c.descripcion,
    c.tipo_cambio,
    c.id_impacto,
    it.nombre AS impacto_nombre,
    c.id_urgencia,
    ut.nombre AS urgencia_nombre,
    c.id_prioridad,
    pt.nombre AS prioridad_nombre,
    c.id_estado,
    CASE c.id_estado
      WHEN 1 THEN 'Registrado'
      WHEN 2 THEN 'Evaluación CAB'
      WHEN 3 THEN 'Aprobado'
      WHEN 4 THEN 'En Planificación'
      WHEN 5 THEN 'En Ejecución'
      WHEN 6 THEN 'Exitoso'
      WHEN 7 THEN 'Fallido'
      WHEN 8 THEN 'Cancelado'
      ELSE 'Desconocido'
    END AS estado_nombre,
    c.justificacion,
    c.plan_implementacion,
    c.plan_reversion,
    c.plan_pruebas,
    c.ventana_inicio,
    c.ventana_fin,
    c.id_ci_afectado,
    ci.codigo_ci,
    ci.nombre AS ci_nombre,
    c.id_problema_origen,
    p.codigo_problema,
    c.id_incidente_origen,
    t.codigo_ticket AS incidente_codigo,
    c.id_solicitud_origen,
    sol.codigo_ticket AS solicitud_codigo,
    sol.titulo AS solicitud_titulo,
    c.id_usuario_solicitante,
    CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre,
    us.correo_electronico AS solicitante_email,
    c.id_usuario_responsable,
    CONCAT(ur.nombres, ' ', ur.apellido_paterno) AS responsable_nombre,
    c.resultado_pir,
    c.incidentes_inducidos,
    c.campos_adicionales,
    c.fecha_creacion
  FROM cambio c
  LEFT JOIN impacto_ticket it ON c.id_impacto = it.id_impacto
  LEFT JOIN urgencia_ticket ut ON c.id_urgencia = ut.id_urgencia
  LEFT JOIN prioridad_ticket pt ON c.id_prioridad = pt.id_prioridad
  LEFT JOIN elemento_configuracion ci ON c.id_ci_afectado = ci.id_ci
  LEFT JOIN problema p ON c.id_problema_origen = p.id_problema
  LEFT JOIN ticket t ON c.id_incidente_origen = t.id_ticket
  LEFT JOIN ticket sol ON c.id_solicitud_origen = sol.id_ticket
  LEFT JOIN usuario us ON c.id_usuario_solicitante = us.id_usuario
  LEFT JOIN usuario ur ON c.id_usuario_responsable = ur.id_usuario
  WHERE c.id_cambio = p_id_cambio AND c.estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_emergencia_resolver(p_id_cambio INT)
RETURNS TABLE (id_estado INT, tipo_cambio VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_estado, tipo_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_evaluador_asignar(p_id_cambio INT)
RETURNS TABLE (id_estado INT)
LANGUAGE sql STABLE AS $$
  SELECT id_estado FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_excepcion_crear(p_id_cambio INT)
RETURNS TABLE (id_cambio INT)
LANGUAGE sql STABLE AS $$
  SELECT id_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_extender_ventana(p_id_cambio INT)
RETURNS TABLE (codigo_cambio VARCHAR, id_estado INT)
LANGUAGE sql STABLE AS $$
  SELECT codigo_cambio, id_estado FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_recordatorio_registrar(p_id_cambio INT)
RETURNS TABLE (codigo_cambio VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT codigo_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_reportes_cambios()
RETURNS TABLE (total INT, exitosos INT, fallidos INT, emergencias INT, incidentes_inducidos INT, horas_ciclo_promedio NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*)::int AS total,
    COUNT(*) FILTER (WHERE id_estado = 6)::int AS exitosos,
    COUNT(*) FILTER (WHERE id_estado = 7)::int AS fallidos,
    COUNT(*) FILTER (WHERE tipo_cambio = 'EMERGENCIA')::int AS emergencias,
    COALESCE(SUM(incidentes_inducidos), 0)::int AS incidentes_inducidos,
    ROUND(AVG(EXTRACT(EPOCH FROM (COALESCE(fecha_modificacion, fecha_creacion) - fecha_creacion)) / 3600)::numeric, 1) AS horas_ciclo_promedio
  FROM cambio WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_obtener_reprogramar_cambio(p_id_cambio INT, p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ)
RETURNS TABLE (codigo_cambio VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT o.codigo_cambio
   FROM cambio c JOIN cambio o ON o.id_ci_afectado = c.id_ci_afectado AND o.id_cambio <> c.id_cambio
  WHERE c.id_cambio = p_id_cambio AND o.estado_registro = true AND o.id_estado IN (3, 4, 5)
    AND o.ventana_inicio < p_ventana_inicio AND o.ventana_fin > p_ventana_fin
  LIMIT 1;
$$;

CREATE FUNCTION fn_cambio_obtener_voto_cab_registrar(p_id_cambio INT)
RETURNS TABLE (id_estado INT, id_usuario_solicitante INT, id_usuario_responsable INT)
LANGUAGE sql STABLE AS $$
  SELECT id_estado, id_usuario_solicitante, id_usuario_responsable FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$$;

CREATE FUNCTION fn_cambio_reporte_ventanas()
RETURNS TABLE (cerrados_con_ventana INT, dentro_de_ventana INT)
LANGUAGE sql STABLE AS $$
  SELECT
    COUNT(*) FILTER (WHERE id_estado = 6 AND ventana_inicio IS NOT NULL AND ventana_fin IS NOT NULL)::int AS cerrados_con_ventana,
    COUNT(*) FILTER (WHERE id_estado = 6 AND ventana_inicio IS NOT NULL AND ventana_fin IS NOT NULL
                           AND COALESCE(fecha_modificacion, fecha_creacion) <= ventana_fin)::int AS dentro_de_ventana
  FROM cambio WHERE estado_registro = true;
$$;

CREATE FUNCTION fn_campo_personalizado_listar_campos_personalizados_cambio()
RETURNS TABLE (id_campo INT, entidad VARCHAR, codigo VARCHAR, etiqueta VARCHAR, descripcion TEXT, tipo VARCHAR,
               activo BOOLEAN, propiedades JSONB, formularios_visibles JSONB, pestana_vista VARCHAR, seccion VARCHAR,
               obligatorio VARCHAR, reglas_condicionales JSONB, orden INT, veces_usado INT, usuario_creacion INT,
               fecha_creacion TIMESTAMPTZ, creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_campo, c.entidad, c.codigo, c.etiqueta, c.descripcion, c.tipo, c.activo, c.propiedades,
      c.formularios_visibles, c.pestana_vista, c.seccion, c.obligatorio, c.reglas_condicionales, c.orden,
      c.veces_usado, c.usuario_creacion, c.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM campo_personalizado c
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.entidad = 'cambio'
  ORDER BY c.orden, c.id_campo;
$$;

CREATE FUNCTION fn_campo_personalizado_obtener_campo_personalizado_cambio(p_codigo TEXT)
RETURNS TABLE (id_campo INT)
LANGUAGE sql STABLE AS $$
  SELECT id_campo FROM campo_personalizado WHERE entidad = 'cambio' AND codigo = p_codigo;
$$;

CREATE FUNCTION fn_campo_personalizado_usos_en_cambios(p_id_campo INT)
RETURNS TABLE (id_campo INT, veces_usado INT)
LANGUAGE sql STABLE AS $$
  SELECT id_campo, veces_usado FROM campo_personalizado WHERE id_campo = p_id_campo AND entidad = 'cambio';
$$;

CREATE FUNCTION fn_configuracion_limite_campos()
RETURNS TABLE (valor JSONB)
LANGUAGE sql STABLE AS $$
  SELECT valor FROM configuracion_sistema WHERE clave = 'limite_campos_personalizados_cambio';
$$;

CREATE FUNCTION fn_configuracion_rfc_obtener_cambio_crear()
RETURNS TABLE (perfiles_solicitantes SMALLINT[], tipos_rfc TEXT[], exige_ci BOOLEAN, exige_plan_pruebas BOOLEAN,
               permite_emergencia BOOLEAN, campos_personalizados JSONB, exige_reversion BOOLEAN,
               duracion_maxima_horas SMALLINT)
LANGUAGE sql STABLE AS $$
  SELECT perfiles_solicitantes,tipos_rfc,exige_ci,exige_plan_pruebas,permite_emergencia,campos_personalizados,exige_reversion,duracion_maxima_horas FROM configuracion_rfc WHERE id_configuracion=1;
$$;

CREATE FUNCTION fn_configuracion_rfc_obtener_detectar_conflictos()
RETURNS TABLE (duracion_maxima_horas SMALLINT)
LANGUAGE sql STABLE AS $$
  SELECT duracion_maxima_horas FROM configuracion_rfc ORDER BY id_configuracion DESC LIMIT 1;
$$;

CREATE FUNCTION fn_departamento_empresa_listar_configuracion_flujo()
RETURNS TABLE (id_departamento INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento_empresa as id_departamento, nombre
  FROM departamento_empresa
  WHERE estado_registro = true
  ORDER BY nombre;
$$;

CREATE FUNCTION fn_departamento_listar_todos_los_equipos_trabajo()
RETURNS TABLE (id_departamento INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, supervisor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion,
         CONCAT(s.nombres, ' ', s.apellido_paterno) AS supervisor_nombre
  FROM departamento_ti d
  LEFT JOIN usuario s ON s.id_usuario = d.id_supervisor
  WHERE d.estado_registro = true
  ORDER BY d.nombre ASC;
$$;

CREATE FUNCTION fn_ecab_decision_listar()
RETURNS TABLE (id_ecab INT, id_cambio INT, decision VARCHAR, condiciones TEXT, plazo_horas INT, revision_retroactiva BOOLEAN,
               fecha_decision TIMESTAMPTZ, codigo_cambio VARCHAR, titulo VARCHAR, aprobador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT e.id_ecab, e.id_cambio, e.decision, e.condiciones, e.plazo_horas, e.revision_retroactiva, e.fecha_decision,
         c.codigo_cambio, c.titulo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
  FROM ecab_decision e
  JOIN cambio c ON c.id_cambio = e.id_cambio
  LEFT JOIN usuario u ON u.id_usuario = e.id_aprobador
  WHERE e.estado_registro = true
  ORDER BY e.fecha_decision DESC LIMIT 20;
$$;

CREATE FUNCTION fn_edicion_vigente(p_recurso TEXT)
RETURNS TABLE (id_usuario INT, nombres TEXT, fecha_bloqueo TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT b.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombres, b.fecha_bloqueo
  FROM bloqueo_edicion_concurrente b
  JOIN usuario u ON u.id_usuario = b.id_usuario
  WHERE b.recurso = p_recurso AND b.fecha_expiracion > NOW();
$$;

CREATE FUNCTION fn_elemento_configuracion_listar_configuracion()
RETURNS TABLE (id_ci INT, codigo_ci VARCHAR, nombre VARCHAR, criticidad VARCHAR, ambiente VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, criticidad, ambiente
  FROM elemento_configuracion
  WHERE estado_registro = true
  ORDER BY nombre;
$$;

CREATE FUNCTION fn_elemento_configuracion_obtener_cambio_crear(p_id_ci INT)
RETURNS TABLE (id_ci INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, nombre FROM elemento_configuracion WHERE id_ci = p_id_ci AND estado_registro = true;
$$;

CREATE FUNCTION fn_periodos_congelamiento_listar_congelamiento_csv_exportar()
RETURNS TABLE (nombre VARCHAR, motivo VARCHAR, fecha_inicio TIMESTAMPTZ, fecha_fin TIMESTAMPTZ, recurrente_anual BOOLEAN,
               alcance_tipo VARCHAR, severidad VARCHAR, dias_aviso_anticipado INT, color VARCHAR, activo BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT nombre, motivo, fecha_inicio, fecha_fin, recurrente_anual, alcance_tipo, severidad, dias_aviso_anticipado, color, activo
  FROM periodos_congelamiento
  ORDER BY fecha_inicio ASC;
$$;

CREATE FUNCTION fn_periodos_congelamiento_listar_programacion_validar(p_fecha_inicio TIMESTAMPTZ, p_inicio TIMESTAMPTZ)
RETURNS TABLE (nombre VARCHAR, severidad VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT nombre, severidad FROM periodos_congelamiento
  WHERE activo = true AND fecha_inicio < p_fecha_inicio AND p_inicio < fecha_fin;
$$;

CREATE FUNCTION fn_problema_contar_panel_aprobador()
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM problema p
  LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
  LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.estado_registro = true AND (it.nivel = 3 OR pt.nivel = 1)
    AND NOT EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc WHERE pc.id_problema = p.id_problema);
$$;

CREATE FUNCTION fn_servicio_catalogo_listar_configuracion_notificaciones()
RETURNS TABLE (id_servicio INT, nombre VARCHAR, es_critico BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT id_servicio, nombre, es_critico
  FROM servicio_catalogo
  WHERE estado_registro = true
  ORDER BY nombre;
$$;

CREATE FUNCTION fn_servicio_catalogo_obtener(p_id_servicio INT)
RETURNS TABLE (id_servicio INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_servicio, nombre FROM servicio_catalogo WHERE id_servicio = p_id_servicio AND estado_registro = true;
$$;

CREATE FUNCTION fn_solicitud_baja_activo_contar_panel_aprobador(p_umbral_monto NUMERIC)
RETURNS TABLE (c INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS c FROM solicitud_baja_activo s
  JOIN activo a ON a.id_activo = s.id_activo
  WHERE s.estado_registro = true AND s.estado = 'PENDIENTE' AND COALESCE(a.costo_compra, 0) >= p_umbral_monto;
$$;

CREATE FUNCTION fn_ticket_listar_incidentes_para_relacion()
RETURNS TABLE (id_ticket INT, codigo_ticket VARCHAR, titulo VARCHAR, id_prioridad INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_prioridad, t.fecha_creacion
  FROM ticket t
  JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'INCIDENTE'
  WHERE t.estado_registro = true
  ORDER BY t.id_ticket DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_ticket_listar_solicitudes_para_relacion()
RETURNS TABLE (id_ticket INT, codigo_ticket VARCHAR, titulo VARCHAR, id_prioridad INT)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_prioridad
  FROM ticket t
  JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'SOLICITUD'
  WHERE t.estado_registro = true AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
   AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
  ORDER BY t.id_ticket DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_ticket_obtener_solicitud_origen_validar(p_id_ticket INT)
RETURNS TABLE (es_solicitud BOOLEAN, en_atencion BOOLEAN, espera BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT (tt.codigo = 'SOLICITUD') AS es_solicitud,
         (t.id_estado IN (1, 2, 3, 4)) AS en_atencion,
         EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
  AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')) AS espera
  FROM ticket t JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
  WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$$;

CREATE FUNCTION fn_usuario_listar_aprobadores_emergencia()
RETURNS TABLE (id_usuario INT, nombre_completo TEXT, correo_electronico VARCHAR, perfil_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT DISTINCT u.id_usuario, TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) as nombre_completo, u.correo_electronico, p.nombre as perfil_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON u.id_usuario = up.id_usuario
  JOIN perfiles p ON up.id_perfil = p.id_perfil
  WHERE u.estado_registro = true
    AND up.estado_registro = true
    AND up.id_perfil IN (1, 4, 7, 8)
  ORDER BY nombre_completo ASC;
$$;

CREATE FUNCTION fn_usuario_listar_configuracion_flujo_evaluacion()
RETURNS TABLE (id_usuario INT, nombre_completo TEXT, correo_electronico VARCHAR, perfil VARCHAR, id_perfil INT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico,
         p.nombre as perfil, p.id_perfil
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres, u.apellido_paterno;
$$;

CREATE FUNCTION fn_usuario_listar_datos_equipo_trabajo(p_id_departamento INT)
RETURNS TABLE (id_usuario INT, nombre_completo TEXT, correo VARCHAR, cargo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre_completo,
         u.correo_electronico AS correo,
         COALESCE((
           SELECT p.nombre FROM usuario_perfiles up
           JOIN perfiles p ON p.id_perfil = up.id_perfil
           WHERE up.id_usuario = u.id_usuario AND up.estado_registro = true
           LIMIT 1
         ), 'Especialista Técnico') AS cargo
  FROM usuario u
  WHERE u.id_departamento = p_id_departamento AND u.estado_registro = true
  ORDER BY u.nombres ASC;
$$;

CREATE FUNCTION fn_usuario_listar_evaluadores()
RETURNS TABLE (id_usuario INT, nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 8)
  ORDER BY u.apellido_paterno, u.nombres;
$$;

CREATE FUNCTION fn_usuario_listar_tecnicos_disponibles()
RETURNS TABLE (id_usuario INT, nombre TEXT, correo VARCHAR, id_departamento INT, departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo, u.id_departamento, d.nombre AS departamento_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 4, 8)
  ORDER BY u.nombres;
$$;

CREATE FUNCTION fn_usuario_listar_todos_los_equipos_trabajo()
RETURNS TABLE (id_usuario INT, id_departamento INT, nombre TEXT, correo VARCHAR, cargo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.id_departamento,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo,
         COALESCE(p.nombre, 'Técnico') AS cargo
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres;
$$;

CREATE FUNCTION fn_usuario_obtener_cambio_crear(p_id_usuario INT)
RETURNS TABLE (id_usuario INT, nombre_completo TEXT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) as nombre_completo
  FROM usuario u
  JOIN usuario_perfiles up ON u.id_usuario = up.id_usuario
  WHERE u.id_usuario = p_id_usuario AND u.estado_registro = true AND up.estado_registro = true AND up.id_perfil IN (1, 4, 7, 8)
  LIMIT 1;
$$;

CREATE FUNCTION fn_usuario_obtener_datos_equipo_trabajo(p_id_usuario INT)
RETURNS TABLE (id_departamento INT, depto_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_departamento, COALESCE(d.nombre, 'Equipo Técnico de Soporte') AS depto_nombre
  FROM usuario u
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_usuario_perfiles_contar()
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(DISTINCT up.id_usuario)::int AS total
   FROM usuario_perfiles up JOIN usuario u ON u.id_usuario = up.id_usuario
  WHERE up.id_perfil = 7 AND up.estado_registro = true AND u.estado_registro = true;
$$;

CREATE FUNCTION fn_version_borrador_con_autor(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, modulo VARCHAR, pantalla VARCHAR, pestana VARCHAR, numero_version INT, es_publicada BOOLEAN,
               es_borrador BOOLEAN, instantanea JSONB, diferencias JSONB, motivo TEXT, impacto_resumen TEXT,
               id_usuario_creacion INT, fecha_creacion TIMESTAMPTZ, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT v.id_version, v.modulo, v.pantalla, v.pestana, v.numero_version, v.es_publicada, v.es_borrador,
       v.instantanea, v.diferencias, v.motivo, v.impacto_resumen, v.id_usuario_creacion, v.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_borrador = true
  ORDER BY v.id_version DESC
  LIMIT 1;
$$;

CREATE FUNCTION fn_version_borrador_id(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT)
LANGUAGE sql STABLE AS $$
  SELECT id_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$$;

CREATE FUNCTION fn_version_contenido_de_pantalla(p_id_version INT, p_modulo TEXT, p_pantalla TEXT)
RETURNS TABLE (instantanea JSONB, numero_version INT)
LANGUAGE sql STABLE AS $$
  SELECT instantanea, numero_version FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version AND modulo = p_modulo AND pantalla = p_pantalla;
$$;

CREATE FUNCTION fn_version_contenido_y_numero(p_id_version INT)
RETURNS TABLE (instantanea JSONB, numero_version INT)
LANGUAGE sql STABLE AS $$
  SELECT instantanea, numero_version FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$$;

CREATE FUNCTION fn_version_historial_con_autor(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, es_publicada BOOLEAN, es_borrador BOOLEAN, fecha_creacion TIMESTAMPTZ,
               motivo TEXT, impacto_resumen TEXT, id_usuario_creacion INT, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, es_publicada, es_borrador, fecha_creacion, motivo, impacto_resumen, id_usuario_creacion,
         (SELECT CONCAT(nombres, ' ', apellido_paterno) FROM usuario WHERE id_usuario = configuracion_modulo_versiones.id_usuario_creacion) as autor_nombre
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana
  ORDER BY id_version DESC LIMIT 20;
$$;

CREATE FUNCTION fn_version_publicada_con_autor(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, modulo VARCHAR, pantalla VARCHAR, pestana VARCHAR, numero_version INT, es_publicada BOOLEAN,
               es_borrador BOOLEAN, instantanea JSONB, diferencias JSONB, motivo TEXT, impacto_resumen TEXT,
               id_usuario_creacion INT, fecha_creacion TIMESTAMPTZ, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT v.id_version, v.modulo, v.pantalla, v.pestana, v.numero_version, v.es_publicada, v.es_borrador,
       v.instantanea, v.diferencias, v.motivo, v.impacto_resumen, v.id_usuario_creacion, v.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_publicada = true
  ORDER BY v.numero_version DESC
  LIMIT 1;
$$;

CREATE FUNCTION fn_version_ultimo_numero(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (max_version INT)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(MAX(numero_version), 0) as max_version
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true;
$$;

CREATE FUNCTION fn_version_vigente_contenido(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (instantanea JSONB)
LANGUAGE sql STABLE AS $$
  SELECT instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana
  ORDER BY es_borrador DESC, numero_version DESC
  LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- 6. Cambios: escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_cab_reunion_cambiar_estado(p_estado VARCHAR, p_acta TEXT, p_agenda JSONB, p_id_reunion INT, OUT id_reunion INT, OUT estado VARCHAR,
  OUT acta TEXT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cab_reunion
  SET estado = COALESCE(p_estado, estado),
      acta = COALESCE(p_acta, acta),
      agenda = COALESCE(p_agenda::jsonb, agenda)
  WHERE id_reunion = p_id_reunion
  RETURNING id_reunion, estado, acta
  INTO sp_cab_reunion_cambiar_estado.id_reunion, sp_cab_reunion_cambiar_estado.estado,
       sp_cab_reunion_cambiar_estado.acta;
END $$;

CREATE PROCEDURE sp_cab_reunion_crear(p_titulo VARCHAR, p_fecha_reunion TIMESTAMPTZ, p_tipo VARCHAR, p_agenda JSONB, p_id_convocante INT,
  OUT id_reunion INT, OUT titulo VARCHAR, OUT fecha_reunion TIMESTAMPTZ, OUT tipo VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cab_reunion (titulo, fecha_reunion, tipo, agenda, id_convocante)
  VALUES (p_titulo, p_fecha_reunion, p_tipo, p_agenda, p_id_convocante)
  RETURNING id_reunion, titulo, fecha_reunion, tipo, estado
  INTO sp_cab_reunion_crear.id_reunion, sp_cab_reunion_crear.titulo, sp_cab_reunion_crear.fecha_reunion,
       sp_cab_reunion_crear.tipo, sp_cab_reunion_crear.estado;
END $$;

CREATE PROCEDURE sp_calendario_feriados_actualizar(p_fecha_inicio DATE, p_fecha_fin DATE, p_nombre VARCHAR, p_tipo VARCHAR, p_alcance VARCHAR,
  p_recurrente_anual BOOLEAN, p_activo BOOLEAN, p_id INT)
LANGUAGE sql AS $$
  UPDATE calendario_feriados SET
    fecha_inicio = p_fecha_inicio, fecha_fin = p_fecha_fin, nombre = p_nombre, tipo = p_tipo, alcance = p_alcance,
    recurrente_anual = p_recurrente_anual, activo = p_activo, fecha_modificacion = NOW()
  WHERE id = p_id;
$$;

CREATE PROCEDURE sp_calendario_feriados_crear(p_fecha_inicio DATE, p_fecha_fin DATE, p_nombre VARCHAR, p_tipo VARCHAR, p_alcance VARCHAR,
  p_recurrente_anual BOOLEAN, p_activo BOOLEAN)
LANGUAGE sql AS $$
  INSERT INTO calendario_feriados (
    fecha_inicio, fecha_fin, nombre, tipo, alcance, recurrente_anual, activo
  ) VALUES (p_fecha_inicio, p_fecha_fin, p_nombre, p_tipo, p_alcance, p_recurrente_anual, p_activo);
$$;

CREATE PROCEDURE sp_cambio_actualizar_aprobacion_tecnica_resolver(p_normalizada TEXT, p_texto TEXT, p_usuario_modificacion INT, p_id_cambio INT, p_es_administrador BOOLEAN,
  OUT id_cambio INT, OUT codigo_cambio VARCHAR, OUT id_estado INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cambio c
  SET campos_adicionales = COALESCE(c.campos_adicionales, '{}'::jsonb) ||
        jsonb_build_object('aprobacion_tecnica', jsonb_build_object(
          'decision', p_normalizada::text, 'comentario', p_texto::text, 'fecha', now(), 'usuario', p_usuario_modificacion::int)),
      usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE c.id_cambio = p_id_cambio AND c.id_estado = 2 AND c.estado_registro = true
    AND (p_es_administrador::boolean OR c.id_usuario_solicitante IN (
          SELECT u.id_usuario FROM usuario u
           WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d
                                        WHERE d.id_supervisor = p_usuario_modificacion AND d.estado_registro = true)))
  RETURNING c.id_cambio, c.codigo_cambio, c.id_estado
  INTO sp_cambio_actualizar_aprobacion_tecnica_resolver.id_cambio,
       sp_cambio_actualizar_aprobacion_tecnica_resolver.codigo_cambio,
       sp_cambio_actualizar_aprobacion_tecnica_resolver.id_estado;
END $$;

CREATE PROCEDURE sp_cambio_actualizar_cambio_actualizar(p_id_estado INT, p_cambia_resultado_pir BOOLEAN, p_resultado_pir TEXT, p_cambia_incidentes_inducidos BOOLEAN,
  p_incidentes_inducidos INT, p_usuario_modificacion INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio
    SET id_estado = COALESCE(p_id_estado, id_estado),
        resultado_pir = CASE WHEN p_cambia_resultado_pir::boolean THEN p_resultado_pir ELSE resultado_pir END,
        incidentes_inducidos = CASE WHEN p_cambia_incidentes_inducidos::boolean THEN p_incidentes_inducidos ELSE incidentes_inducidos END,
        usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_cambio_programar(p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ, p_id_usuario_responsable INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio
  SET ventana_inicio = p_ventana_inicio, ventana_fin = p_ventana_fin,
      id_usuario_responsable = COALESCE(p_id_usuario_responsable, id_usuario_responsable),
      id_estado = 4, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_evaluador_asignar(p_id_usuario_responsable INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_usuario_responsable = p_id_usuario_responsable, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_excepcion_crear(p_tipo_cambio VARCHAR, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET tipo_cambio = p_tipo_cambio, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_extender_ventana(p_ventana_fin TIMESTAMPTZ, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET ventana_fin = p_ventana_fin, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_pir_registrar(p_resultado_pir TEXT, p_incidentes_inducidos INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET resultado_pir = p_resultado_pir, incidentes_inducidos = p_incidentes_inducidos, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_actualizar_reprogramar_cambio(p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ, p_usuario_modificacion INT, p_id_cambio INT,
  OUT id_cambio INT, OUT codigo_cambio VARCHAR, OUT ventana_inicio TIMESTAMPTZ, OUT ventana_fin TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cambio
  SET ventana_inicio = p_ventana_inicio, ventana_fin = p_ventana_fin,
      usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio AND id_estado IN (3, 4)
  RETURNING id_cambio, codigo_cambio, ventana_inicio, ventana_fin
  INTO sp_cambio_actualizar_reprogramar_cambio.id_cambio, sp_cambio_actualizar_reprogramar_cambio.codigo_cambio,
       sp_cambio_actualizar_reprogramar_cambio.ventana_inicio, sp_cambio_actualizar_reprogramar_cambio.ventana_fin;
END $$;

CREATE PROCEDURE sp_cambio_actualizar_responsable_cambio_asignar(p_id_usuario_responsable INT, p_id_cambio INT, OUT id_cambio INT, OUT codigo_cambio VARCHAR,
  OUT id_usuario_responsable INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cambio
  SET id_usuario_responsable = p_id_usuario_responsable,
      fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio AND estado_registro = true
  RETURNING id_cambio, codigo_cambio, id_usuario_responsable
  INTO sp_cambio_actualizar_responsable_cambio_asignar.id_cambio,
       sp_cambio_actualizar_responsable_cambio_asignar.codigo_cambio,
       sp_cambio_actualizar_responsable_cambio_asignar.id_usuario_responsable;
END $$;

CREATE PROCEDURE sp_cambio_actualizar_voto_cab_registrar(p_id_estado INT, p_usuario_modificacion INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_estado = p_id_estado, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio AND id_estado = 2;
$$;

CREATE PROCEDURE sp_cambio_aprobacion_crear_aprobacion_negocio_resolver(p_id_cambio INT, p_id_usuario_aprobador INT, p_decision VARCHAR, p_comentario TEXT,
  OUT id_cambio_aprobacion INT, OUT id_cambio INT, OUT decision VARCHAR, OUT fecha_decision TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_aprobacion (id_cambio, id_usuario_aprobador, decision, comentario)
  VALUES (p_id_cambio, p_id_usuario_aprobador, p_decision, p_comentario)
  RETURNING id_cambio_aprobacion, id_cambio, decision, fecha_decision
  INTO sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.id_cambio_aprobacion,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.id_cambio,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.decision,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.fecha_decision;
END $$;

CREATE PROCEDURE sp_cambio_aprobacion_crear_voto_cab_registrar(p_id_cambio INT, p_id_usuario_aprobador INT, p_decision VARCHAR, p_comentario TEXT,
  OUT id_cambio_aprobacion INT, OUT decision VARCHAR, OUT fecha_decision TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_aprobacion (id_cambio, id_usuario_aprobador, decision, comentario)
  VALUES (p_id_cambio, p_id_usuario_aprobador, p_decision, p_comentario)
  RETURNING id_cambio_aprobacion, decision, fecha_decision
  INTO sp_cambio_aprobacion_crear_voto_cab_registrar.id_cambio_aprobacion,
       sp_cambio_aprobacion_crear_voto_cab_registrar.decision,
       sp_cambio_aprobacion_crear_voto_cab_registrar.fecha_decision;
END $$;

CREATE PROCEDURE sp_cambio_aprobar_emergencia(p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_estado = 3 WHERE id_cambio = p_id_cambio AND id_estado = 2;
$$;

CREATE PROCEDURE sp_cambio_cambiar_estado_ejecucion_resolver(p_id_estado INT, p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_estado = p_id_estado, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_cambiar_estado_enviar_a_autorizacion(p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_estado = 2, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_actualizar_catalogo_cambio(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_orden INT, p_activo BOOLEAN, p_atributos JSONB,
  p_null INT, p_usuario_modificacion INT, p_id_elemento INT, OUT id_elemento INT, OUT catalogo VARCHAR,
  OUT id_padre INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT, OUT color VARCHAR,
  OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT atributos JSONB, OUT cantidad_usos INT,
  OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ, OUT usuario_modificacion INT,
  OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cambio_catalogo_elemento SET
    nombre = COALESCE(p_nombre, nombre),
    descripcion = COALESCE(p_descripcion, descripcion),
    color = COALESCE(p_color, color),
    orden = COALESCE(p_orden, orden),
    activo = COALESCE(p_activo, activo),
    atributos = COALESCE(p_atributos, atributos),
    id_padre = CASE WHEN p_null::integer IS NOT NULL THEN p_null ELSE id_padre END,
    usuario_modificacion = p_usuario_modificacion,
    fecha_modificacion = NOW()
  WHERE id_elemento = p_id_elemento
  RETURNING id_elemento, catalogo, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema,
         atributos, cantidad_usos, usuario_creacion, fecha_creacion, usuario_modificacion,
         fecha_modificacion
  INTO sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.id_elemento,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.catalogo,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.id_padre,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.codigo,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.nombre,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.descripcion,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.color,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.orden,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.activo,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.es_sistema,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.atributos,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.cantidad_usos,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.usuario_creacion,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.fecha_creacion,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.usuario_modificacion,
       sp_cambio_catalogo_elemento_actualizar_catalogo_cambio.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear(p_id_padre INT, p_id_padre_2 INT)
LANGUAGE sql AS $$
  UPDATE cambio_catalogo_elemento SET id_padre = p_id_padre WHERE id_padre = p_id_padre_2;
$$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_crear(p_catalogo VARCHAR, p_id_padre INT, p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR,
  p_orden INT, p_atributos JSONB, p_usuario_creacion INT, OUT id_elemento INT, OUT catalogo VARCHAR,
  OUT id_padre INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT, OUT color VARCHAR,
  OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT atributos JSONB, OUT cantidad_usos INT,
  OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ, OUT usuario_modificacion INT,
  OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_catalogo_elemento (
    catalogo, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema, atributos, usuario_creacion
  ) VALUES (
    p_catalogo, p_id_padre, p_codigo, p_nombre, p_descripcion, p_color, p_orden, true, false, p_atributos, p_usuario_creacion
  ) RETURNING id_elemento, catalogo, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema,
         atributos, cantidad_usos, usuario_creacion, fecha_creacion, usuario_modificacion,
         fecha_modificacion
  INTO sp_cambio_catalogo_elemento_crear.id_elemento, sp_cambio_catalogo_elemento_crear.catalogo,
       sp_cambio_catalogo_elemento_crear.id_padre, sp_cambio_catalogo_elemento_crear.codigo,
       sp_cambio_catalogo_elemento_crear.nombre, sp_cambio_catalogo_elemento_crear.descripcion,
       sp_cambio_catalogo_elemento_crear.color, sp_cambio_catalogo_elemento_crear.orden,
       sp_cambio_catalogo_elemento_crear.activo, sp_cambio_catalogo_elemento_crear.es_sistema,
       sp_cambio_catalogo_elemento_crear.atributos, sp_cambio_catalogo_elemento_crear.cantidad_usos,
       sp_cambio_catalogo_elemento_crear.usuario_creacion, sp_cambio_catalogo_elemento_crear.fecha_creacion,
       sp_cambio_catalogo_elemento_crear.usuario_modificacion, sp_cambio_catalogo_elemento_crear.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_desactivar_catalogo_cambio(p_id_elemento INT)
LANGUAGE sql AS $$
  UPDATE cambio_catalogo_elemento SET activo = false WHERE id_elemento = p_id_elemento;
$$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear(p_nombre TEXT, p_id_elemento INT)
LANGUAGE sql AS $$
  UPDATE cambio_catalogo_elemento
  SET activo = false, descripcion = COALESCE(descripcion, '') || ' [Fusionado en ' || p_nombre || ']'
  WHERE id_elemento = p_id_elemento;
$$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_eliminar(p_id_elemento INT)
LANGUAGE sql AS $$
  DELETE FROM cambio_catalogo_elemento WHERE id_elemento = p_id_elemento;
$$;

CREATE PROCEDURE sp_cambio_catalogo_elemento_sumar_usos(p_cantidad_usos INT, p_id_elemento INT)
LANGUAGE sql AS $$
  UPDATE cambio_catalogo_elemento
  SET cantidad_usos = cantidad_usos + p_cantidad_usos
  WHERE id_elemento = p_id_elemento;
$$;

CREATE PROCEDURE sp_cambio_crear_cambio_crear(p_codigo_cambio VARCHAR, p_titulo VARCHAR, p_descripcion TEXT, p_tipo_cambio VARCHAR, p_id_impacto INT,
  p_id_urgencia INT, p_id_prioridad INT, p_id_estado INT, p_justificacion TEXT, p_plan_implementacion TEXT,
  p_plan_reversion TEXT, p_plan_pruebas TEXT, p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ,
  p_id_ci_afectado INT, p_id_problema_origen INT, p_id_incidente_origen INT, p_id_solicitud_origen INT,
  p_id_usuario_solicitante INT, p_id_usuario_responsable INT, p_usuario_creacion INT,
  p_campos_adicionales JSONB, OUT id_cambio INT, OUT codigo_cambio VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio (
    codigo_cambio,
    titulo,
    descripcion,
    tipo_cambio,
    id_impacto,
    id_urgencia,
    id_prioridad,
    id_estado,
    justificacion,
    plan_implementacion,
    plan_reversion,
    plan_pruebas,
    ventana_inicio,
    ventana_fin,
    id_ci_afectado,
    id_problema_origen,
    id_incidente_origen,
    id_solicitud_origen,
    id_usuario_solicitante,
    id_usuario_responsable,
    usuario_creacion,
    campos_adicionales
  ) VALUES (
    p_codigo_cambio, p_titulo, p_descripcion, p_tipo_cambio, p_id_impacto, p_id_urgencia, p_id_prioridad, p_id_estado, p_justificacion, p_plan_implementacion, p_plan_reversion, p_plan_pruebas, p_ventana_inicio, p_ventana_fin, p_id_ci_afectado, p_id_problema_origen, p_id_incidente_origen, p_id_solicitud_origen, p_id_usuario_solicitante, p_id_usuario_responsable, p_usuario_creacion, p_campos_adicionales
  ) RETURNING id_cambio, codigo_cambio
  INTO sp_cambio_crear_cambio_crear.id_cambio, sp_cambio_crear_cambio_crear.codigo_cambio;
END $$;

CREATE PROCEDURE sp_cambio_enterado_crear(p_id_cambio INT, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO cambio_enterado (id_cambio, id_usuario)
  VALUES (p_id_cambio, p_id_usuario)
  ON CONFLICT (id_cambio, id_usuario) DO NOTHING;
$$;

CREATE PROCEDURE sp_cambio_excepcion_crear(p_id_cambio INT, p_tipo VARCHAR, p_motivo TEXT, p_id_usuario_autoriza INT, OUT id_excepcion INT,
  OUT tipo VARCHAR, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_excepcion (id_cambio, tipo, motivo, id_usuario_autoriza)
  VALUES (p_id_cambio, p_tipo, p_motivo, p_id_usuario_autoriza)
  RETURNING id_excepcion, tipo, fecha_creacion
  INTO sp_cambio_excepcion_crear.id_excepcion, sp_cambio_excepcion_crear.tipo,
       sp_cambio_excepcion_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_cambio_modelo_estandar_actualizar_modelo_estandar(p_estado VARCHAR, p_usuario_modificacion INT, p_id_modelo INT)
LANGUAGE sql AS $$
  UPDATE cambio_modelo_estandar
  SET estado = p_estado::varchar,
      fecha_ultima_revision = CASE WHEN p_estado::varchar = 'APROBADO' THEN NOW() ELSE fecha_ultima_revision END,
      usuario_modificacion = p_usuario_modificacion,
      fecha_modificacion = NOW()
  WHERE id_modelo = p_id_modelo;
$$;

CREATE PROCEDURE sp_cambio_modelo_estandar_cambiar_estado(p_estado VARCHAR, p_id_modelo INT, OUT id_modelo INT, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE cambio_modelo_estandar SET estado = p_estado, fecha_modificacion = now()
  WHERE id_modelo = p_id_modelo RETURNING id_modelo, estado
  INTO sp_cambio_modelo_estandar_cambiar_estado.id_modelo, sp_cambio_modelo_estandar_cambiar_estado.estado;
END $$;

CREATE PROCEDURE sp_cambio_modelo_estandar_crear_modelo_estandar_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_categoria_id INT, p_propietario_id INT,
  p_vigencia_desde DATE, p_vigencia_hasta DATE, p_servicios_aplicables JSONB, p_clases_ci_aplicables JSONB,
  p_entornos_permitidos JSONB, p_riesgo_fijo VARCHAR, p_autorizacion_automatica BOOLEAN,
  p_etapa_minima_id VARCHAR, p_lista_elegibilidad JSONB, p_contenido_prellenado JSONB,
  p_campos_bloqueados JSONB, p_ventanas_permitidas JSONB, p_anticipacion_horas INT, p_limite_frecuencia_ci INT,
  p_paquete_tareas JSONB, p_lista_verificacion JSONB, p_control_calidad_activo BOOLEAN,
  p_umbral_tasa_fallo_pct NUMERIC, p_umbral_fallos_consecutivos INT, p_dias_observacion_calidad INT,
  p_revision_periodica_meses INT, p_usuario_creacion INT, p_usuario_modificacion INT, OUT id_modelo INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_modelo_estandar (
    codigo, nombre, descripcion, categoria_id, estado, version_modelo,
    propietario_id, vigencia_desde, vigencia_hasta, servicios_aplicables, clases_ci_aplicables,
    entornos_permitidos, riesgo_fijo, autorizacion_automatica, etapa_minima_id,
    lista_elegibilidad, contenido_prellenado, campos_bloqueados, ventanas_permitidas,
    anticipacion_horas, limite_frecuencia_ci, paquete_tareas, lista_verificacion,
    control_calidad_activo, umbral_tasa_fallo_pct, umbral_fallos_consecutivos,
    dias_observacion_calidad, revision_periodica_meses, usuario_creacion, usuario_modificacion
  ) VALUES (
    p_codigo, p_nombre, p_descripcion, p_categoria_id, 'BORRADOR', 1,
    p_propietario_id, p_vigencia_desde, p_vigencia_hasta, p_servicios_aplicables, p_clases_ci_aplicables,
    p_entornos_permitidos, p_riesgo_fijo, p_autorizacion_automatica, p_etapa_minima_id,
    p_lista_elegibilidad, p_contenido_prellenado, p_campos_bloqueados, p_ventanas_permitidas,
    p_anticipacion_horas, p_limite_frecuencia_ci, p_paquete_tareas, p_lista_verificacion,
    p_control_calidad_activo, p_umbral_tasa_fallo_pct, p_umbral_fallos_consecutivos,
    p_dias_observacion_calidad, p_revision_periodica_meses, p_usuario_creacion, p_usuario_modificacion
  ) RETURNING id_modelo, codigo, nombre, estado
  INTO sp_cambio_modelo_estandar_crear_modelo_estandar_crear.id_modelo,
       sp_cambio_modelo_estandar_crear_modelo_estandar_crear.codigo,
       sp_cambio_modelo_estandar_crear_modelo_estandar_crear.nombre,
       sp_cambio_modelo_estandar_crear_modelo_estandar_crear.estado;
END $$;

CREATE PROCEDURE sp_cambio_modelo_estandar_crear_proponer_modelo(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_estado VARCHAR, p_riesgo_fijo VARCHAR,
  p_entornos_permitidos JSONB, p_anticipacion_horas INT, p_lista_elegibilidad JSONB,
  p_contenido_prellenado JSONB, p_campos_bloqueados JSONB, p_usuario_creacion INT, OUT id_modelo INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_modelo_estandar (
    codigo, nombre, descripcion, estado, version_modelo, autorizacion_automatica,
    riesgo_fijo, entornos_permitidos, anticipacion_horas, lista_elegibilidad,
    contenido_prellenado, campos_bloqueados, usuario_creacion
  )
  VALUES (p_codigo, p_nombre, p_descripcion, p_estado, 1, true, p_riesgo_fijo, p_entornos_permitidos::jsonb, p_anticipacion_horas, p_lista_elegibilidad::jsonb, p_contenido_prellenado::jsonb, p_campos_bloqueados::jsonb, p_usuario_creacion)
  RETURNING id_modelo, codigo, nombre, estado
  INTO sp_cambio_modelo_estandar_crear_proponer_modelo.id_modelo,
       sp_cambio_modelo_estandar_crear_proponer_modelo.codigo,
       sp_cambio_modelo_estandar_crear_proponer_modelo.nombre, sp_cambio_modelo_estandar_crear_proponer_modelo.estado;
END $$;

CREATE PROCEDURE sp_cambio_modelo_estandar_editar(p_nombre VARCHAR, p_descripcion TEXT, p_categoria_id INT, p_propietario_id INT, p_vigencia_desde DATE,
  p_vigencia_hasta DATE, p_servicios_aplicables JSONB, p_clases_ci_aplicables JSONB,
  p_entornos_permitidos JSONB, p_riesgo_fijo VARCHAR, p_autorizacion_automatica BOOLEAN,
  p_etapa_minima_id VARCHAR, p_lista_elegibilidad JSONB, p_contenido_prellenado JSONB,
  p_campos_bloqueados JSONB, p_ventanas_permitidas JSONB, p_anticipacion_horas INT, p_limite_frecuencia_ci INT,
  p_paquete_tareas JSONB, p_lista_verificacion JSONB, p_control_calidad_activo BOOLEAN,
  p_umbral_tasa_fallo_pct NUMERIC, p_umbral_fallos_consecutivos INT, p_dias_observacion_calidad INT,
  p_revision_periodica_meses INT, p_version_modelo INT, p_estado VARCHAR, p_usuario_modificacion INT,
  p_id_modelo INT)
LANGUAGE sql AS $$
  UPDATE cambio_modelo_estandar SET
    nombre = COALESCE(p_nombre, nombre),
    descripcion = COALESCE(p_descripcion, descripcion),
    categoria_id = p_categoria_id,
    propietario_id = COALESCE(p_propietario_id, propietario_id),
    vigencia_desde = p_vigencia_desde,
    vigencia_hasta = p_vigencia_hasta,
    servicios_aplicables = COALESCE(p_servicios_aplicables, servicios_aplicables),
    clases_ci_aplicables = COALESCE(p_clases_ci_aplicables, clases_ci_aplicables),
    entornos_permitidos = COALESCE(p_entornos_permitidos, entornos_permitidos),
    riesgo_fijo = COALESCE(p_riesgo_fijo, riesgo_fijo),
    autorizacion_automatica = COALESCE(p_autorizacion_automatica, autorizacion_automatica),
    etapa_minima_id = p_etapa_minima_id,
    lista_elegibilidad = COALESCE(p_lista_elegibilidad, lista_elegibilidad),
    contenido_prellenado = COALESCE(p_contenido_prellenado, contenido_prellenado),
    campos_bloqueados = COALESCE(p_campos_bloqueados, campos_bloqueados),
    ventanas_permitidas = COALESCE(p_ventanas_permitidas, ventanas_permitidas),
    anticipacion_horas = COALESCE(p_anticipacion_horas, anticipacion_horas),
    limite_frecuencia_ci = COALESCE(p_limite_frecuencia_ci, limite_frecuencia_ci),
    paquete_tareas = COALESCE(p_paquete_tareas, paquete_tareas),
    lista_verificacion = COALESCE(p_lista_verificacion, lista_verificacion),
    control_calidad_activo = COALESCE(p_control_calidad_activo, control_calidad_activo),
    umbral_tasa_fallo_pct = COALESCE(p_umbral_tasa_fallo_pct, umbral_tasa_fallo_pct),
    umbral_fallos_consecutivos = COALESCE(p_umbral_fallos_consecutivos, umbral_fallos_consecutivos),
    dias_observacion_calidad = COALESCE(p_dias_observacion_calidad, dias_observacion_calidad),
    revision_periodica_meses = COALESCE(p_revision_periodica_meses, revision_periodica_meses),
    version_modelo = p_version_modelo,
    estado = p_estado,
    usuario_modificacion = p_usuario_modificacion,
    fecha_modificacion = NOW()
  WHERE id_modelo = p_id_modelo;
$$;

CREATE PROCEDURE sp_cambio_modelo_estandar_eliminar(p_id_modelo INT)
LANGUAGE sql AS $$
  DELETE FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;
$$;

CREATE PROCEDURE sp_cambio_rechazar_emergencia(p_id_cambio INT)
LANGUAGE sql AS $$
  UPDATE cambio SET id_estado = 8 WHERE id_cambio = p_id_cambio AND id_estado = 2;
$$;

CREATE PROCEDURE sp_campo_personalizado_actualizar_campo_personalizado(p_etiqueta VARCHAR, p_descripcion TEXT, p_activo BOOLEAN, p_propiedades JSONB, p_formularios_visibles JSONB,
  p_pestana_vista VARCHAR, p_seccion VARCHAR, p_obligatorio VARCHAR, p_reglas_condicionales JSONB, p_orden INT,
  p_id_campo INT, OUT id_campo INT, OUT entidad VARCHAR, OUT codigo VARCHAR, OUT etiqueta VARCHAR,
  OUT descripcion TEXT, OUT tipo VARCHAR, OUT activo BOOLEAN, OUT propiedades JSONB,
  OUT formularios_visibles JSONB, OUT pestana_vista VARCHAR, OUT seccion VARCHAR, OUT obligatorio VARCHAR,
  OUT reglas_condicionales JSONB, OUT orden INT, OUT veces_usado INT, OUT usuario_creacion INT,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE campo_personalizado SET
   etiqueta = COALESCE(p_etiqueta, etiqueta),
   descripcion = COALESCE(p_descripcion, descripcion),
   activo = COALESCE(p_activo, activo),
   propiedades = COALESCE(p_propiedades, propiedades),
   formularios_visibles = COALESCE(p_formularios_visibles, formularios_visibles),
   pestana_vista = COALESCE(p_pestana_vista, pestana_vista),
   seccion = COALESCE(p_seccion, seccion),
   obligatorio = COALESCE(p_obligatorio, obligatorio),
   reglas_condicionales = COALESCE(p_reglas_condicionales, reglas_condicionales),
   orden = COALESCE(p_orden, orden)
  WHERE id_campo = p_id_campo AND entidad = 'cambio'
  RETURNING id_campo, entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades, formularios_visibles,
        pestana_vista, seccion, obligatorio, reglas_condicionales, orden, veces_usado,
        usuario_creacion, fecha_creacion
  INTO sp_campo_personalizado_actualizar_campo_personalizado.id_campo,
       sp_campo_personalizado_actualizar_campo_personalizado.entidad,
       sp_campo_personalizado_actualizar_campo_personalizado.codigo,
       sp_campo_personalizado_actualizar_campo_personalizado.etiqueta,
       sp_campo_personalizado_actualizar_campo_personalizado.descripcion,
       sp_campo_personalizado_actualizar_campo_personalizado.tipo,
       sp_campo_personalizado_actualizar_campo_personalizado.activo,
       sp_campo_personalizado_actualizar_campo_personalizado.propiedades,
       sp_campo_personalizado_actualizar_campo_personalizado.formularios_visibles,
       sp_campo_personalizado_actualizar_campo_personalizado.pestana_vista,
       sp_campo_personalizado_actualizar_campo_personalizado.seccion,
       sp_campo_personalizado_actualizar_campo_personalizado.obligatorio,
       sp_campo_personalizado_actualizar_campo_personalizado.reglas_condicionales,
       sp_campo_personalizado_actualizar_campo_personalizado.orden,
       sp_campo_personalizado_actualizar_campo_personalizado.veces_usado,
       sp_campo_personalizado_actualizar_campo_personalizado.usuario_creacion,
       sp_campo_personalizado_actualizar_campo_personalizado.fecha_creacion;
END $$;

CREATE PROCEDURE sp_campo_personalizado_crear_campo_personalizado_cambio(p_codigo VARCHAR, p_etiqueta VARCHAR, p_descripcion TEXT, p_tipo VARCHAR, p_propiedades JSONB,
  p_formularios_visibles JSONB, p_pestana_vista VARCHAR, p_seccion VARCHAR, p_obligatorio VARCHAR,
  p_reglas_condicionales JSONB, p_orden INT, p_usuario_creacion INT, OUT id_campo INT, OUT entidad VARCHAR,
  OUT codigo VARCHAR, OUT etiqueta VARCHAR, OUT descripcion TEXT, OUT tipo VARCHAR, OUT activo BOOLEAN,
  OUT propiedades JSONB, OUT formularios_visibles JSONB, OUT pestana_vista VARCHAR, OUT seccion VARCHAR,
  OUT obligatorio VARCHAR, OUT reglas_condicionales JSONB, OUT orden INT, OUT veces_usado INT,
  OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO campo_personalizado (
    entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades,
    formularios_visibles, pestana_vista, seccion, obligatorio,
    reglas_condicionales, orden, veces_usado, usuario_creacion
  ) VALUES (
    'cambio', p_codigo, p_etiqueta, p_descripcion, p_tipo, true, p_propiedades, p_formularios_visibles, p_pestana_vista, p_seccion, p_obligatorio, p_reglas_condicionales, p_orden, 0, p_usuario_creacion
  ) RETURNING id_campo, entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades, formularios_visibles,
         pestana_vista, seccion, obligatorio, reglas_condicionales, orden, veces_usado,
         usuario_creacion, fecha_creacion
  INTO sp_campo_personalizado_crear_campo_personalizado_cambio.id_campo,
       sp_campo_personalizado_crear_campo_personalizado_cambio.entidad,
       sp_campo_personalizado_crear_campo_personalizado_cambio.codigo,
       sp_campo_personalizado_crear_campo_personalizado_cambio.etiqueta,
       sp_campo_personalizado_crear_campo_personalizado_cambio.descripcion,
       sp_campo_personalizado_crear_campo_personalizado_cambio.tipo,
       sp_campo_personalizado_crear_campo_personalizado_cambio.activo,
       sp_campo_personalizado_crear_campo_personalizado_cambio.propiedades,
       sp_campo_personalizado_crear_campo_personalizado_cambio.formularios_visibles,
       sp_campo_personalizado_crear_campo_personalizado_cambio.pestana_vista,
       sp_campo_personalizado_crear_campo_personalizado_cambio.seccion,
       sp_campo_personalizado_crear_campo_personalizado_cambio.obligatorio,
       sp_campo_personalizado_crear_campo_personalizado_cambio.reglas_condicionales,
       sp_campo_personalizado_crear_campo_personalizado_cambio.orden,
       sp_campo_personalizado_crear_campo_personalizado_cambio.veces_usado,
       sp_campo_personalizado_crear_campo_personalizado_cambio.usuario_creacion,
       sp_campo_personalizado_crear_campo_personalizado_cambio.fecha_creacion;
END $$;

CREATE PROCEDURE sp_campo_personalizado_desactivar(p_id_campo INT)
LANGUAGE sql AS $$
  UPDATE campo_personalizado SET activo = false WHERE id_campo = p_id_campo;
$$;

CREATE PROCEDURE sp_campo_personalizado_eliminar(p_id_campo INT)
LANGUAGE sql AS $$
  DELETE FROM campo_personalizado WHERE id_campo = p_id_campo;
$$;

CREATE PROCEDURE sp_cmdb_actualizacion_crear_cambio_crear(p_detalle TEXT, p_id_ci INT, p_id_cambio INT, p_id_usuario_aplica INT)
LANGUAGE sql AS $$
  INSERT INTO cmdb_actualizacion (
    tipo_operacion, detalle, estado, fecha_creacion, fecha_aplicacion,
    id_ci, id_cambio, id_usuario_aplica, estado_registro
  ) VALUES (
    'CAMBIO_APLICADO', p_detalle, 'APLICADO', now(), now(),
    p_id_ci, p_id_cambio, p_id_usuario_aplica, true
  );
$$;

CREATE PROCEDURE sp_comentario_ticket_crear(p_id_ticket INT, p_id_usuario INT, p_comentario TEXT)
LANGUAGE sql AS $$
  INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno)
  VALUES (p_id_ticket, p_id_usuario, p_comentario, false);
$$;

CREATE PROCEDURE sp_configuracion_rfc_guardar(p_perfiles_solicitantes SMALLINT[], p_tipos_rfc TEXT[], p_exige_ci BOOLEAN, p_exige_plan_pruebas BOOLEAN,
  p_permite_emergencia BOOLEAN, p_campos_personalizados JSONB, p_exige_reversion BOOLEAN,
  p_duracion_maxima_horas SMALLINT, p_usuario_modificacion INT, OUT perfiles_solicitantes SMALLINT[],
  OUT tipos_rfc TEXT[], OUT exige_ci BOOLEAN, OUT exige_plan_pruebas BOOLEAN, OUT permite_emergencia BOOLEAN,
  OUT campos_personalizados JSONB, OUT exige_reversion BOOLEAN, OUT duracion_maxima_horas SMALLINT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO configuracion_rfc(id_configuracion,perfiles_solicitantes,tipos_rfc,exige_ci,exige_plan_pruebas,permite_emergencia,campos_personalizados,exige_reversion,duracion_maxima_horas,usuario_modificacion,fecha_modificacion) VALUES(1,p_perfiles_solicitantes,p_tipos_rfc,p_exige_ci,p_exige_plan_pruebas,p_permite_emergencia,p_campos_personalizados,p_exige_reversion,p_duracion_maxima_horas,p_usuario_modificacion,now()) ON CONFLICT(id_configuracion) DO UPDATE SET perfiles_solicitantes=EXCLUDED.perfiles_solicitantes,tipos_rfc=EXCLUDED.tipos_rfc,exige_ci=EXCLUDED.exige_ci,exige_plan_pruebas=EXCLUDED.exige_plan_pruebas,permite_emergencia=EXCLUDED.permite_emergencia,campos_personalizados=EXCLUDED.campos_personalizados,exige_reversion=EXCLUDED.exige_reversion,duracion_maxima_horas=EXCLUDED.duracion_maxima_horas,usuario_modificacion=EXCLUDED.usuario_modificacion,fecha_modificacion=now() RETURNING perfiles_solicitantes,tipos_rfc,exige_ci,exige_plan_pruebas,permite_emergencia,campos_personalizados,exige_reversion,duracion_maxima_horas
  INTO sp_configuracion_rfc_guardar.perfiles_solicitantes, sp_configuracion_rfc_guardar.tipos_rfc,
       sp_configuracion_rfc_guardar.exige_ci, sp_configuracion_rfc_guardar.exige_plan_pruebas,
       sp_configuracion_rfc_guardar.permite_emergencia, sp_configuracion_rfc_guardar.campos_personalizados,
       sp_configuracion_rfc_guardar.exige_reversion, sp_configuracion_rfc_guardar.duracion_maxima_horas;
END $$;

CREATE PROCEDURE sp_departamento_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_id_supervisor INT, OUT id_departamento INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO departamento_ti (codigo, nombre, descripcion, id_supervisor, estado_registro)
  VALUES (p_codigo, p_nombre, p_descripcion, p_id_supervisor, true)
  RETURNING id_departamento, codigo, nombre, descripcion
  INTO sp_departamento_crear.id_departamento, sp_departamento_crear.codigo, sp_departamento_crear.nombre,
       sp_departamento_crear.descripcion;
END $$;

CREATE PROCEDURE sp_ecab_decision_crear(p_id_cambio INT, p_decision VARCHAR, p_condiciones TEXT, p_plazo_horas INT, p_id_aprobador INT,
  OUT id_ecab INT, OUT decision VARCHAR, OUT plazo_horas INT, OUT revision_retroactiva BOOLEAN,
  OUT fecha_decision TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO ecab_decision (id_cambio, decision, condiciones, plazo_horas, id_aprobador)
  VALUES (p_id_cambio, p_decision, p_condiciones, p_plazo_horas, p_id_aprobador)
  RETURNING id_ecab, decision, plazo_horas, revision_retroactiva, fecha_decision
  INTO sp_ecab_decision_crear.id_ecab, sp_ecab_decision_crear.decision, sp_ecab_decision_crear.plazo_horas,
       sp_ecab_decision_crear.revision_retroactiva, sp_ecab_decision_crear.fecha_decision;
END $$;

CREATE PROCEDURE sp_edicion_renovar(p_recurso TEXT, p_id_usuario INT)
LANGUAGE sql AS $$
  UPDATE bloqueo_edicion_concurrente
  SET fecha_expiracion = NOW() + INTERVAL '15 minutes'
  WHERE recurso = p_recurso AND id_usuario = p_id_usuario;
$$;

CREATE PROCEDURE sp_edicion_traspasar(p_recurso VARCHAR, p_id_usuario INT)
LANGUAGE sql AS $$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET
    id_usuario = EXCLUDED.id_usuario,
    fecha_expiracion = NOW() + INTERVAL '15 minutes';
$$;

CREATE PROCEDURE sp_periodos_congelamiento_actualizar(p_nombre VARCHAR, p_motivo VARCHAR, p_descripcion TEXT, p_fecha_inicio TIMESTAMPTZ, p_fecha_fin TIMESTAMPTZ,
  p_recurrente_anual BOOLEAN, p_mes_dia_inicio VARCHAR, p_mes_dia_fin VARCHAR, p_alcance_tipo VARCHAR,
  p_id_servicios JSONB, p_id_ci JSONB, p_id_departamentos JSONB, p_severidad VARCHAR, p_tipos_exentos JSONB,
  p_dias_aviso_anticipado INT, p_color VARCHAR, p_activo BOOLEAN, p_id INT)
LANGUAGE sql AS $$
  UPDATE periodos_congelamiento SET
    nombre = p_nombre, motivo = p_motivo, descripcion = p_descripcion, fecha_inicio = p_fecha_inicio, fecha_fin = p_fecha_fin,
    recurrente_anual = p_recurrente_anual, mes_dia_inicio = p_mes_dia_inicio, mes_dia_fin = p_mes_dia_fin, alcance_tipo = p_alcance_tipo,
    id_servicios = p_id_servicios, id_ci = p_id_ci, id_departamentos = p_id_departamentos, severidad = p_severidad,
    tipos_exentos = p_tipos_exentos, dias_aviso_anticipado = p_dias_aviso_anticipado, color = p_color, activo = p_activo, fecha_modificacion = NOW()
  WHERE id = p_id;
$$;

CREATE PROCEDURE sp_periodos_congelamiento_crear_configuracion(p_nombre VARCHAR, p_motivo VARCHAR, p_descripcion TEXT, p_fecha_inicio TIMESTAMPTZ, p_fecha_fin TIMESTAMPTZ,
  p_recurrente_anual BOOLEAN, p_mes_dia_inicio VARCHAR, p_mes_dia_fin VARCHAR, p_alcance_tipo VARCHAR,
  p_id_servicios JSONB, p_id_ci JSONB, p_id_departamentos JSONB, p_severidad VARCHAR, p_tipos_exentos JSONB,
  p_dias_aviso_anticipado INT, p_color VARCHAR, p_activo BOOLEAN)
LANGUAGE sql AS $$
  INSERT INTO periodos_congelamiento (
    nombre, motivo, descripcion, fecha_inicio, fecha_fin,
    recurrente_anual, mes_dia_inicio, mes_dia_fin, alcance_tipo,
    id_servicios, id_ci, id_departamentos, severidad,
    tipos_exentos, dias_aviso_anticipado, color, activo
  ) VALUES (p_nombre, p_motivo, p_descripcion, p_fecha_inicio, p_fecha_fin, p_recurrente_anual, p_mes_dia_inicio, p_mes_dia_fin, p_alcance_tipo, p_id_servicios, p_id_ci, p_id_departamentos, p_severidad, p_tipos_exentos, p_dias_aviso_anticipado, p_color, p_activo);
$$;

CREATE PROCEDURE sp_periodos_congelamiento_crear_congelamiento_csv_importar(p_nombre VARCHAR, p_motivo VARCHAR, p_fecha_inicio TIMESTAMPTZ, p_fecha_fin TIMESTAMPTZ,
  p_recurrente_anual BOOLEAN, p_alcance_tipo VARCHAR, p_severidad VARCHAR, p_dias_aviso_anticipado INT,
  p_color VARCHAR, p_activo BOOLEAN)
LANGUAGE sql AS $$
  INSERT INTO periodos_congelamiento (
    nombre, motivo, fecha_inicio, fecha_fin, recurrente_anual, alcance_tipo,
    severidad, dias_aviso_anticipado, color, activo
  ) VALUES (p_nombre, p_motivo, p_fecha_inicio, p_fecha_fin, p_recurrente_anual, p_alcance_tipo, p_severidad, p_dias_aviso_anticipado, p_color, p_activo);
$$;

CREATE PROCEDURE sp_ventanas_mantenimiento_guardar(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_recurrencia VARCHAR, p_dias_semana JSONB,
  p_regla_mensual JSONB, p_hora_inicio TIME WITHOUT TIME ZONE, p_hora_fin TIME WITHOUT TIME ZONE,
  p_cruce_medianoche BOOLEAN, p_fecha_vigencia_desde DATE, p_fecha_vigencia_hasta DATE,
  p_excepciones_fechas JSONB, p_alcance_tipo VARCHAR, p_id_servicios JSONB, p_clases_ci JSONB, p_entornos JSONB,
  p_id_departamentos JSONB, p_tipos_cambio_permitidos JSONB, p_capacidad_simultanea INT,
  p_capacidad_acumulada INT, p_permite_interrupcion BOOLEAN, p_permite_en_feriados BOOLEAN, p_color VARCHAR,
  p_activo BOOLEAN)
LANGUAGE sql AS $$
  INSERT INTO ventanas_mantenimiento (
    codigo, nombre, descripcion, recurrencia, dias_semana, regla_mensual,
    hora_inicio, hora_fin, cruce_medianoche, fecha_vigencia_desde, fecha_vigencia_hasta,
    excepciones_fechas, alcance_tipo, id_servicios, clases_ci, entornos, id_departamentos,
    tipos_cambio_permitidos, capacidad_simultanea, capacidad_acumulada,
    permite_interrupcion, permite_en_feriados, color, activo, fecha_modificacion
  ) VALUES (
    p_codigo, p_nombre, p_descripcion, p_recurrencia, p_dias_semana, p_regla_mensual, p_hora_inicio, p_hora_fin, p_cruce_medianoche, p_fecha_vigencia_desde, p_fecha_vigencia_hasta, p_excepciones_fechas, p_alcance_tipo, p_id_servicios, p_clases_ci, p_entornos, p_id_departamentos, p_tipos_cambio_permitidos, p_capacidad_simultanea, p_capacidad_acumulada, p_permite_interrupcion, p_permite_en_feriados, p_color, p_activo, NOW()
  )
  ON CONFLICT (codigo) DO UPDATE SET
    nombre = EXCLUDED.nombre,
    descripcion = EXCLUDED.descripcion,
    recurrencia = EXCLUDED.recurrencia,
    dias_semana = EXCLUDED.dias_semana,
    regla_mensual = EXCLUDED.regla_mensual,
    hora_inicio = EXCLUDED.hora_inicio,
    hora_fin = EXCLUDED.hora_fin,
    cruce_medianoche = EXCLUDED.cruce_medianoche,
    fecha_vigencia_desde = EXCLUDED.fecha_vigencia_desde,
    fecha_vigencia_hasta = EXCLUDED.fecha_vigencia_hasta,
    excepciones_fechas = EXCLUDED.excepciones_fechas,
    alcance_tipo = EXCLUDED.alcance_tipo,
    id_servicios = EXCLUDED.id_servicios,
    clases_ci = EXCLUDED.clases_ci,
    entornos = EXCLUDED.entornos,
    id_departamentos = EXCLUDED.id_departamentos,
    tipos_cambio_permitidos = EXCLUDED.tipos_cambio_permitidos,
    capacidad_simultanea = EXCLUDED.capacidad_simultanea,
    capacidad_acumulada = EXCLUDED.capacidad_acumulada,
    permite_interrupcion = EXCLUDED.permite_interrupcion,
    permite_en_feriados = EXCLUDED.permite_en_feriados,
    color = EXCLUDED.color,
    activo = EXCLUDED.activo,
    fecha_modificacion = NOW();
$$;

CREATE PROCEDURE sp_version_actualizar_borrador(p_instantanea JSONB, p_diferencias JSONB, p_id_usuario_creacion INT, p_motivo TEXT, p_id_version INT)
LANGUAGE sql AS $$
  UPDATE configuracion_modulo_versiones
  SET instantanea = p_instantanea, diferencias = p_diferencias, fecha_creacion = NOW(), id_usuario_creacion = p_id_usuario_creacion, motivo = p_motivo
  WHERE id_version = p_id_version;
$$;

-- ---------------------------------------------------------------------------
-- 7. Problemas: consultas
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_activo_listar_relaciones_problemas()
RETURNS TABLE (clase VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT DISTINCT tipo_activo as clase FROM activo WHERE tipo_activo IS NOT NULL ORDER BY tipo_activo ASC;
$$;

CREATE FUNCTION fn_articulo_conocimiento_listar()
RETURNS TABLE (id_articulo INT, codigo_articulo VARCHAR, titulo VARCHAR, estado_editorial VARCHAR,
               fecha_creacion TIMESTAMPTZ, codigo_problema VARCHAR, problema_titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.estado_editorial, a.fecha_creacion,
         p.codigo_problema, p.titulo AS problema_titulo
  FROM articulo_conocimiento a
  LEFT JOIN problema p ON p.id_problema = a.id_problema_origen
  WHERE a.estado_registro = true AND a.id_problema_origen IS NOT NULL
  ORDER BY a.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_cambio_listar_cambios_derivados()
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR, tipo_cambio VARCHAR, id_estado INT,
               fecha_creacion TIMESTAMPTZ, codigo_problema VARCHAR, problema_titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado, c.fecha_creacion,
         p.codigo_problema, p.titulo AS problema_titulo
  FROM cambio c
  LEFT JOIN problema p ON p.id_problema = c.id_problema_origen
  WHERE c.estado_registro = true AND c.id_problema_origen IS NOT NULL
  ORDER BY c.fecha_creacion DESC
  LIMIT 100;
$$;

CREATE FUNCTION fn_campo_personalizado_contar(p_entidad TEXT)
RETURNS TABLE (total INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int as total FROM campo_personalizado WHERE entidad = p_entidad;
$$;

CREATE FUNCTION fn_campo_personalizado_listar_campos_personalizados(p_entidad TEXT)
RETURNS TABLE (id_campo INT, entidad VARCHAR, codigo VARCHAR, etiqueta VARCHAR, descripcion TEXT, tipo VARCHAR,
               activo BOOLEAN, propiedades JSONB, formularios_visibles JSONB, pestana_vista VARCHAR, seccion VARCHAR,
               obligatorio VARCHAR, reglas_condicionales JSONB, orden INT, veces_usado INT, usuario_creacion INT,
               fecha_creacion TIMESTAMPTZ, creador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_campo, c.entidad, c.codigo, c.etiqueta, c.descripcion, c.tipo, c.activo, c.propiedades,
      c.formularios_visibles, c.pestana_vista, c.seccion, c.obligatorio, c.reglas_condicionales, c.orden,
      c.veces_usado, c.usuario_creacion, c.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM campo_personalizado c
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.entidad = p_entidad
  ORDER BY c.orden, c.id_campo;
$$;

CREATE FUNCTION fn_campo_personalizado_obtener_campo_personalizado(p_id_campo INT)
RETURNS SETOF campo_personalizado
LANGUAGE sql STABLE AS $$
  SELECT * FROM campo_personalizado WHERE id_campo = p_id_campo;
$$;

CREATE FUNCTION fn_campo_personalizado_obtener_campo_personalizado_crear(p_entidad TEXT, p_codigo TEXT)
RETURNS TABLE (id_campo INT)
LANGUAGE sql STABLE AS $$
  SELECT id_campo FROM campo_personalizado WHERE entidad = p_entidad AND codigo = p_codigo;
$$;

CREATE FUNCTION fn_campo_personalizado_obtener_campo_personalizado_eliminar(p_id_campo INT)
RETURNS TABLE (veces_usado INT, codigo VARCHAR, etiqueta VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT veces_usado, codigo, etiqueta FROM campo_personalizado WHERE id_campo = p_id_campo;
$$;

CREATE FUNCTION fn_categoria_ticket_listar()
RETURNS TABLE (id_categoria INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_categoria, nombre FROM categoria_ticket ORDER BY nombre ASC;
$$;

CREATE FUNCTION fn_configuracion_limite_campos_problema()
RETURNS TABLE (valor JSONB)
LANGUAGE sql STABLE AS $$
  SELECT valor FROM configuracion_sistema WHERE clave = 'limite_campos_personalizados_problema';
$$;

CREATE FUNCTION fn_configuracion_sistema_obtener_matriz_prioridad()
RETURNS TABLE (valor JSONB)
LANGUAGE sql STABLE AS $$
  SELECT valor FROM configuracion_sistema WHERE clave = 'matriz_problemas_config';
$$;

CREATE FUNCTION fn_departamento_listar_catalogos_problemas()
RETURNS TABLE (id_departamento INT, codigo VARCHAR, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento, codigo, nombre FROM departamento_ti WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_departamento_listar_problema_crear(p_id_supervisor INT)
RETURNS TABLE (id_departamento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM departamento_ti WHERE id_supervisor = p_id_supervisor AND estado_registro = true ORDER BY id_departamento;
$$;

CREATE FUNCTION fn_departamento_obtener_problema_crear(p_id_departamento INT)
RETURNS TABLE (id_departamento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM departamento_ti WHERE id_departamento = p_id_departamento AND estado_registro = true;
$$;

CREATE FUNCTION fn_departamento_primero()
RETURNS TABLE (id_departamento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM departamento_ti WHERE estado_registro = true ORDER BY id_departamento LIMIT 1;
$$;

CREATE FUNCTION fn_edicion_usuario_vigente(p_recurso TEXT)
RETURNS TABLE (id_usuario INT)
LANGUAGE sql STABLE AS $$
  SELECT id_usuario FROM bloqueo_edicion_concurrente
  WHERE recurso = p_recurso AND fecha_expiracion > NOW();
$$;

CREATE FUNCTION fn_error_conocido_contar()
RETURNS TABLE (c BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as c FROM error_conocido;
$$;

CREATE FUNCTION fn_error_conocido_listar_panel_problemas()
RETURNS TABLE (id_error_conocido INT, codigo_kedb VARCHAR, titulo VARCHAR, fecha_publicacion TIMESTAMPTZ,
               codigo_problema VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT e.id_error_conocido, e.codigo_kedb, e.titulo, e.fecha_publicacion, p.codigo_problema
  FROM error_conocido e
  LEFT JOIN problema p ON p.id_problema = e.id_problema
  WHERE e.estado_registro = true
  ORDER BY e.fecha_publicacion DESC NULLS LAST, e.id_error_conocido DESC
  LIMIT 8;
$$;

CREATE FUNCTION fn_error_conocido_listar_problema(p_id_problema INT)
RETURNS TABLE (id_error_conocido INT, codigo_kedb VARCHAR, titulo VARCHAR, sintomas TEXT, solucion_temporal TEXT,
               solucion_definitiva TEXT, fecha_publicacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_error_conocido, codigo_kedb, titulo, sintomas, solucion_temporal, solucion_definitiva, fecha_publicacion
  FROM error_conocido
  WHERE id_problema = p_id_problema AND estado_registro = true;
$$;

CREATE FUNCTION fn_incidente_mayor_contar()
RETURNS TABLE (activos INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS activos
  FROM incidente_mayor im
  WHERE im.estado_registro = true AND (im.estado IN ('ABIERTO', 'MITIGADO'));
$$;

CREATE FUNCTION fn_incidente_mayor_obtener()
RETURNS TABLE (total INT, activos INT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE (im.estado IN ('ABIERTO', 'MITIGADO')))::int AS activos
  FROM incidente_mayor im WHERE im.estado_registro = true;
$$;

CREATE FUNCTION fn_matriz_prioridad_compartida()
RETURNS SETOF matriz_prioridad_institucional
LANGUAGE sql STABLE AS $$
  SELECT * FROM matriz_prioridad_institucional WHERE entidad = 'compartida' ORDER BY nivel_impacto DESC, nivel_urgencia DESC;
$$;

CREATE FUNCTION fn_matriz_prioridad_de_problemas()
RETURNS SETOF matriz_prioridad_institucional
LANGUAGE sql STABLE AS $$
  SELECT * FROM matriz_prioridad_institucional WHERE entidad = 'problema' ORDER BY nivel_impacto DESC, nivel_urgencia DESC;
$$;

CREATE FUNCTION fn_plantilla_problema_listar()
RETURNS TABLE (id_plantilla INT, nombre VARCHAR, descripcion TEXT, activa BOOLEAN, id_categoria INT, perfiles_visibles JSONB,
               valores_prellenados JSONB, campos_bloqueados JSONB, tareas_incluidas JSONB, veces_usada INT,
               usuario_creacion INT, fecha_creacion TIMESTAMPTZ, fecha_modificacion TIMESTAMPTZ, categoria_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT p.id_plantilla, p.nombre, p.descripcion, p.activa, p.id_categoria, p.perfiles_visibles,
      p.valores_prellenados, p.campos_bloqueados, p.tareas_incluidas, p.veces_usada, p.usuario_creacion,
      p.fecha_creacion, p.fecha_modificacion, c.nombre as categoria_nombre
  FROM plantilla_problema p
  LEFT JOIN problema_categoria c ON c.id_categoria = p.id_categoria
  ORDER BY p.nombre ASC;
$$;

CREATE FUNCTION fn_plantilla_problema_obtener_plantilla_actualizar(p_nombre TEXT, p_id_plantilla INT)
RETURNS TABLE (id_plantilla INT)
LANGUAGE sql STABLE AS $$
  SELECT id_plantilla FROM plantilla_problema WHERE LOWER(nombre) = LOWER(p_nombre) AND id_plantilla != p_id_plantilla;
$$;

CREATE FUNCTION fn_plantilla_problema_obtener_plantilla_crear(p_nombre TEXT)
RETURNS TABLE (id_plantilla INT)
LANGUAGE sql STABLE AS $$
  SELECT id_plantilla FROM plantilla_problema WHERE LOWER(nombre) = LOWER(p_nombre);
$$;

CREATE FUNCTION fn_plantilla_problema_obtener_plantilla_eliminar(p_id_plantilla INT)
RETURNS TABLE (veces_usada INT)
LANGUAGE sql STABLE AS $$
  SELECT veces_usada FROM plantilla_problema WHERE id_plantilla = p_id_plantilla;
$$;

CREATE FUNCTION fn_plantilla_problema_obtener_plantillas(p_id_plantilla INT)
RETURNS TABLE (id_plantilla INT, nombre VARCHAR, descripcion TEXT, activa BOOLEAN, id_categoria INT, perfiles_visibles JSONB,
               valores_prellenados JSONB, campos_bloqueados JSONB, tareas_incluidas JSONB, veces_usada INT,
               usuario_creacion INT, fecha_creacion TIMESTAMPTZ, fecha_modificacion TIMESTAMPTZ, categoria_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT p.id_plantilla, p.nombre, p.descripcion, p.activa, p.id_categoria, p.perfiles_visibles,
    p.valores_prellenados, p.campos_bloqueados, p.tareas_incluidas, p.veces_usada, p.usuario_creacion,
    p.fecha_creacion, p.fecha_modificacion, c.nombre as categoria_nombre
  FROM plantilla_problema p
  LEFT JOIN problema_categoria c ON c.id_categoria = p.id_categoria
  WHERE p.id_plantilla = p_id_plantilla;
$$;

CREATE FUNCTION fn_prioridad_ticket_listar_asignacion()
RETURNS TABLE (id_prioridad INT, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, nombre FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_prioridad_ticket_listar_objetivos()
RETURNS TABLE (id_prioridad INT, nombre VARCHAR, nivel SMALLINT)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, nombre, nivel FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_problema_analisis_listar(p_id_problema INT)
RETURNS TABLE (id_analisis INT, id_problema INT, metodo VARCHAR, cinco_porques JSONB, ishikawa JSONB, linea_tiempo JSONB,
               conclusion TEXT, id_usuario INT, fecha_creacion TIMESTAMPTZ, estado_registro BOOLEAN, autor TEXT)
LANGUAGE sql STABLE AS $$
  SELECT a.id_analisis, a.id_problema, a.metodo, a.cinco_porques, a.ishikawa, a.linea_tiempo, a.conclusion,
    a.id_usuario, a.fecha_creacion, a.estado_registro, TRIM(CONCAT_WS(' ', u.nombres, u.apellido_paterno, u.apellido_materno)) AS autor
  FROM problema_analisis a
  LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
  WHERE a.id_problema = p_id_problema AND a.estado_registro = true
  ORDER BY a.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_problema_categoria_contar(p_id_padre INT)
RETURNS TABLE (count BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as count FROM problema_categoria WHERE id_padre = p_id_padre;
$$;

CREATE FUNCTION fn_problema_categoria_listar()
RETURNS TABLE (id_categoria INT, id_padre INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, id_departamento_defecto INT, id_usuario_defecto INT,
               id_servicio_defecto INT, id_plantilla_defecto INT, fecha_creacion TIMESTAMPTZ, padre_nombre VARCHAR,
               departamento_nombre VARCHAR, servicio_nombre VARCHAR, usos_tickets BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria, c.id_padre, c.codigo, c.nombre, c.descripcion, c.color, c.orden, c.activo,
     c.es_sistema, c.id_departamento_defecto, c.id_usuario_defecto, c.id_servicio_defecto,
     c.id_plantilla_defecto, c.fecha_creacion, p.nombre as padre_nombre, dep.nombre as departamento_nombre,
         s.nombre as servicio_nombre,
         (SELECT COUNT(*) FROM problema prob WHERE prob.id_categoria = c.id_categoria) as usos_tickets
  FROM problema_categoria c
  LEFT JOIN problema_categoria p ON p.id_categoria = c.id_padre
  LEFT JOIN departamento_ti dep ON dep.id_departamento = c.id_departamento_defecto
  LEFT JOIN servicio_catalogo s ON s.id_servicio = c.id_servicio_defecto
  ORDER BY c.orden, c.id_categoria;
$$;

CREATE FUNCTION fn_problema_categoria_obtener(p_id_categoria INT)
RETURNS SETOF problema_categoria
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_categoria WHERE id_categoria = p_id_categoria;
$$;

CREATE FUNCTION fn_problema_causa_raiz_categoria_activas()
RETURNS TABLE (id_causa_categoria INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, sugiere_rfc BOOLEAN, descripcion_ejemplo TEXT, usos_tickets INT)
LANGUAGE sql STABLE AS $$
  SELECT cr.id_causa_categoria, cr.codigo, cr.nombre, cr.descripcion, cr.color, cr.orden, cr.activo,
     cr.es_sistema, cr.sugiere_rfc, cr.descripcion_ejemplo, 0 as usos_tickets
  FROM problema_causa_raiz_categoria cr
  ORDER BY cr.orden, cr.id_causa_categoria;
$$;

CREATE FUNCTION fn_problema_causa_raiz_categoria_listar_catalogos_problemas()
RETURNS TABLE (id_causa_categoria INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, sugiere_rfc BOOLEAN, descripcion_ejemplo TEXT, usos_tickets BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT cr.id_causa_categoria, cr.codigo, cr.nombre, cr.descripcion, cr.color, cr.orden, cr.activo,
     cr.es_sistema, cr.sugiere_rfc, cr.descripcion_ejemplo,
         (SELECT COUNT(*) FROM problema prob WHERE prob.metodo_analisis = cr.codigo) as usos_tickets
  FROM problema_causa_raiz_categoria cr
  ORDER BY cr.orden, cr.id_causa_categoria;
$$;

CREATE FUNCTION fn_problema_causa_raiz_categoria_obtener(p_id_causa_categoria INT)
RETURNS SETOF problema_causa_raiz_categoria
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_causa_raiz_categoria WHERE id_causa_categoria = p_id_causa_categoria;
$$;

CREATE FUNCTION fn_problema_cierre_aprobacion_listar()
RETURNS TABLE (id_cierre INT, decision VARCHAR, riesgo_aceptado TEXT, comentario TEXT, fecha_decision TIMESTAMPTZ,
               id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, aprobador_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT pc.id_cierre, pc.decision, pc.riesgo_aceptado, pc.comentario, pc.fecha_decision,
        p.id_problema, p.codigo_problema, p.titulo,
        CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
   FROM problema_cierre_aprobacion pc
   JOIN problema p ON p.id_problema = pc.id_problema
   LEFT JOIN usuario u ON u.id_usuario = pc.id_aprobador
  ORDER BY pc.fecha_decision DESC
  LIMIT 30;
$$;

CREATE FUNCTION fn_problema_codigo_cierre_activos()
RETURNS TABLE (id_codigo_cierre INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, requiere_solucion_permanente BOOLEAN, requiere_rfc_cerrada BOOLEAN,
               requiere_error_conocido BOOLEAN, cuenta_como_exito BOOLEAN, requiere_aprobacion_supervisor BOOLEAN,
               usos_tickets INT)
LANGUAGE sql STABLE AS $$
  SELECT cc.id_codigo_cierre, cc.codigo, cc.nombre, cc.descripcion, cc.color, cc.orden, cc.activo,
     cc.es_sistema, cc.requiere_solucion_permanente, cc.requiere_rfc_cerrada, cc.requiere_error_conocido,
     cc.cuenta_como_exito, cc.requiere_aprobacion_supervisor, 0 as usos_tickets
  FROM problema_codigo_cierre cc
  ORDER BY cc.orden, cc.id_codigo_cierre;
$$;

CREATE FUNCTION fn_problema_codigo_cierre_listar_catalogos_problemas()
RETURNS TABLE (id_codigo_cierre INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, requiere_solucion_permanente BOOLEAN, requiere_rfc_cerrada BOOLEAN,
               requiere_error_conocido BOOLEAN, cuenta_como_exito BOOLEAN, requiere_aprobacion_supervisor BOOLEAN,
               usos_tickets BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT cc.id_codigo_cierre, cc.codigo, cc.nombre, cc.descripcion, cc.color, cc.orden, cc.activo,
     cc.es_sistema, cc.requiere_solucion_permanente, cc.requiere_rfc_cerrada, cc.requiere_error_conocido,
     cc.cuenta_como_exito, cc.requiere_aprobacion_supervisor,
         (SELECT COUNT(*) FROM problema prob WHERE prob.codigo_problema = cc.codigo) as usos_tickets
  FROM problema_codigo_cierre cc
  ORDER BY cc.orden, cc.id_codigo_cierre;
$$;

CREATE FUNCTION fn_problema_codigo_cierre_obtener(p_id_codigo_cierre INT)
RETURNS SETOF problema_codigo_cierre
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_codigo_cierre WHERE id_codigo_cierre = p_id_codigo_cierre;
$$;

CREATE FUNCTION fn_problema_config_cmdb_listar()
RETURNS SETOF problema_config_cmdb
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_config_cmdb WHERE id_config = 1;
$$;

CREATE FUNCTION fn_problema_config_conocimiento_listar()
RETURNS SETOF problema_config_conocimiento
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_config_conocimiento WHERE id_config = 1;
$$;

CREATE FUNCTION fn_problema_config_incidentes_vinculados_listar()
RETURNS SETOF problema_config_incidentes_vinculados
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_config_incidentes_vinculados WHERE id_config = 1;
$$;

CREATE FUNCTION fn_problema_config_kedb_listar()
RETURNS SETOF problema_config_kedb
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_config_kedb WHERE id_config = 1;
$$;

CREATE FUNCTION fn_problema_config_rfc_listar()
RETURNS SETOF problema_config_rfc
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_config_rfc WHERE id_config = 1;
$$;

CREATE FUNCTION fn_problema_contar_problema_crear(p_year NUMERIC)
RETURNS TABLE (c BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as c FROM problema WHERE EXTRACT(YEAR FROM fecha_creacion) = p_year;
$$;

CREATE FUNCTION fn_problema_contar_valor_catalogo_eliminar(p_id_categoria INT)
RETURNS TABLE (count BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) as count FROM problema WHERE id_categoria = p_id_categoria;
$$;

CREATE FUNCTION fn_problema_es_del_supervisor(p_id_problema INT, p_id_supervisor INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM problema p JOIN departamento_ti d ON d.id_departamento = p.id_departamento
  WHERE p.id_problema = p_id_problema AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_problema_existe_problema(p_id_problema INT, p_id_usuario INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM problema p JOIN tecnico_detalle td ON td.id_departamento = p.id_departamento
  WHERE p.id_problema = p_id_problema AND td.id_usuario = p_id_usuario AND td.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_problema_existe_problema_actualizar(p_id_problema INT, p_id_perfil INT, p_id_usuario INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM problema p
     WHERE p.id_problema = p_id_problema
       AND CASE p_id_perfil::int
             WHEN 2 THEN EXISTS (SELECT 1 FROM tecnico_detalle td WHERE td.id_departamento = p.id_departamento AND td.id_usuario = p_id_usuario AND td.estado_registro = true)
             WHEN 4 THEN EXISTS (SELECT 1 FROM departamento_ti d WHERE d.id_departamento = p.id_departamento AND d.id_supervisor = p_id_usuario AND d.estado_registro = true)
             ELSE p.estado_registro END
  ) AS existe;
$$;

CREATE FUNCTION fn_problema_existe_problema_crear(p_id_ticket INT, p_id_departamento INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM ticket WHERE id_ticket = p_id_ticket AND id_departamento = p_id_departamento AND estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_problema_listar_analisis()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, causa_raiz TEXT,
               metodo_analisis VARCHAR, es_error_conocido BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre,
            p.causa_raiz, p.metodo_analisis, p.es_error_conocido
     FROM problema p
     WHERE p.estado_registro = true
     ORDER BY p.id_problema DESC
     LIMIT 100;
$$;

CREATE FUNCTION fn_problema_listar_asignacion()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, prioridad_nombre VARCHAR,
               id_usuario_asignado INT, asignado TEXT, id_departamento INT, departamento VARCHAR, id_prioridad INT,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre,
            pr.nombre AS prioridad_nombre,
            p.id_usuario_asignado, TRIM(CONCAT_WS(' ', u.nombres, u.apellido_paterno, u.apellido_materno)) AS asignado,
            p.id_departamento, d.nombre AS departamento,
            p.id_prioridad, p.fecha_creacion
     FROM problema p
     LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
     LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
     LEFT JOIN departamento_ti d ON d.id_departamento = p.id_departamento
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6)
     ORDER BY p.fecha_creacion ASC
     LIMIT 200;
$$;

CREATE FUNCTION fn_problema_listar_cambios_derivados()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre
     FROM problema p
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6)
       AND NOT EXISTS (
         SELECT 1 FROM cambio c WHERE c.id_problema_origen = p.id_problema AND c.estado_registro = true
       )
     ORDER BY p.fecha_creacion DESC
     LIMIT 50;
$$;

CREATE FUNCTION fn_problema_listar_candidatos()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_problema, codigo_problema, titulo FROM problema
  WHERE estado_registro = true ORDER BY id_problema DESC LIMIT 50;
$$;

CREATE FUNCTION fn_problema_listar_conocimiento()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, es_error_conocido BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre, p.es_error_conocido
     FROM problema p
     WHERE p.estado_registro = true AND p.id_estado IN (4,5,6)
       AND NOT EXISTS (
         SELECT 1 FROM articulo_conocimiento a
         WHERE a.id_problema_origen = p.id_problema AND a.estado_registro = true
       )
     ORDER BY p.fecha_modificacion DESC NULLS LAST
     LIMIT 50;
$$;

CREATE FUNCTION fn_problema_listar_de_tecnicos(p_id_usuario_asignado INT, p_id_departamento INT)
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, id_estado INT, causa_raiz TEXT,
               solucion_temporal TEXT, metodo_analisis VARCHAR, fecha_creacion TIMESTAMPTZ, tecnico_asignado TEXT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.descripcion, p.id_estado,
         p.causa_raiz, p.solucion_temporal, p.metodo_analisis, p.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_asignado
  FROM problema p
  LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
  WHERE p.estado_registro = true
    AND (
      p.id_usuario_asignado = p_id_usuario_asignado
      OR (p_id_departamento::int IS NOT NULL AND p.id_departamento = p_id_departamento)
    )
    AND p.id_estado IN (1, 2, 3, 4)
  ORDER BY p.id_estado DESC, p.fecha_creacion DESC
  LIMIT 5;
$$;

CREATE FUNCTION fn_problema_listar_del_departamento(p_id_usuario_asignado INT, p_id_departamento INT)
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, id_estado INT, causa_raiz TEXT,
               solucion_temporal TEXT, metodo_analisis VARCHAR, fecha_creacion TIMESTAMPTZ, tecnico_asignado TEXT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.descripcion, p.id_estado,
         p.causa_raiz, p.solucion_temporal, p.metodo_analisis, p.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_asignado
  FROM problema p
  LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
  WHERE p.estado_registro = true
    AND (
      p.id_usuario_asignado = p_id_usuario_asignado
      OR (p_id_departamento::int IS NOT NULL AND p.id_departamento = p_id_departamento)
    )
    AND p.id_estado IN (5, 6)
  ORDER BY p.fecha_creacion DESC
  LIMIT 8;
$$;

CREATE FUNCTION fn_problema_listar_problemas(p_id_estado INT, p_solo_kedb BOOLEAN, p_solo_mios BOOLEAN, p_id_usuario INT, p_id_perfil INT)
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
       CASE p.id_estado
         WHEN 1 THEN 'Registrado'
         WHEN 2 THEN 'En Investigación'
         WHEN 3 THEN 'Causa Raíz Identificada'
         WHEN 4 THEN 'Error Conocido (KEDB)'
         WHEN 5 THEN 'Resuelto'
         WHEN 6 THEN 'Cerrado'
         ELSE 'Desconocido'
       END AS estado_nombre,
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

CREATE FUNCTION fn_problema_listar_problemas_mayores()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, causa_raiz TEXT,
               solucion_temporal TEXT, solucion_definitiva TEXT, fecha_creacion TIMESTAMPTZ, fecha_modificacion TIMESTAMPTZ,
               impacto_nombre VARCHAR, prioridad_nombre VARCHAR, asignado_nombre TEXT, devoluciones INT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.descripcion, p.causa_raiz,
        p.solucion_temporal, p.solucion_definitiva, p.fecha_creacion, p.fecha_modificacion,
        it.nombre AS impacto_nombre, pt.nombre AS prioridad_nombre,
        CONCAT(u.nombres, ' ', u.apellido_paterno) AS asignado_nombre,
        (SELECT COUNT(*)::int FROM problema_cierre_aprobacion pc
          WHERE pc.id_problema = p.id_problema AND pc.decision = 'RECHAZADO') AS devoluciones
   FROM problema p
   LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
   LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
   LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
  WHERE p.estado_registro = true
    AND p.id_estado = 5
    AND (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1)
    AND NOT EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc
                     WHERE pc.id_problema = p.id_problema AND pc.decision = 'APROBADO')
  ORDER BY p.fecha_modificacion ASC NULLS FIRST;
$$;

CREATE FUNCTION fn_problema_listar_problemas_sin_asignar()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, descripcion TEXT, id_estado INT, id_prioridad INT,
               fecha_creacion TIMESTAMPTZ, prioridad_nombre VARCHAR, departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.descripcion,
         p.id_estado, p.id_prioridad, p.fecha_creacion,
         pt.nombre AS prioridad_nombre,
         d.nombre AS departamento_nombre
  FROM problema p
  LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  LEFT JOIN departamento_ti d ON d.id_departamento = p.id_departamento
  WHERE p.estado_registro = true
    AND (p.id_usuario_asignado IS NULL OR p.id_departamento IS NULL)
  ORDER BY p.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_problema_listar_todos_los_equipos_problemas()
RETURNS TABLE (id_departamento INT, total INT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_departamento, COUNT(p.id_problema)::int AS total
  FROM problema p
  WHERE p.estado_registro = true AND p.id_estado IN (1, 2, 3, 4) AND p.id_departamento IS NOT NULL
  GROUP BY p.id_departamento;
$$;

CREATE FUNCTION fn_problema_mayor_y_autorizado(p_id_problema INT)
RETURNS TABLE (es_mayor BOOLEAN, autorizado BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor,
        EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc
                 WHERE pc.id_problema = p.id_problema AND pc.decision = 'APROBADO') AS autorizado
   FROM problema p
   LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
   LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.id_problema = p_id_problema;
$$;

CREATE FUNCTION fn_problema_metodo_analisis_activos()
RETURNS TABLE (id_metodo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT, activo BOOLEAN,
               es_sistema BOOLEAN, plantilla_ayuda TEXT, usos_tickets INT)
LANGUAGE sql STABLE AS $$
  SELECT ma.id_metodo, ma.codigo, ma.nombre, ma.descripcion, ma.color, ma.orden, ma.activo, ma.es_sistema,
     ma.plantilla_ayuda, 0 as usos_tickets
  FROM problema_metodo_analisis ma
  ORDER BY ma.orden, ma.id_metodo;
$$;

CREATE FUNCTION fn_problema_metodo_analisis_listar_catalogos_problemas()
RETURNS TABLE (id_metodo INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT, activo BOOLEAN,
               es_sistema BOOLEAN, plantilla_ayuda TEXT, usos_tickets BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT ma.id_metodo, ma.codigo, ma.nombre, ma.descripcion, ma.color, ma.orden, ma.activo, ma.es_sistema,
     ma.plantilla_ayuda,
         (SELECT COUNT(*) FROM problema prob WHERE prob.metodo_analisis = ma.codigo) as usos_tickets
  FROM problema_metodo_analisis ma
  ORDER BY ma.orden, ma.id_metodo;
$$;

CREATE FUNCTION fn_problema_mismo_grupo_que_ticket(p_id_problema INT, p_id_ticket INT)
RETURNS TABLE (existe BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (
    SELECT 1 FROM problema p JOIN ticket t ON t.id_departamento = p.id_departamento
    WHERE p.id_problema = p_id_problema AND t.id_ticket = p_id_ticket AND t.estado_registro = true
  ) AS existe;
$$;

CREATE FUNCTION fn_problema_motivo_cancelacion_listar()
RETURNS TABLE (id_motivo_cancelacion INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, requiere_aprobacion BOOLEAN, usos_tickets INT)
LANGUAGE sql STABLE AS $$
  SELECT mc.id_motivo_cancelacion, mc.codigo, mc.nombre, mc.descripcion, mc.color, mc.orden, mc.activo,
     mc.es_sistema, mc.requiere_aprobacion, 0 as usos_tickets
  FROM problema_motivo_cancelacion mc
  ORDER BY mc.orden, mc.id_motivo_cancelacion;
$$;

CREATE FUNCTION fn_problema_motivo_espera_listar()
RETURNS TABLE (id_motivo_espera INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT,
               activo BOOLEAN, es_sistema BOOLEAN, pausa_reloj_resolucion BOOLEAN, requiere_fecha_reanudacion BOOLEAN,
               usos_tickets INT)
LANGUAGE sql STABLE AS $$
  SELECT me.id_motivo_espera, me.codigo, me.nombre, me.descripcion, me.color, me.orden, me.activo,
     me.es_sistema, me.pausa_reloj_resolucion, me.requiere_fecha_reanudacion, 0 as usos_tickets
  FROM problema_motivo_espera me
  ORDER BY me.orden, me.id_motivo_espera;
$$;

CREATE FUNCTION fn_problema_objetivo_tiempo_listar()
RETURNS TABLE (id_objetivo INT, id_prioridad INT, prioridad_nombre VARCHAR, color VARCHAR, nivel SMALLINT,
               primera_respuesta_horas INT, diagnostico_horas INT, resolucion_total_horas INT, descripcion_operativa TEXT,
               umbrales_alerta JSONB)
LANGUAGE sql STABLE AS $$
  SELECT o.id_objetivo, o.id_prioridad, pr.nombre AS prioridad_nombre, pr.color, pr.nivel,
         o.primera_respuesta_horas, o.diagnostico_horas, o.resolucion_total_horas,
         o.descripcion_operativa, o.umbrales_alerta
  FROM problema_objetivo_tiempo o
  LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = o.id_prioridad
  ORDER BY pr.nivel ASC NULLS LAST, o.id_objetivo ASC;
$$;

CREATE FUNCTION fn_problema_obtener_panel_problemas()
RETURNS TABLE (abiertos INT, sin_asignar INT, vencidos INT, por_vencer INT, kedb_marcados INT)
LANGUAGE sql STABLE AS $$
  SELECT
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6))::int AS abiertos,
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6) AND p.id_usuario_asignado IS NULL)::int AS sin_asignar,
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6) AND o.resolucion_total_horas IS NOT NULL
       AND p.fecha_creacion + (o.resolucion_total_horas || ' hours')::interval < now())::int AS vencidos,
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6) AND o.resolucion_total_horas IS NOT NULL
       AND p.fecha_creacion + (o.resolucion_total_horas || ' hours')::interval >= now()
       AND p.fecha_creacion + (o.resolucion_total_horas || ' hours')::interval < now() + interval '24 hours')::int AS por_vencer,
     COUNT(*) FILTER (WHERE p.es_error_conocido = true)::int AS kedb_marcados
  FROM problema p
  LEFT JOIN problema_objetivo_tiempo o ON o.id_prioridad = p.id_prioridad
  WHERE p.estado_registro = true;
$$;

CREATE FUNCTION fn_problema_obtener_problema(p_id_problema INT)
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
       CASE p.id_estado
         WHEN 1 THEN 'Registrado'
         WHEN 2 THEN 'En Investigación'
         WHEN 3 THEN 'Causa Raíz Identificada'
         WHEN 4 THEN 'Error Conocido (KEDB)'
         WHEN 5 THEN 'Resuelto'
         WHEN 6 THEN 'Cerrado'
         ELSE 'Desconocido'
       END AS estado_nombre,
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

CREATE FUNCTION fn_problema_obtener_problema_actualizar(p_id_problema INT)
RETURNS TABLE (id_estado INT, solucion_definitiva TEXT, solucion_temporal TEXT)
LANGUAGE sql STABLE AS $$
  SELECT id_estado, solucion_definitiva, solucion_temporal FROM problema WHERE id_problema = p_id_problema;
$$;

CREATE FUNCTION fn_problema_obtener_problema_resolver(p_id_problema INT)
RETURNS TABLE (id_estado INT, es_mayor BOOLEAN, id_usuario_asignado INT, autorizado BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT p.id_estado, (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor, p.id_usuario_asignado,
        EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc
                 WHERE pc.id_problema = p.id_problema AND pc.decision = 'APROBADO') AS autorizado
   FROM problema p
   LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
   LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.id_problema = p_id_problema AND p.estado_registro = true;
$$;

CREATE FUNCTION fn_problema_obtener_reportes_problemas()
RETURNS TABLE (total INT, abiertos INT, cerrados INT, kedb INT, con_causa_raiz INT, dias_cierre_promedio NUMERIC)
LANGUAGE sql STABLE AS $$
  SELECT
     COUNT(*)::int AS total,
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6))::int AS abiertos,
     COUNT(*) FILTER (WHERE p.id_estado IN (5,6))::int AS cerrados,
     COUNT(*) FILTER (WHERE p.es_error_conocido = true)::int AS kedb,
     COUNT(*) FILTER (WHERE p.causa_raiz IS NOT NULL AND p.causa_raiz <> '')::int AS con_causa_raiz,
     ROUND(AVG(EXTRACT(EPOCH FROM (p.fecha_modificacion - p.fecha_creacion))/86400) FILTER (WHERE p.id_estado IN (5,6))::numeric, 2) AS dias_cierre_promedio
  FROM problema p
  WHERE p.estado_registro = true;
$$;

CREATE FUNCTION fn_problema_origen_listar()
RETURNS TABLE (id_origen INT, codigo VARCHAR, nombre VARCHAR, descripcion TEXT, color VARCHAR, orden INT, activo BOOLEAN,
               es_sistema BOOLEAN, requiere_incidentes BOOLEAN, es_proactivo BOOLEAN, usos_tickets BIGINT)
LANGUAGE sql STABLE AS $$
  SELECT o.id_origen, o.codigo, o.nombre, o.descripcion, o.color, o.orden, o.activo, o.es_sistema,
     o.requiere_incidentes, o.es_proactivo,
         (SELECT COUNT(*) FROM problema prob WHERE prob.origen = o.codigo) as usos_tickets
  FROM problema_origen o
  ORDER BY o.orden, o.id_origen;
$$;

CREATE FUNCTION fn_problema_origen_obtener(p_id_origen INT)
RETURNS SETOF problema_origen
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_origen WHERE id_origen = p_id_origen;
$$;

CREATE FUNCTION fn_problema_panel_por_vencer()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, estado_nombre TEXT, prioridad_nombre VARCHAR,
               asignado TEXT, fecha_objetivo TIMESTAMPTZ, horas_restantes INT)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre,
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

CREATE FUNCTION fn_problema_panel_sin_asignar()
RETURNS TABLE (id_problema INT, codigo_problema VARCHAR, titulo VARCHAR, prioridad_nombre VARCHAR, estado_nombre TEXT,
               fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, pr.nombre AS prioridad_nombre,
            CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado_nombre, p.fecha_creacion
     FROM problema p
     LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6) AND p.id_usuario_asignado IS NULL
     ORDER BY p.fecha_creacion ASC
     LIMIT 10;
$$;

CREATE FUNCTION fn_problema_regla_umbral_listar_candidatos()
RETURNS TABLE (id_regla INT, nombre VARCHAR, agrupar_por VARCHAR, umbral_incidentes INT, ventana_horas INT, activa BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT id_regla, nombre, agrupar_por, umbral_incidentes, ventana_horas, activa
  FROM problema_regla_umbral ORDER BY orden ASC, id_regla ASC;
$$;

CREATE FUNCTION fn_problema_regla_umbral_listar_detectar_candidatos()
RETURNS TABLE (id_regla INT, nombre VARCHAR, agrupar_por VARCHAR, umbral_incidentes INT, ventana_horas INT,
               prioridad_minima VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_regla, nombre, agrupar_por, umbral_incidentes, ventana_horas, prioridad_minima
  FROM problema_regla_umbral
  WHERE activa = true
  ORDER BY orden ASC, id_regla ASC;
$$;

CREATE FUNCTION fn_problema_regla_umbral_listar_relaciones_problemas()
RETURNS TABLE (id_regla INT, nombre VARCHAR, descripcion TEXT, orden INT, activa BOOLEAN, estados_incluidos JSONB,
               prioridad_minima VARCHAR, servicios_incluidos JSONB, categorias_incluidas JSONB, agrupar_por VARCHAR,
               sensibilidad_texto VARCHAR, umbral_incidentes INT, ventana_horas INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT r.id_regla, r.nombre, r.descripcion, r.orden, r.activa, r.estados_incluidos, r.prioridad_minima,
     r.servicios_incluidos, r.categorias_incluidas, r.agrupar_por, r.sensibilidad_texto,
     r.umbral_incidentes, r.ventana_horas, r.fecha_creacion
  FROM problema_regla_umbral r
  ORDER BY r.orden ASC, r.id_regla ASC;
$$;

CREATE FUNCTION fn_problema_regla_umbral_listar_relaciones_publicar()
RETURNS SETOF problema_regla_umbral
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_regla_umbral ORDER BY orden;
$$;

CREATE FUNCTION fn_problema_regla_umbral_maximo()
RETURNS TABLE (n INT)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(MAX(orden), 0) + 1 AS n FROM problema_regla_umbral;
$$;

CREATE FUNCTION fn_problema_regla_umbral_obtener(p_id_regla INT)
RETURNS SETOF problema_regla_umbral
LANGUAGE sql STABLE AS $$
  SELECT * FROM problema_regla_umbral WHERE id_regla = p_id_regla;
$$;

CREATE FUNCTION fn_problema_relaciones_version_listar()
RETURNS TABLE (id_version INT, numero_version INT, estado VARCHAR, datos JSONB, motivo_cambio VARCHAR, creado_por INT,
               publicado_por INT, fecha_creacion TIMESTAMPTZ, fecha_publicacion TIMESTAMPTZ, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT v.id_version, v.numero_version, v.estado, v.datos, v.motivo_cambio, v.creado_por, v.publicado_por,
     v.fecha_creacion, v.fecha_publicacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM problema_relaciones_version v
  LEFT JOIN usuario u ON u.id_usuario = v.creado_por
  ORDER BY v.id_version DESC
  LIMIT 20;
$$;

CREATE FUNCTION fn_problema_relaciones_version_maximo()
RETURNS TABLE (max_v INT)
LANGUAGE sql STABLE AS $$
  SELECT MAX(numero_version) as max_v FROM problema_relaciones_version;
$$;

CREATE FUNCTION fn_problema_relaciones_version_obtener()
RETURNS TABLE (datos JSONB)
LANGUAGE sql STABLE AS $$
  SELECT datos FROM problema_relaciones_version WHERE estado = 'publicado' ORDER BY id_version DESC LIMIT 1;
$$;

CREATE FUNCTION fn_problema_reporte_estados()
RETURNS TABLE (estado TEXT, total INT)
LANGUAGE sql STABLE AS $$
  SELECT CASE p.id_estado
  WHEN 1 THEN 'Registrado'
  WHEN 2 THEN 'En investigación'
  WHEN 3 THEN 'Causa raíz identificada'
  WHEN 4 THEN 'Error conocido (KEDB)'
  WHEN 5 THEN 'Resuelto'
  WHEN 6 THEN 'Cerrado'
  ELSE 'Desconocido' END AS estado, COUNT(*)::int AS total
     FROM problema p WHERE p.estado_registro = true
     GROUP BY 1 ORDER BY 2 DESC;
$$;

CREATE FUNCTION fn_problema_reporte_prioridades()
RETURNS TABLE (prioridad VARCHAR, total INT)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(pr.nombre,'Sin prioridad') AS prioridad, COUNT(*)::int AS total
  FROM problema p
  LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
  WHERE p.estado_registro = true
  GROUP BY 1 ORDER BY 2 DESC;
$$;

CREATE FUNCTION fn_problema_titulo(p_id_problema INT)
RETURNS TABLE (titulo VARCHAR, descripcion TEXT)
LANGUAGE sql STABLE AS $$
  SELECT titulo, descripcion FROM problema WHERE id_problema = p_id_problema;
$$;

CREATE FUNCTION fn_servicio_catalogo_listar_catalogos_problemas()
RETURNS TABLE (id_servicio INT, codigo_servicio VARCHAR, nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT id_servicio, codigo_servicio, nombre FROM servicio_catalogo WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_servicio_catalogo_listar_relaciones_problemas()
RETURNS TABLE (id_servicio INT, nombre VARCHAR, codigo VARCHAR, es_activo BOOLEAN)
LANGUAGE sql STABLE AS $$
  SELECT id_servicio, nombre, codigo_servicio AS codigo, estado_registro AS es_activo
  FROM servicio_catalogo
  ORDER BY nombre ASC;
$$;

CREATE FUNCTION fn_ticket_listar_incidentes_cargar(p_dias TEXT, p_solo_sin_problema BOOLEAN)
RETURNS TABLE (id_ticket INT, codigo_ticket VARCHAR, titulo VARCHAR, servicio VARCHAR, categoria VARCHAR, ci VARCHAR,
               resolucion VARCHAR, fecha TIMESTAMPTZ, prioridad_nivel SMALLINT)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo,
         sc.nombre AS servicio,
         cat.nombre AS categoria,
         ci.codigo_ci AS ci,
         t.categoria_resolucion AS resolucion,
         t.fecha_creacion AS fecha,
         pt.nivel AS prioridad_nivel
  FROM ticket t
  JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'INCIDENTE'
  LEFT JOIN servicio_catalogo sc ON sc.id_servicio = t.id_servicio
  LEFT JOIN categoria_ticket cat ON cat.id_categoria = t.id_categoria
  LEFT JOIN elemento_configuracion ci ON ci.id_ci = t.id_ci
  LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = t.id_prioridad
  WHERE t.estado_registro = true
    AND t.fecha_creacion >= now() - (p_dias || ' days')::interval
    AND (NOT p_solo_sin_problema::boolean OR NOT EXISTS (SELECT 1 FROM problema_incidente pi WHERE pi.id_ticket = t.id_ticket));
$$;

CREATE FUNCTION fn_ticket_obtener_problema_crear(p_id_ticket INT)
RETURNS TABLE (id_departamento INT)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$$;

CREATE FUNCTION fn_usuario_listar_asignacion()
RETURNS TABLE (id_usuario INT, nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, TRIM(CONCAT_WS(' ', u.nombres, u.apellido_paterno, u.apellido_materno)) AS nombre
  FROM usuario u
  WHERE u.estado_registro = true
  ORDER BY nombre ASC;
$$;

CREATE FUNCTION fn_usuario_listar_departamentos_y_tecnicos()
RETURNS TABLE (id_usuario INT, nombre TEXT, correo VARCHAR, id_departamento INT, departamento_nombre VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo, u.id_departamento, d.nombre AS departamento_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 4, 10)
  ORDER BY u.nombres;
$$;

CREATE FUNCTION fn_version_borrador_detalle(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, instantanea JSONB, diferencias JSONB, motivo TEXT,
               id_usuario_creacion INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, instantanea, diferencias, motivo, id_usuario_creacion, fecha_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true
  ORDER BY id_version DESC
  LIMIT 1;
$$;

CREATE FUNCTION fn_version_historial_publicadas(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, es_publicada BOOLEAN, motivo TEXT, impacto_resumen TEXT,
               fecha_creacion TIMESTAMPTZ, autor_nombre TEXT)
LANGUAGE sql STABLE AS $$
  SELECT v.id_version, v.numero_version, v.es_publicada, v.motivo, v.impacto_resumen, v.fecha_creacion,
        CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_publicada = true
  ORDER BY v.numero_version DESC
  LIMIT 10;
$$;

CREATE FUNCTION fn_version_publicada_detalle(p_modulo TEXT, p_pantalla TEXT, p_pestana TEXT)
RETURNS TABLE (id_version INT, numero_version INT, instantanea JSONB, motivo TEXT, impacto_resumen TEXT,
               id_usuario_creacion INT, fecha_creacion TIMESTAMPTZ)
LANGUAGE sql STABLE AS $$
  SELECT id_version, numero_version, instantanea, motivo, impacto_resumen, id_usuario_creacion, fecha_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC
  LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- 8. Problemas: escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_articulo_conocimiento_crear(p_titulo VARCHAR, p_contenido_markdown TEXT, p_id_categoria INT, p_id_problema_origen INT, p_id_autor INT,
  OUT id_articulo INT, OUT codigo_articulo VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO articulo_conocimiento (codigo_articulo, titulo, contenido_markdown, id_categoria, id_problema_origen, estado_editorial, id_autor, usuario_creacion)
  VALUES (
    'KB-' || to_char(now(),'YYYY') || '-' || lpad((COALESCE((SELECT MAX(id_articulo) FROM articulo_conocimiento),0)+1)::text, 4, '0'),
    p_titulo, p_contenido_markdown, p_id_categoria, p_id_problema_origen, 'BORRADOR', p_id_autor, p_id_autor
  )
  RETURNING id_articulo, codigo_articulo
  INTO sp_articulo_conocimiento_crear.id_articulo, sp_articulo_conocimiento_crear.codigo_articulo;
END $$;

CREATE PROCEDURE sp_cambio_crear_cambio_desde_problema_crear(p_titulo VARCHAR, p_descripcion TEXT, p_tipo_cambio VARCHAR, p_justificacion TEXT, p_plan_implementacion TEXT,
  p_plan_reversion TEXT, p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ, p_id_problema_origen INT,
  p_id_usuario_solicitante INT, OUT id_cambio INT, OUT codigo_cambio VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio (codigo_cambio, titulo, descripcion, tipo_cambio, justificacion, plan_implementacion, plan_reversion, ventana_inicio, ventana_fin, id_problema_origen, id_estado, id_usuario_solicitante)
  VALUES (
    'RFC-' || to_char(now(),'YYYY') || '-' || lpad((COALESCE((SELECT MAX(id_cambio) FROM cambio),0)+1)::text, 4, '0'),
    p_titulo, p_descripcion, p_tipo_cambio, p_justificacion, p_plan_implementacion, p_plan_reversion, p_ventana_inicio, p_ventana_fin, p_id_problema_origen, 1, p_id_usuario_solicitante
  )
  RETURNING id_cambio, codigo_cambio
  INTO sp_cambio_crear_cambio_desde_problema_crear.id_cambio,
       sp_cambio_crear_cambio_desde_problema_crear.codigo_cambio;
END $$;

CREATE PROCEDURE sp_campo_personalizado_crear_campo_personalizado_crear(p_entidad VARCHAR, p_codigo VARCHAR, p_etiqueta VARCHAR, p_descripcion TEXT, p_tipo VARCHAR,
  p_propiedades JSONB, p_formularios_visibles JSONB, p_pestana_vista VARCHAR, p_seccion VARCHAR,
  p_obligatorio VARCHAR, p_reglas_condicionales JSONB, p_orden INT, p_usuario_creacion INT, OUT id_campo INT,
  OUT entidad VARCHAR, OUT codigo VARCHAR, OUT etiqueta VARCHAR, OUT descripcion TEXT, OUT tipo VARCHAR,
  OUT activo BOOLEAN, OUT propiedades JSONB, OUT formularios_visibles JSONB, OUT pestana_vista VARCHAR,
  OUT seccion VARCHAR, OUT obligatorio VARCHAR, OUT reglas_condicionales JSONB, OUT orden INT,
  OUT veces_usado INT, OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO campo_personalizado (
    entidad, codigo, etiqueta, descripcion, tipo, activo,
    propiedades, formularios_visibles, pestana_vista, seccion,
    obligatorio, reglas_condicionales, orden, usuario_creacion,
    fecha_creacion
  ) VALUES (p_entidad, p_codigo, p_etiqueta, p_descripcion, p_tipo, true, p_propiedades, p_formularios_visibles, p_pestana_vista, p_seccion, p_obligatorio, p_reglas_condicionales, p_orden, p_usuario_creacion, NOW())
  RETURNING id_campo, entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades, formularios_visibles,
         pestana_vista, seccion, obligatorio, reglas_condicionales, orden, veces_usado,
         usuario_creacion, fecha_creacion
  INTO sp_campo_personalizado_crear_campo_personalizado_crear.id_campo,
       sp_campo_personalizado_crear_campo_personalizado_crear.entidad,
       sp_campo_personalizado_crear_campo_personalizado_crear.codigo,
       sp_campo_personalizado_crear_campo_personalizado_crear.etiqueta,
       sp_campo_personalizado_crear_campo_personalizado_crear.descripcion,
       sp_campo_personalizado_crear_campo_personalizado_crear.tipo,
       sp_campo_personalizado_crear_campo_personalizado_crear.activo,
       sp_campo_personalizado_crear_campo_personalizado_crear.propiedades,
       sp_campo_personalizado_crear_campo_personalizado_crear.formularios_visibles,
       sp_campo_personalizado_crear_campo_personalizado_crear.pestana_vista,
       sp_campo_personalizado_crear_campo_personalizado_crear.seccion,
       sp_campo_personalizado_crear_campo_personalizado_crear.obligatorio,
       sp_campo_personalizado_crear_campo_personalizado_crear.reglas_condicionales,
       sp_campo_personalizado_crear_campo_personalizado_crear.orden,
       sp_campo_personalizado_crear_campo_personalizado_crear.veces_usado,
       sp_campo_personalizado_crear_campo_personalizado_crear.usuario_creacion,
       sp_campo_personalizado_crear_campo_personalizado_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_campo_personalizado_editar(p_etiqueta VARCHAR, p_descripcion TEXT, p_activo BOOLEAN, p_propiedades JSONB, p_formularios_visibles JSONB,
  p_pestana_vista VARCHAR, p_seccion VARCHAR, p_obligatorio VARCHAR, p_reglas_condicionales JSONB, p_orden INT,
  p_id_campo INT, OUT id_campo INT, OUT entidad VARCHAR, OUT codigo VARCHAR, OUT etiqueta VARCHAR,
  OUT descripcion TEXT, OUT tipo VARCHAR, OUT activo BOOLEAN, OUT propiedades JSONB,
  OUT formularios_visibles JSONB, OUT pestana_vista VARCHAR, OUT seccion VARCHAR, OUT obligatorio VARCHAR,
  OUT reglas_condicionales JSONB, OUT orden INT, OUT veces_usado INT, OUT usuario_creacion INT,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE campo_personalizado
  SET etiqueta = COALESCE(p_etiqueta, etiqueta),
      descripcion = COALESCE(p_descripcion, descripcion),
      activo = COALESCE(p_activo, activo),
      propiedades = COALESCE(p_propiedades, propiedades),
      formularios_visibles = COALESCE(p_formularios_visibles, formularios_visibles),
      pestana_vista = COALESCE(p_pestana_vista, pestana_vista),
      seccion = COALESCE(p_seccion, seccion),
      obligatorio = COALESCE(p_obligatorio, obligatorio),
      reglas_condicionales = COALESCE(p_reglas_condicionales, reglas_condicionales),
      orden = COALESCE(p_orden, orden)
  WHERE id_campo = p_id_campo
  RETURNING id_campo, entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades, formularios_visibles,
        pestana_vista, seccion, obligatorio, reglas_condicionales, orden, veces_usado,
        usuario_creacion, fecha_creacion
  INTO sp_campo_personalizado_editar.id_campo, sp_campo_personalizado_editar.entidad,
       sp_campo_personalizado_editar.codigo, sp_campo_personalizado_editar.etiqueta,
       sp_campo_personalizado_editar.descripcion, sp_campo_personalizado_editar.tipo,
       sp_campo_personalizado_editar.activo, sp_campo_personalizado_editar.propiedades,
       sp_campo_personalizado_editar.formularios_visibles, sp_campo_personalizado_editar.pestana_vista,
       sp_campo_personalizado_editar.seccion, sp_campo_personalizado_editar.obligatorio,
       sp_campo_personalizado_editar.reglas_condicionales, sp_campo_personalizado_editar.orden,
       sp_campo_personalizado_editar.veces_usado, sp_campo_personalizado_editar.usuario_creacion,
       sp_campo_personalizado_editar.fecha_creacion;
END $$;

CREATE PROCEDURE sp_campo_personalizado_editar_en_uso(p_activo BOOLEAN, p_obligatorio VARCHAR, p_propiedades JSONB, p_orden INT, p_descripcion TEXT, p_id_campo INT)
LANGUAGE sql AS $$
  UPDATE campo_personalizado
  SET activo = COALESCE(p_activo, activo),
      obligatorio = COALESCE(p_obligatorio, obligatorio),
      propiedades = COALESCE(p_propiedades, propiedades),
      orden = COALESCE(p_orden, orden),
      descripcion = COALESCE(p_descripcion, descripcion)
  WHERE id_campo = p_id_campo;
$$;

CREATE PROCEDURE sp_configuracion_sistema_guardar(p_valor JSONB, p_usuario_modificacion INT)
LANGUAGE sql AS $$
  INSERT INTO configuracion_sistema (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES ('matriz_problemas_config', 'PROBLEMAS', 'Configuración de matriz y priorización para el módulo de problemas', p_valor, p_usuario_modificacion, NOW())
  ON CONFLICT (clave) DO UPDATE SET
    valor = EXCLUDED.valor,
    usuario_modificacion = EXCLUDED.usuario_modificacion,
    fecha_modificacion = NOW();
$$;

CREATE PROCEDURE sp_error_conocido_crear(p_id_problema INT, p_codigo_kedb VARCHAR, p_titulo VARCHAR, p_sintomas TEXT, p_solucion_temporal TEXT,
  p_solucion_definitiva TEXT)
LANGUAGE sql AS $$
  INSERT INTO error_conocido (id_problema, codigo_kedb, titulo, sintomas, solucion_temporal, solucion_definitiva)
  VALUES (p_id_problema, p_codigo_kedb, p_titulo, p_sintomas, p_solucion_temporal, p_solucion_definitiva);
$$;

CREATE PROCEDURE sp_matriz_prioridad_guardar_compartida(p_nivel_impacto INT, p_nivel_urgencia INT, p_id_prioridad INT)
LANGUAGE sql AS $$
  INSERT INTO matriz_prioridad_institucional (entidad, nivel_impacto, nivel_urgencia, id_prioridad, fecha_modificacion)
  VALUES ('compartida', p_nivel_impacto, p_nivel_urgencia, p_id_prioridad, NOW())
  ON CONFLICT (entidad, nivel_impacto, nivel_urgencia) DO UPDATE SET
    id_prioridad = EXCLUDED.id_prioridad,
    fecha_modificacion = NOW();
$$;

CREATE PROCEDURE sp_matriz_prioridad_guardar_problemas(p_nivel_impacto INT, p_nivel_urgencia INT, p_id_prioridad INT)
LANGUAGE sql AS $$
  INSERT INTO matriz_prioridad_institucional (entidad, nivel_impacto, nivel_urgencia, id_prioridad, fecha_modificacion)
  VALUES ('problema', p_nivel_impacto, p_nivel_urgencia, p_id_prioridad, NOW())
  ON CONFLICT (entidad, nivel_impacto, nivel_urgencia) DO UPDATE SET
    id_prioridad = EXCLUDED.id_prioridad,
    fecha_modificacion = NOW();
$$;

CREATE PROCEDURE sp_plantilla_problema_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_activa BOOLEAN, p_id_categoria INT, p_perfiles_visibles JSONB,
  p_valores_prellenados JSONB, p_campos_bloqueados JSONB, p_tareas_incluidas JSONB, p_id_plantilla INT,
  OUT id_plantilla INT, OUT nombre VARCHAR, OUT descripcion TEXT, OUT activa BOOLEAN, OUT id_categoria INT,
  OUT perfiles_visibles JSONB, OUT valores_prellenados JSONB, OUT campos_bloqueados JSONB,
  OUT tareas_incluidas JSONB, OUT veces_usada INT, OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ,
  OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE plantilla_problema
  SET nombre = COALESCE(p_nombre, nombre),
      descripcion = COALESCE(p_descripcion, descripcion),
      activa = COALESCE(p_activa, activa),
      id_categoria = p_id_categoria,
      perfiles_visibles = COALESCE(p_perfiles_visibles, perfiles_visibles),
      valores_prellenados = COALESCE(p_valores_prellenados, valores_prellenados),
      campos_bloqueados = COALESCE(p_campos_bloqueados, campos_bloqueados),
      tareas_incluidas = COALESCE(p_tareas_incluidas, tareas_incluidas),
      fecha_modificacion = NOW()
  WHERE id_plantilla = p_id_plantilla
  RETURNING id_plantilla, nombre, descripcion, activa, id_categoria, perfiles_visibles, valores_prellenados,
        campos_bloqueados, tareas_incluidas, veces_usada, usuario_creacion, fecha_creacion,
        fecha_modificacion
  INTO sp_plantilla_problema_actualizar.id_plantilla, sp_plantilla_problema_actualizar.nombre,
       sp_plantilla_problema_actualizar.descripcion, sp_plantilla_problema_actualizar.activa,
       sp_plantilla_problema_actualizar.id_categoria, sp_plantilla_problema_actualizar.perfiles_visibles,
       sp_plantilla_problema_actualizar.valores_prellenados, sp_plantilla_problema_actualizar.campos_bloqueados,
       sp_plantilla_problema_actualizar.tareas_incluidas, sp_plantilla_problema_actualizar.veces_usada,
       sp_plantilla_problema_actualizar.usuario_creacion, sp_plantilla_problema_actualizar.fecha_creacion,
       sp_plantilla_problema_actualizar.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_plantilla_problema_crear(p_nombre VARCHAR, p_descripcion TEXT, p_activa BOOLEAN, p_id_categoria INT, p_perfiles_visibles JSONB,
  p_valores_prellenados JSONB, p_campos_bloqueados JSONB, p_tareas_incluidas JSONB, p_usuario_creacion INT,
  OUT id_plantilla INT, OUT nombre VARCHAR, OUT descripcion TEXT, OUT activa BOOLEAN, OUT id_categoria INT,
  OUT perfiles_visibles JSONB, OUT valores_prellenados JSONB, OUT campos_bloqueados JSONB,
  OUT tareas_incluidas JSONB, OUT veces_usada INT, OUT usuario_creacion INT, OUT fecha_creacion TIMESTAMPTZ,
  OUT fecha_modificacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO plantilla_problema (
    nombre, descripcion, activa, id_categoria, perfiles_visibles,
    valores_prellenados, campos_bloqueados, tareas_incluidas,
    usuario_creacion, fecha_creacion, fecha_modificacion
  ) VALUES (p_nombre, p_descripcion, p_activa, p_id_categoria, p_perfiles_visibles, p_valores_prellenados, p_campos_bloqueados, p_tareas_incluidas, p_usuario_creacion, NOW(), NOW())
  RETURNING id_plantilla, nombre, descripcion, activa, id_categoria, perfiles_visibles, valores_prellenados,
         campos_bloqueados, tareas_incluidas, veces_usada, usuario_creacion, fecha_creacion,
         fecha_modificacion
  INTO sp_plantilla_problema_crear.id_plantilla, sp_plantilla_problema_crear.nombre,
       sp_plantilla_problema_crear.descripcion, sp_plantilla_problema_crear.activa,
       sp_plantilla_problema_crear.id_categoria, sp_plantilla_problema_crear.perfiles_visibles,
       sp_plantilla_problema_crear.valores_prellenados, sp_plantilla_problema_crear.campos_bloqueados,
       sp_plantilla_problema_crear.tareas_incluidas, sp_plantilla_problema_crear.veces_usada,
       sp_plantilla_problema_crear.usuario_creacion, sp_plantilla_problema_crear.fecha_creacion,
       sp_plantilla_problema_crear.fecha_modificacion;
END $$;

CREATE PROCEDURE sp_plantilla_problema_eliminar(p_id_plantilla INT)
LANGUAGE sql AS $$
  DELETE FROM plantilla_problema WHERE id_plantilla = p_id_plantilla;
$$;

CREATE PROCEDURE sp_problema_actualizar_analisis_guardar(p_metodo_analisis VARCHAR, p_causa_raiz TEXT, p_es_error_conocido BOOLEAN, p_usuario_modificacion INT,
  p_id_problema INT)
LANGUAGE sql AS $$
  UPDATE problema
  SET metodo_analisis = p_metodo_analisis,
      causa_raiz = COALESCE(p_causa_raiz, causa_raiz),
      es_error_conocido = COALESCE(p_es_error_conocido, es_error_conocido),
      usuario_modificacion = p_usuario_modificacion,
      fecha_modificacion = now()
  WHERE id_problema = p_id_problema;
$$;

CREATE PROCEDURE sp_problema_actualizar_equipo_y_tecnico_problema_asignar(p_id_departamento INT, p_id_usuario_asignado INT, p_id_problema INT, OUT id_problema INT,
  OUT codigo_problema VARCHAR, OUT id_departamento INT, OUT id_usuario_asignado INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE problema
  SET id_departamento = p_id_departamento,
      id_usuario_asignado = COALESCE(p_id_usuario_asignado, id_usuario_asignado),
      fecha_modificacion = now()
  WHERE id_problema = p_id_problema AND estado_registro = true
  RETURNING id_problema, codigo_problema, id_departamento, id_usuario_asignado
  INTO sp_problema_actualizar_equipo_y_tecnico_problema_asignar.id_problema,
       sp_problema_actualizar_equipo_y_tecnico_problema_asignar.codigo_problema,
       sp_problema_actualizar_equipo_y_tecnico_problema_asignar.id_departamento,
       sp_problema_actualizar_equipo_y_tecnico_problema_asignar.id_usuario_asignado;
END $$;

CREATE PROCEDURE sp_problema_actualizar_problema_actualizar(p_id_estado INT, p_cambia_causa_raiz BOOLEAN, p_causa_raiz TEXT, p_cambia_metodo_analisis BOOLEAN,
  p_metodo_analisis VARCHAR, p_cambia_solucion_temporal BOOLEAN, p_solucion_temporal TEXT,
  p_cambia_es_error_conocido BOOLEAN, p_es_error_conocido BOOLEAN, p_cambia_solucion_definitiva BOOLEAN,
  p_solucion_definitiva TEXT, p_cambia_id_ci_afectado BOOLEAN, p_id_ci_afectado INT, p_usuario_modificacion INT,
  p_id_problema INT)
LANGUAGE sql AS $$
  UPDATE problema
    SET id_estado = COALESCE(p_id_estado, id_estado),
        causa_raiz = CASE WHEN p_cambia_causa_raiz::boolean THEN p_causa_raiz ELSE causa_raiz END,
        metodo_analisis = CASE WHEN p_cambia_metodo_analisis::boolean THEN p_metodo_analisis ELSE metodo_analisis END,
        solucion_temporal = CASE WHEN p_cambia_solucion_temporal::boolean THEN p_solucion_temporal ELSE solucion_temporal END,
        es_error_conocido = CASE WHEN p_cambia_es_error_conocido::boolean THEN p_es_error_conocido::boolean ELSE es_error_conocido END,
        solucion_definitiva = CASE WHEN p_cambia_solucion_definitiva::boolean THEN p_solucion_definitiva ELSE solucion_definitiva END,
        id_ci_afectado = CASE WHEN p_cambia_id_ci_afectado::boolean THEN p_id_ci_afectado::int ELSE id_ci_afectado END,
        usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_problema = p_id_problema;
$$;

CREATE PROCEDURE sp_problema_actualizar_problema_asignar(p_id_usuario_asignado INT, p_id_departamento INT, p_id_prioridad INT, p_usuario_modificacion INT,
  p_id_problema INT)
LANGUAGE sql AS $$
  UPDATE problema
  SET id_usuario_asignado = p_id_usuario_asignado,
      id_departamento = p_id_departamento,
      id_prioridad = COALESCE(p_id_prioridad, id_prioridad),
      usuario_modificacion = p_usuario_modificacion,
      fecha_modificacion = now()
  WHERE id_problema = p_id_problema;
$$;

CREATE PROCEDURE sp_problema_actualizar_valor_catalogo_fusionar(p_id_categoria INT, p_id_categoria_2 INT)
LANGUAGE sql AS $$
  UPDATE problema SET id_categoria = p_id_categoria WHERE id_categoria = p_id_categoria_2;
$$;

CREATE PROCEDURE sp_problema_analisis_crear(p_id_problema INT, p_metodo VARCHAR, p_cinco_porques JSONB, p_ishikawa JSONB, p_linea_tiempo JSONB,
  p_conclusion TEXT, p_id_usuario INT, OUT id_analisis INT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_analisis (id_problema, metodo, cinco_porques, ishikawa, linea_tiempo, conclusion, id_usuario)
  VALUES (p_id_problema, p_metodo, p_cinco_porques, p_ishikawa, p_linea_tiempo, p_conclusion, p_id_usuario)
  RETURNING id_analisis
  INTO sp_problema_analisis_crear.id_analisis;
END $$;

CREATE PROCEDURE sp_problema_cambiar_estado(p_id_estado INT, p_usuario_modificacion INT, p_id_problema INT)
LANGUAGE sql AS $$
  UPDATE problema SET id_estado = p_id_estado, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now() WHERE id_problema = p_id_problema;
$$;

CREATE PROCEDURE sp_problema_categoria_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_id_departamento_defecto INT,
  p_id_servicio_defecto INT, p_activo BOOLEAN, p_orden INT, p_id_categoria INT)
LANGUAGE sql AS $$
  UPDATE problema_categoria SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    id_departamento_defecto = p_id_departamento_defecto, id_servicio_defecto = p_id_servicio_defecto,
    activo = p_activo, orden = p_orden
  WHERE id_categoria = p_id_categoria;
$$;

CREATE PROCEDURE sp_problema_categoria_crear(p_id_padre INT, p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR,
  p_id_departamento_defecto INT, p_id_servicio_defecto INT, OUT id_categoria INT, OUT id_padre INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT, OUT color VARCHAR, OUT orden INT,
  OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT id_departamento_defecto INT, OUT id_usuario_defecto INT,
  OUT id_servicio_defecto INT, OUT id_plantilla_defecto INT, OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_categoria (id_padre, codigo, nombre, descripcion, color, id_departamento_defecto, id_servicio_defecto, activo, es_sistema)
  VALUES (p_id_padre, p_codigo, p_nombre, p_descripcion, p_color, p_id_departamento_defecto, p_id_servicio_defecto, true, false)
  RETURNING id_categoria, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema,
       id_departamento_defecto, id_usuario_defecto, id_servicio_defecto, id_plantilla_defecto,
       fecha_creacion
  INTO sp_problema_categoria_crear.id_categoria, sp_problema_categoria_crear.id_padre,
       sp_problema_categoria_crear.codigo, sp_problema_categoria_crear.nombre,
       sp_problema_categoria_crear.descripcion, sp_problema_categoria_crear.color, sp_problema_categoria_crear.orden,
       sp_problema_categoria_crear.activo, sp_problema_categoria_crear.es_sistema,
       sp_problema_categoria_crear.id_departamento_defecto, sp_problema_categoria_crear.id_usuario_defecto,
       sp_problema_categoria_crear.id_servicio_defecto, sp_problema_categoria_crear.id_plantilla_defecto,
       sp_problema_categoria_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_problema_categoria_desactivar(p_id_categoria INT)
LANGUAGE sql AS $$
  UPDATE problema_categoria SET activo = false WHERE id_categoria = p_id_categoria;
$$;

CREATE PROCEDURE sp_problema_categoria_eliminar(p_id_categoria INT)
LANGUAGE sql AS $$
  DELETE FROM problema_categoria WHERE id_categoria = p_id_categoria;
$$;

CREATE PROCEDURE sp_problema_causa_raiz_categoria_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_sugiere_rfc BOOLEAN, p_descripcion_ejemplo TEXT,
  p_activo BOOLEAN, p_orden INT, p_id_causa_categoria INT)
LANGUAGE sql AS $$
  UPDATE problema_causa_raiz_categoria SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    sugiere_rfc = p_sugiere_rfc, descripcion_ejemplo = p_descripcion_ejemplo, activo = p_activo, orden = p_orden
  WHERE id_causa_categoria = p_id_causa_categoria;
$$;

CREATE PROCEDURE sp_problema_causa_raiz_categoria_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_sugiere_rfc BOOLEAN,
  p_descripcion_ejemplo TEXT, OUT id_causa_categoria INT, OUT codigo VARCHAR, OUT nombre VARCHAR,
  OUT descripcion TEXT, OUT color VARCHAR, OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN,
  OUT sugiere_rfc BOOLEAN, OUT descripcion_ejemplo TEXT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_causa_raiz_categoria (codigo, nombre, descripcion, color, sugiere_rfc, descripcion_ejemplo, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_sugiere_rfc, p_descripcion_ejemplo, true, false)
  RETURNING id_causa_categoria, codigo, nombre, descripcion, color, orden, activo, es_sistema, sugiere_rfc,
       descripcion_ejemplo
  INTO sp_problema_causa_raiz_categoria_crear.id_causa_categoria, sp_problema_causa_raiz_categoria_crear.codigo,
       sp_problema_causa_raiz_categoria_crear.nombre, sp_problema_causa_raiz_categoria_crear.descripcion,
       sp_problema_causa_raiz_categoria_crear.color, sp_problema_causa_raiz_categoria_crear.orden,
       sp_problema_causa_raiz_categoria_crear.activo, sp_problema_causa_raiz_categoria_crear.es_sistema,
       sp_problema_causa_raiz_categoria_crear.sugiere_rfc, sp_problema_causa_raiz_categoria_crear.descripcion_ejemplo;
END $$;

CREATE PROCEDURE sp_problema_causa_raiz_categoria_eliminar(p_id_causa_categoria INT)
LANGUAGE sql AS $$
  DELETE FROM problema_causa_raiz_categoria WHERE id_causa_categoria = p_id_causa_categoria;
$$;

CREATE PROCEDURE sp_problema_cierre_aprobacion_crear(p_id_problema INT, p_decision VARCHAR, p_riesgo_aceptado TEXT, p_comentario TEXT, p_id_aprobador INT)
LANGUAGE sql AS $$
  INSERT INTO problema_cierre_aprobacion (id_problema, decision, riesgo_aceptado, comentario, id_aprobador)
  VALUES (p_id_problema, p_decision, p_riesgo_aceptado, p_comentario, p_id_aprobador);
$$;

CREATE PROCEDURE sp_problema_codigo_cierre_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_requiere_solucion_permanente BOOLEAN,
  p_requiere_rfc_cerrada BOOLEAN, p_requiere_error_conocido BOOLEAN, p_cuenta_como_exito BOOLEAN,
  p_requiere_aprobacion_supervisor BOOLEAN, p_activo BOOLEAN, p_orden INT, p_id_codigo_cierre INT)
LANGUAGE sql AS $$
  UPDATE problema_codigo_cierre SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    requiere_solucion_permanente = p_requiere_solucion_permanente, requiere_rfc_cerrada = p_requiere_rfc_cerrada,
    requiere_error_conocido = p_requiere_error_conocido, cuenta_como_exito = p_cuenta_como_exito,
    requiere_aprobacion_supervisor = p_requiere_aprobacion_supervisor, activo = p_activo, orden = p_orden
  WHERE id_codigo_cierre = p_id_codigo_cierre;
$$;

CREATE PROCEDURE sp_problema_codigo_cierre_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR,
  p_requiere_solucion_permanente BOOLEAN, p_requiere_rfc_cerrada BOOLEAN, p_requiere_error_conocido BOOLEAN,
  p_cuenta_como_exito BOOLEAN, p_requiere_aprobacion_supervisor BOOLEAN, OUT id_codigo_cierre INT,
  OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT, OUT color VARCHAR, OUT orden INT,
  OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT requiere_solucion_permanente BOOLEAN,
  OUT requiere_rfc_cerrada BOOLEAN, OUT requiere_error_conocido BOOLEAN, OUT cuenta_como_exito BOOLEAN,
  OUT requiere_aprobacion_supervisor BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_codigo_cierre (codigo, nombre, descripcion, color, requiere_solucion_permanente, requiere_rfc_cerrada, requiere_error_conocido, cuenta_como_exito, requiere_aprobacion_supervisor, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_requiere_solucion_permanente, p_requiere_rfc_cerrada, p_requiere_error_conocido, p_cuenta_como_exito, p_requiere_aprobacion_supervisor, true, false)
  RETURNING id_codigo_cierre, codigo, nombre, descripcion, color, orden, activo, es_sistema,
       requiere_solucion_permanente, requiere_rfc_cerrada, requiere_error_conocido,
       cuenta_como_exito, requiere_aprobacion_supervisor
  INTO sp_problema_codigo_cierre_crear.id_codigo_cierre, sp_problema_codigo_cierre_crear.codigo,
       sp_problema_codigo_cierre_crear.nombre, sp_problema_codigo_cierre_crear.descripcion,
       sp_problema_codigo_cierre_crear.color, sp_problema_codigo_cierre_crear.orden,
       sp_problema_codigo_cierre_crear.activo, sp_problema_codigo_cierre_crear.es_sistema,
       sp_problema_codigo_cierre_crear.requiere_solucion_permanente,
       sp_problema_codigo_cierre_crear.requiere_rfc_cerrada, sp_problema_codigo_cierre_crear.requiere_error_conocido,
       sp_problema_codigo_cierre_crear.cuenta_como_exito,
       sp_problema_codigo_cierre_crear.requiere_aprobacion_supervisor;
END $$;

CREATE PROCEDURE sp_problema_codigo_cierre_eliminar(p_id_codigo_cierre INT)
LANGUAGE sql AS $$
  DELETE FROM problema_codigo_cierre WHERE id_codigo_cierre = p_id_codigo_cierre;
$$;

CREATE PROCEDURE sp_problema_config_cmdb_actualizar_borrador_relaciones(p_herencia_ci_desde_incidentes BOOLEAN, p_validar_relacion_ci_servicio VARCHAR, p_clases_ci_permitidas JSONB,
  p_maximo_ci_por_problema INT, p_mostrar_marca_problema_abierto BOOLEAN, p_mostrar_marca_ke_vigente BOOLEAN,
  p_sugerir_impacto_alto_si_criticidad_mayor VARCHAR, p_servicio_critico_activa_problema_mayor BOOLEAN,
  p_accion_baja_ci_con_problemas VARCHAR)
LANGUAGE sql AS $$
  UPDATE problema_config_cmdb
  SET herencia_ci_desde_incidentes = p_herencia_ci_desde_incidentes, validar_relacion_ci_servicio = p_validar_relacion_ci_servicio,
      clases_ci_permitidas = p_clases_ci_permitidas, maximo_ci_por_problema = p_maximo_ci_por_problema,
      mostrar_marca_problema_abierto = p_mostrar_marca_problema_abierto, mostrar_marca_ke_vigente = p_mostrar_marca_ke_vigente,
      sugerir_impacto_alto_si_criticidad_mayor = p_sugerir_impacto_alto_si_criticidad_mayor, servicio_critico_activa_problema_mayor = p_servicio_critico_activa_problema_mayor,
      accion_baja_ci_con_problemas = p_accion_baja_ci_con_problemas, fecha_actualizacion = NOW()
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_cmdb_actualizar_fabrica_relaciones()
LANGUAGE sql AS $$
  UPDATE problema_config_cmdb
  SET herencia_ci_desde_incidentes = true, validar_relacion_ci_servicio = 'avisar', maximo_ci_por_problema = 100
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_conocimiento_actualizar(p_generar_al_publicar_ke BOOLEAN, p_generar_al_resolver BOOLEAN, p_generar_al_cerrar BOOLEAN,
  p_solo_manual BOOLEAN, p_tipo_articulo_por_evento JSONB, p_plantilla_mapeo JSONB, p_audiencia_defecto VARCHAR,
  p_id_categoria_defecto INT, p_responsable_revision VARCHAR, p_articulo_obligatorio_para_cerrar BOOLEAN,
  p_excepciones_codigos_cierre JSONB, p_estado_inicial_borrador VARCHAR)
LANGUAGE sql AS $$
  UPDATE problema_config_conocimiento
  SET generar_al_publicar_ke = p_generar_al_publicar_ke, generar_al_resolver = p_generar_al_resolver, generar_al_cerrar = p_generar_al_cerrar,
      solo_manual = p_solo_manual, tipo_articulo_por_evento = p_tipo_articulo_por_evento, plantilla_mapeo = p_plantilla_mapeo,
      audiencia_defecto = p_audiencia_defecto, id_categoria_defecto = p_id_categoria_defecto, responsable_revision = p_responsable_revision,
      articulo_obligatorio_para_cerrar = p_articulo_obligatorio_para_cerrar, excepciones_codigos_cierre = p_excepciones_codigos_cierre,
      estado_inicial_borrador = p_estado_inicial_borrador, fecha_actualizacion = NOW()
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_incidentes_vinculados_actualizar(p_tipos_vinculo JSONB, p_estados_incidente_permitidos JSONB, p_max_incidentes_por_problema INT,
  p_permitir_vinculo_multiple_abierto BOOLEAN, p_heredar_servicio BOOLEAN, p_heredar_ci BOOLEAN,
  p_heredar_categoria BOOLEAN, p_perfiles_desvincular JSONB, p_motivo_desvincular_obligatorio BOOLEAN,
  p_mostrar_aviso_incidente BOOLEAN, p_mostrar_solucion_temporal_incidente BOOLEAN,
  p_audiencia_solucion_temporal_mesa BOOLEAN, p_audiencia_solucion_temporal_tecnicos BOOLEAN,
  p_audiencia_solucion_temporal_solicitante BOOLEAN, p_sugerir_problema_registro_incidente BOOLEAN,
  p_accion_error_conocido VARCHAR, p_politica_cierre VARCHAR, p_codigo_resolucion_masiva VARCHAR,
  p_plantilla_nota_masiva TEXT, p_notificar_solicitantes_masiva BOOLEAN,
  p_exigir_sin_incidentes_abiertos BOOLEAN)
LANGUAGE sql AS $$
  UPDATE problema_config_incidentes_vinculados
  SET tipos_vinculo = p_tipos_vinculo, estados_incidente_permitidos = p_estados_incidente_permitidos, max_incidentes_por_problema = p_max_incidentes_por_problema,
      permitir_vinculo_multiple_abierto = p_permitir_vinculo_multiple_abierto, heredar_servicio = p_heredar_servicio, heredar_ci = p_heredar_ci, heredar_categoria = p_heredar_categoria,
      perfiles_desvincular = p_perfiles_desvincular, motivo_desvincular_obligatorio = p_motivo_desvincular_obligatorio, mostrar_aviso_incidente = p_mostrar_aviso_incidente,
      mostrar_solucion_temporal_incidente = p_mostrar_solucion_temporal_incidente, audiencia_solucion_temporal_mesa = p_audiencia_solucion_temporal_mesa, audiencia_solucion_temporal_tecnicos = p_audiencia_solucion_temporal_tecnicos,
      audiencia_solucion_temporal_solicitante = p_audiencia_solucion_temporal_solicitante, sugerir_problema_registro_incidente = p_sugerir_problema_registro_incidente,
      accion_error_conocido = p_accion_error_conocido, politica_cierre = p_politica_cierre, codigo_resolucion_masiva = p_codigo_resolucion_masiva,
      plantilla_nota_masiva = p_plantilla_nota_masiva, notificar_solicitantes_masiva = p_notificar_solicitantes_masiva, exigir_sin_incidentes_abiertos = p_exigir_sin_incidentes_abiertos,
      fecha_actualizacion = NOW()
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_incidentes_vinculados_actualizar_fabrica()
LANGUAGE sql AS $$
  UPDATE problema_config_incidentes_vinculados
  SET tipos_vinculo = '["Causado por el problema", "Relacionado", "Posible causa"]',
      max_incidentes_por_problema = 500, politica_cierre = 'C_resolucion_asistida',
      mostrar_aviso_incidente = true, mostrar_solucion_temporal_incidente = true,
      accion_error_conocido = 'agregar_nota_workaround'
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_incidentes_vinculados_restaurar(p_tipos_vinculo JSONB, p_politica_cierre VARCHAR)
LANGUAGE sql AS $$
  UPDATE problema_config_incidentes_vinculados SET tipos_vinculo = p_tipos_vinculo, politica_cierre = p_politica_cierre WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_kedb_actualizar_borrador_relaciones(p_req_solucion_temporal BOOLEAN, p_req_sintomas BOOLEAN, p_req_servicio_ci BOOLEAN, p_req_causa_raiz BOOLEAN,
  p_req_instrucciones_paso_paso BOOLEAN, p_req_aprobacion_gestor BOOLEAN, p_perfil_aprobador INT,
  p_estados_ciclo JSONB, p_publicacion_directa_perfiles JSONB, p_revision_periodica_meses INT,
  p_recordatorio_dias_antes INT, p_pasar_a_revision_si_vence BOOLEAN,
  p_retiro_automatico_solucion_permanente BOOLEAN, p_audiencia_mesa_servicio BOOLEAN,
  p_audiencia_tecnicos_todos BOOLEAN, p_audiencia_tecnicos_grupo BOOLEAN,
  p_audiencia_autoservicio_portal BOOLEAN, p_sugerir_ke_en_incidente BOOLEAN, p_peso_servicio INT,
  p_peso_categoria INT, p_peso_ci INT, p_peso_clase_ci INT, p_peso_palabras_titulo INT,
  p_peso_palabras_descripcion INT, p_umbral_minimo_coincidencia INT, p_maximo_sugerencias INT, p_campos_ke JSONB)
LANGUAGE sql AS $$
  UPDATE problema_config_kedb
  SET req_solucion_temporal = p_req_solucion_temporal, req_sintomas = p_req_sintomas, req_servicio_ci = p_req_servicio_ci, req_causa_raiz = p_req_causa_raiz,
      req_instrucciones_paso_paso = p_req_instrucciones_paso_paso, req_aprobacion_gestor = p_req_aprobacion_gestor, perfil_aprobador = p_perfil_aprobador,
      estados_ciclo = p_estados_ciclo, publicacion_directa_perfiles = p_publicacion_directa_perfiles, revision_periodica_meses = p_revision_periodica_meses,
      recordatorio_dias_antes = p_recordatorio_dias_antes, pasar_a_revision_si_vence = p_pasar_a_revision_si_vence, retiro_automatico_solucion_permanente = p_retiro_automatico_solucion_permanente,
      audiencia_mesa_servicio = p_audiencia_mesa_servicio, audiencia_tecnicos_todos = p_audiencia_tecnicos_todos, audiencia_tecnicos_grupo = p_audiencia_tecnicos_grupo,
      audiencia_autoservicio_portal = p_audiencia_autoservicio_portal, sugerir_ke_en_incidente = p_sugerir_ke_en_incidente, peso_servicio = p_peso_servicio,
      peso_categoria = p_peso_categoria, peso_ci = p_peso_ci, peso_clase_ci = p_peso_clase_ci, peso_palabras_titulo = p_peso_palabras_titulo,
      peso_palabras_descripcion = p_peso_palabras_descripcion, umbral_minimo_coincidencia = p_umbral_minimo_coincidencia, maximo_sugerencias = p_maximo_sugerencias,
      campos_ke = p_campos_ke, fecha_actualizacion = NOW()
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_kedb_actualizar_fabrica_relaciones()
LANGUAGE sql AS $$
  UPDATE problema_config_kedb
  SET req_solucion_temporal = true, req_sintomas = true, req_servicio_ci = true,
      req_causa_raiz = false, revision_periodica_meses = 6, umbral_minimo_coincidencia = 60
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_rfc_actualizar_borrador_relaciones(p_exigir_rfc_para_pendiente_cambio BOOLEAN, p_permitir_varias_rfc BOOLEAN, p_maximo_rfc INT,
  p_tipo_cambio_sugerido VARCHAR, p_regla_p1_riesgo_recurrencia BOOLEAN, p_mapeo_campos JSONB,
  p_exigir_todas_rfc_implementadas_exito BOOLEAN, p_accion_rfc_fallida VARCHAR,
  p_crear_tarea_rfc_fallida BOOLEAN, p_plantilla_tarea_rfc_fallida VARCHAR, p_notificar_roles_rfc_fallida JSONB,
  p_pasar_automatico_a_resuelto BOOLEAN, p_verificacion_post_cambio_dias INT,
  p_sincronizacion_tiempo_real BOOLEAN)
LANGUAGE sql AS $$
  UPDATE problema_config_rfc
  SET exigir_rfc_para_pendiente_cambio = p_exigir_rfc_para_pendiente_cambio, permitir_varias_rfc = p_permitir_varias_rfc, maximo_rfc = p_maximo_rfc,
      tipo_cambio_sugerido = p_tipo_cambio_sugerido, regla_p1_riesgo_recurrencia = p_regla_p1_riesgo_recurrencia, mapeo_campos = p_mapeo_campos,
      exigir_todas_rfc_implementadas_exito = p_exigir_todas_rfc_implementadas_exito, accion_rfc_fallida = p_accion_rfc_fallida,
      crear_tarea_rfc_fallida = p_crear_tarea_rfc_fallida, plantilla_tarea_rfc_fallida = p_plantilla_tarea_rfc_fallida,
      notificar_roles_rfc_fallida = p_notificar_roles_rfc_fallida, pasar_automatico_a_resuelto = p_pasar_automatico_a_resuelto,
      verificacion_post_cambio_dias = p_verificacion_post_cambio_dias, sincronizacion_tiempo_real = p_sincronizacion_tiempo_real,
      fecha_actualizacion = NOW()
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_config_rfc_actualizar_fabrica_relaciones()
LANGUAGE sql AS $$
  UPDATE problema_config_rfc
  SET exigir_rfc_para_pendiente_cambio = true, maximo_rfc = 5, tipo_cambio_sugerido = 'Normal'
  WHERE id_config = 1;
$$;

CREATE PROCEDURE sp_problema_crear_convertir_candidato(p_titulo VARCHAR, p_descripcion TEXT, p_id_impacto INT, p_id_urgencia INT, p_id_prioridad INT,
  p_usuario_creacion INT, OUT id_problema INT, OUT codigo_problema VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema (codigo_problema, titulo, descripcion, id_impacto, id_urgencia, id_prioridad, id_estado, usuario_creacion)
  VALUES (
    'PRB-' || to_char(now(),'YYYY') || '-' || lpad((COALESCE((SELECT MAX(id_problema) FROM problema),0)+1)::text, 4, '0'),
    p_titulo, p_descripcion, p_id_impacto, p_id_urgencia, p_id_prioridad, 1, p_usuario_creacion
  )
  RETURNING id_problema, codigo_problema
  INTO sp_problema_crear_convertir_candidato.id_problema, sp_problema_crear_convertir_candidato.codigo_problema;
END $$;

CREATE PROCEDURE sp_problema_crear_problema_crear(p_codigo_problema VARCHAR, p_titulo VARCHAR, p_descripcion TEXT, p_id_impacto INT, p_id_urgencia INT,
  p_id_prioridad INT, p_id_estado INT, p_metodo_analisis VARCHAR, p_id_ci_afectado INT,
  p_id_usuario_asignado INT, p_id_departamento INT, p_causa_raiz TEXT, p_solucion_temporal TEXT,
  p_es_error_conocido BOOLEAN, p_usuario_creacion INT, OUT id_problema INT, OUT codigo_problema VARCHAR)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema (
    codigo_problema,
    titulo,
    descripcion,
    id_impacto,
    id_urgencia,
    id_prioridad,
    id_estado,
    metodo_analisis,
    id_ci_afectado,
    id_usuario_asignado,
    id_departamento,
    causa_raiz,
    solucion_temporal,
    es_error_conocido,
    usuario_creacion
  ) VALUES (
    p_codigo_problema, p_titulo, p_descripcion, p_id_impacto, p_id_urgencia, p_id_prioridad, p_id_estado, p_metodo_analisis, p_id_ci_afectado, p_id_usuario_asignado, p_id_departamento, p_causa_raiz, p_solucion_temporal, p_es_error_conocido, p_usuario_creacion
  ) RETURNING id_problema, codigo_problema
  INTO sp_problema_crear_problema_crear.id_problema, sp_problema_crear_problema_crear.codigo_problema;
END $$;

CREATE PROCEDURE sp_problema_incidente_crear(p_id_problema INT, p_id_ticket INT)
LANGUAGE sql AS $$
  INSERT INTO problema_incidente (id_problema, id_ticket) VALUES (p_id_problema, p_id_ticket) ON CONFLICT DO NOTHING;
$$;

CREATE PROCEDURE sp_problema_marcar_error_conocido(p_id_problema INT)
LANGUAGE sql AS $$
  UPDATE problema SET es_error_conocido = true, id_estado = 4 WHERE id_problema = p_id_problema;
$$;

CREATE PROCEDURE sp_problema_metodo_analisis_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_plantilla_ayuda TEXT, p_activo BOOLEAN, p_orden INT,
  p_id_metodo INT)
LANGUAGE sql AS $$
  UPDATE problema_metodo_analisis SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    plantilla_ayuda = p_plantilla_ayuda, activo = p_activo, orden = p_orden
  WHERE id_metodo = p_id_metodo;
$$;

CREATE PROCEDURE sp_problema_metodo_analisis_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_plantilla_ayuda TEXT,
  OUT id_metodo INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT, OUT color VARCHAR,
  OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT plantilla_ayuda TEXT)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_metodo_analisis (codigo, nombre, descripcion, color, plantilla_ayuda, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_plantilla_ayuda, true, false)
  RETURNING id_metodo, codigo, nombre, descripcion, color, orden, activo, es_sistema, plantilla_ayuda
  INTO sp_problema_metodo_analisis_crear.id_metodo, sp_problema_metodo_analisis_crear.codigo,
       sp_problema_metodo_analisis_crear.nombre, sp_problema_metodo_analisis_crear.descripcion,
       sp_problema_metodo_analisis_crear.color, sp_problema_metodo_analisis_crear.orden,
       sp_problema_metodo_analisis_crear.activo, sp_problema_metodo_analisis_crear.es_sistema,
       sp_problema_metodo_analisis_crear.plantilla_ayuda;
END $$;

CREATE PROCEDURE sp_problema_metodo_analisis_eliminar(p_id_metodo INT)
LANGUAGE sql AS $$
  DELETE FROM problema_metodo_analisis WHERE id_metodo = p_id_metodo;
$$;

CREATE PROCEDURE sp_problema_motivo_cancelacion_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_requiere_aprobacion BOOLEAN, p_activo BOOLEAN,
  p_orden INT, p_id_motivo_cancelacion INT)
LANGUAGE sql AS $$
  UPDATE problema_motivo_cancelacion SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    requiere_aprobacion = p_requiere_aprobacion, activo = p_activo, orden = p_orden
  WHERE id_motivo_cancelacion = p_id_motivo_cancelacion;
$$;

CREATE PROCEDURE sp_problema_motivo_cancelacion_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_requiere_aprobacion BOOLEAN,
  OUT id_motivo_cancelacion INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT,
  OUT color VARCHAR, OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT requiere_aprobacion BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_motivo_cancelacion (codigo, nombre, descripcion, color, requiere_aprobacion, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_requiere_aprobacion, true, false)
  RETURNING id_motivo_cancelacion, codigo, nombre, descripcion, color, orden, activo, es_sistema,
       requiere_aprobacion
  INTO sp_problema_motivo_cancelacion_crear.id_motivo_cancelacion, sp_problema_motivo_cancelacion_crear.codigo,
       sp_problema_motivo_cancelacion_crear.nombre, sp_problema_motivo_cancelacion_crear.descripcion,
       sp_problema_motivo_cancelacion_crear.color, sp_problema_motivo_cancelacion_crear.orden,
       sp_problema_motivo_cancelacion_crear.activo, sp_problema_motivo_cancelacion_crear.es_sistema,
       sp_problema_motivo_cancelacion_crear.requiere_aprobacion;
END $$;

CREATE PROCEDURE sp_problema_motivo_cancelacion_eliminar(p_id_motivo_cancelacion INT)
LANGUAGE sql AS $$
  DELETE FROM problema_motivo_cancelacion WHERE id_motivo_cancelacion = p_id_motivo_cancelacion;
$$;

CREATE PROCEDURE sp_problema_motivo_espera_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_pausa_reloj_resolucion BOOLEAN,
  p_requiere_fecha_reanudacion BOOLEAN, p_activo BOOLEAN, p_orden INT, p_id_motivo_espera INT)
LANGUAGE sql AS $$
  UPDATE problema_motivo_espera SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    pausa_reloj_resolucion = p_pausa_reloj_resolucion, requiere_fecha_reanudacion = p_requiere_fecha_reanudacion, activo = p_activo, orden = p_orden
  WHERE id_motivo_espera = p_id_motivo_espera;
$$;

CREATE PROCEDURE sp_problema_motivo_espera_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_pausa_reloj_resolucion BOOLEAN,
  p_requiere_fecha_reanudacion BOOLEAN, OUT id_motivo_espera INT, OUT codigo VARCHAR, OUT nombre VARCHAR,
  OUT descripcion TEXT, OUT color VARCHAR, OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN,
  OUT pausa_reloj_resolucion BOOLEAN, OUT requiere_fecha_reanudacion BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_motivo_espera (codigo, nombre, descripcion, color, pausa_reloj_resolucion, requiere_fecha_reanudacion, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_pausa_reloj_resolucion, p_requiere_fecha_reanudacion, true, false)
  RETURNING id_motivo_espera, codigo, nombre, descripcion, color, orden, activo, es_sistema,
       pausa_reloj_resolucion, requiere_fecha_reanudacion
  INTO sp_problema_motivo_espera_crear.id_motivo_espera, sp_problema_motivo_espera_crear.codigo,
       sp_problema_motivo_espera_crear.nombre, sp_problema_motivo_espera_crear.descripcion,
       sp_problema_motivo_espera_crear.color, sp_problema_motivo_espera_crear.orden,
       sp_problema_motivo_espera_crear.activo, sp_problema_motivo_espera_crear.es_sistema,
       sp_problema_motivo_espera_crear.pausa_reloj_resolucion,
       sp_problema_motivo_espera_crear.requiere_fecha_reanudacion;
END $$;

CREATE PROCEDURE sp_problema_motivo_espera_eliminar(p_id_motivo_espera INT)
LANGUAGE sql AS $$
  DELETE FROM problema_motivo_espera WHERE id_motivo_espera = p_id_motivo_espera;
$$;

CREATE PROCEDURE sp_problema_objetivo_tiempo_actualizar(p_primera_respuesta_horas INT, p_diagnostico_horas INT, p_resolucion_total_horas INT,
  p_descripcion_operativa TEXT, p_umbrales_alerta JSONB, p_id_objetivo INT)
LANGUAGE sql AS $$
  UPDATE problema_objetivo_tiempo
  SET primera_respuesta_horas = p_primera_respuesta_horas,
      diagnostico_horas = p_diagnostico_horas,
      resolucion_total_horas = p_resolucion_total_horas,
      descripcion_operativa = p_descripcion_operativa,
      umbrales_alerta = p_umbrales_alerta,
      fecha_modificacion = now()
  WHERE id_objetivo = p_id_objetivo;
$$;

CREATE PROCEDURE sp_problema_origen_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_requiere_incidentes BOOLEAN, p_es_proactivo BOOLEAN,
  p_activo BOOLEAN, p_orden INT, p_id_origen INT)
LANGUAGE sql AS $$
  UPDATE problema_origen SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    requiere_incidentes = p_requiere_incidentes, es_proactivo = p_es_proactivo, activo = p_activo, orden = p_orden
  WHERE id_origen = p_id_origen;
$$;

CREATE PROCEDURE sp_problema_origen_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_descripcion TEXT, p_color VARCHAR, p_requiere_incidentes BOOLEAN,
  p_es_proactivo BOOLEAN, OUT id_origen INT, OUT codigo VARCHAR, OUT nombre VARCHAR, OUT descripcion TEXT,
  OUT color VARCHAR, OUT orden INT, OUT activo BOOLEAN, OUT es_sistema BOOLEAN, OUT requiere_incidentes BOOLEAN,
  OUT es_proactivo BOOLEAN)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_origen (codigo, nombre, descripcion, color, requiere_incidentes, es_proactivo, activo, es_sistema)
  VALUES (p_codigo, p_nombre, p_descripcion, p_color, p_requiere_incidentes, p_es_proactivo, true, false)
  RETURNING id_origen, codigo, nombre, descripcion, color, orden, activo, es_sistema, requiere_incidentes,
       es_proactivo
  INTO sp_problema_origen_crear.id_origen, sp_problema_origen_crear.codigo, sp_problema_origen_crear.nombre,
       sp_problema_origen_crear.descripcion, sp_problema_origen_crear.color, sp_problema_origen_crear.orden,
       sp_problema_origen_crear.activo, sp_problema_origen_crear.es_sistema,
       sp_problema_origen_crear.requiere_incidentes, sp_problema_origen_crear.es_proactivo;
END $$;

CREATE PROCEDURE sp_problema_origen_eliminar(p_id_origen INT)
LANGUAGE sql AS $$
  DELETE FROM problema_origen WHERE id_origen = p_id_origen;
$$;

CREATE PROCEDURE sp_problema_regla_umbral_actualizar(p_nombre VARCHAR, p_descripcion TEXT, p_agrupar_por VARCHAR, p_umbral_incidentes INT, p_ventana_horas INT,
  p_prioridad_minima VARCHAR, p_activa BOOLEAN, p_id_regla INT, OUT id_regla INT, OUT nombre VARCHAR,
  OUT descripcion TEXT, OUT orden INT, OUT activa BOOLEAN, OUT estados_incluidos JSONB,
  OUT prioridad_minima VARCHAR, OUT servicios_incluidos JSONB, OUT categorias_incluidas JSONB,
  OUT agrupar_por VARCHAR, OUT sensibilidad_texto VARCHAR, OUT umbral_incidentes INT, OUT ventana_horas INT,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  UPDATE problema_regla_umbral
  SET nombre = p_nombre, descripcion = p_descripcion, agrupar_por = p_agrupar_por, umbral_incidentes = p_umbral_incidentes,
      ventana_horas = p_ventana_horas, prioridad_minima = p_prioridad_minima, activa = p_activa
  WHERE id_regla = p_id_regla
  RETURNING id_regla, nombre, descripcion, orden, activa, estados_incluidos, prioridad_minima, servicios_incluidos,
        categorias_incluidas, agrupar_por, sensibilidad_texto, umbral_incidentes, ventana_horas,
        fecha_creacion
  INTO sp_problema_regla_umbral_actualizar.id_regla, sp_problema_regla_umbral_actualizar.nombre,
       sp_problema_regla_umbral_actualizar.descripcion, sp_problema_regla_umbral_actualizar.orden,
       sp_problema_regla_umbral_actualizar.activa, sp_problema_regla_umbral_actualizar.estados_incluidos,
       sp_problema_regla_umbral_actualizar.prioridad_minima, sp_problema_regla_umbral_actualizar.servicios_incluidos,
       sp_problema_regla_umbral_actualizar.categorias_incluidas, sp_problema_regla_umbral_actualizar.agrupar_por,
       sp_problema_regla_umbral_actualizar.sensibilidad_texto, sp_problema_regla_umbral_actualizar.umbral_incidentes,
       sp_problema_regla_umbral_actualizar.ventana_horas, sp_problema_regla_umbral_actualizar.fecha_creacion;
END $$;

CREATE PROCEDURE sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar()
LANGUAGE sql AS $$
  INSERT INTO problema_regla_umbral (
      nombre, descripcion, orden, activa, prioridad_minima,
      agrupar_por, umbral_incidentes, ventana_horas
  ) VALUES
    ('5 incidentes del mismo CI en 7 días', 'Fallas recurrentes de un mismo componente de infraestructura.', 1, false, 'P4', 'ci', 5, 168),
    ('3 incidentes del mismo servicio en 24 horas', 'Alerta temprana por degradación operativa de un servicio de TI.', 2, false, 'P3', 'servicio', 3, 24),
    ('Incidente crítico (P1) en un servicio', 'Todo incidente P1 se propone para investigar su causa raíz.', 3, false, 'P1', 'servicio', 1, 24);
$$;

CREATE PROCEDURE sp_problema_regla_umbral_crear_regla_umbral_crear(p_nombre VARCHAR, p_descripcion TEXT, p_orden INT, p_activa BOOLEAN, p_prioridad_minima VARCHAR,
  p_agrupar_por VARCHAR, p_umbral_incidentes INT, p_ventana_horas INT, OUT id_regla INT, OUT nombre VARCHAR,
  OUT descripcion TEXT, OUT orden INT, OUT activa BOOLEAN, OUT estados_incluidos JSONB,
  OUT prioridad_minima VARCHAR, OUT servicios_incluidos JSONB, OUT categorias_incluidas JSONB,
  OUT agrupar_por VARCHAR, OUT sensibilidad_texto VARCHAR, OUT umbral_incidentes INT, OUT ventana_horas INT,
  OUT fecha_creacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_regla_umbral
    (nombre, descripcion, orden, activa, prioridad_minima, agrupar_por, umbral_incidentes, ventana_horas)
  VALUES (p_nombre, p_descripcion, p_orden, p_activa, p_prioridad_minima, p_agrupar_por, p_umbral_incidentes, p_ventana_horas)
  RETURNING id_regla, nombre, descripcion, orden, activa, estados_incluidos, prioridad_minima, servicios_incluidos,
        categorias_incluidas, agrupar_por, sensibilidad_texto, umbral_incidentes, ventana_horas,
        fecha_creacion
  INTO sp_problema_regla_umbral_crear_regla_umbral_crear.id_regla,
       sp_problema_regla_umbral_crear_regla_umbral_crear.nombre,
       sp_problema_regla_umbral_crear_regla_umbral_crear.descripcion,
       sp_problema_regla_umbral_crear_regla_umbral_crear.orden,
       sp_problema_regla_umbral_crear_regla_umbral_crear.activa,
       sp_problema_regla_umbral_crear_regla_umbral_crear.estados_incluidos,
       sp_problema_regla_umbral_crear_regla_umbral_crear.prioridad_minima,
       sp_problema_regla_umbral_crear_regla_umbral_crear.servicios_incluidos,
       sp_problema_regla_umbral_crear_regla_umbral_crear.categorias_incluidas,
       sp_problema_regla_umbral_crear_regla_umbral_crear.agrupar_por,
       sp_problema_regla_umbral_crear_regla_umbral_crear.sensibilidad_texto,
       sp_problema_regla_umbral_crear_regla_umbral_crear.umbral_incidentes,
       sp_problema_regla_umbral_crear_regla_umbral_crear.ventana_horas,
       sp_problema_regla_umbral_crear_regla_umbral_crear.fecha_creacion;
END $$;

CREATE PROCEDURE sp_problema_regla_umbral_eliminar_fabrica_relaciones()
LANGUAGE sql AS $$
  DELETE FROM problema_regla_umbral;
$$;

CREATE PROCEDURE sp_problema_regla_umbral_eliminar_regla_umbral_eliminar(p_id_regla INT)
LANGUAGE sql AS $$
  DELETE FROM problema_regla_umbral WHERE id_regla = p_id_regla;
$$;

CREATE PROCEDURE sp_problema_relaciones_version_crear(p_numero_version INT, p_datos JSONB, p_motivo_cambio VARCHAR, p_creado_por INT, OUT id_version INT,
  OUT numero_version INT, OUT estado VARCHAR, OUT datos JSONB, OUT motivo_cambio VARCHAR, OUT creado_por INT,
  OUT publicado_por INT, OUT fecha_creacion TIMESTAMPTZ, OUT fecha_publicacion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_relaciones_version (
    numero_version, estado, datos, motivo_cambio, creado_por, publicado_por, fecha_publicacion
  ) VALUES (p_numero_version, 'publicado', p_datos, p_motivo_cambio, p_creado_por, p_creado_por, NOW())
  RETURNING id_version, numero_version, estado, datos, motivo_cambio, creado_por, publicado_por, fecha_creacion,
       fecha_publicacion
  INTO sp_problema_relaciones_version_crear.id_version, sp_problema_relaciones_version_crear.numero_version,
       sp_problema_relaciones_version_crear.estado, sp_problema_relaciones_version_crear.datos,
       sp_problema_relaciones_version_crear.motivo_cambio, sp_problema_relaciones_version_crear.creado_por,
       sp_problema_relaciones_version_crear.publicado_por, sp_problema_relaciones_version_crear.fecha_creacion,
       sp_problema_relaciones_version_crear.fecha_publicacion;
END $$;

CREATE PROCEDURE sp_ticket_incidente_actualizar(p_id_problema INT, p_id_ticket INT)
LANGUAGE sql AS $$
  UPDATE ticket_incidente SET id_problema = p_id_problema WHERE id_ticket = p_id_ticket;
$$;

-- ---------------------------------------------------------------------------
-- 9. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_acta_entrega_obtener', 'fn_activo_contar', 'fn_activo_contar_configuracion_ciclos_vida_transiciones',
                'fn_activo_contar_panel_activos', 'fn_activo_contar_sin_ci', 'fn_activo_contar_sin_custodio',
                'fn_activo_existe_baja_decidir', 'fn_activo_existe_contrato_crear', 'fn_activo_existe_historial_activo',
                'fn_activo_existe_software_crear', 'fn_activo_garantias_por_vencer', 'fn_activo_historial_listar',
                'fn_activo_listar_activos', 'fn_activo_listar_asignaciones', 'fn_activo_listar_bajas_disposicion',
                'fn_activo_listar_campanas', 'fn_activo_listar_etiquetas', 'fn_activo_listar_mantenimiento',
                'fn_activo_listar_panel_activos', 'fn_activo_listar_reconciliacion', 'fn_activo_listar_relaciones_problemas',
                'fn_activo_listar_reportes_activos', 'fn_activo_listar_resultados_cmdb', 'fn_activo_obtener_activo_actualizar',
                'fn_activo_obtener_baja_solicitar', 'fn_activo_obtener_mantenimiento_crear',
                'fn_activo_obtener_movimiento_activo_registrar', 'fn_activo_obtener_reportes_activos', 'fn_activo_reporte_antiguedad',
                'fn_activo_reporte_garantias', 'fn_aprobacion_monto_listar', 'fn_articulo_conocimiento_listar', 'fn_cab_reunion_listar',
                'fn_cab_reunion_obtener_panel_aprobador', 'fn_cab_reunion_obtener_reunion_actualizar',
                'fn_calendario_feriados_listar_feriados_csv_exportar', 'fn_calendario_feriados_listar_programacion_validar',
                'fn_cambio_aprobacion_conteo_cab', 'fn_cambio_aprobacion_listar_autorizaciones',
                'fn_cambio_aprobacion_listar_detalle_cambio', 'fn_cambio_aprobacion_listar_panel_aprobador',
                'fn_cambio_aprobacion_listar_reportes_decisiones', 'fn_cambio_aprobacion_obtener_reportes_decisiones',
                'fn_cambio_aprobacion_obtener_voto_cab_registrar', 'fn_cambio_catalogo_elemento_con_padre',
                'fn_cambio_catalogo_elemento_listar_catalogos_cambio', 'fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear',
                'fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar', 'fn_cambio_catalogo_elemento_por_codigo',
                'fn_cambio_conflictos_capacidad', 'fn_cambio_conflictos_ci', 'fn_cambio_conflictos_congelamiento',
                'fn_cambio_conflictos_duracion', 'fn_cambio_conflictos_feriado', 'fn_cambio_contar_cambio_crear',
                'fn_cambio_contar_colisiones', 'fn_cambio_contar_configuracion_flujo_evaluacion',
                'fn_cambio_contar_configuracion_formulario_publicar', 'fn_cambio_contar_emergencias', 'fn_cambio_contar_en_cab',
                'fn_cambio_contar_hoy', 'fn_cambio_contar_panel_aprobador', 'fn_cambio_contar_panel_gestion',
                'fn_cambio_contar_por_votar_proximos', 'fn_cambio_contar_sin_pir', 'fn_cambio_es_del_supervisor',
                'fn_cambio_excepcion_listar', 'fn_cambio_existe_aprobacion_negocio_resolver', 'fn_cambio_existe_detalle_cambio',
                'fn_cambio_existe_emergencia_resolver', 'fn_cambio_existe_proponer_modelo', 'fn_cambio_listar_autorizaciones',
                'fn_cambio_listar_avisos_mantenimiento', 'fn_cambio_listar_cambios', 'fn_cambio_listar_cambios_derivados',
                'fn_cambio_listar_cambios_para_agenda', 'fn_cambio_listar_cambios_pendientes', 'fn_cambio_listar_cambios_sin_asignar',
                'fn_cambio_listar_datos_equipo_trabajo', 'fn_cambio_listar_desde_cambios_generar', 'fn_cambio_listar_ejecucion',
                'fn_cambio_listar_emergencias', 'fn_cambio_listar_evaluacion', 'fn_cambio_listar_historial_decisiones',
                'fn_cambio_listar_impacto_analizar', 'fn_cambio_listar_panel_gestion', 'fn_cambio_listar_pir',
                'fn_cambio_listar_programacion', 'fn_cambio_listar_programacion_validar', 'fn_cambio_listar_reportes_cambios',
                'fn_cambio_listar_todos_los_equipos_trabajo', 'fn_cambio_modelo_estandar_listar_modelos',
                'fn_cambio_modelo_estandar_listar_modelos_cambio', 'fn_cambio_modelo_estandar_listar_modelos_estandar',
                'fn_cambio_modelo_estandar_obtener_cambio_crear', 'fn_cambio_modelo_estandar_obtener_modelo_estandar_crear',
                'fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar', 'fn_cambio_modelo_estandar_obtener_modelos_estandar',
                'fn_cambio_obtener_cambio_actualizar', 'fn_cambio_obtener_cambio_crear', 'fn_cambio_obtener_datos_equipo_trabajo',
                'fn_cambio_obtener_detalle_cambio', 'fn_cambio_obtener_emergencia_resolver', 'fn_cambio_obtener_evaluador_asignar',
                'fn_cambio_obtener_excepcion_crear', 'fn_cambio_obtener_extender_ventana', 'fn_cambio_obtener_recordatorio_registrar',
                'fn_cambio_obtener_reportes_cambios', 'fn_cambio_obtener_reprogramar_cambio', 'fn_cambio_obtener_voto_cab_registrar',
                'fn_cambio_reporte_ventanas', 'fn_campana_inventario_contar', 'fn_campana_inventario_elemento_listar',
                'fn_campana_inventario_listar_campanas', 'fn_campana_inventario_listar_panel_activos', 'fn_campana_inventario_obtener',
                'fn_campo_personalizado_contar', 'fn_campo_personalizado_listar_campos_personalizados',
                'fn_campo_personalizado_listar_campos_personalizados_cambio', 'fn_campo_personalizado_obtener_campo_personalizado',
                'fn_campo_personalizado_obtener_campo_personalizado_cambio', 'fn_campo_personalizado_obtener_campo_personalizado_crear',
                'fn_campo_personalizado_obtener_campo_personalizado_eliminar', 'fn_campo_personalizado_usos_en_cambios',
                'fn_categoria_ticket_listar', 'fn_ci_relacion_listar_cmdb', 'fn_ci_relacion_listar_topologia',
                'fn_cmdb_actualizacion_listar_actualizaciones', 'fn_cmdb_actualizacion_listar_historial_ci', 'fn_cmdb_afectados',
                'fn_cmdb_contar', 'fn_cmdb_inexactitud_contar', 'fn_cmdb_inexactitud_listar_auditoria_cmdb',
                'fn_cmdb_inexactitud_listar_historial_ci', 'fn_cmdb_inexactitud_listar_inexactitudes',
                'fn_cmdb_linea_base_listar_historial_ci', 'fn_cmdb_linea_base_listar_lineas_base', 'fn_cmdb_listar_topologia',
                'fn_cmdb_obtener', 'fn_cmdb_origenes', 'fn_configuracion_limite_campos', 'fn_configuracion_limite_campos_problema',
                'fn_configuracion_rfc_obtener_cambio_crear', 'fn_configuracion_rfc_obtener_detectar_conflictos',
                'fn_configuracion_sistema_obtener_matriz_prioridad', 'fn_contrato_catalogo_por_nombre', 'fn_contrato_listar_contratos',
                'fn_contrato_listar_renovaciones', 'fn_contrato_obtener', 'fn_departamento_empresa_listar_configuracion_flujo',
                'fn_departamento_empresa_listar_configuracion_tipos_modelos', 'fn_departamento_listar_asignaciones',
                'fn_departamento_listar_catalogos_problemas', 'fn_departamento_listar_problema_crear',
                'fn_departamento_listar_todos_los_equipos_trabajo', 'fn_departamento_obtener_problema_crear', 'fn_departamento_primero',
                'fn_ecab_decision_listar', 'fn_edicion_bloqueo', 'fn_edicion_bloqueo_detalle', 'fn_edicion_usuario_vigente',
                'fn_edicion_usuario_y_expiracion', 'fn_edicion_vigente', 'fn_elemento_configuracion_contar_configuracion_cmdb',
                'fn_elemento_configuracion_contar_criticos_sin_relaciones', 'fn_elemento_configuracion_contar_sin_activo',
                'fn_elemento_configuracion_contar_sin_relaciones', 'fn_elemento_configuracion_contar_sin_soporte',
                'fn_elemento_configuracion_linea_base_todos', 'fn_elemento_configuracion_linea_base_uno',
                'fn_elemento_configuracion_listar_auditoria_cmdb', 'fn_elemento_configuracion_listar_cmdb',
                'fn_elemento_configuracion_listar_configuracion', 'fn_elemento_configuracion_listar_inexactitudes',
                'fn_elemento_configuracion_muestra_sin_activo', 'fn_elemento_configuracion_muestra_sin_relaciones',
                'fn_elemento_configuracion_obtener_auditoria_cmdb', 'fn_elemento_configuracion_obtener_cambio_crear',
                'fn_elemento_configuracion_obtener_ci_actualizar', 'fn_elemento_configuracion_obtener_inexactitud_crear',
                'fn_elemento_configuracion_obtener_reportes_activos', 'fn_elemento_configuracion_obtener_topologia',
                'fn_elemento_configuracion_sin_activo', 'fn_elemento_configuracion_sin_relaciones',
                'fn_elemento_configuracion_sin_soporte', 'fn_error_conocido_contar', 'fn_error_conocido_listar_panel_problemas',
                'fn_error_conocido_listar_problema', 'fn_importacion_activos_listar', 'fn_importacion_activos_obtener',
                'fn_incidente_mayor_contar', 'fn_incidente_mayor_obtener', 'fn_licencia_asignacion_listar',
                'fn_licencia_asignacion_obtener', 'fn_licencia_software_contar', 'fn_licencia_software_listar_cumplimiento',
                'fn_licencia_software_listar_licencias', 'fn_licencia_software_listar_renovaciones',
                'fn_licencia_software_obtener_asignacion_licencia_crear', 'fn_licencia_software_obtener_cumplimiento',
                'fn_licencia_software_obtener_licencia_actualizar', 'fn_licencia_software_obtener_renovacion_resolver',
                'fn_licencia_software_renovacion_en_ventana', 'fn_mantenimiento_activo_listar', 'fn_matriz_prioridad_compartida',
                'fn_matriz_prioridad_de_problemas', 'fn_modelo_activo_listar',
                'fn_periodos_congelamiento_listar_congelamiento_csv_exportar', 'fn_periodos_congelamiento_listar_programacion_validar',
                'fn_plantilla_problema_listar', 'fn_plantilla_problema_obtener_plantilla_actualizar',
                'fn_plantilla_problema_obtener_plantilla_crear', 'fn_plantilla_problema_obtener_plantilla_eliminar',
                'fn_plantilla_problema_obtener_plantillas', 'fn_prioridad_ticket_listar_asignacion',
                'fn_prioridad_ticket_listar_objetivos', 'fn_problema_analisis_listar', 'fn_problema_categoria_contar',
                'fn_problema_categoria_listar', 'fn_problema_categoria_obtener', 'fn_problema_causa_raiz_categoria_activas',
                'fn_problema_causa_raiz_categoria_listar_catalogos_problemas', 'fn_problema_causa_raiz_categoria_obtener',
                'fn_problema_cierre_aprobacion_listar', 'fn_problema_codigo_cierre_activos',
                'fn_problema_codigo_cierre_listar_catalogos_problemas', 'fn_problema_codigo_cierre_obtener',
                'fn_problema_config_cmdb_listar', 'fn_problema_config_conocimiento_listar',
                'fn_problema_config_incidentes_vinculados_listar', 'fn_problema_config_kedb_listar', 'fn_problema_config_rfc_listar',
                'fn_problema_contar_panel_aprobador', 'fn_problema_contar_problema_crear', 'fn_problema_contar_valor_catalogo_eliminar',
                'fn_problema_es_del_supervisor', 'fn_problema_existe_problema', 'fn_problema_existe_problema_actualizar',
                'fn_problema_existe_problema_crear', 'fn_problema_listar_analisis', 'fn_problema_listar_asignacion',
                'fn_problema_listar_cambios_derivados', 'fn_problema_listar_candidatos', 'fn_problema_listar_conocimiento',
                'fn_problema_listar_de_tecnicos', 'fn_problema_listar_del_departamento', 'fn_problema_listar_impacto_analizar',
                'fn_problema_listar_problemas', 'fn_problema_listar_problemas_mayores', 'fn_problema_listar_problemas_sin_asignar',
                'fn_problema_listar_todos_los_equipos_problemas', 'fn_problema_mayor_y_autorizado',
                'fn_problema_metodo_analisis_activos', 'fn_problema_metodo_analisis_listar_catalogos_problemas',
                'fn_problema_mismo_grupo_que_ticket', 'fn_problema_motivo_cancelacion_listar', 'fn_problema_motivo_espera_listar',
                'fn_problema_objetivo_tiempo_listar', 'fn_problema_obtener_panel_problemas', 'fn_problema_obtener_problema',
                'fn_problema_obtener_problema_actualizar', 'fn_problema_obtener_problema_resolver',
                'fn_problema_obtener_reportes_problemas', 'fn_problema_origen_listar', 'fn_problema_origen_obtener',
                'fn_problema_panel_por_vencer', 'fn_problema_panel_sin_asignar', 'fn_problema_regla_umbral_listar_candidatos',
                'fn_problema_regla_umbral_listar_detectar_candidatos', 'fn_problema_regla_umbral_listar_relaciones_problemas',
                'fn_problema_regla_umbral_listar_relaciones_publicar', 'fn_problema_regla_umbral_maximo',
                'fn_problema_regla_umbral_obtener', 'fn_problema_relaciones_version_listar', 'fn_problema_relaciones_version_maximo',
                'fn_problema_relaciones_version_obtener', 'fn_problema_reporte_estados', 'fn_problema_reporte_prioridades',
                'fn_problema_titulo', 'fn_proveedor_listar_contratos', 'fn_recepcion_activo_listar', 'fn_renovacion_contrato_listar',
                'fn_servicio_catalogo_listar_catalogos_problemas', 'fn_servicio_catalogo_listar_configuracion_notificaciones',
                'fn_servicio_catalogo_listar_relaciones_problemas', 'fn_servicio_catalogo_obtener', 'fn_software_autorizado_listar',
                'fn_solicitud_baja_activo_contar_panel_activos', 'fn_solicitud_baja_activo_contar_panel_aprobador',
                'fn_solicitud_baja_activo_listar_bajas', 'fn_solicitud_baja_activo_listar_bajas_aprobaciones',
                'fn_solicitud_baja_activo_listar_bajas_por_monto', 'fn_solicitud_baja_activo_obtener_baja_decidir',
                'fn_solicitud_baja_activo_obtener_baja_solicitar', 'fn_ticket_listar_impacto_analizar',
                'fn_ticket_listar_incidentes_cargar', 'fn_ticket_listar_incidentes_para_relacion',
                'fn_ticket_listar_solicitudes_para_relacion', 'fn_ticket_obtener_problema_crear',
                'fn_ticket_obtener_solicitud_origen_validar', 'fn_tipo_activo_catalogo_listar', 'fn_tipo_ci_listar',
                'fn_transicion_activo_obtener', 'fn_ubicacion_listar', 'fn_usuario_listar_aprobadores_emergencia',
                'fn_usuario_listar_asignacion', 'fn_usuario_listar_asignaciones', 'fn_usuario_listar_campanas',
                'fn_usuario_listar_configuracion_flujo_evaluacion', 'fn_usuario_listar_configuracion_tipos_modelos_atributos',
                'fn_usuario_listar_datos_equipo_trabajo', 'fn_usuario_listar_departamentos_y_tecnicos', 'fn_usuario_listar_evaluadores',
                'fn_usuario_listar_tecnicos_disponibles', 'fn_usuario_listar_todos_los_equipos_trabajo',
                'fn_usuario_obtener_alcance_perfil', 'fn_usuario_obtener_cambio_crear', 'fn_usuario_obtener_datos_equipo_trabajo',
                'fn_usuario_perfiles_contar', 'fn_version_borrador', 'fn_version_borrador_con_autor', 'fn_version_borrador_contenido',
                'fn_version_borrador_detalle', 'fn_version_borrador_diferencias', 'fn_version_borrador_id', 'fn_version_contenido',
                'fn_version_contenido_de_pantalla', 'fn_version_contenido_y_numero', 'fn_version_historial',
                'fn_version_historial_con_autor', 'fn_version_historial_publicadas', 'fn_version_publicada',
                'fn_version_publicada_con_autor', 'fn_version_publicada_contenido', 'fn_version_publicada_detalle',
                'fn_version_publicada_numero', 'fn_version_publicada_resumen', 'fn_version_ultimo_numero',
                'fn_version_vigente_contenido', 'sp_acta_entrega_cambiar_estado_acta_firmada_registrar',
                'sp_acta_entrega_cambiar_estado_anular_actas_pendientes', 'sp_acta_entrega_cambiar_estado_baja_decidir',
                'sp_acta_entrega_crear', 'sp_activo_actualizar_activo_actualizar', 'sp_activo_actualizar_baja_decidir',
                'sp_activo_actualizar_movimiento_activo_registrar', 'sp_activo_asignar_custodio', 'sp_activo_crear_activo_crear',
                'sp_activo_crear_importacion_aplicar', 'sp_activo_crear_recepcion_crear', 'sp_activo_desactivar',
                'sp_activo_historial_crear_acta_firmada_registrar', 'sp_activo_historial_crear_activo_actualizar',
                'sp_activo_historial_crear_activo_crear', 'sp_activo_historial_crear_asignacion',
                'sp_activo_historial_crear_baja_decidir', 'sp_activo_historial_crear_movimiento_activo_registrar',
                'sp_aprobacion_monto_crear_baja_decidir', 'sp_aprobacion_monto_crear_renovacion_resolver',
                'sp_articulo_conocimiento_crear', 'sp_cab_reunion_cambiar_estado', 'sp_cab_reunion_crear',
                'sp_calendario_feriados_actualizar', 'sp_calendario_feriados_crear', 'sp_cambio_actualizar_aprobacion_tecnica_resolver',
                'sp_cambio_actualizar_cambio_actualizar', 'sp_cambio_actualizar_cambio_programar',
                'sp_cambio_actualizar_evaluador_asignar', 'sp_cambio_actualizar_excepcion_crear',
                'sp_cambio_actualizar_extender_ventana', 'sp_cambio_actualizar_pir_registrar',
                'sp_cambio_actualizar_reprogramar_cambio', 'sp_cambio_actualizar_responsable_cambio_asignar',
                'sp_cambio_actualizar_voto_cab_registrar', 'sp_cambio_aprobacion_crear_aprobacion_negocio_resolver',
                'sp_cambio_aprobacion_crear_voto_cab_registrar', 'sp_cambio_aprobar_emergencia',
                'sp_cambio_cambiar_estado_ejecucion_resolver', 'sp_cambio_cambiar_estado_enviar_a_autorizacion',
                'sp_cambio_catalogo_elemento_actualizar_catalogo_cambio',
                'sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear', 'sp_cambio_catalogo_elemento_crear',
                'sp_cambio_catalogo_elemento_desactivar_catalogo_cambio',
                'sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear', 'sp_cambio_catalogo_elemento_eliminar',
                'sp_cambio_catalogo_elemento_sumar_usos', 'sp_cambio_crear_cambio_crear', 'sp_cambio_crear_cambio_desde_problema_crear',
                'sp_cambio_enterado_crear', 'sp_cambio_excepcion_crear', 'sp_cambio_modelo_estandar_actualizar_modelo_estandar',
                'sp_cambio_modelo_estandar_cambiar_estado', 'sp_cambio_modelo_estandar_crear_modelo_estandar_crear',
                'sp_cambio_modelo_estandar_crear_proponer_modelo', 'sp_cambio_modelo_estandar_editar',
                'sp_cambio_modelo_estandar_eliminar', 'sp_cambio_rechazar_emergencia', 'sp_campana_inventario_cambiar_estado',
                'sp_campana_inventario_crear', 'sp_campana_inventario_elemento_crear',
                'sp_campo_personalizado_actualizar_campo_personalizado', 'sp_campo_personalizado_crear_campo_personalizado_cambio',
                'sp_campo_personalizado_crear_campo_personalizado_crear', 'sp_campo_personalizado_desactivar',
                'sp_campo_personalizado_editar', 'sp_campo_personalizado_editar_en_uso', 'sp_campo_personalizado_eliminar',
                'sp_ci_relacion_crear', 'sp_ci_relacion_eliminar', 'sp_ci_relacion_guardar', 'sp_cmdb_actualizacion_actualizar',
                'sp_cmdb_actualizacion_crear_cambio_crear', 'sp_cmdb_actualizacion_crear_desde_cambios_generar',
                'sp_cmdb_inexactitud_actualizar', 'sp_cmdb_inexactitud_crear', 'sp_cmdb_linea_base_crear', 'sp_comentario_ticket_crear',
                'sp_configuracion_rfc_guardar', 'sp_configuracion_sistema_guardar', 'sp_contrato_actualizar',
                'sp_contrato_cambiar_estado', 'sp_contrato_crear', 'sp_departamento_crear', 'sp_ecab_decision_crear',
                'sp_edicion_extender', 'sp_edicion_liberar', 'sp_edicion_liberar_propia', 'sp_edicion_liberar_vencida',
                'sp_edicion_renovar', 'sp_edicion_tomar', 'sp_edicion_traspasar', 'sp_elemento_configuracion_actualizar',
                'sp_elemento_configuracion_crear', 'sp_error_conocido_crear',
                'sp_importacion_activos_cambiar_estado_importacion_aplicar',
                'sp_importacion_activos_cambiar_estado_revertir_importacion', 'sp_importacion_activos_crear',
                'sp_licencia_asignacion_actualizar', 'sp_licencia_asignacion_crear',
                'sp_licencia_software_actualizar_asignacion_licencia_crear', 'sp_licencia_software_actualizar_licencia_actualizar',
                'sp_licencia_software_actualizar_renovacion_resolver', 'sp_licencia_software_actualizar_revocar_asignacion_licencia',
                'sp_licencia_software_crear', 'sp_mantenimiento_activo_actualizar', 'sp_mantenimiento_activo_crear',
                'sp_matriz_prioridad_guardar_compartida', 'sp_matriz_prioridad_guardar_problemas', 'sp_modelo_activo_crear',
                'sp_periodos_congelamiento_actualizar', 'sp_periodos_congelamiento_crear_configuracion',
                'sp_periodos_congelamiento_crear_congelamiento_csv_importar', 'sp_plantilla_problema_actualizar',
                'sp_plantilla_problema_crear', 'sp_plantilla_problema_eliminar', 'sp_problema_actualizar_analisis_guardar',
                'sp_problema_actualizar_equipo_y_tecnico_problema_asignar', 'sp_problema_actualizar_problema_actualizar',
                'sp_problema_actualizar_problema_asignar', 'sp_problema_actualizar_valor_catalogo_fusionar',
                'sp_problema_analisis_crear', 'sp_problema_cambiar_estado', 'sp_problema_categoria_actualizar',
                'sp_problema_categoria_crear', 'sp_problema_categoria_desactivar', 'sp_problema_categoria_eliminar',
                'sp_problema_causa_raiz_categoria_actualizar', 'sp_problema_causa_raiz_categoria_crear',
                'sp_problema_causa_raiz_categoria_eliminar', 'sp_problema_cierre_aprobacion_crear',
                'sp_problema_codigo_cierre_actualizar', 'sp_problema_codigo_cierre_crear', 'sp_problema_codigo_cierre_eliminar',
                'sp_problema_config_cmdb_actualizar_borrador_relaciones', 'sp_problema_config_cmdb_actualizar_fabrica_relaciones',
                'sp_problema_config_conocimiento_actualizar', 'sp_problema_config_incidentes_vinculados_actualizar',
                'sp_problema_config_incidentes_vinculados_actualizar_fabrica', 'sp_problema_config_incidentes_vinculados_restaurar',
                'sp_problema_config_kedb_actualizar_borrador_relaciones', 'sp_problema_config_kedb_actualizar_fabrica_relaciones',
                'sp_problema_config_rfc_actualizar_borrador_relaciones', 'sp_problema_config_rfc_actualizar_fabrica_relaciones',
                'sp_problema_crear_convertir_candidato', 'sp_problema_crear_problema_crear', 'sp_problema_incidente_crear',
                'sp_problema_marcar_error_conocido', 'sp_problema_metodo_analisis_actualizar', 'sp_problema_metodo_analisis_crear',
                'sp_problema_metodo_analisis_eliminar', 'sp_problema_motivo_cancelacion_actualizar',
                'sp_problema_motivo_cancelacion_crear', 'sp_problema_motivo_cancelacion_eliminar',
                'sp_problema_motivo_espera_actualizar', 'sp_problema_motivo_espera_crear', 'sp_problema_motivo_espera_eliminar',
                'sp_problema_objetivo_tiempo_actualizar', 'sp_problema_origen_actualizar', 'sp_problema_origen_crear',
                'sp_problema_origen_eliminar', 'sp_problema_regla_umbral_actualizar',
                'sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar', 'sp_problema_regla_umbral_crear_regla_umbral_crear',
                'sp_problema_regla_umbral_eliminar_fabrica_relaciones', 'sp_problema_regla_umbral_eliminar_regla_umbral_eliminar',
                'sp_problema_relaciones_version_crear', 'sp_recepcion_activo_crear', 'sp_renovacion_contrato_cambiar_estado',
                'sp_renovacion_contrato_crear', 'sp_software_autorizado_cambiar_estado', 'sp_software_autorizado_crear',
                'sp_solicitud_baja_activo_actualizar_baja_decidir', 'sp_solicitud_baja_activo_actualizar_disposicion_registrar',
                'sp_solicitud_baja_activo_crear', 'sp_ticket_incidente_actualizar', 'sp_tipo_activo_catalogo_crear', 'sp_tipo_ci_crear',
                'sp_ventanas_mantenimiento_guardar', 'sp_version_actualizar_borrador', 'sp_version_descartar_borrador',
                'sp_version_eliminar', 'sp_version_registrar', 'sp_version_retirar', 'sp_version_retirar_publicada']))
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

-- Resultado: todo debe decir OK.
SELECT 'Nombres en español' AS parte,
       CASE WHEN COUNT(*) = 0 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       'sin columnas en inglés pendientes' AS detalle
  FROM information_schema.columns
 WHERE table_schema = 'public' AND column_name IN ('workaround', 'req_workaround', 'plan_rollback', 'exige_rollback', 'snapshot', 'diff', 'id_item', 'usos_count', 'checklist', 'checklist_items', 'total_items', 'hash_sha256')
UNION ALL
(SELECT 'Rutinas de CMDB, activos, cambios y problemas' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 339 AND COUNT(*) FILTER (WHERE prokind = 'p') = 185 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 339 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 185 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_acta_entrega_obtener', 'fn_activo_contar', 'fn_activo_contar_configuracion_ciclos_vida_transiciones',
                'fn_activo_contar_panel_activos', 'fn_activo_contar_sin_ci', 'fn_activo_contar_sin_custodio',
                'fn_activo_existe_baja_decidir', 'fn_activo_existe_contrato_crear', 'fn_activo_existe_historial_activo',
                'fn_activo_existe_software_crear', 'fn_activo_garantias_por_vencer', 'fn_activo_historial_listar',
                'fn_activo_listar_activos', 'fn_activo_listar_asignaciones', 'fn_activo_listar_bajas_disposicion',
                'fn_activo_listar_campanas', 'fn_activo_listar_etiquetas', 'fn_activo_listar_mantenimiento',
                'fn_activo_listar_panel_activos', 'fn_activo_listar_reconciliacion', 'fn_activo_listar_relaciones_problemas',
                'fn_activo_listar_reportes_activos', 'fn_activo_listar_resultados_cmdb', 'fn_activo_obtener_activo_actualizar',
                'fn_activo_obtener_baja_solicitar', 'fn_activo_obtener_mantenimiento_crear',
                'fn_activo_obtener_movimiento_activo_registrar', 'fn_activo_obtener_reportes_activos', 'fn_activo_reporte_antiguedad',
                'fn_activo_reporte_garantias', 'fn_aprobacion_monto_listar', 'fn_articulo_conocimiento_listar', 'fn_cab_reunion_listar',
                'fn_cab_reunion_obtener_panel_aprobador', 'fn_cab_reunion_obtener_reunion_actualizar',
                'fn_calendario_feriados_listar_feriados_csv_exportar', 'fn_calendario_feriados_listar_programacion_validar',
                'fn_cambio_aprobacion_conteo_cab', 'fn_cambio_aprobacion_listar_autorizaciones',
                'fn_cambio_aprobacion_listar_detalle_cambio', 'fn_cambio_aprobacion_listar_panel_aprobador',
                'fn_cambio_aprobacion_listar_reportes_decisiones', 'fn_cambio_aprobacion_obtener_reportes_decisiones',
                'fn_cambio_aprobacion_obtener_voto_cab_registrar', 'fn_cambio_catalogo_elemento_con_padre',
                'fn_cambio_catalogo_elemento_listar_catalogos_cambio', 'fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear',
                'fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar', 'fn_cambio_catalogo_elemento_por_codigo',
                'fn_cambio_conflictos_capacidad', 'fn_cambio_conflictos_ci', 'fn_cambio_conflictos_congelamiento',
                'fn_cambio_conflictos_duracion', 'fn_cambio_conflictos_feriado', 'fn_cambio_contar_cambio_crear',
                'fn_cambio_contar_colisiones', 'fn_cambio_contar_configuracion_flujo_evaluacion',
                'fn_cambio_contar_configuracion_formulario_publicar', 'fn_cambio_contar_emergencias', 'fn_cambio_contar_en_cab',
                'fn_cambio_contar_hoy', 'fn_cambio_contar_panel_aprobador', 'fn_cambio_contar_panel_gestion',
                'fn_cambio_contar_por_votar_proximos', 'fn_cambio_contar_sin_pir', 'fn_cambio_es_del_supervisor',
                'fn_cambio_excepcion_listar', 'fn_cambio_existe_aprobacion_negocio_resolver', 'fn_cambio_existe_detalle_cambio',
                'fn_cambio_existe_emergencia_resolver', 'fn_cambio_existe_proponer_modelo', 'fn_cambio_listar_autorizaciones',
                'fn_cambio_listar_avisos_mantenimiento', 'fn_cambio_listar_cambios', 'fn_cambio_listar_cambios_derivados',
                'fn_cambio_listar_cambios_para_agenda', 'fn_cambio_listar_cambios_pendientes', 'fn_cambio_listar_cambios_sin_asignar',
                'fn_cambio_listar_datos_equipo_trabajo', 'fn_cambio_listar_desde_cambios_generar', 'fn_cambio_listar_ejecucion',
                'fn_cambio_listar_emergencias', 'fn_cambio_listar_evaluacion', 'fn_cambio_listar_historial_decisiones',
                'fn_cambio_listar_impacto_analizar', 'fn_cambio_listar_panel_gestion', 'fn_cambio_listar_pir',
                'fn_cambio_listar_programacion', 'fn_cambio_listar_programacion_validar', 'fn_cambio_listar_reportes_cambios',
                'fn_cambio_listar_todos_los_equipos_trabajo', 'fn_cambio_modelo_estandar_listar_modelos',
                'fn_cambio_modelo_estandar_listar_modelos_cambio', 'fn_cambio_modelo_estandar_listar_modelos_estandar',
                'fn_cambio_modelo_estandar_obtener_cambio_crear', 'fn_cambio_modelo_estandar_obtener_modelo_estandar_crear',
                'fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar', 'fn_cambio_modelo_estandar_obtener_modelos_estandar',
                'fn_cambio_obtener_cambio_actualizar', 'fn_cambio_obtener_cambio_crear', 'fn_cambio_obtener_datos_equipo_trabajo',
                'fn_cambio_obtener_detalle_cambio', 'fn_cambio_obtener_emergencia_resolver', 'fn_cambio_obtener_evaluador_asignar',
                'fn_cambio_obtener_excepcion_crear', 'fn_cambio_obtener_extender_ventana', 'fn_cambio_obtener_recordatorio_registrar',
                'fn_cambio_obtener_reportes_cambios', 'fn_cambio_obtener_reprogramar_cambio', 'fn_cambio_obtener_voto_cab_registrar',
                'fn_cambio_reporte_ventanas', 'fn_campana_inventario_contar', 'fn_campana_inventario_elemento_listar',
                'fn_campana_inventario_listar_campanas', 'fn_campana_inventario_listar_panel_activos', 'fn_campana_inventario_obtener',
                'fn_campo_personalizado_contar', 'fn_campo_personalizado_listar_campos_personalizados',
                'fn_campo_personalizado_listar_campos_personalizados_cambio', 'fn_campo_personalizado_obtener_campo_personalizado',
                'fn_campo_personalizado_obtener_campo_personalizado_cambio', 'fn_campo_personalizado_obtener_campo_personalizado_crear',
                'fn_campo_personalizado_obtener_campo_personalizado_eliminar', 'fn_campo_personalizado_usos_en_cambios',
                'fn_categoria_ticket_listar', 'fn_ci_relacion_listar_cmdb', 'fn_ci_relacion_listar_topologia',
                'fn_cmdb_actualizacion_listar_actualizaciones', 'fn_cmdb_actualizacion_listar_historial_ci', 'fn_cmdb_afectados',
                'fn_cmdb_contar', 'fn_cmdb_inexactitud_contar', 'fn_cmdb_inexactitud_listar_auditoria_cmdb',
                'fn_cmdb_inexactitud_listar_historial_ci', 'fn_cmdb_inexactitud_listar_inexactitudes',
                'fn_cmdb_linea_base_listar_historial_ci', 'fn_cmdb_linea_base_listar_lineas_base', 'fn_cmdb_listar_topologia',
                'fn_cmdb_obtener', 'fn_cmdb_origenes', 'fn_configuracion_limite_campos', 'fn_configuracion_limite_campos_problema',
                'fn_configuracion_rfc_obtener_cambio_crear', 'fn_configuracion_rfc_obtener_detectar_conflictos',
                'fn_configuracion_sistema_obtener_matriz_prioridad', 'fn_contrato_catalogo_por_nombre', 'fn_contrato_listar_contratos',
                'fn_contrato_listar_renovaciones', 'fn_contrato_obtener', 'fn_departamento_empresa_listar_configuracion_flujo',
                'fn_departamento_empresa_listar_configuracion_tipos_modelos', 'fn_departamento_listar_asignaciones',
                'fn_departamento_listar_catalogos_problemas', 'fn_departamento_listar_problema_crear',
                'fn_departamento_listar_todos_los_equipos_trabajo', 'fn_departamento_obtener_problema_crear', 'fn_departamento_primero',
                'fn_ecab_decision_listar', 'fn_edicion_bloqueo', 'fn_edicion_bloqueo_detalle', 'fn_edicion_usuario_vigente',
                'fn_edicion_usuario_y_expiracion', 'fn_edicion_vigente', 'fn_elemento_configuracion_contar_configuracion_cmdb',
                'fn_elemento_configuracion_contar_criticos_sin_relaciones', 'fn_elemento_configuracion_contar_sin_activo',
                'fn_elemento_configuracion_contar_sin_relaciones', 'fn_elemento_configuracion_contar_sin_soporte',
                'fn_elemento_configuracion_linea_base_todos', 'fn_elemento_configuracion_linea_base_uno',
                'fn_elemento_configuracion_listar_auditoria_cmdb', 'fn_elemento_configuracion_listar_cmdb',
                'fn_elemento_configuracion_listar_configuracion', 'fn_elemento_configuracion_listar_inexactitudes',
                'fn_elemento_configuracion_muestra_sin_activo', 'fn_elemento_configuracion_muestra_sin_relaciones',
                'fn_elemento_configuracion_obtener_auditoria_cmdb', 'fn_elemento_configuracion_obtener_cambio_crear',
                'fn_elemento_configuracion_obtener_ci_actualizar', 'fn_elemento_configuracion_obtener_inexactitud_crear',
                'fn_elemento_configuracion_obtener_reportes_activos', 'fn_elemento_configuracion_obtener_topologia',
                'fn_elemento_configuracion_sin_activo', 'fn_elemento_configuracion_sin_relaciones',
                'fn_elemento_configuracion_sin_soporte', 'fn_error_conocido_contar', 'fn_error_conocido_listar_panel_problemas',
                'fn_error_conocido_listar_problema', 'fn_importacion_activos_listar', 'fn_importacion_activos_obtener',
                'fn_incidente_mayor_contar', 'fn_incidente_mayor_obtener', 'fn_licencia_asignacion_listar',
                'fn_licencia_asignacion_obtener', 'fn_licencia_software_contar', 'fn_licencia_software_listar_cumplimiento',
                'fn_licencia_software_listar_licencias', 'fn_licencia_software_listar_renovaciones',
                'fn_licencia_software_obtener_asignacion_licencia_crear', 'fn_licencia_software_obtener_cumplimiento',
                'fn_licencia_software_obtener_licencia_actualizar', 'fn_licencia_software_obtener_renovacion_resolver',
                'fn_licencia_software_renovacion_en_ventana', 'fn_mantenimiento_activo_listar', 'fn_matriz_prioridad_compartida',
                'fn_matriz_prioridad_de_problemas', 'fn_modelo_activo_listar',
                'fn_periodos_congelamiento_listar_congelamiento_csv_exportar', 'fn_periodos_congelamiento_listar_programacion_validar',
                'fn_plantilla_problema_listar', 'fn_plantilla_problema_obtener_plantilla_actualizar',
                'fn_plantilla_problema_obtener_plantilla_crear', 'fn_plantilla_problema_obtener_plantilla_eliminar',
                'fn_plantilla_problema_obtener_plantillas', 'fn_prioridad_ticket_listar_asignacion',
                'fn_prioridad_ticket_listar_objetivos', 'fn_problema_analisis_listar', 'fn_problema_categoria_contar',
                'fn_problema_categoria_listar', 'fn_problema_categoria_obtener', 'fn_problema_causa_raiz_categoria_activas',
                'fn_problema_causa_raiz_categoria_listar_catalogos_problemas', 'fn_problema_causa_raiz_categoria_obtener',
                'fn_problema_cierre_aprobacion_listar', 'fn_problema_codigo_cierre_activos',
                'fn_problema_codigo_cierre_listar_catalogos_problemas', 'fn_problema_codigo_cierre_obtener',
                'fn_problema_config_cmdb_listar', 'fn_problema_config_conocimiento_listar',
                'fn_problema_config_incidentes_vinculados_listar', 'fn_problema_config_kedb_listar', 'fn_problema_config_rfc_listar',
                'fn_problema_contar_panel_aprobador', 'fn_problema_contar_problema_crear', 'fn_problema_contar_valor_catalogo_eliminar',
                'fn_problema_es_del_supervisor', 'fn_problema_existe_problema', 'fn_problema_existe_problema_actualizar',
                'fn_problema_existe_problema_crear', 'fn_problema_listar_analisis', 'fn_problema_listar_asignacion',
                'fn_problema_listar_cambios_derivados', 'fn_problema_listar_candidatos', 'fn_problema_listar_conocimiento',
                'fn_problema_listar_de_tecnicos', 'fn_problema_listar_del_departamento', 'fn_problema_listar_impacto_analizar',
                'fn_problema_listar_problemas', 'fn_problema_listar_problemas_mayores', 'fn_problema_listar_problemas_sin_asignar',
                'fn_problema_listar_todos_los_equipos_problemas', 'fn_problema_mayor_y_autorizado',
                'fn_problema_metodo_analisis_activos', 'fn_problema_metodo_analisis_listar_catalogos_problemas',
                'fn_problema_mismo_grupo_que_ticket', 'fn_problema_motivo_cancelacion_listar', 'fn_problema_motivo_espera_listar',
                'fn_problema_objetivo_tiempo_listar', 'fn_problema_obtener_panel_problemas', 'fn_problema_obtener_problema',
                'fn_problema_obtener_problema_actualizar', 'fn_problema_obtener_problema_resolver',
                'fn_problema_obtener_reportes_problemas', 'fn_problema_origen_listar', 'fn_problema_origen_obtener',
                'fn_problema_panel_por_vencer', 'fn_problema_panel_sin_asignar', 'fn_problema_regla_umbral_listar_candidatos',
                'fn_problema_regla_umbral_listar_detectar_candidatos', 'fn_problema_regla_umbral_listar_relaciones_problemas',
                'fn_problema_regla_umbral_listar_relaciones_publicar', 'fn_problema_regla_umbral_maximo',
                'fn_problema_regla_umbral_obtener', 'fn_problema_relaciones_version_listar', 'fn_problema_relaciones_version_maximo',
                'fn_problema_relaciones_version_obtener', 'fn_problema_reporte_estados', 'fn_problema_reporte_prioridades',
                'fn_problema_titulo', 'fn_proveedor_listar_contratos', 'fn_recepcion_activo_listar', 'fn_renovacion_contrato_listar',
                'fn_servicio_catalogo_listar_catalogos_problemas', 'fn_servicio_catalogo_listar_configuracion_notificaciones',
                'fn_servicio_catalogo_listar_relaciones_problemas', 'fn_servicio_catalogo_obtener', 'fn_software_autorizado_listar',
                'fn_solicitud_baja_activo_contar_panel_activos', 'fn_solicitud_baja_activo_contar_panel_aprobador',
                'fn_solicitud_baja_activo_listar_bajas', 'fn_solicitud_baja_activo_listar_bajas_aprobaciones',
                'fn_solicitud_baja_activo_listar_bajas_por_monto', 'fn_solicitud_baja_activo_obtener_baja_decidir',
                'fn_solicitud_baja_activo_obtener_baja_solicitar', 'fn_ticket_listar_impacto_analizar',
                'fn_ticket_listar_incidentes_cargar', 'fn_ticket_listar_incidentes_para_relacion',
                'fn_ticket_listar_solicitudes_para_relacion', 'fn_ticket_obtener_problema_crear',
                'fn_ticket_obtener_solicitud_origen_validar', 'fn_tipo_activo_catalogo_listar', 'fn_tipo_ci_listar',
                'fn_transicion_activo_obtener', 'fn_ubicacion_listar', 'fn_usuario_listar_aprobadores_emergencia',
                'fn_usuario_listar_asignacion', 'fn_usuario_listar_asignaciones', 'fn_usuario_listar_campanas',
                'fn_usuario_listar_configuracion_flujo_evaluacion', 'fn_usuario_listar_configuracion_tipos_modelos_atributos',
                'fn_usuario_listar_datos_equipo_trabajo', 'fn_usuario_listar_departamentos_y_tecnicos', 'fn_usuario_listar_evaluadores',
                'fn_usuario_listar_tecnicos_disponibles', 'fn_usuario_listar_todos_los_equipos_trabajo',
                'fn_usuario_obtener_alcance_perfil', 'fn_usuario_obtener_cambio_crear', 'fn_usuario_obtener_datos_equipo_trabajo',
                'fn_usuario_perfiles_contar', 'fn_version_borrador', 'fn_version_borrador_con_autor', 'fn_version_borrador_contenido',
                'fn_version_borrador_detalle', 'fn_version_borrador_diferencias', 'fn_version_borrador_id', 'fn_version_contenido',
                'fn_version_contenido_de_pantalla', 'fn_version_contenido_y_numero', 'fn_version_historial',
                'fn_version_historial_con_autor', 'fn_version_historial_publicadas', 'fn_version_publicada',
                'fn_version_publicada_con_autor', 'fn_version_publicada_contenido', 'fn_version_publicada_detalle',
                'fn_version_publicada_numero', 'fn_version_publicada_resumen', 'fn_version_ultimo_numero',
                'fn_version_vigente_contenido', 'sp_acta_entrega_cambiar_estado_acta_firmada_registrar',
                'sp_acta_entrega_cambiar_estado_anular_actas_pendientes', 'sp_acta_entrega_cambiar_estado_baja_decidir',
                'sp_acta_entrega_crear', 'sp_activo_actualizar_activo_actualizar', 'sp_activo_actualizar_baja_decidir',
                'sp_activo_actualizar_movimiento_activo_registrar', 'sp_activo_asignar_custodio', 'sp_activo_crear_activo_crear',
                'sp_activo_crear_importacion_aplicar', 'sp_activo_crear_recepcion_crear', 'sp_activo_desactivar',
                'sp_activo_historial_crear_acta_firmada_registrar', 'sp_activo_historial_crear_activo_actualizar',
                'sp_activo_historial_crear_activo_crear', 'sp_activo_historial_crear_asignacion',
                'sp_activo_historial_crear_baja_decidir', 'sp_activo_historial_crear_movimiento_activo_registrar',
                'sp_aprobacion_monto_crear_baja_decidir', 'sp_aprobacion_monto_crear_renovacion_resolver',
                'sp_articulo_conocimiento_crear', 'sp_cab_reunion_cambiar_estado', 'sp_cab_reunion_crear',
                'sp_calendario_feriados_actualizar', 'sp_calendario_feriados_crear', 'sp_cambio_actualizar_aprobacion_tecnica_resolver',
                'sp_cambio_actualizar_cambio_actualizar', 'sp_cambio_actualizar_cambio_programar',
                'sp_cambio_actualizar_evaluador_asignar', 'sp_cambio_actualizar_excepcion_crear',
                'sp_cambio_actualizar_extender_ventana', 'sp_cambio_actualizar_pir_registrar',
                'sp_cambio_actualizar_reprogramar_cambio', 'sp_cambio_actualizar_responsable_cambio_asignar',
                'sp_cambio_actualizar_voto_cab_registrar', 'sp_cambio_aprobacion_crear_aprobacion_negocio_resolver',
                'sp_cambio_aprobacion_crear_voto_cab_registrar', 'sp_cambio_aprobar_emergencia',
                'sp_cambio_cambiar_estado_ejecucion_resolver', 'sp_cambio_cambiar_estado_enviar_a_autorizacion',
                'sp_cambio_catalogo_elemento_actualizar_catalogo_cambio',
                'sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear', 'sp_cambio_catalogo_elemento_crear',
                'sp_cambio_catalogo_elemento_desactivar_catalogo_cambio',
                'sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear', 'sp_cambio_catalogo_elemento_eliminar',
                'sp_cambio_catalogo_elemento_sumar_usos', 'sp_cambio_crear_cambio_crear', 'sp_cambio_crear_cambio_desde_problema_crear',
                'sp_cambio_enterado_crear', 'sp_cambio_excepcion_crear', 'sp_cambio_modelo_estandar_actualizar_modelo_estandar',
                'sp_cambio_modelo_estandar_cambiar_estado', 'sp_cambio_modelo_estandar_crear_modelo_estandar_crear',
                'sp_cambio_modelo_estandar_crear_proponer_modelo', 'sp_cambio_modelo_estandar_editar',
                'sp_cambio_modelo_estandar_eliminar', 'sp_cambio_rechazar_emergencia', 'sp_campana_inventario_cambiar_estado',
                'sp_campana_inventario_crear', 'sp_campana_inventario_elemento_crear',
                'sp_campo_personalizado_actualizar_campo_personalizado', 'sp_campo_personalizado_crear_campo_personalizado_cambio',
                'sp_campo_personalizado_crear_campo_personalizado_crear', 'sp_campo_personalizado_desactivar',
                'sp_campo_personalizado_editar', 'sp_campo_personalizado_editar_en_uso', 'sp_campo_personalizado_eliminar',
                'sp_ci_relacion_crear', 'sp_ci_relacion_eliminar', 'sp_ci_relacion_guardar', 'sp_cmdb_actualizacion_actualizar',
                'sp_cmdb_actualizacion_crear_cambio_crear', 'sp_cmdb_actualizacion_crear_desde_cambios_generar',
                'sp_cmdb_inexactitud_actualizar', 'sp_cmdb_inexactitud_crear', 'sp_cmdb_linea_base_crear', 'sp_comentario_ticket_crear',
                'sp_configuracion_rfc_guardar', 'sp_configuracion_sistema_guardar', 'sp_contrato_actualizar',
                'sp_contrato_cambiar_estado', 'sp_contrato_crear', 'sp_departamento_crear', 'sp_ecab_decision_crear',
                'sp_edicion_extender', 'sp_edicion_liberar', 'sp_edicion_liberar_propia', 'sp_edicion_liberar_vencida',
                'sp_edicion_renovar', 'sp_edicion_tomar', 'sp_edicion_traspasar', 'sp_elemento_configuracion_actualizar',
                'sp_elemento_configuracion_crear', 'sp_error_conocido_crear',
                'sp_importacion_activos_cambiar_estado_importacion_aplicar',
                'sp_importacion_activos_cambiar_estado_revertir_importacion', 'sp_importacion_activos_crear',
                'sp_licencia_asignacion_actualizar', 'sp_licencia_asignacion_crear',
                'sp_licencia_software_actualizar_asignacion_licencia_crear', 'sp_licencia_software_actualizar_licencia_actualizar',
                'sp_licencia_software_actualizar_renovacion_resolver', 'sp_licencia_software_actualizar_revocar_asignacion_licencia',
                'sp_licencia_software_crear', 'sp_mantenimiento_activo_actualizar', 'sp_mantenimiento_activo_crear',
                'sp_matriz_prioridad_guardar_compartida', 'sp_matriz_prioridad_guardar_problemas', 'sp_modelo_activo_crear',
                'sp_periodos_congelamiento_actualizar', 'sp_periodos_congelamiento_crear_configuracion',
                'sp_periodos_congelamiento_crear_congelamiento_csv_importar', 'sp_plantilla_problema_actualizar',
                'sp_plantilla_problema_crear', 'sp_plantilla_problema_eliminar', 'sp_problema_actualizar_analisis_guardar',
                'sp_problema_actualizar_equipo_y_tecnico_problema_asignar', 'sp_problema_actualizar_problema_actualizar',
                'sp_problema_actualizar_problema_asignar', 'sp_problema_actualizar_valor_catalogo_fusionar',
                'sp_problema_analisis_crear', 'sp_problema_cambiar_estado', 'sp_problema_categoria_actualizar',
                'sp_problema_categoria_crear', 'sp_problema_categoria_desactivar', 'sp_problema_categoria_eliminar',
                'sp_problema_causa_raiz_categoria_actualizar', 'sp_problema_causa_raiz_categoria_crear',
                'sp_problema_causa_raiz_categoria_eliminar', 'sp_problema_cierre_aprobacion_crear',
                'sp_problema_codigo_cierre_actualizar', 'sp_problema_codigo_cierre_crear', 'sp_problema_codigo_cierre_eliminar',
                'sp_problema_config_cmdb_actualizar_borrador_relaciones', 'sp_problema_config_cmdb_actualizar_fabrica_relaciones',
                'sp_problema_config_conocimiento_actualizar', 'sp_problema_config_incidentes_vinculados_actualizar',
                'sp_problema_config_incidentes_vinculados_actualizar_fabrica', 'sp_problema_config_incidentes_vinculados_restaurar',
                'sp_problema_config_kedb_actualizar_borrador_relaciones', 'sp_problema_config_kedb_actualizar_fabrica_relaciones',
                'sp_problema_config_rfc_actualizar_borrador_relaciones', 'sp_problema_config_rfc_actualizar_fabrica_relaciones',
                'sp_problema_crear_convertir_candidato', 'sp_problema_crear_problema_crear', 'sp_problema_incidente_crear',
                'sp_problema_marcar_error_conocido', 'sp_problema_metodo_analisis_actualizar', 'sp_problema_metodo_analisis_crear',
                'sp_problema_metodo_analisis_eliminar', 'sp_problema_motivo_cancelacion_actualizar',
                'sp_problema_motivo_cancelacion_crear', 'sp_problema_motivo_cancelacion_eliminar',
                'sp_problema_motivo_espera_actualizar', 'sp_problema_motivo_espera_crear', 'sp_problema_motivo_espera_eliminar',
                'sp_problema_objetivo_tiempo_actualizar', 'sp_problema_origen_actualizar', 'sp_problema_origen_crear',
                'sp_problema_origen_eliminar', 'sp_problema_regla_umbral_actualizar',
                'sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar', 'sp_problema_regla_umbral_crear_regla_umbral_crear',
                'sp_problema_regla_umbral_eliminar_fabrica_relaciones', 'sp_problema_regla_umbral_eliminar_regla_umbral_eliminar',
                'sp_problema_relaciones_version_crear', 'sp_recepcion_activo_crear', 'sp_renovacion_contrato_cambiar_estado',
                'sp_renovacion_contrato_crear', 'sp_software_autorizado_cambiar_estado', 'sp_software_autorizado_crear',
                'sp_solicitud_baja_activo_actualizar_baja_decidir', 'sp_solicitud_baja_activo_actualizar_disposicion_registrar',
                'sp_solicitud_baja_activo_crear', 'sp_ticket_incidente_actualizar', 'sp_tipo_activo_catalogo_crear', 'sp_tipo_ci_crear',
                'sp_ventanas_mantenimiento_guardar', 'sp_version_actualizar_borrador', 'sp_version_descartar_borrador',
                'sp_version_eliminar', 'sp_version_registrar', 'sp_version_retirar', 'sp_version_retirar_publicada']));
