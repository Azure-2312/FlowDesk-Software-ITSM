-- ============================================================================
-- 03 · LLAVES FORÁNEAS
-- ----------------------------------------------------------------------------
-- Relaciona las tablas entre sí. Va después de los datos para que el orden de carga
-- no importe; al crearlas, PostgreSQL comprueba que todos los datos las cumplen.
--
-- Generado desde la base en producción el 03/12/2026. Requiere 01 y 02.
-- ============================================================================

SET client_min_messages = warning;

BEGIN;

-- acta_entrega
ALTER TABLE ONLY public.acta_entrega ADD CONSTRAINT acta_entrega_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.acta_entrega ADD CONSTRAINT acta_entrega_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- activo
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_id_modelo_fkey FOREIGN KEY (id_modelo) REFERENCES modelo_activo(id_modelo);
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_id_usuario_custodio_fkey FOREIGN KEY (id_usuario_custodio) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_usuario_inactivacion_fkey FOREIGN KEY (usuario_inactivacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.activo ADD CONSTRAINT activo_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- activo_historial
ALTER TABLE ONLY public.activo_historial ADD CONSTRAINT activo_historial_custodio_anterior_fkey FOREIGN KEY (custodio_anterior) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.activo_historial ADD CONSTRAINT activo_historial_custodio_nuevo_fkey FOREIGN KEY (custodio_nuevo) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.activo_historial ADD CONSTRAINT activo_historial_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.activo_historial ADD CONSTRAINT activo_historial_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- adjunto_ticket
ALTER TABLE ONLY public.adjunto_ticket ADD CONSTRAINT adjunto_ticket_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket) ON DELETE CASCADE;
ALTER TABLE ONLY public.adjunto_ticket ADD CONSTRAINT adjunto_ticket_id_usuario_subio_fkey FOREIGN KEY (id_usuario_subio) REFERENCES usuario(id_usuario);

-- api_bitacora
ALTER TABLE ONLY public.api_bitacora ADD CONSTRAINT api_bitacora_id_credencial_fkey FOREIGN KEY (id_credencial) REFERENCES api_credenciales_externas(id_credencial) ON DELETE SET NULL;
ALTER TABLE ONLY public.api_bitacora ADD CONSTRAINT api_bitacora_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- api_credenciales_externas
ALTER TABLE ONLY public.api_credenciales_externas ADD CONSTRAINT api_credenciales_externas_id_usuario_creacion_fkey FOREIGN KEY (id_usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.api_credenciales_externas ADD CONSTRAINT api_credenciales_externas_id_usuario_revocacion_fkey FOREIGN KEY (id_usuario_revocacion) REFERENCES usuario(id_usuario);

-- api_importacion_usuario
ALTER TABLE ONLY public.api_importacion_usuario ADD CONSTRAINT api_importacion_usuario_id_log_fkey FOREIGN KEY (id_bitacora) REFERENCES api_bitacora(id_bitacora);
ALTER TABLE ONLY public.api_importacion_usuario ADD CONSTRAINT api_importacion_usuario_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- api_token_acceso
ALTER TABLE ONLY public.api_token_acceso ADD CONSTRAINT api_token_acceso_id_credencial_fkey FOREIGN KEY (id_credencial) REFERENCES api_credenciales_externas(id_credencial);

-- aprobacion_monto
ALTER TABLE ONLY public.aprobacion_monto ADD CONSTRAINT aprobacion_monto_id_aprobador_fkey FOREIGN KEY (id_aprobador) REFERENCES usuario(id_usuario);

-- articulo_conocimiento
ALTER TABLE ONLY public.articulo_conocimiento ADD CONSTRAINT articulo_conocimiento_id_autor_fkey FOREIGN KEY (id_autor) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.articulo_conocimiento ADD CONSTRAINT articulo_conocimiento_id_categoria_fkey FOREIGN KEY (id_categoria) REFERENCES categoria_ticket(id_categoria);
ALTER TABLE ONLY public.articulo_conocimiento ADD CONSTRAINT articulo_conocimiento_id_problema_origen_fkey FOREIGN KEY (id_problema_origen) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.articulo_conocimiento ADD CONSTRAINT articulo_conocimiento_id_revisor_fkey FOREIGN KEY (id_revisor) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.articulo_conocimiento ADD CONSTRAINT articulo_conocimiento_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- articulo_conocimiento_historial
ALTER TABLE ONLY public.articulo_conocimiento_historial ADD CONSTRAINT articulo_conocimiento_historial_id_articulo_fkey FOREIGN KEY (id_articulo) REFERENCES articulo_conocimiento(id_articulo);
ALTER TABLE ONLY public.articulo_conocimiento_historial ADD CONSTRAINT articulo_conocimiento_historial_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- articulo_conocimiento_valoracion
ALTER TABLE ONLY public.articulo_conocimiento_valoracion ADD CONSTRAINT articulo_conocimiento_valoracion_id_articulo_fkey FOREIGN KEY (id_articulo) REFERENCES articulo_conocimiento(id_articulo) ON DELETE CASCADE;
ALTER TABLE ONLY public.articulo_conocimiento_valoracion ADD CONSTRAINT articulo_conocimiento_valoracion_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- auditoria_sistema
ALTER TABLE ONLY public.auditoria_sistema ADD CONSTRAINT auditoria_sistema_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- bloqueo_edicion_concurrente
ALTER TABLE ONLY public.bloqueo_edicion_concurrente ADD CONSTRAINT bloqueo_edicion_concurrente_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- cab_reunion
ALTER TABLE ONLY public.cab_reunion ADD CONSTRAINT cab_reunion_id_convocante_fkey FOREIGN KEY (id_convocante) REFERENCES usuario(id_usuario);

-- cambio
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_ci_afectado_fkey FOREIGN KEY (id_ci_afectado) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_impacto_fkey FOREIGN KEY (id_impacto) REFERENCES impacto_ticket(id_impacto);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_incidente_origen_fkey FOREIGN KEY (id_incidente_origen) REFERENCES ticket(id_ticket);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_prioridad_fkey FOREIGN KEY (id_prioridad) REFERENCES prioridad_ticket(id_prioridad);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_problema_origen_fkey FOREIGN KEY (id_problema_origen) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_solicitud_origen_fkey FOREIGN KEY (id_solicitud_origen) REFERENCES ticket(id_ticket);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_urgencia_fkey FOREIGN KEY (id_urgencia) REFERENCES urgencia_ticket(id_urgencia);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_usuario_responsable_fkey FOREIGN KEY (id_usuario_responsable) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_id_usuario_solicitante_fkey FOREIGN KEY (id_usuario_solicitante) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio ADD CONSTRAINT cambio_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- cambio_aprobacion
ALTER TABLE ONLY public.cambio_aprobacion ADD CONSTRAINT cambio_aprobacion_id_cambio_fkey FOREIGN KEY (id_cambio) REFERENCES cambio(id_cambio);
ALTER TABLE ONLY public.cambio_aprobacion ADD CONSTRAINT cambio_aprobacion_id_usuario_aprobador_fkey FOREIGN KEY (id_usuario_aprobador) REFERENCES usuario(id_usuario);

-- cambio_catalogo_elemento
ALTER TABLE ONLY public.cambio_catalogo_elemento ADD CONSTRAINT cambio_catalogo_elemento_id_padre_fkey FOREIGN KEY (id_padre) REFERENCES cambio_catalogo_elemento(id_elemento) ON DELETE SET NULL;
ALTER TABLE ONLY public.cambio_catalogo_elemento ADD CONSTRAINT cambio_catalogo_elemento_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio_catalogo_elemento ADD CONSTRAINT cambio_catalogo_elemento_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- cambio_enterado
ALTER TABLE ONLY public.cambio_enterado ADD CONSTRAINT cambio_enterado_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE;

-- cambio_modelo_estandar
ALTER TABLE ONLY public.cambio_modelo_estandar ADD CONSTRAINT cambio_modelo_estandar_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES cambio_catalogo_elemento(id_elemento) ON DELETE SET NULL;
ALTER TABLE ONLY public.cambio_modelo_estandar ADD CONSTRAINT cambio_modelo_estandar_propietario_id_fkey FOREIGN KEY (propietario_id) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio_modelo_estandar ADD CONSTRAINT cambio_modelo_estandar_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cambio_modelo_estandar ADD CONSTRAINT cambio_modelo_estandar_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- campana_inventario
ALTER TABLE ONLY public.campana_inventario ADD CONSTRAINT campana_inventario_id_responsable_fkey FOREIGN KEY (id_responsable) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.campana_inventario ADD CONSTRAINT campana_inventario_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- campana_inventario_elemento
ALTER TABLE ONLY public.campana_inventario_elemento ADD CONSTRAINT campana_inventario_elemento_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.campana_inventario_elemento ADD CONSTRAINT campana_inventario_elemento_id_campana_fkey FOREIGN KEY (id_campana) REFERENCES campana_inventario(id_campana);
ALTER TABLE ONLY public.campana_inventario_elemento ADD CONSTRAINT campana_inventario_elemento_id_usuario_verifica_fkey FOREIGN KEY (id_usuario_verifica) REFERENCES usuario(id_usuario);

-- campo_personalizado
ALTER TABLE ONLY public.campo_personalizado ADD CONSTRAINT campo_personalizado_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- categoria_ticket
ALTER TABLE ONLY public.categoria_ticket ADD CONSTRAINT categoria_ticket_id_padre_fkey FOREIGN KEY (id_padre) REFERENCES categoria_ticket(id_categoria);
ALTER TABLE ONLY public.categoria_ticket ADD CONSTRAINT categoria_ticket_id_tipo_ticket_fkey FOREIGN KEY (id_tipo_ticket) REFERENCES tipo_ticket(id_tipo_ticket);

-- ci_relacion
ALTER TABLE ONLY public.ci_relacion ADD CONSTRAINT ci_relacion_id_ci_hijo_fkey FOREIGN KEY (id_ci_hijo) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.ci_relacion ADD CONSTRAINT ci_relacion_id_ci_padre_fkey FOREIGN KEY (id_ci_padre) REFERENCES elemento_configuracion(id_ci);

-- cmdb_actualizacion
ALTER TABLE ONLY public.cmdb_actualizacion ADD CONSTRAINT cmdb_actualizacion_id_cambio_fkey FOREIGN KEY (id_cambio) REFERENCES cambio(id_cambio);
ALTER TABLE ONLY public.cmdb_actualizacion ADD CONSTRAINT cmdb_actualizacion_id_ci_fkey FOREIGN KEY (id_ci) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.cmdb_actualizacion ADD CONSTRAINT cmdb_actualizacion_id_usuario_aplica_fkey FOREIGN KEY (id_usuario_aplica) REFERENCES usuario(id_usuario);

-- cmdb_inexactitud
ALTER TABLE ONLY public.cmdb_inexactitud ADD CONSTRAINT cmdb_inexactitud_id_ci_fkey FOREIGN KEY (id_ci) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.cmdb_inexactitud ADD CONSTRAINT cmdb_inexactitud_id_usuario_asigna_fkey FOREIGN KEY (id_usuario_asigna) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.cmdb_inexactitud ADD CONSTRAINT cmdb_inexactitud_id_usuario_reporta_fkey FOREIGN KEY (id_usuario_reporta) REFERENCES usuario(id_usuario);

-- cmdb_linea_base
ALTER TABLE ONLY public.cmdb_linea_base ADD CONSTRAINT cmdb_linea_base_id_ci_fkey FOREIGN KEY (id_ci) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.cmdb_linea_base ADD CONSTRAINT cmdb_linea_base_id_usuario_creacion_fkey FOREIGN KEY (id_usuario_creacion) REFERENCES usuario(id_usuario);

-- comentario_ticket
ALTER TABLE ONLY public.comentario_ticket ADD CONSTRAINT comentario_ticket_id_estado_cambiado_fkey FOREIGN KEY (id_estado_cambiado) REFERENCES estado_ticket(id_estado);
ALTER TABLE ONLY public.comentario_ticket ADD CONSTRAINT comentario_ticket_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket) ON DELETE CASCADE;
ALTER TABLE ONLY public.comentario_ticket ADD CONSTRAINT comentario_ticket_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- comprobante_proveedor
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_id_contrato_fkey FOREIGN KEY (id_contrato) REFERENCES contrato_ti(id_contrato);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_id_departamento_empresa_fkey FOREIGN KEY (id_departamento_empresa) REFERENCES departamento_empresa(id_departamento_empresa);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_id_proveedor_fkey FOREIGN KEY (id_proveedor) REFERENCES proveedor_ti(id_proveedor);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_id_recepcion_fkey FOREIGN KEY (id_recepcion) REFERENCES recepcion_activo(id_recepcion);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_id_usuario_conformidad_fkey FOREIGN KEY (id_usuario_conformidad) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.comprobante_proveedor ADD CONSTRAINT comprobante_proveedor_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- comprobante_proveedor_archivo
ALTER TABLE ONLY public.comprobante_proveedor_archivo ADD CONSTRAINT comprobante_proveedor_archivo_id_comprobante_fkey FOREIGN KEY (id_comprobante) REFERENCES comprobante_proveedor(id_comprobante) ON DELETE RESTRICT;
ALTER TABLE ONLY public.comprobante_proveedor_archivo ADD CONSTRAINT comprobante_proveedor_archivo_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- comprobante_proveedor_detalle
ALTER TABLE ONLY public.comprobante_proveedor_detalle ADD CONSTRAINT comprobante_proveedor_detalle_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.comprobante_proveedor_detalle ADD CONSTRAINT comprobante_proveedor_detalle_id_comprobante_fkey FOREIGN KEY (id_comprobante) REFERENCES comprobante_proveedor(id_comprobante) ON DELETE CASCADE;

-- comprobante_proveedor_evento
ALTER TABLE ONLY public.comprobante_proveedor_evento ADD CONSTRAINT comprobante_proveedor_evento_id_comprobante_fkey FOREIGN KEY (id_comprobante) REFERENCES comprobante_proveedor(id_comprobante) ON DELETE CASCADE;
ALTER TABLE ONLY public.comprobante_proveedor_evento ADD CONSTRAINT comprobante_proveedor_evento_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- configuracion_modulo_versiones
ALTER TABLE ONLY public.configuracion_modulo_versiones ADD CONSTRAINT configuracion_modulo_versiones_id_usuario_creacion_fkey FOREIGN KEY (id_usuario_creacion) REFERENCES usuario(id_usuario);

-- configuracion_rfc
ALTER TABLE ONLY public.configuracion_rfc ADD CONSTRAINT configuracion_rfc_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- configuracion_sistema
ALTER TABLE ONLY public.configuracion_sistema ADD CONSTRAINT configuracion_sistema_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- contrato_ti
ALTER TABLE ONLY public.contrato_ti ADD CONSTRAINT contrato_ti_id_proveedor_fkey FOREIGN KEY (id_proveedor) REFERENCES proveedor_ti(id_proveedor);
ALTER TABLE ONLY public.contrato_ti ADD CONSTRAINT contrato_ti_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- departamento_ti
ALTER TABLE ONLY public.departamento_ti ADD CONSTRAINT departamento_ti_id_supervisor_fkey FOREIGN KEY (id_supervisor) REFERENCES usuario(id_usuario);

-- ecab_decision
ALTER TABLE ONLY public.ecab_decision ADD CONSTRAINT ecab_decision_id_aprobador_fkey FOREIGN KEY (id_aprobador) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.ecab_decision ADD CONSTRAINT ecab_decision_id_cambio_fkey FOREIGN KEY (id_cambio) REFERENCES cambio(id_cambio);

-- elemento_configuracion
ALTER TABLE ONLY public.elemento_configuracion ADD CONSTRAINT elemento_configuracion_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.elemento_configuracion ADD CONSTRAINT elemento_configuracion_id_departamento_soporte_fkey FOREIGN KEY (id_departamento_soporte) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.elemento_configuracion ADD CONSTRAINT elemento_configuracion_tipo_ci_fkey FOREIGN KEY (tipo_ci) REFERENCES tipo_ci(codigo) ON UPDATE CASCADE;
ALTER TABLE ONLY public.elemento_configuracion ADD CONSTRAINT elemento_configuracion_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.elemento_configuracion ADD CONSTRAINT elemento_configuracion_usuario_inactivacion_fkey FOREIGN KEY (usuario_inactivacion) REFERENCES usuario(id_usuario);

-- error_conocido
ALTER TABLE ONLY public.error_conocido ADD CONSTRAINT error_conocido_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);

-- importacion_activos
ALTER TABLE ONLY public.importacion_activos ADD CONSTRAINT importacion_activos_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- incidente_mayor
ALTER TABLE ONLY public.incidente_mayor ADD CONSTRAINT incidente_mayor_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.incidente_mayor ADD CONSTRAINT incidente_mayor_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.incidente_mayor ADD CONSTRAINT incidente_mayor_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket);
ALTER TABLE ONLY public.incidente_mayor ADD CONSTRAINT incidente_mayor_id_usuario_cierra_fkey FOREIGN KEY (id_usuario_cierra) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.incidente_mayor ADD CONSTRAINT incidente_mayor_id_usuario_declara_fkey FOREIGN KEY (id_usuario_declara) REFERENCES usuario(id_usuario);

-- informe_auditoria
ALTER TABLE ONLY public.informe_auditoria ADD CONSTRAINT informe_auditoria_id_auditor_fkey FOREIGN KEY (id_auditor) REFERENCES usuario(id_usuario);

-- licencia_asignacion
ALTER TABLE ONLY public.licencia_asignacion ADD CONSTRAINT licencia_asignacion_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.licencia_asignacion ADD CONSTRAINT licencia_asignacion_id_licencia_fkey FOREIGN KEY (id_licencia) REFERENCES licencia_software(id_licencia);
ALTER TABLE ONLY public.licencia_asignacion ADD CONSTRAINT licencia_asignacion_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.licencia_asignacion ADD CONSTRAINT licencia_asignacion_id_usuario_registro_fkey FOREIGN KEY (id_usuario_registro) REFERENCES usuario(id_usuario);

-- licencia_software
ALTER TABLE ONLY public.licencia_software ADD CONSTRAINT licencia_software_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- mantenimiento_activo
ALTER TABLE ONLY public.mantenimiento_activo ADD CONSTRAINT mantenimiento_activo_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.mantenimiento_activo ADD CONSTRAINT mantenimiento_activo_id_usuario_responsable_fkey FOREIGN KEY (id_usuario_responsable) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.mantenimiento_activo ADD CONSTRAINT mantenimiento_activo_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- matriz_prioridad_institucional
ALTER TABLE ONLY public.matriz_prioridad_institucional ADD CONSTRAINT matriz_prioridad_institucional_id_prioridad_fkey FOREIGN KEY (id_prioridad) REFERENCES prioridad_ticket(id_prioridad);

-- modelo_activo
ALTER TABLE ONLY public.modelo_activo ADD CONSTRAINT modelo_activo_id_tipo_activo_fkey FOREIGN KEY (id_tipo_activo) REFERENCES tipo_activo_catalogo(id_tipo_activo);
ALTER TABLE ONLY public.modelo_activo ADD CONSTRAINT modelo_activo_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- opciones_menu
ALTER TABLE ONLY public.opciones_menu ADD CONSTRAINT opciones_menu_id_padre_fkey FOREIGN KEY (id_padre) REFERENCES opciones_menu(id_opcion_menu);

-- opciones_menu_perfiles
ALTER TABLE ONLY public.opciones_menu_perfiles ADD CONSTRAINT opciones_menu_perfiles_id_opcion_menu_fkey FOREIGN KEY (id_opcion_menu) REFERENCES opciones_menu(id_opcion_menu);
ALTER TABLE ONLY public.opciones_menu_perfiles ADD CONSTRAINT opciones_menu_perfiles_id_perfil_fkey FOREIGN KEY (id_perfil) REFERENCES perfiles(id_perfil);

-- opciones_menu_vistas_perfiles
ALTER TABLE ONLY public.opciones_menu_vistas_perfiles ADD CONSTRAINT opciones_menu_vistas_perfiles_id_opcion_menu_fkey FOREIGN KEY (id_opcion_menu) REFERENCES opciones_menu(id_opcion_menu) ON DELETE CASCADE;
ALTER TABLE ONLY public.opciones_menu_vistas_perfiles ADD CONSTRAINT opciones_menu_vistas_perfiles_id_perfil_fkey FOREIGN KEY (id_perfil) REFERENCES perfiles(id_perfil) ON DELETE CASCADE;

-- problema
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_categoria_fkey FOREIGN KEY (id_categoria) REFERENCES problema_categoria(id_categoria);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_causa_categoria_fkey FOREIGN KEY (id_causa_categoria) REFERENCES problema_causa_raiz_categoria(id_causa_categoria);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_ci_afectado_fkey FOREIGN KEY (id_ci_afectado) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_estado_fkey FOREIGN KEY (id_estado) REFERENCES problema_estado(id_estado);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_impacto_fkey FOREIGN KEY (id_impacto) REFERENCES impacto_ticket(id_impacto);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_prioridad_fkey FOREIGN KEY (id_prioridad) REFERENCES prioridad_ticket(id_prioridad);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_urgencia_fkey FOREIGN KEY (id_urgencia) REFERENCES urgencia_ticket(id_urgencia);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_id_usuario_asignado_fkey FOREIGN KEY (id_usuario_asignado) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_metodo_analisis_fkey FOREIGN KEY (metodo_analisis) REFERENCES problema_metodo_analisis(codigo) ON UPDATE CASCADE;
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_origen_fkey FOREIGN KEY (origen) REFERENCES problema_origen(codigo) ON UPDATE CASCADE;
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.problema ADD CONSTRAINT problema_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- problema_analisis
ALTER TABLE ONLY public.problema_analisis ADD CONSTRAINT problema_analisis_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.problema_analisis ADD CONSTRAINT problema_analisis_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.problema_analisis ADD CONSTRAINT problema_analisis_metodo_fkey FOREIGN KEY (metodo) REFERENCES problema_metodo_analisis(codigo) ON UPDATE CASCADE;

-- problema_categoria
ALTER TABLE ONLY public.problema_categoria ADD CONSTRAINT problema_categoria_id_departamento_defecto_fkey FOREIGN KEY (id_departamento_defecto) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.problema_categoria ADD CONSTRAINT problema_categoria_id_padre_fkey FOREIGN KEY (id_padre) REFERENCES problema_categoria(id_categoria);
ALTER TABLE ONLY public.problema_categoria ADD CONSTRAINT problema_categoria_id_servicio_defecto_fkey FOREIGN KEY (id_servicio_defecto) REFERENCES servicio_catalogo(id_servicio);
ALTER TABLE ONLY public.problema_categoria ADD CONSTRAINT problema_categoria_id_usuario_defecto_fkey FOREIGN KEY (id_usuario_defecto) REFERENCES usuario(id_usuario);

-- problema_cierre_aprobacion
ALTER TABLE ONLY public.problema_cierre_aprobacion ADD CONSTRAINT problema_cierre_aprobacion_id_aprobador_fkey FOREIGN KEY (id_aprobador) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.problema_cierre_aprobacion ADD CONSTRAINT problema_cierre_aprobacion_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);

-- problema_incidente
ALTER TABLE ONLY public.problema_incidente ADD CONSTRAINT problema_incidente_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.problema_incidente ADD CONSTRAINT problema_incidente_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket);

-- problema_objetivo_tiempo
ALTER TABLE ONLY public.problema_objetivo_tiempo ADD CONSTRAINT problema_objetivo_tiempo_id_prioridad_fkey FOREIGN KEY (id_prioridad) REFERENCES prioridad_ticket(id_prioridad);

-- proveedor_ti
ALTER TABLE ONLY public.proveedor_ti ADD CONSTRAINT proveedor_ti_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.proveedor_ti ADD CONSTRAINT proveedor_ti_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- recepcion_activo
ALTER TABLE ONLY public.recepcion_activo ADD CONSTRAINT recepcion_activo_id_proveedor_fkey FOREIGN KEY (id_proveedor) REFERENCES proveedor_ti(id_proveedor);
ALTER TABLE ONLY public.recepcion_activo ADD CONSTRAINT recepcion_activo_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- registro_acceso
ALTER TABLE ONLY public.registro_acceso ADD CONSTRAINT registro_acceso_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

-- renovacion_contrato
ALTER TABLE ONLY public.renovacion_contrato ADD CONSTRAINT renovacion_contrato_id_contrato_fkey FOREIGN KEY (id_contrato) REFERENCES contrato_ti(id_contrato);
ALTER TABLE ONLY public.renovacion_contrato ADD CONSTRAINT renovacion_contrato_id_usuario_solicita_fkey FOREIGN KEY (id_usuario_solicita) REFERENCES usuario(id_usuario);

-- servicio_catalogo
ALTER TABLE ONLY public.servicio_catalogo ADD CONSTRAINT fk_servicio_categoria_tipo FOREIGN KEY (id_categoria, id_tipo_ticket) REFERENCES categoria_ticket(id_categoria, id_tipo_ticket);
ALTER TABLE ONLY public.servicio_catalogo ADD CONSTRAINT servicio_catalogo_id_departamento_resolutor_fkey FOREIGN KEY (id_departamento_resolutor) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.servicio_catalogo ADD CONSTRAINT servicio_catalogo_id_tipo_ticket_fkey FOREIGN KEY (id_tipo_ticket) REFERENCES tipo_ticket(id_tipo_ticket);
ALTER TABLE ONLY public.servicio_catalogo ADD CONSTRAINT servicio_catalogo_responsable_servicio_id_fkey FOREIGN KEY (responsable_servicio_id) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.servicio_catalogo ADD CONSTRAINT servicio_catalogo_usuario_inactivacion_fkey FOREIGN KEY (usuario_inactivacion) REFERENCES usuario(id_usuario);

-- servicio_catalogo_perfiles
ALTER TABLE ONLY public.servicio_catalogo_perfiles ADD CONSTRAINT servicio_catalogo_perfiles_id_perfil_fkey FOREIGN KEY (id_perfil) REFERENCES perfiles(id_perfil);
ALTER TABLE ONLY public.servicio_catalogo_perfiles ADD CONSTRAINT servicio_catalogo_perfiles_id_servicio_fkey FOREIGN KEY (id_servicio) REFERENCES servicio_catalogo(id_servicio) ON DELETE CASCADE;

-- servicio_flujo_paso
ALTER TABLE ONLY public.servicio_flujo_paso ADD CONSTRAINT servicio_flujo_paso_id_servicio_fkey FOREIGN KEY (id_servicio) REFERENCES servicio_catalogo(id_servicio) ON DELETE CASCADE;

-- software_autorizado
ALTER TABLE ONLY public.software_autorizado ADD CONSTRAINT software_autorizado_id_usuario_aprueba_fkey FOREIGN KEY (id_usuario_aprueba) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.software_autorizado ADD CONSTRAINT software_autorizado_usuario_creacion_fkey FOREIGN KEY (usuario_creacion) REFERENCES usuario(id_usuario);

-- solicitud_baja_activo
ALTER TABLE ONLY public.solicitud_baja_activo ADD CONSTRAINT solicitud_baja_activo_id_activo_fkey FOREIGN KEY (id_activo) REFERENCES activo(id_activo);
ALTER TABLE ONLY public.solicitud_baja_activo ADD CONSTRAINT solicitud_baja_activo_id_usuario_resuelve_fkey FOREIGN KEY (id_usuario_resuelve) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.solicitud_baja_activo ADD CONSTRAINT solicitud_baja_activo_id_usuario_solicita_fkey FOREIGN KEY (id_usuario_solicita) REFERENCES usuario(id_usuario);

-- tecnico_ausencias
ALTER TABLE ONLY public.tecnico_ausencias ADD CONSTRAINT tecnico_ausencias_creado_por_fkey FOREIGN KEY (registrado_por) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.tecnico_ausencias ADD CONSTRAINT tecnico_ausencias_id_tecnico_fkey FOREIGN KEY (id_usuario_tecnico) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.tecnico_ausencias ADD CONSTRAINT tecnico_ausencias_id_usuario_reemplazo_fkey FOREIGN KEY (id_usuario_reemplazo) REFERENCES usuario(id_usuario);

-- tecnico_detalle
ALTER TABLE ONLY public.tecnico_detalle ADD CONSTRAINT tecnico_detalle_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.tecnico_detalle ADD CONSTRAINT tecnico_detalle_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE;

-- tecnico_recordatorios
ALTER TABLE ONLY public.tecnico_recordatorios ADD CONSTRAINT tecnico_recordatorios_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE;

-- ticket
ALTER TABLE ONLY public.ticket ADD CONSTRAINT fk_ticket_categoria_tipo FOREIGN KEY (id_categoria, id_tipo_ticket) REFERENCES categoria_ticket(id_categoria, id_tipo_ticket);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_categoria_fkey FOREIGN KEY (id_categoria) REFERENCES categoria_ticket(id_categoria);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_ci_fkey FOREIGN KEY (id_ci) REFERENCES elemento_configuracion(id_ci);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_departamento_empresa_fkey FOREIGN KEY (id_departamento_empresa) REFERENCES departamento_empresa(id_departamento_empresa);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_estado_fkey FOREIGN KEY (id_estado) REFERENCES estado_ticket(id_estado);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_impacto_fkey FOREIGN KEY (id_impacto) REFERENCES impacto_ticket(id_impacto);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_motivo_espera_fkey FOREIGN KEY (id_motivo_espera) REFERENCES motivo_espera_ticket(id_motivo_espera);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_prioridad_fkey FOREIGN KEY (id_prioridad) REFERENCES prioridad_ticket(id_prioridad);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_servicio_fkey FOREIGN KEY (id_servicio) REFERENCES servicio_catalogo(id_servicio);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_tipo_ticket_fkey FOREIGN KEY (id_tipo_ticket) REFERENCES tipo_ticket(id_tipo_ticket);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_urgencia_fkey FOREIGN KEY (id_urgencia) REFERENCES urgencia_ticket(id_urgencia);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_usuario_asignado_fkey FOREIGN KEY (id_usuario_asignado) REFERENCES usuario(id_usuario);
ALTER TABLE ONLY public.ticket ADD CONSTRAINT ticket_id_usuario_solicitante_fkey FOREIGN KEY (id_usuario_solicitante) REFERENCES usuario(id_usuario);

-- ticket_aprobacion
ALTER TABLE ONLY public.ticket_aprobacion ADD CONSTRAINT ticket_aprobacion_id_paso_flujo_fkey FOREIGN KEY (id_paso_flujo) REFERENCES servicio_flujo_paso(id_paso);
ALTER TABLE ONLY public.ticket_aprobacion ADD CONSTRAINT ticket_aprobacion_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket) ON DELETE CASCADE;
ALTER TABLE ONLY public.ticket_aprobacion ADD CONSTRAINT ticket_aprobacion_id_usuario_aprobador_fkey FOREIGN KEY (id_usuario_aprobador) REFERENCES usuario(id_usuario);

-- ticket_incidente
ALTER TABLE ONLY public.ticket_incidente ADD CONSTRAINT ticket_incidente_id_problema_fkey FOREIGN KEY (id_problema) REFERENCES problema(id_problema);
ALTER TABLE ONLY public.ticket_incidente ADD CONSTRAINT ticket_incidente_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket) ON DELETE CASCADE;

-- ticket_solicitud
ALTER TABLE ONLY public.ticket_solicitud ADD CONSTRAINT ticket_solicitud_id_paso_actual_fkey FOREIGN KEY (id_paso_actual) REFERENCES servicio_flujo_paso(id_paso);
ALTER TABLE ONLY public.ticket_solicitud ADD CONSTRAINT ticket_solicitud_id_ticket_fkey FOREIGN KEY (id_ticket) REFERENCES ticket(id_ticket) ON DELETE CASCADE;

-- tipo_activo_catalogo
ALTER TABLE ONLY public.tipo_activo_catalogo ADD CONSTRAINT tipo_activo_catalogo_usuario_modificacion_fkey FOREIGN KEY (usuario_modificacion) REFERENCES usuario(id_usuario);

-- ubicacion
ALTER TABLE ONLY public.ubicacion ADD CONSTRAINT ubicacion_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_empresa(id_departamento_empresa);
ALTER TABLE ONLY public.ubicacion ADD CONSTRAINT ubicacion_id_padre_fkey FOREIGN KEY (id_padre) REFERENCES ubicacion(id_ubicacion) ON DELETE RESTRICT;
ALTER TABLE ONLY public.ubicacion ADD CONSTRAINT ubicacion_id_responsable_fkey FOREIGN KEY (id_responsable) REFERENCES usuario(id_usuario);

-- usuario
ALTER TABLE ONLY public.usuario ADD CONSTRAINT usuario_id_departamento_empresa_fkey FOREIGN KEY (id_departamento_empresa) REFERENCES departamento_empresa(id_departamento_empresa);
ALTER TABLE ONLY public.usuario ADD CONSTRAINT usuario_id_departamento_fkey FOREIGN KEY (id_departamento) REFERENCES departamento_ti(id_departamento);

-- usuario_perfiles
ALTER TABLE ONLY public.usuario_perfiles ADD CONSTRAINT usuario_perfiles_id_perfil_fkey FOREIGN KEY (id_perfil) REFERENCES perfiles(id_perfil);
ALTER TABLE ONLY public.usuario_perfiles ADD CONSTRAINT usuario_perfiles_id_usuario_fkey FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario);

COMMIT;
