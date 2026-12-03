-- ============================================================================
-- 05 · PROCEDIMIENTOS ALMACENADOS (sp_)
-- ----------------------------------------------------------------------------
-- Procedimientos de escritura que usa la aplicación a través de llamarProcedimiento
-- en src/shared/lib/db.ts. Devuelven sus resultados en parámetros OUT. Requiere 01.
--
-- 203 rutinas, en orden alfabético. Generado desde la base en producción el 03/12/2026.
-- ============================================================================

SET client_encoding = 'UTF8';
SET client_min_messages = warning;
-- Las rutinas se llaman entre sí: no se valida su cuerpo al crearlas, sino al usarlas.
SET check_function_bodies = false;

BEGIN;

CREATE OR REPLACE PROCEDURE public.sp_acceso_registrar(IN p_id_usuario integer, IN p_correo character varying, IN p_exitoso boolean, IN p_ip character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  -- Se recorta: un correo inventado y muy largo no debe impedir registrar el intento.
  INSERT INTO registro_acceso (id_usuario, correo_intento, exitoso, ip)
  VALUES (p_id_usuario, left(p_correo, 40), p_exitoso, left(p_ip, 45));
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_acta_entrega_cambiar_estado_acta_firmada_registrar(IN p_id_acta integer)
 LANGUAGE sql
AS $procedure$
  UPDATE acta_entrega SET estado = 'ACEPTADA', aceptado_en = now(),
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' [Acta firmada por el custodio; firma registrada en FlowDesk]'))
  WHERE id_acta = p_id_acta;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_acta_entrega_cambiar_estado_anular_actas_pendientes(IN p_valor_1 text, IN p_id_activo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE acta_entrega
    SET estado = 'ANULADA',
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' ', p_valor_1::text))
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE';
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_acta_entrega_cambiar_estado_baja_decidir(IN p_id_activo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE acta_entrega SET estado = 'ANULADA',
        observaciones = TRIM(CONCAT(COALESCE(observaciones, ''), ' [Anulada: el activo fue dado de baja]'))
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE';
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_acta_entrega_crear(IN p_id_activo integer, IN p_id_usuario integer, IN p_tipo text, IN p_observaciones text)
 LANGUAGE sql
AS $procedure$
  INSERT INTO acta_entrega (id_activo, id_usuario, tipo, estado, observaciones)
  VALUES (p_id_activo, p_id_usuario, p_tipo, 'PENDIENTE', p_observaciones);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_actualizar_activo_actualizar(IN p_codigo_patrimonial character varying, IN p_numero_serie character varying, IN p_tipo_activo character varying, IN p_marca character varying, IN p_modelo character varying, IN p_id_modelo integer, IN p_atributos jsonb, IN p_valor_residual numeric, IN p_vida_util_meses smallint, IN p_id_departamento integer, IN p_id_usuario_custodio integer, IN p_estado_activo character varying, IN p_fecha_adquisicion date, IN p_fecha_fin_garantia date, IN p_costo_compra numeric, IN p_motivo_inactivacion text, IN p_fecha_inactivacion timestamp with time zone, IN p_usuario_inactivacion integer, IN p_usuario_modificacion integer, IN p_id_activo integer, OUT id_activo integer, OUT codigo_patrimonial character varying, OUT numero_serie character varying, OUT tipo_activo character varying, OUT marca character varying, OUT modelo character varying, OUT id_departamento integer, OUT id_usuario_custodio integer, OUT estado_activo character varying, OUT fecha_adquisicion date, OUT fecha_fin_garantia date, OUT costo_compra numeric, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone, OUT usuario_modificacion integer, OUT fecha_modificacion timestamp with time zone, OUT estado_registro boolean, OUT motivo_inactivacion text, OUT fecha_inactivacion timestamp with time zone, OUT usuario_inactivacion integer, OUT id_modelo integer, OUT atributos jsonb, OUT valor_residual numeric, OUT vida_util_meses smallint)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_actualizar_baja_decidir(IN p_motivo_inactivacion text, IN p_usuario_inactivacion integer, IN p_id_activo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE activo
    SET estado_activo = 'BAJA', id_usuario_custodio = NULL,
        motivo_inactivacion = p_motivo_inactivacion, fecha_inactivacion = now(), usuario_inactivacion = p_usuario_inactivacion,
        fecha_modificacion = now(), usuario_modificacion = p_usuario_inactivacion
  WHERE id_activo = p_id_activo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_actualizar_movimiento_activo_registrar(IN p_usuario_modificacion integer, IN p_id_activo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE activo SET id_usuario_custodio = NULL, estado_activo = 'EN_STOCK', fecha_modificacion = now(), usuario_modificacion = p_usuario_modificacion
  WHERE id_activo = p_id_activo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_asignar_custodio(IN p_id_usuario_custodio integer, IN p_id_departamento integer, IN p_usuario_modificacion integer, IN p_id_activo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE activo
  SET id_usuario_custodio = p_id_usuario_custodio, id_departamento = COALESCE(p_id_departamento, id_departamento), estado_activo = 'EN_OPERACION',
      fecha_modificacion = now(), usuario_modificacion = p_usuario_modificacion
  WHERE id_activo = p_id_activo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_crear_activo_crear(IN p_codigo_patrimonial character varying, IN p_numero_serie character varying, IN p_tipo_activo character varying, IN p_marca character varying, IN p_modelo character varying, IN p_id_modelo integer, IN p_atributos jsonb, IN p_valor_residual numeric, IN p_vida_util_meses smallint, IN p_id_departamento integer, IN p_id_usuario_custodio integer, IN p_estado_activo character varying, IN p_fecha_adquisicion date, IN p_fecha_fin_garantia date, IN p_costo_compra numeric, IN p_usuario_creacion integer, OUT id_activo integer, OUT codigo_patrimonial character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_crear_importacion_aplicar(IN p_codigo_patrimonial character varying, IN p_numero_serie character varying, IN p_tipo_activo character varying, IN p_marca character varying, IN p_modelo character varying, IN p_id_departamento integer, IN p_fecha_adquisicion date, IN p_fecha_fin_garantia date, IN p_costo_compra numeric, IN p_usuario_creacion integer, OUT id_activo integer)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO activo (codigo_patrimonial, numero_serie, tipo_activo, marca, modelo, id_departamento,
                      estado_activo, fecha_adquisicion, fecha_fin_garantia, costo_compra, usuario_creacion)
  VALUES (p_codigo_patrimonial, p_numero_serie, p_tipo_activo, p_marca, p_modelo, p_id_departamento, 'EN_STOCK', p_fecha_adquisicion, p_fecha_fin_garantia, p_costo_compra, p_usuario_creacion)
  ON CONFLICT (codigo_patrimonial) DO NOTHING
  RETURNING id_activo
  INTO sp_activo_crear_importacion_aplicar.id_activo;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_desactivar(IN p_usuario_modificacion integer, IN p_id_activo integer[])
 LANGUAGE sql
AS $procedure$
  UPDATE activo SET estado_registro = false, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_activo = ANY(p_id_activo::int[]);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_acta_firmada_registrar(IN p_id_activo integer, IN p_estado_anterior character varying, IN p_custodio_anterior integer, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, p_estado_anterior, p_custodio_anterior, p_custodio_anterior, 'Acta de entrega firmada por el custodio', p_id_usuario);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_activo_actualizar(IN p_id_activo integer, IN p_estado_anterior character varying, IN p_estado_nuevo character varying, IN p_custodio_anterior integer, IN p_custodio_nuevo integer, IN p_motivo text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario, fecha)
  VALUES (p_id_activo, p_estado_anterior, p_estado_nuevo, p_custodio_anterior, p_custodio_nuevo, p_motivo, p_id_usuario, now());
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_activo_crear(IN p_id_activo integer, IN p_estado_nuevo character varying, IN p_custodio_nuevo integer, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario, fecha)
  VALUES (p_id_activo, null, p_estado_nuevo, null, p_custodio_nuevo, 'Alta inicial de activo en el sistema', p_id_usuario, now());
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_asignacion(IN p_id_activo integer, IN p_estado_anterior character varying, IN p_custodio_anterior integer, IN p_custodio_nuevo integer, IN p_motivo text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'EN_OPERACION', p_custodio_anterior, p_custodio_nuevo, p_motivo, p_id_usuario);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_baja_decidir(IN p_id_activo integer, IN p_estado_anterior character varying, IN p_custodio_anterior integer, IN p_motivo text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'BAJA', p_custodio_anterior, NULL, p_motivo, p_id_usuario);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_activo_historial_crear_movimiento_activo_registrar(IN p_id_activo integer, IN p_estado_anterior character varying, IN p_custodio_anterior integer, IN p_motivo text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO activo_historial (id_activo, estado_anterior, estado_nuevo, custodio_anterior, custodio_nuevo, motivo, id_usuario)
  VALUES (p_id_activo, p_estado_anterior, 'EN_STOCK', p_custodio_anterior, NULL, p_motivo, p_id_usuario);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_crear_credencial(IN p_nombre character varying, IN p_contacto character varying, IN p_identificador_cliente character varying, IN p_prefijo character varying, IN p_huella_secreto character varying, IN p_permisos jsonb, IN p_limite_por_minuto integer, IN p_dias integer, IN p_ips text[], IN p_id_usuario integer, OUT id_credencial integer, OUT fecha_expiracion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO api_credenciales_externas AS c
    (nombre_grupo, contacto, identificador_cliente, prefijo_secreto, huella_secreto, permisos, limite_por_minuto, estado,
     fecha_expiracion, ips_permitidas, id_usuario_creacion)
  VALUES (p_nombre, p_contacto, p_identificador_cliente, p_prefijo, p_huella_secreto, p_permisos, p_limite_por_minuto, true,
          now() + make_interval(days => p_dias), p_ips, p_id_usuario)
  RETURNING c.id_credencial, c.fecha_expiracion
       INTO sp_api_crear_credencial.id_credencial, sp_api_crear_credencial.fecha_expiracion;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_emitir_token(IN p_id_credencial integer, IN p_huella_token character varying, IN p_ip character varying, IN p_minutos integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO api_token_acceso (id_credencial, huella_token, ip_origen, fecha_expiracion)
  VALUES (p_id_credencial, p_huella_token, p_ip, now() + make_interval(mins => p_minutos));
  CALL sp_api_marcar_acceso(p_id_credencial);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_marcar_acceso(IN p_id_credencial integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE api_credenciales_externas
     SET ultimo_acceso = now(), total_peticiones = total_peticiones + 1
   WHERE id_credencial = p_id_credencial;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_registrar_bitacora(IN p_direccion character varying, IN p_id_credencial integer, IN p_grupo character varying, IN p_id_usuario integer, IN p_metodo character varying, IN p_ruta character varying, IN p_codigo integer, IN p_ip character varying, IN p_tiempo_ms integer, IN p_error text, IN p_detalle character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO api_bitacora
    (direccion, id_credencial, grupo_identificado, id_usuario, metodo, ruta, codigo_estado,
     ip_origen, tiempo_respuesta_ms, mensaje_error, detalle)
  VALUES (p_direccion, p_id_credencial, p_grupo, p_id_usuario, p_metodo, p_ruta, p_codigo,
          p_ip, p_tiempo_ms, p_error, p_detalle);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_registrar_importacion(IN p_grupo character varying, IN p_id_usuario integer, IN p_ip character varying, IN p_tiempo_ms integer, IN p_detalle character varying, IN p_filas jsonb, OUT id_bitacora bigint)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_revocar_credencial(IN p_id_credencial integer, IN p_id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE api_credenciales_externas
     SET estado = false, fecha_revocacion = now(), id_usuario_revocacion = p_id_usuario
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_api_rotar_secreto(IN p_id_credencial integer, IN p_huella_secreto character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE api_credenciales_externas SET huella_secreto = p_huella_secreto, fecha_rotacion = now()
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_aprobacion_monto_crear_baja_decidir(IN p_id_referencia integer, IN p_monto numeric, IN p_decision character varying, IN p_comentario text, IN p_id_aprobador integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO aprobacion_monto (tipo, id_referencia, monto, decision, comentario, id_aprobador)
  VALUES ('BAJA', p_id_referencia, p_monto, p_decision, p_comentario, p_id_aprobador);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_aprobacion_monto_crear_renovacion_resolver(IN p_id_referencia integer, IN p_monto numeric, IN p_decision character varying, IN p_comentario text, IN p_id_aprobador integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO aprobacion_monto (tipo, id_referencia, monto, decision, comentario, id_aprobador)
  VALUES ('RENOVACION', p_id_referencia, p_monto, p_decision, p_comentario, p_id_aprobador);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_articulo_aprobar(IN p_id_articulo integer, OUT id_articulo integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE articulo_conocimiento AS a SET estado_editorial = 'APROBADO'
   WHERE a.id_articulo = p_id_articulo
  RETURNING a.id_articulo INTO sp_articulo_aprobar.id_articulo;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_articulo_crear(IN p_titulo character varying, IN p_contenido text, IN p_id_categoria integer, IN p_id_problema integer, IN p_estado character varying, IN p_audiencia smallint[], IN p_id_autor integer, IN p_publicado boolean, IN p_comentario text, OUT id_articulo integer, OUT codigo_articulo character varying, OUT estado_editorial character varying)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_numero INT;
BEGIN
  -- Dos altas simultáneas no toman el mismo número.
  PERFORM pg_advisory_xact_lock(hashtext('articulo_conocimiento_codigo'));
  SELECT COUNT(*) + 1 INTO v_numero FROM articulo_conocimiento;

  INSERT INTO articulo_conocimiento AS a
    (codigo_articulo, titulo, contenido_markdown, id_categoria, id_problema_origen, estado_editorial, audiencia_perfiles,
     id_autor, id_revisor, usuario_creacion, fecha_publicacion)
  VALUES ('ART-' || to_char(now(), 'YYYY') || '-' || lpad(v_numero::text, GREATEST(3, length(v_numero::text)), '0'),
          p_titulo, p_contenido, p_id_categoria, p_id_problema, p_estado, p_audiencia,
          p_id_autor, CASE WHEN p_publicado THEN p_id_autor END, p_id_autor, CASE WHEN p_publicado THEN now() END)
  RETURNING a.id_articulo, a.codigo_articulo, a.estado_editorial
       INTO sp_articulo_crear.id_articulo, sp_articulo_crear.codigo_articulo, sp_articulo_crear.estado_editorial;

  INSERT INTO articulo_conocimiento_historial (id_articulo, estado_anterior, estado_nuevo, comentario, id_usuario, fecha)
  VALUES (sp_articulo_crear.id_articulo, NULL, p_estado, p_comentario, p_id_autor, now());
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_articulo_publicar(IN p_ids integer[], OUT publicados integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  WITH hechos AS (
    UPDATE articulo_conocimiento a
       SET estado_editorial = 'PUBLICADO', fecha_publicacion = now()
     WHERE CASE WHEN p_ids IS NULL THEN a.estado_editorial = 'APROBADO' AND a.estado_registro = true
                ELSE a.id_articulo = ANY (p_ids) END
    RETURNING a.id_articulo)
  SELECT COALESCE(array_agg(h.id_articulo ORDER BY h.id_articulo), '{}') INTO publicados FROM hechos h;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_articulo_sumar_visita(IN p_id_articulo integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE articulo_conocimiento SET visitas = visitas + 1 WHERE id_articulo = p_id_articulo;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_articulo_valorar(IN p_id_articulo integer, IN p_id_usuario integer, IN p_es_positivo boolean, IN p_ip character varying, OUT resultado character varying, OUT utilidad_positiva integer, OUT utilidad_negativa integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_id INT; v_previo BOOLEAN;
BEGIN
  -- Bloquea el artículo: dos votos simultáneos del mismo usuario no se duplican.
  PERFORM 1 FROM articulo_conocimiento a
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true AND a.estado_editorial = 'PUBLICADO'
     FOR UPDATE;
  IF NOT FOUND THEN
    resultado := 'NO_DISPONIBLE';
    RETURN;
  END IF;

  SELECT v.id_valoracion, v.es_positivo INTO v_id, v_previo
    FROM articulo_conocimiento_valoracion v
   WHERE v.id_articulo = p_id_articulo AND v.id_usuario = p_id_usuario
   ORDER BY v.fecha DESC LIMIT 1;

  IF v_id IS NULL THEN
    INSERT INTO articulo_conocimiento_valoracion (id_articulo, id_usuario, es_positivo, ip)
    VALUES (p_id_articulo, p_id_usuario, p_es_positivo, p_ip);
    resultado := 'NUEVA';
  ELSIF v_previo <> p_es_positivo THEN
    UPDATE articulo_conocimiento_valoracion v
       SET es_positivo = p_es_positivo, motivo_negativo = NULL, fecha = now(), ip = p_ip
     WHERE v.id_valoracion = v_id;
    resultado := 'CAMBIADA';
  ELSE
    resultado := 'IGUAL';
  END IF;

  UPDATE articulo_conocimiento AS a
     SET utilidad_positiva = (SELECT COUNT(*) FROM articulo_conocimiento_valoracion v WHERE v.id_articulo = a.id_articulo AND v.es_positivo),
         utilidad_negativa = (SELECT COUNT(*) FROM articulo_conocimiento_valoracion v WHERE v.id_articulo = a.id_articulo AND NOT v.es_positivo)
   WHERE a.id_articulo = p_id_articulo
  RETURNING a.utilidad_positiva, a.utilidad_negativa
       INTO sp_articulo_valorar.utilidad_positiva, sp_articulo_valorar.utilidad_negativa;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_auditoria_registrar(IN p_id_usuario integer, IN p_modulo character varying, IN p_accion character varying, IN p_descripcion text, IN p_detalles jsonb, IN p_ip character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO auditoria_sistema (id_usuario, modulo, accion, descripcion, detalles, direccion_ip)
  VALUES (p_id_usuario, p_modulo, p_accion, p_descripcion, p_detalles, p_ip);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ausencia_actualizar(IN p_id integer, IN p_id_tecnico integer, IN p_id_reemplazo integer, IN p_desde timestamp with time zone, IN p_hasta timestamp with time zone, IN p_motivo character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE tecnico_ausencias
     SET id_usuario_tecnico = p_id_tecnico, id_usuario_reemplazo = p_id_reemplazo, fecha_desde = p_desde, fecha_hasta = p_hasta, motivo = p_motivo
   WHERE id_ausencia = p_id AND COALESCE(estado_registro, true) = true;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ausencia_crear(IN p_id_tecnico integer, IN p_id_reemplazo integer, IN p_desde timestamp with time zone, IN p_hasta timestamp with time zone, IN p_motivo character varying, IN p_id_usuario integer, OUT id_ausencia integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO tecnico_ausencias AS a (id_usuario_tecnico, id_usuario_reemplazo, fecha_desde, fecha_hasta, motivo, registrado_por, fecha_registro, estado_registro)
  VALUES (p_id_tecnico, p_id_reemplazo, p_desde, p_hasta, p_motivo, p_id_usuario, now(), true)
  RETURNING a.id_ausencia INTO sp_ausencia_crear.id_ausencia;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ausencia_eliminar(IN p_id integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE tecnico_ausencias SET estado_registro = false WHERE id_ausencia = p_id;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cab_reunion_cambiar_estado(IN p_estado character varying, IN p_acta text, IN p_agenda jsonb, IN p_id_reunion integer, OUT id_reunion integer, OUT estado character varying, OUT acta text)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cab_reunion_crear(IN p_titulo character varying, IN p_fecha_reunion timestamp with time zone, IN p_tipo character varying, IN p_agenda jsonb, IN p_id_convocante integer, OUT id_reunion integer, OUT titulo character varying, OUT fecha_reunion timestamp with time zone, OUT tipo character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO cab_reunion (titulo, fecha_reunion, tipo, agenda, id_convocante)
  VALUES (p_titulo, p_fecha_reunion, p_tipo, p_agenda, p_id_convocante)
  RETURNING id_reunion, titulo, fecha_reunion, tipo, estado
  INTO sp_cab_reunion_crear.id_reunion, sp_cab_reunion_crear.titulo, sp_cab_reunion_crear.fecha_reunion,
       sp_cab_reunion_crear.tipo, sp_cab_reunion_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambiar_estado_ticket(IN p_id_ticket integer, IN p_id_usuario integer, IN p_id_estado integer, IN p_id_usuario_asignado integer, IN p_id_departamento integer, IN p_id_motivo_espera integer, IN p_solucion text, IN p_categoria_resolucion character varying, IN p_motivo_cancelacion text, IN p_id_ci integer, IN p_es_reapertura boolean, IN p_motivo_reapertura text, IN p_actualizar_paso boolean, IN p_id_paso_actual integer, IN p_actualizar_problema boolean, IN p_id_problema integer, IN p_nota text, IN p_nota_interna boolean, OUT id_ticket integer, OUT id_estado_anterior integer, OUT id_estado_nuevo integer, OUT sla_cumplido boolean, OUT fecha_resolucion timestamp with time zone, OUT fecha_cierre timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_t RECORD;  -- solo las columnas del ticket que se usan
    v_minutos INT;
    v_motivo_espera INT := p_id_motivo_espera;
    v_primera_resp TIMESTAMPTZ;
    v_pausa TIMESTAMPTZ;
    v_pausado INT;
    v_limite TIMESTAMPTZ;
    v_resolucion TIMESTAMPTZ;
    v_cierre TIMESTAMPTZ;
    v_sla BOOLEAN;
    v_reapertura TIMESTAMPTZ;
    v_motivo_reap TEXT;
    v_conteo_reap INT;
    v_nota TEXT;
BEGIN
    -- Bloquea la fila: dos cambios simultáneos no se pisan
    SELECT t.id_estado, t.id_tipo_ticket, t.conteo_reaperturas, t.fecha_cierre, t.fecha_limite_sla,
           t.fecha_primera_respuesta, t.fecha_reapertura, t.fecha_resolucion, t.fecha_ultima_pausa,
           t.motivo_reapertura, t.sla_cumplido, t.tiempo_pausado_minutos
      INTO v_t FROM ticket t WHERE t.id_ticket = p_id_ticket FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ticket % no encontrado', p_id_ticket;
    END IF;

    v_primera_resp := v_t.fecha_primera_respuesta;
    v_pausa        := v_t.fecha_ultima_pausa;
    v_pausado      := COALESCE(v_t.tiempo_pausado_minutos, 0);
    v_limite       := v_t.fecha_limite_sla;
    v_resolucion   := v_t.fecha_resolucion;
    v_cierre       := v_t.fecha_cierre;
    v_sla          := v_t.sla_cumplido;
    v_reapertura   := v_t.fecha_reapertura;
    v_motivo_reap  := v_t.motivo_reapertura;
    v_conteo_reap  := COALESCE(v_t.conteo_reaperturas, 0);

    IF p_es_reapertura THEN
        v_reapertura  := now();
        v_motivo_reap := COALESCE(NULLIF(trim(p_motivo_reapertura), ''), 'Reapertura solicitada');
        v_conteo_reap := v_conteo_reap + 1;
    END IF;

    -- Primera respuesta: la primera vez que el ticket pasa a En progreso (3)
    IF p_id_estado = 3 AND v_primera_resp IS NULL THEN
        v_primera_resp := now();
    END IF;

    -- Pausa y reanudación del reloj del SLA
    IF p_id_estado = 4 THEN
        IF v_t.id_estado <> 4 THEN
            v_pausa := now();
        END IF;
    ELSE
        IF v_t.id_estado = 4 AND v_t.fecha_ultima_pausa IS NOT NULL THEN
            v_minutos := GREATEST(1, ROUND(EXTRACT(EPOCH FROM (now() - v_t.fecha_ultima_pausa)) / 60)::INT);
            v_pausado := v_pausado + v_minutos;
            v_limite  := v_limite + make_interval(mins => v_minutos);
            v_pausa   := NULL;
        END IF;
        v_motivo_espera := NULL;
    END IF;

    -- Resuelto (5): fecha de resolución y cumplimiento del SLA
    IF p_id_estado = 5 AND v_t.id_estado <> 5 THEN
        v_resolucion := now();
        v_sla := (now() <= v_limite);
    END IF;

    -- Cerrado (6): fecha de cierre
    IF p_id_estado = 6 AND v_t.id_estado <> 6 THEN
        v_cierre := now();
        IF v_resolucion IS NULL THEN
            v_resolucion := v_cierre;
        END IF;
    END IF;

    UPDATE ticket t SET
        id_estado               = p_id_estado,
        id_usuario_asignado     = p_id_usuario_asignado,
        id_departamento         = p_id_departamento,
        id_motivo_espera        = v_motivo_espera,
        solucion_aplicada       = p_solucion,
        categoria_resolucion    = p_categoria_resolucion,
        motivo_cancelacion      = p_motivo_cancelacion,
        fecha_primera_respuesta = v_primera_resp,
        fecha_resolucion        = v_resolucion,
        fecha_cierre            = v_cierre,
        sla_cumplido            = v_sla,
        tiempo_pausado_minutos  = v_pausado,
        fecha_ultima_pausa      = v_pausa,
        fecha_limite_sla        = v_limite,
        id_ci                   = COALESCE(p_id_ci, t.id_ci),
        fecha_reapertura        = v_reapertura,
        motivo_reapertura       = v_motivo_reap,
        conteo_reaperturas      = v_conteo_reap,
        usuario_modificacion    = p_id_usuario,
        fecha_modificacion      = now()
    WHERE t.id_ticket = p_id_ticket;

    IF p_actualizar_paso AND v_t.id_tipo_ticket = 2 THEN
        UPDATE ticket_solicitud ts SET id_paso_actual = p_id_paso_actual WHERE ts.id_ticket = p_id_ticket;
    END IF;

    IF p_actualizar_problema AND v_t.id_tipo_ticket = 1 THEN
        UPDATE ticket_incidente ti SET id_problema = p_id_problema WHERE ti.id_ticket = p_id_ticket;
    END IF;

    -- Bitácora
    IF p_es_reapertura THEN
        INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
        VALUES (p_id_ticket, p_id_usuario,
                'Ticket reabierto por el solicitante dentro de la ventana de reapertura. Motivo de reapertura: "' || v_motivo_reap || '"',
                false, 3);
    ELSIF NULLIF(trim(p_nota), '') IS NOT NULL THEN
        INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
        VALUES (p_id_ticket, p_id_usuario, trim(p_nota), COALESCE(p_nota_interna, false),
                CASE WHEN p_id_estado <> v_t.id_estado THEN p_id_estado END);
    ELSIF p_id_estado <> v_t.id_estado THEN
        SELECT 'Estado actualizado a: ' || COALESCE(et.nombre, p_id_estado::TEXT) INTO v_nota
        FROM (SELECT 1) x LEFT JOIN estado_ticket et ON et.id_estado = p_id_estado;
        INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
        VALUES (p_id_ticket, p_id_usuario, v_nota, false, p_id_estado);
    END IF;

    id_ticket          := p_id_ticket;
    id_estado_anterior := v_t.id_estado;
    id_estado_nuevo    := p_id_estado;
    sla_cumplido       := v_sla;
    fecha_resolucion   := v_resolucion;
    fecha_cierre       := v_cierre;
END;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_aprobacion_tecnica_resolver(IN p_normalizada text, IN p_texto text, IN p_usuario_modificacion integer, IN p_id_cambio integer, IN p_es_administrador boolean, OUT id_cambio integer, OUT codigo_cambio character varying, OUT id_estado integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_cambio_actualizar(IN p_id_estado integer, IN p_cambia_resultado_pir boolean, IN p_resultado_pir text, IN p_cambia_incidentes_inducidos boolean, IN p_incidentes_inducidos integer, IN p_usuario_modificacion integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio
    SET id_estado = COALESCE(p_id_estado, id_estado),
        resultado_pir = CASE WHEN p_cambia_resultado_pir::boolean THEN p_resultado_pir ELSE resultado_pir END,
        incidentes_inducidos = CASE WHEN p_cambia_incidentes_inducidos::boolean THEN p_incidentes_inducidos ELSE incidentes_inducidos END,
        usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_cambio_programar(IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_id_usuario_responsable integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio
  SET ventana_inicio = p_ventana_inicio, ventana_fin = p_ventana_fin,
      id_usuario_responsable = COALESCE(p_id_usuario_responsable, id_usuario_responsable),
      id_estado = 4, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_evaluador_asignar(IN p_id_usuario_responsable integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_usuario_responsable = p_id_usuario_responsable, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_extender_ventana(IN p_ventana_fin timestamp with time zone, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET ventana_fin = p_ventana_fin, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_pir_registrar(IN p_resultado_pir text, IN p_incidentes_inducidos integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET resultado_pir = p_resultado_pir, incidentes_inducidos = p_incidentes_inducidos, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_responsable_cambio_asignar(IN p_id_usuario_responsable integer, IN p_id_cambio integer, OUT id_cambio integer, OUT codigo_cambio character varying, OUT id_usuario_responsable integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_actualizar_voto_cab_registrar(IN p_id_estado integer, IN p_usuario_modificacion integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_estado = p_id_estado, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now()
  WHERE id_cambio = p_id_cambio AND id_estado = 2;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_aprobacion_crear_aprobacion_negocio_resolver(IN p_id_cambio integer, IN p_id_usuario_aprobador integer, IN p_decision character varying, IN p_comentario text, OUT id_cambio_aprobacion integer, OUT id_cambio integer, OUT decision character varying, OUT fecha_decision timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_aprobacion (id_cambio, id_usuario_aprobador, decision, comentario)
  VALUES (p_id_cambio, p_id_usuario_aprobador, p_decision, p_comentario)
  RETURNING id_cambio_aprobacion, id_cambio, decision, fecha_decision
  INTO sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.id_cambio_aprobacion,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.id_cambio,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.decision,
       sp_cambio_aprobacion_crear_aprobacion_negocio_resolver.fecha_decision;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_aprobacion_crear_voto_cab_registrar(IN p_id_cambio integer, IN p_id_usuario_aprobador integer, IN p_decision character varying, IN p_comentario text, OUT id_cambio_aprobacion integer, OUT decision character varying, OUT fecha_decision timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO cambio_aprobacion (id_cambio, id_usuario_aprobador, decision, comentario)
  VALUES (p_id_cambio, p_id_usuario_aprobador, p_decision, p_comentario)
  RETURNING id_cambio_aprobacion, decision, fecha_decision
  INTO sp_cambio_aprobacion_crear_voto_cab_registrar.id_cambio_aprobacion,
       sp_cambio_aprobacion_crear_voto_cab_registrar.decision,
       sp_cambio_aprobacion_crear_voto_cab_registrar.fecha_decision;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_aprobar_emergencia(IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_estado = 3 WHERE id_cambio = p_id_cambio AND id_estado = 2;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_cambiar_estado_ejecucion_resolver(IN p_id_estado integer, IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_estado = p_id_estado, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_cambiar_estado_enviar_a_autorizacion(IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_estado = 2, fecha_modificacion = now() WHERE id_cambio = p_id_cambio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_actualizar_catalogo_cambio(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_orden integer, IN p_activo boolean, IN p_atributos jsonb, IN p_null integer, IN p_usuario_modificacion integer, IN p_id_elemento integer, OUT id_elemento integer, OUT catalogo character varying, OUT id_padre integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT atributos jsonb, OUT cantidad_usos integer, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone, OUT usuario_modificacion integer, OUT fecha_modificacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear(IN p_id_padre integer, IN p_id_padre_2 integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio_catalogo_elemento SET id_padre = p_id_padre WHERE id_padre = p_id_padre_2;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_crear(IN p_catalogo character varying, IN p_id_padre integer, IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_orden integer, IN p_atributos jsonb, IN p_usuario_creacion integer, OUT id_elemento integer, OUT catalogo character varying, OUT id_padre integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT atributos jsonb, OUT cantidad_usos integer, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone, OUT usuario_modificacion integer, OUT fecha_modificacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_desactivar_catalogo_cambio(IN p_id_elemento integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio_catalogo_elemento SET activo = false WHERE id_elemento = p_id_elemento;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear(IN p_nombre text, IN p_id_elemento integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio_catalogo_elemento
  SET activo = false, descripcion = COALESCE(descripcion, '') || ' [Fusionado en ' || p_nombre || ']'
  WHERE id_elemento = p_id_elemento;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_eliminar(IN p_id_elemento integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM cambio_catalogo_elemento WHERE id_elemento = p_id_elemento;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_catalogo_elemento_sumar_usos(IN p_cantidad_usos integer, IN p_id_elemento integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio_catalogo_elemento
  SET cantidad_usos = cantidad_usos + p_cantidad_usos
  WHERE id_elemento = p_id_elemento;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_crear_cambio_crear(IN p_codigo_cambio character varying, IN p_titulo character varying, IN p_descripcion text, IN p_tipo_cambio character varying, IN p_id_impacto integer, IN p_id_urgencia integer, IN p_id_prioridad integer, IN p_id_estado integer, IN p_justificacion text, IN p_plan_implementacion text, IN p_plan_reversion text, IN p_plan_pruebas text, IN p_ventana_inicio timestamp with time zone, IN p_ventana_fin timestamp with time zone, IN p_id_ci_afectado integer, IN p_id_problema_origen integer, IN p_id_incidente_origen integer, IN p_id_solicitud_origen integer, IN p_id_usuario_solicitante integer, IN p_id_usuario_responsable integer, IN p_usuario_creacion integer, IN p_campos_adicionales jsonb, OUT id_cambio integer, OUT codigo_cambio character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_enterado_crear(IN p_id_cambio integer, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO cambio_enterado (id_cambio, id_usuario)
  VALUES (p_id_cambio, p_id_usuario)
  ON CONFLICT (id_cambio, id_usuario) DO NOTHING;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_actualizar_modelo_estandar(IN p_estado character varying, IN p_usuario_modificacion integer, IN p_id_modelo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio_modelo_estandar
  SET estado = p_estado::varchar,
      fecha_ultima_revision = CASE WHEN p_estado::varchar = 'APROBADO' THEN NOW() ELSE fecha_ultima_revision END,
      usuario_modificacion = p_usuario_modificacion,
      fecha_modificacion = NOW()
  WHERE id_modelo = p_id_modelo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_cambiar_estado(IN p_estado character varying, IN p_id_modelo integer, OUT id_modelo integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE cambio_modelo_estandar SET estado = p_estado, fecha_modificacion = now()
  WHERE id_modelo = p_id_modelo RETURNING id_modelo, estado
  INTO sp_cambio_modelo_estandar_cambiar_estado.id_modelo, sp_cambio_modelo_estandar_cambiar_estado.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_crear_modelo_estandar_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_categoria_id integer, IN p_propietario_id integer, IN p_vigencia_desde date, IN p_vigencia_hasta date, IN p_servicios_aplicables jsonb, IN p_clases_ci_aplicables jsonb, IN p_entornos_permitidos jsonb, IN p_riesgo_fijo character varying, IN p_autorizacion_automatica boolean, IN p_etapa_minima_id character varying, IN p_lista_elegibilidad jsonb, IN p_contenido_prellenado jsonb, IN p_campos_bloqueados jsonb, IN p_ventanas_permitidas jsonb, IN p_anticipacion_horas integer, IN p_limite_frecuencia_ci integer, IN p_paquete_tareas jsonb, IN p_lista_verificacion jsonb, IN p_control_calidad_activo boolean, IN p_umbral_tasa_fallo_pct numeric, IN p_umbral_fallos_consecutivos integer, IN p_dias_observacion_calidad integer, IN p_revision_periodica_meses integer, IN p_usuario_creacion integer, IN p_usuario_modificacion integer, OUT id_modelo integer, OUT codigo character varying, OUT nombre character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_crear_proponer_modelo(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_estado character varying, IN p_riesgo_fijo character varying, IN p_entornos_permitidos jsonb, IN p_anticipacion_horas integer, IN p_lista_elegibilidad jsonb, IN p_contenido_prellenado jsonb, IN p_campos_bloqueados jsonb, IN p_usuario_creacion integer, OUT id_modelo integer, OUT codigo character varying, OUT nombre character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_editar(IN p_nombre character varying, IN p_descripcion text, IN p_categoria_id integer, IN p_propietario_id integer, IN p_vigencia_desde date, IN p_vigencia_hasta date, IN p_servicios_aplicables jsonb, IN p_clases_ci_aplicables jsonb, IN p_entornos_permitidos jsonb, IN p_riesgo_fijo character varying, IN p_autorizacion_automatica boolean, IN p_etapa_minima_id character varying, IN p_lista_elegibilidad jsonb, IN p_contenido_prellenado jsonb, IN p_campos_bloqueados jsonb, IN p_ventanas_permitidas jsonb, IN p_anticipacion_horas integer, IN p_limite_frecuencia_ci integer, IN p_paquete_tareas jsonb, IN p_lista_verificacion jsonb, IN p_control_calidad_activo boolean, IN p_umbral_tasa_fallo_pct numeric, IN p_umbral_fallos_consecutivos integer, IN p_dias_observacion_calidad integer, IN p_revision_periodica_meses integer, IN p_version_modelo integer, IN p_estado character varying, IN p_usuario_modificacion integer, IN p_id_modelo integer)
 LANGUAGE sql
AS $procedure$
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
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_modelo_estandar_eliminar(IN p_id_modelo integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cambio_rechazar_emergencia(IN p_id_cambio integer)
 LANGUAGE sql
AS $procedure$
  UPDATE cambio SET id_estado = 8 WHERE id_cambio = p_id_cambio AND id_estado = 2;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_campo_personalizado_crear_campo_personalizado_crear(IN p_entidad character varying, IN p_codigo character varying, IN p_etiqueta character varying, IN p_descripcion text, IN p_tipo character varying, IN p_propiedades jsonb, IN p_formularios_visibles jsonb, IN p_pestana_vista character varying, IN p_seccion character varying, IN p_obligatorio character varying, IN p_reglas_condicionales jsonb, IN p_orden integer, IN p_usuario_creacion integer, OUT id_campo integer, OUT entidad character varying, OUT codigo character varying, OUT etiqueta character varying, OUT descripcion text, OUT tipo character varying, OUT activo boolean, OUT propiedades jsonb, OUT formularios_visibles jsonb, OUT pestana_vista character varying, OUT seccion character varying, OUT obligatorio character varying, OUT reglas_condicionales jsonb, OUT orden integer, OUT veces_usado integer, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_campo_personalizado_editar(IN p_etiqueta character varying, IN p_descripcion text, IN p_activo boolean, IN p_propiedades jsonb, IN p_formularios_visibles jsonb, IN p_pestana_vista character varying, IN p_seccion character varying, IN p_obligatorio character varying, IN p_reglas_condicionales jsonb, IN p_orden integer, IN p_id_campo integer, OUT id_campo integer, OUT entidad character varying, OUT codigo character varying, OUT etiqueta character varying, OUT descripcion text, OUT tipo character varying, OUT activo boolean, OUT propiedades jsonb, OUT formularios_visibles jsonb, OUT pestana_vista character varying, OUT seccion character varying, OUT obligatorio character varying, OUT reglas_condicionales jsonb, OUT orden integer, OUT veces_usado integer, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_campo_personalizado_editar_en_uso(IN p_activo boolean, IN p_obligatorio character varying, IN p_propiedades jsonb, IN p_orden integer, IN p_descripcion text, IN p_id_campo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE campo_personalizado
  SET activo = COALESCE(p_activo, activo),
      obligatorio = COALESCE(p_obligatorio, obligatorio),
      propiedades = COALESCE(p_propiedades, propiedades),
      orden = COALESCE(p_orden, orden),
      descripcion = COALESCE(p_descripcion, descripcion)
  WHERE id_campo = p_id_campo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_campo_personalizado_eliminar(IN p_id_campo integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM campo_personalizado WHERE id_campo = p_id_campo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_actualizar(IN p_id_categoria integer, IN p_nombre character varying, IN p_codigo character varying, IN p_descripcion character varying, IN p_id_tipo integer, IN p_sla_respuesta integer, IN p_sla_resolucion integer, IN p_id_padre integer, IN p_estado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE categoria_ticket
     SET nombre = p_nombre, codigo_corto = p_codigo, descripcion = p_descripcion, id_tipo_ticket = p_id_tipo,
         sla_predeterminado_respuesta = p_sla_respuesta, sla_predeterminado_resolucion = p_sla_resolucion,
         id_padre = p_id_padre, estado_registro = p_estado
   WHERE id_categoria = p_id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_cambiar_estado(IN p_id_categoria integer, IN p_estado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE categoria_ticket SET estado_registro = p_estado WHERE id_categoria = p_id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_conocimiento_actualizar(IN p_id_categoria integer, IN p_nombre character varying, IN p_descripcion character varying, IN p_codigo character varying, IN p_estado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE categoria_ticket c
     SET nombre = COALESCE(p_nombre, c.nombre), descripcion = COALESCE(p_descripcion, c.descripcion),
         codigo_corto = COALESCE(p_codigo, c.codigo_corto), estado_registro = COALESCE(p_estado, c.estado_registro)
   WHERE c.id_categoria = p_id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_conocimiento_crear(IN p_nombre character varying, IN p_descripcion character varying, IN p_codigo character varying, OUT id_categoria integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO categoria_ticket AS c
    (id_tipo_ticket, nombre, descripcion, codigo_corto, estado_registro, sla_predeterminado_respuesta, sla_predeterminado_resolucion)
  VALUES (1, p_nombre, p_descripcion, p_codigo, true, 4, 24)
  RETURNING c.id_categoria INTO sp_categoria_conocimiento_crear.id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_crear(IN p_id_tipo integer, IN p_nombre character varying, IN p_codigo character varying, IN p_descripcion character varying, IN p_sla_respuesta integer, IN p_sla_resolucion integer, OUT id_categoria integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO categoria_ticket AS c
         (id_tipo_ticket, nombre, codigo_corto, descripcion, estado_registro,
          sla_predeterminado_respuesta, sla_predeterminado_resolucion)
  VALUES (p_id_tipo, p_nombre, p_codigo, p_descripcion, true, p_sla_respuesta, p_sla_resolucion)
  RETURNING c.id_categoria INTO sp_categoria_crear.id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_categoria_eliminar(IN p_id_categoria integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  DELETE FROM categoria_ticket WHERE id_categoria = p_id_categoria;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ci_relacion_crear(IN p_id_ci_padre integer, IN p_id_ci_hijo integer, IN p_tipo_relacion character varying)
 LANGUAGE sql
AS $procedure$
  INSERT INTO ci_relacion (id_ci_padre, id_ci_hijo, tipo_relacion)
  VALUES (p_id_ci_padre, p_id_ci_hijo, p_tipo_relacion) ON CONFLICT DO NOTHING;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ci_relacion_eliminar(IN p_id_ci_padre integer, IN p_id_ci_hijo integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM ci_relacion WHERE id_ci_padre = p_id_ci_padre AND id_ci_hijo = p_id_ci_hijo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ci_relacion_guardar(IN p_id_ci_padre integer, IN p_id_ci_hijo integer, IN p_tipo_relacion character varying)
 LANGUAGE sql
AS $procedure$
  INSERT INTO ci_relacion (id_ci_padre, id_ci_hijo, tipo_relacion)
  VALUES (p_id_ci_padre, p_id_ci_hijo, p_tipo_relacion)
  ON CONFLICT (id_ci_padre, id_ci_hijo) DO UPDATE SET tipo_relacion = EXCLUDED.tipo_relacion;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_cmdb_actualizacion_crear_cambio_crear(IN p_detalle text, IN p_id_ci integer, IN p_id_cambio integer, IN p_id_usuario_aplica integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO cmdb_actualizacion (
    tipo_operacion, detalle, estado, fecha_creacion, fecha_aplicacion,
    id_ci, id_cambio, id_usuario_aplica, estado_registro
  ) VALUES (
    'CAMBIO_APLICADO', p_detalle, 'APLICADO', now(), now(),
    p_id_ci, p_id_cambio, p_id_usuario_aplica, true
  );
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comentario_ticket_crear(IN p_id_ticket integer, IN p_id_usuario integer, IN p_comentario text)
 LANGUAGE sql
AS $procedure$
  INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno)
  VALUES (p_id_ticket, p_id_usuario, p_comentario, false);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_anular(IN p_id_comprobante integer, IN p_id_usuario integer, IN p_id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE comprobante_proveedor SET estado = 'ANULADO', usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, 'ANULACION', 'BORRADOR', 'ANULADO', NULL, p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_archivo_guardar(IN p_id_comprobante integer, IN p_tipo character varying, IN p_nombre character varying, IN p_tipo_contenido character varying, IN p_huella character varying, IN p_contenido bytea, IN p_origen character varying, IN p_id_usuario integer, OUT guardado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO comprobante_proveedor_archivo (id_comprobante, tipo, nombre, tipo_contenido, tamano_bytes, huella_sha256, contenido, origen, id_usuario)
  VALUES (p_id_comprobante, p_tipo, p_nombre, p_tipo_contenido, octet_length(p_contenido), p_huella, p_contenido, p_origen, p_id_usuario)
  ON CONFLICT (id_comprobante, tipo) DO NOTHING;
  guardado := FOUND;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_conformidad(IN p_id_comprobante integer, IN p_decision character varying, IN p_observacion text, IN p_actualizar_costo boolean, IN p_id_usuario integer, IN p_id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_anterior VARCHAR; v_fecha DATE; v_activos INT := 0;
BEGIN
  SELECT c.conformidad, c.fecha_emision INTO v_anterior, v_fecha FROM comprobante_proveedor c WHERE c.id_comprobante = p_id_comprobante FOR UPDATE;
  UPDATE comprobante_proveedor
     SET conformidad = p_decision, observacion_conformidad = p_observacion, id_usuario_conformidad = p_id_usuario, fecha_conformidad = now(),
         usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_comprobante = p_id_comprobante;
  IF p_actualizar_costo THEN
    UPDATE activo a
       SET costo_compra = ROUND(d.valor_unitario * (1 + d.porcentaje_igv / 100), 2),
           fecha_adquisicion = COALESCE(a.fecha_adquisicion, v_fecha),
           usuario_modificacion = p_id_usuario, fecha_modificacion = now()
      FROM comprobante_proveedor_detalle d
     WHERE d.id_comprobante = p_id_comprobante AND d.id_activo = a.id_activo;
    GET DIAGNOSTICS v_activos = ROW_COUNT;
  END IF;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, 'CONFORMIDAD', v_anterior, p_decision, jsonb_build_object('observacion', p_observacion, 'activos_actualizados', v_activos), p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_evento(IN p_id_comprobante integer, IN p_accion character varying, IN p_estado_anterior character varying, IN p_estado_nuevo character varying, IN p_detalle jsonb, IN p_id_usuario integer, IN p_id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, p_estado_nuevo, p_detalle, p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_guardar_respuesta(IN p_id_comprobante integer, IN p_estado character varying, IN p_estado_sunat character varying, IN p_codigo_respuesta character varying, IN p_mensaje text, IN p_id_documento integer, IN p_fecha_emision date, IN p_accion character varying, IN p_estado_anterior character varying, IN p_detalle jsonb, IN p_id_usuario integer, IN p_id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE comprobante_proveedor c
     SET estado = p_estado, estado_sunat = p_estado_sunat, codigo_respuesta_sunat = p_codigo_respuesta, mensaje_sunat = p_mensaje,
         id_documento_api = COALESCE(p_id_documento, c.id_documento_api), fecha_emision = COALESCE(p_fecha_emision, c.fecha_emision),
         fecha_envio_sunat = COALESCE(c.fecha_envio_sunat, now()), usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE c.id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, p_estado, p_detalle, p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_marcar_error(IN p_id_comprobante integer, IN p_accion character varying, IN p_estado_anterior character varying, IN p_mensaje text, IN p_id_usuario integer, IN p_id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE comprobante_proveedor
     SET estado = 'ERROR', mensaje_sunat = LEFT(p_mensaje, 1000), usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, 'ERROR', jsonb_build_object('mensaje', p_mensaje), p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_registrar(IN p_id_proveedor integer, IN p_id_recepcion integer, IN p_id_contrato integer, IN p_id_area integer, IN p_tipo character varying, IN p_serie character varying, IN p_fecha_emision date, IN p_fecha_vencimiento date, IN p_moneda character varying, IN p_forma_pago character varying, IN p_subtotal numeric, IN p_igv numeric, IN p_total numeric, IN p_observaciones text, IN p_items jsonb, IN p_id_usuario integer, IN p_id_perfil integer, OUT id_comprobante integer, OUT codigo character varying)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_anio TEXT := to_char(now(), 'YYYY'); v_numero INT;
BEGIN
  -- El bloqueo evita que dos registros simultáneos tomen el mismo código.
  PERFORM pg_advisory_xact_lock(hashtext('comprobante_proveedor:codigo'));
  SELECT COALESCE(MAX(substring(c.codigo FROM '^CPE-[0-9]{4}-([0-9]+)$')::int), 0) + 1 INTO v_numero
    FROM comprobante_proveedor c WHERE c.codigo LIKE 'CPE-' || v_anio || '-%';
  INSERT INTO comprobante_proveedor AS c (codigo, id_proveedor, id_recepcion, id_contrato, id_departamento_empresa, tipo_documento, serie,
    fecha_emision, fecha_vencimiento, moneda, forma_pago, subtotal, igv, total, observaciones, usuario_creacion)
  VALUES ('CPE-' || v_anio || '-' || lpad(v_numero::text, GREATEST(4, length(v_numero::text)), '0'), p_id_proveedor, p_id_recepcion, p_id_contrato, p_id_area,
    p_tipo, p_serie, p_fecha_emision, p_fecha_vencimiento, p_moneda, p_forma_pago, p_subtotal, p_igv, p_total, p_observaciones, p_id_usuario)
  RETURNING c.id_comprobante, c.codigo INTO sp_comprobante_registrar.id_comprobante, sp_comprobante_registrar.codigo;
  INSERT INTO comprobante_proveedor_detalle (id_comprobante, id_activo, codigo, descripcion, unidad, cantidad, valor_unitario, porcentaje_igv, subtotal, igv, total)
  SELECT sp_comprobante_registrar.id_comprobante, i.id_activo, i.codigo, i.descripcion, i.unidad, i.cantidad, i.valor_unitario, i.porcentaje_igv, i.subtotal, i.igv, i.total
    FROM ROWS FROM (jsonb_to_recordset(p_items) AS (id_activo INT, codigo TEXT, descripcion TEXT, unidad TEXT, cantidad NUMERIC, valor_unitario NUMERIC,
         porcentaje_igv NUMERIC, subtotal NUMERIC, igv NUMERIC, total NUMERIC)) WITH ORDINALITY
         AS i(id_activo, codigo, descripcion, unidad, cantidad, valor_unitario, porcentaje_igv, subtotal, igv, total, orden)
   ORDER BY i.orden;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (sp_comprobante_registrar.id_comprobante, 'REGISTRO', NULL, 'BORRADOR', jsonb_build_object('total', p_total, 'items', jsonb_array_length(p_items)), p_id_usuario, p_id_perfil);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_comprobante_reservar_numero(IN p_id_comprobante integer, IN p_tipo character varying, IN p_serie character varying, IN p_minimo integer, OUT numero integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('cpe:' || p_tipo || ':' || p_serie));
  SELECT GREATEST(COALESCE(MAX(c.correlativo::int), 0) + 1, p_minimo) INTO numero
    FROM comprobante_proveedor c
   WHERE c.tipo_documento = p_tipo AND c.serie = p_serie AND c.correlativo ~ '^[0-9]{1,8}$' AND c.id_comprobante <> p_id_comprobante;
  UPDATE comprobante_proveedor SET serie = p_serie, correlativo = numero::text WHERE id_comprobante = p_id_comprobante;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_configuracion_editar(IN p_clave character varying, IN p_categoria character varying, IN p_descripcion character varying, IN p_valor jsonb, IN p_id_usuario integer, IN p_texto text, IN p_ip character varying)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_anterior JSONB; v_categoria VARCHAR;
BEGIN
  SELECT c.valor, c.categoria INTO v_anterior, v_categoria FROM configuracion_sistema c WHERE c.clave = p_clave FOR UPDATE;

  INSERT INTO configuracion_sistema AS c (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES (p_clave, COALESCE(v_categoria, p_categoria, 'GENERAL'), p_descripcion, p_valor, p_id_usuario, now())
  ON CONFLICT (clave) DO UPDATE
     SET valor = EXCLUDED.valor, descripcion = COALESCE(EXCLUDED.descripcion, c.descripcion),
         usuario_modificacion = EXCLUDED.usuario_modificacion, fecha_modificacion = now();

  CALL sp_auditoria_registrar(p_id_usuario, COALESCE(v_categoria, 'CONFIGURACION')::varchar, 'MODIFICAR_CONFIGURACION', p_texto,
       jsonb_build_object('anterior', v_anterior, 'nuevo', p_valor), p_ip);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_configuracion_guardar(IN p_clave character varying, IN p_categoria character varying, IN p_descripcion character varying, IN p_valor jsonb, IN p_id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO configuracion_sistema AS c (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES (p_clave, p_categoria, p_descripcion, p_valor, p_id_usuario, now())
  ON CONFLICT (clave) DO UPDATE
     SET valor = EXCLUDED.valor,
         usuario_modificacion = COALESCE(EXCLUDED.usuario_modificacion, c.usuario_modificacion),
         fecha_modificacion = now();
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_contrato_actualizar(IN p_estado character varying, IN p_cobertura text, IN p_monto numeric, IN p_fecha_fin date, IN p_renovacion_automatica boolean, IN p_dias_aviso integer, IN p_id_contrato integer, OUT id_contrato integer, OUT codigo character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_contrato_cambiar_estado(IN p_id_contrato integer)
 LANGUAGE sql
AS $procedure$
  UPDATE contrato_ti SET estado = 'RENOVADO' WHERE id_contrato = p_id_contrato;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_contrato_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_id_proveedor integer, IN p_tipo character varying, IN p_descripcion text, IN p_fecha_inicio date, IN p_fecha_fin date, IN p_monto numeric, IN p_moneda character varying, IN p_cobertura text, IN p_renovacion_automatica boolean, IN p_dias_aviso integer, IN p_usuario_creacion integer, OUT id_contrato integer, OUT codigo character varying, OUT nombre character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO contrato_ti (codigo, nombre, id_proveedor, tipo, descripcion, fecha_inicio, fecha_fin,
                           monto, moneda, cobertura, renovacion_automatica, dias_aviso, usuario_creacion)
  VALUES (p_codigo, p_nombre, p_id_proveedor, p_tipo, p_descripcion, p_fecha_inicio, p_fecha_fin, p_monto, p_moneda, p_cobertura, p_renovacion_automatica, p_dias_aviso, p_usuario_creacion)
  RETURNING id_contrato, codigo, nombre, estado
  INTO sp_contrato_crear.id_contrato, sp_contrato_crear.codigo, sp_contrato_crear.nombre, sp_contrato_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_crear_ticket(IN p_titulo character varying, IN p_descripcion text, IN p_id_tipo_ticket integer, IN p_id_categoria integer, IN p_id_servicio integer, IN p_id_impacto integer, IN p_id_urgencia integer, IN p_canal_comunicacion character varying, IN p_id_solicitante integer, IN p_id_asignado integer, IN p_id_departamento integer, IN p_id_ci integer, IN p_campos_adicionales jsonb, IN p_usuario_creacion integer, OUT id_ticket integer, OUT codigo_ticket character varying, OUT id_prioridad integer, OUT id_estado integer, OUT estado_aprobacion character varying, OUT fecha_limite_sla timestamp with time zone, OUT fecha_limite_respuesta_sla timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_prefijo VARCHAR(10);
    v_anio VARCHAR(4);
    v_max_correlativo INT;
    v_nuevo_codigo VARCHAR(30);
    v_codigo_prio VARCHAR(10);
    v_id_prio INT;
    v_horas_resolucion INT;
    v_horas_respuesta INT;
    v_sla_resolucion_serv INT;
    v_sla_resp_serv INT;
    v_req_aprob BOOLEAN := false;
    v_id_depto_resolutor INT;
    v_id_depto_empresa INT;
    v_estado_aprob VARCHAR(30) := 'NO_APLICA';
    v_id_paso_inicial INT := NULL;
    v_id_estado_inicial INT;
    v_fecha_limite TIMESTAMPTZ;
    v_fecha_limite_resp TIMESTAMPTZ;
    v_nuevo_id INT;
    v_comentario_inicial TEXT;
BEGIN
    -- Validar tipo de ticket
    SELECT prefijo_codigo INTO v_prefijo FROM tipo_ticket WHERE id_tipo_ticket = p_id_tipo_ticket;
    IF v_prefijo IS NULL THEN
        RAISE EXCEPTION 'Tipo de ticket inválido: %', p_id_tipo_ticket;
    END IF;

    -- Generar correlativo atómico por tipo y año
    v_anio := TO_CHAR(now(), 'YYYY');
    SELECT COALESCE(MAX(
        NULLIF(SUBSTRING(t.codigo_ticket FROM '[0-9]+$'), '')::INT
    ), 0) + 1
    INTO v_max_correlativo
    FROM ticket t
    WHERE t.id_tipo_ticket = p_id_tipo_ticket
      AND t.codigo_ticket LIKE v_prefijo || '-' || v_anio || '-%';

    v_nuevo_codigo := v_prefijo || '-' || v_anio || '-' || LPAD(v_max_correlativo::TEXT, 4, '0');

    -- Calcular prioridad ITIL y obtener tiempos SLA base
    v_codigo_prio := fn_calcular_prioridad_itil(p_id_impacto, p_id_urgencia);
    SELECT pt.id_prioridad, pt.tiempo_resolucion_horas, pt.tiempo_primera_respuesta_hrs
    INTO v_id_prio, v_horas_resolucion, v_horas_respuesta
    FROM prioridad_ticket pt
    WHERE pt.codigo = v_codigo_prio;

    -- Si se vincula a un catálogo de servicios, heredar sus SLAs y compuertas de aprobación
    IF p_id_servicio IS NOT NULL THEN
        SELECT s.sla_horas_resolucion, s.sla_horas_respuesta, s.requiere_aprobacion, s.id_departamento_resolutor
        INTO v_sla_resolucion_serv, v_sla_resp_serv, v_req_aprob, v_id_depto_resolutor
        FROM servicio_catalogo s
        WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;

        IF v_sla_resolucion_serv IS NOT NULL AND v_sla_resolucion_serv > 0 THEN
            v_horas_resolucion := v_sla_resolucion_serv;
        END IF;
        IF v_sla_resp_serv IS NOT NULL AND v_sla_resp_serv > 0 THEN
            v_horas_respuesta := v_sla_resp_serv;
        END IF;

        IF p_id_tipo_ticket = 2 AND v_req_aprob = true THEN
            v_estado_aprob := 'PENDIENTE_APROBACION';
        END IF;

        -- La solicitud nace en el primer paso del flujo de su servicio
        IF p_id_tipo_ticket = 2 THEN
            SELECT swp.id_paso INTO v_id_paso_inicial
            FROM servicio_flujo_paso swp
            WHERE swp.id_servicio = p_id_servicio AND swp.estado_registro = true
            ORDER BY swp.orden ASC LIMIT 1;
        END IF;
    END IF;

    -- Determinar departamento resolutor y de la empresa
    IF v_id_depto_resolutor IS NULL THEN
        v_id_depto_resolutor := COALESCE(p_id_departamento, 1);
    END IF;

    SELECT u.id_departamento_empresa INTO v_id_depto_empresa
    FROM usuario u WHERE u.id_usuario = p_id_solicitante;

    -- Calcular fechas SLA
    v_fecha_limite := now() + (v_horas_resolucion || ' hours')::INTERVAL;
    v_fecha_limite_resp := now() + (v_horas_respuesta || ' hours')::INTERVAL;

    -- Estado inicial: 2 (Asignado) si tiene técnico, 1 (Abierto) si entra en cola
    IF p_id_asignado IS NOT NULL THEN
        v_id_estado_inicial := 2;
    ELSE
        v_id_estado_inicial := 1;
    END IF;

    -- Inserción del Ticket
    INSERT INTO ticket (
        codigo_ticket, titulo, descripcion, id_tipo_ticket, id_categoria,
        id_servicio, id_departamento, id_departamento_empresa, canal_comunicacion,
        id_impacto, id_urgencia, id_prioridad, id_estado,
        id_usuario_solicitante, id_usuario_asignado,
        fecha_limite_sla, fecha_limite_respuesta_sla,
        usuario_creacion, campos_adicionales, id_ci
    ) VALUES (
        v_nuevo_codigo, p_titulo, p_descripcion, p_id_tipo_ticket, p_id_categoria,
        p_id_servicio, v_id_depto_resolutor, v_id_depto_empresa, COALESCE(p_canal_comunicacion, 'PORTAL_WEB'),
        p_id_impacto, p_id_urgencia, v_id_prio, v_id_estado_inicial,
        p_id_solicitante, p_id_asignado,
        v_fecha_limite, v_fecha_limite_resp,
        p_usuario_creacion, COALESCE(p_campos_adicionales, '{}'::jsonb), p_id_ci
    ) RETURNING ticket.id_ticket INTO v_nuevo_id;

    -- Actualizar subtipo de solicitud (si aplica)
    IF p_id_tipo_ticket = 2 THEN
        UPDATE ticket_solicitud
        SET estado_aprobacion = v_estado_aprob,
            id_paso_actual = v_id_paso_inicial
        WHERE ticket_solicitud.id_ticket = v_nuevo_id;
    END IF;

    -- Registro en bitácora de auditoría
    v_comentario_inicial := 'Ticket ' || v_nuevo_codigo || ' registrado en Service Desk mediante Stored Procedure.';
    IF v_estado_aprob = 'PENDIENTE_APROBACION' THEN
        v_comentario_inicial := v_comentario_inicial || ' Sujeto a compuerta de aprobación.';
    END IF;

    INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno)
    VALUES (v_nuevo_id, p_usuario_creacion, v_comentario_inicial, false);

    id_ticket := v_nuevo_id;
    codigo_ticket := v_nuevo_codigo;
    id_prioridad := v_id_prio;
    id_estado := v_id_estado_inicial;
    estado_aprobacion := v_estado_aprob;
    fecha_limite_sla := v_fecha_limite;
    fecha_limite_respuesta_sla := v_fecha_limite_resp;
END;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_departamento_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_id_supervisor integer, OUT id_departamento integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO departamento_ti (codigo, nombre, descripcion, id_supervisor, estado_registro)
  VALUES (p_codigo, p_nombre, p_descripcion, p_id_supervisor, true)
  RETURNING id_departamento, codigo, nombre, descripcion
  INTO sp_departamento_crear.id_departamento, sp_departamento_crear.codigo, sp_departamento_crear.nombre,
       sp_departamento_crear.descripcion;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_departamento_empresa_actualizar(IN p_id integer, IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion character varying, IN p_estado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE departamento_empresa SET codigo = p_codigo, nombre = p_nombre, descripcion = p_descripcion, estado_registro = p_estado
   WHERE id_departamento_empresa = p_id;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_departamento_empresa_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion character varying, OUT id_departamento_empresa integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO departamento_empresa AS d (codigo, nombre, descripcion) VALUES (p_codigo, p_nombre, p_descripcion)
  RETURNING d.id_departamento_empresa INTO sp_departamento_empresa_crear.id_departamento_empresa;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_departamento_ti_actualizar(IN p_id integer, IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion character varying, IN p_id_supervisor integer, IN p_ola_horas integer, IN p_ola_critico integer, IN p_estado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE departamento_ti
     SET codigo = p_codigo, nombre = p_nombre, descripcion = p_descripcion, id_supervisor = p_id_supervisor,
         tiempo_ola_horas = p_ola_horas, tiempo_ola_critico_hrs = p_ola_critico, estado_registro = p_estado
   WHERE id_departamento = p_id;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_departamento_ti_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion character varying, IN p_id_supervisor integer, IN p_ola_horas integer, IN p_ola_critico integer, OUT id_departamento integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO departamento_ti AS d (codigo, nombre, descripcion, id_supervisor, tiempo_ola_horas, tiempo_ola_critico_hrs, estado_registro)
  VALUES (p_codigo, p_nombre, p_descripcion, p_id_supervisor, p_ola_horas, p_ola_critico, true)
  RETURNING d.id_departamento INTO sp_departamento_ti_crear.id_departamento;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ecab_decision_crear(IN p_id_cambio integer, IN p_decision character varying, IN p_condiciones text, IN p_plazo_horas integer, IN p_id_aprobador integer, OUT id_ecab integer, OUT decision character varying, OUT plazo_horas integer, OUT revision_retroactiva boolean, OUT fecha_decision timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO ecab_decision (id_cambio, decision, condiciones, plazo_horas, id_aprobador)
  VALUES (p_id_cambio, p_decision, p_condiciones, p_plazo_horas, p_id_aprobador)
  RETURNING id_ecab, decision, plazo_horas, revision_retroactiva, fecha_decision
  INTO sp_ecab_decision_crear.id_ecab, sp_ecab_decision_crear.decision, sp_ecab_decision_crear.plazo_horas,
       sp_ecab_decision_crear.revision_retroactiva, sp_ecab_decision_crear.fecha_decision;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_extender(IN p_recurso character varying, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET fecha_expiracion = NOW() + INTERVAL '15 minutes';
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_liberar(IN p_recurso text)
 LANGUAGE sql
AS $procedure$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_liberar_propia(IN p_recurso text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso AND id_usuario = p_id_usuario;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_liberar_vencida(IN p_recurso text)
 LANGUAGE sql
AS $procedure$
  DELETE FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso AND fecha_expiracion <= NOW();
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_renovar(IN p_recurso text, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  UPDATE bloqueo_edicion_concurrente
  SET fecha_expiracion = NOW() + INTERVAL '15 minutes'
  WHERE recurso = p_recurso AND id_usuario = p_id_usuario;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_tomar(IN p_recurso character varying, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET
    id_usuario = EXCLUDED.id_usuario,
    fecha_bloqueo = NOW(),
    fecha_expiracion = NOW() + INTERVAL '15 minutes';
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_edicion_traspasar(IN p_recurso character varying, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO bloqueo_edicion_concurrente (recurso, id_usuario, fecha_bloqueo, fecha_expiracion)
  VALUES (p_recurso, p_id_usuario, NOW(), NOW() + INTERVAL '15 minutes')
  ON CONFLICT (recurso) DO UPDATE SET
    id_usuario = EXCLUDED.id_usuario,
    fecha_expiracion = NOW() + INTERVAL '15 minutes';
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_elemento_configuracion_actualizar(IN p_codigo_ci character varying, IN p_nombre character varying, IN p_tipo_ci character varying, IN p_ambiente character varying, IN p_ip_principal character varying, IN p_version_software character varying, IN p_criticidad character varying, IN p_id_departamento_soporte integer, IN p_estado_registro boolean, IN p_motivo_inactivacion text, IN p_fecha_inactivacion timestamp with time zone, IN p_usuario_inactivacion integer, IN p_id_ci integer, OUT id_ci integer, OUT id_activo integer, OUT codigo_ci character varying, OUT nombre character varying, OUT tipo_ci character varying, OUT ambiente character varying, OUT ip_principal character varying, OUT version_software character varying, OUT criticidad character varying, OUT id_departamento_soporte integer, OUT usuario_creacion integer, OUT fecha_creacion timestamp with time zone, OUT estado_registro boolean, OUT motivo_inactivacion text, OUT fecha_inactivacion timestamp with time zone, OUT usuario_inactivacion integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_elemento_configuracion_crear(IN p_codigo_ci character varying, IN p_nombre character varying, IN p_tipo_ci character varying, IN p_ambiente character varying, IN p_ip_principal character varying, IN p_version_software character varying, IN p_criticidad character varying, IN p_id_activo integer, IN p_id_departamento_soporte integer, IN p_usuario_creacion integer, OUT id_ci integer, OUT codigo_ci character varying, OUT nombre character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_error_conocido_crear(IN p_id_problema integer, IN p_codigo_kedb character varying, IN p_titulo character varying, IN p_sintomas text, IN p_solucion_temporal text, IN p_solucion_definitiva text)
 LANGUAGE sql
AS $procedure$
  INSERT INTO error_conocido (id_problema, codigo_kedb, titulo, sintomas, solucion_temporal, solucion_definitiva)
  VALUES (p_id_problema, p_codigo_kedb, p_titulo, p_sintomas, p_solucion_temporal, p_solucion_definitiva);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_evaluar_csat_ticket(IN p_id_ticket integer, IN p_id_usuario integer, IN p_calificacion integer, IN p_comentario text, OUT id_ticket integer, OUT calificacion_registrada integer, OUT fecha_evaluacion timestamp with time zone, OUT mensaje text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_solicitante INT;
    v_estado INT;
    v_csat_ant INT;
    v_calif_final INT;
BEGIN
    SELECT t.id_usuario_solicitante, t.id_estado, t.calificacion_csat
    INTO v_solicitante, v_estado, v_csat_ant
    FROM ticket t WHERE t.id_ticket = p_id_ticket;

    IF v_solicitante IS NULL THEN
        RAISE EXCEPTION 'Ticket % no encontrado', p_id_ticket;
    END IF;

    IF v_solicitante <> p_id_usuario THEN
        RAISE EXCEPTION 'Solo el usuario solicitante titular puede calificar el servicio.';
    END IF;

    IF v_estado NOT IN (5, 6) THEN
        RAISE EXCEPTION 'Solo se pueden evaluar tickets resueltos o cerrados.';
    END IF;

    IF v_csat_ant IS NOT NULL THEN
        RAISE EXCEPTION 'Este ticket ya cuenta con una evaluación de satisfacción registrada.';
    END IF;

    v_calif_final := GREATEST(1, LEAST(5, p_calificacion));

    UPDATE ticket
    SET calificacion_csat = v_calif_final,
        comentario_csat = trim(p_comentario),
        fecha_csat = now(),
        usuario_modificacion = p_id_usuario,
        fecha_modificacion = now()
    WHERE ticket.id_ticket = p_id_ticket;

    INSERT INTO comentario_ticket (
        id_ticket, id_usuario, comentario, es_interno
    ) VALUES (
        p_id_ticket,
        p_id_usuario,
        'Evaluación CSAT registrada: ' || v_calif_final || '/5 estrellas. ' || COALESCE(trim(p_comentario), ''),
        false
    );

    id_ticket := p_id_ticket;
    calificacion_registrada := v_calif_final;
    fecha_evaluacion := now();
    mensaje := 'Evaluación de satisfacción registrada exitosamente.';
END;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_importacion_activos_cambiar_estado_importacion_aplicar(IN p_insertados jsonb, IN p_id_importacion integer)
 LANGUAGE sql
AS $procedure$
  UPDATE importacion_activos
  SET estado = 'APLICADO', fecha_aplicacion = now(),
      detalle = jsonb_set(COALESCE(detalle, '{}'::jsonb), '{insertados}', p_insertados::jsonb)
  WHERE id_importacion = p_id_importacion;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_importacion_activos_cambiar_estado_revertir_importacion(IN p_id_importacion integer)
 LANGUAGE sql
AS $procedure$
  UPDATE importacion_activos SET estado = 'REVERTIDO' WHERE id_importacion = p_id_importacion;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_importacion_activos_crear(IN p_nombre_archivo character varying, IN p_total_filas integer, IN p_filas_validas integer, IN p_filas_invalidas integer, IN p_detalle jsonb, IN p_id_usuario integer, OUT id_importacion integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO importacion_activos (nombre_archivo, total_filas, filas_validas, filas_invalidas, estado, detalle, id_usuario)
  VALUES (p_nombre_archivo, p_total_filas, p_filas_validas, p_filas_invalidas, 'VALIDADO', p_detalle, p_id_usuario)
  RETURNING id_importacion, estado
  INTO sp_importacion_activos_crear.id_importacion, sp_importacion_activos_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_importacion_bloquear()
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('importacion_usuarios_externos'));
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_importar_usuario_externo(IN p_dni character varying, IN p_nombres character varying, IN p_paterno character varying, IN p_materno character varying, IN p_celular character varying, IN p_correo_personal character varying, IN p_correo character varying, IN p_huella_clave character varying, IN p_id_usuario_creacion integer, IN p_grupo character varying, IN p_id_perfil integer, OUT id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_incidente_mayor_actualizar(IN p_id_incidente integer, IN p_estado character varying, IN p_descripcion text, IN p_sala_virtual text, IN p_involucrados jsonb, IN p_comunicado jsonb, IN p_cambia_problema boolean, IN p_id_problema integer, IN p_id_usuario integer, OUT id_incidente_mayor integer, OUT codigo character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE incidente_mayor im
     SET estado = COALESCE(p_estado, im.estado),
         descripcion = COALESCE(p_descripcion, im.descripcion),
         sala_virtual = COALESCE(p_sala_virtual, im.sala_virtual),
         involucrados = COALESCE(p_involucrados, im.involucrados),
         comunicados = CASE WHEN p_comunicado IS NULL THEN im.comunicados ELSE COALESCE(im.comunicados, '[]'::jsonb) || p_comunicado END,
         id_problema = CASE WHEN p_cambia_problema THEN p_id_problema ELSE im.id_problema END,
         id_usuario_cierra = CASE WHEN p_estado = 'CERRADO' THEN p_id_usuario ELSE im.id_usuario_cierra END,
         fecha_cierre = CASE WHEN p_estado = 'CERRADO' THEN now() ELSE im.fecha_cierre END
   WHERE im.id_incidente_mayor = p_id_incidente AND im.estado_registro = true AND im.estado <> 'CERRADO'
  RETURNING im.id_incidente_mayor, im.codigo, im.estado
       INTO sp_incidente_mayor_actualizar.id_incidente_mayor, sp_incidente_mayor_actualizar.codigo, sp_incidente_mayor_actualizar.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_incidente_mayor_declarar(IN p_titulo character varying, IN p_descripcion text, IN p_severidad character varying, IN p_id_ticket integer, IN p_id_problema integer, IN p_id_departamento integer, IN p_sala_virtual text, IN p_involucrados jsonb, IN p_id_usuario integer, OUT id_incidente_mayor integer, OUT codigo character varying, OUT titulo character varying, OUT severidad character varying, OUT estado character varying, OUT fecha_declaracion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_anio TEXT := to_char(now(), 'YYYY'); v_numero INT;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('incidente_mayor:codigo'));
  SELECT COALESCE(MAX(substring(im.codigo FROM '^IM-[0-9]{4}-([0-9]+)$')::int), 0) + 1 INTO v_numero
    FROM incidente_mayor im WHERE im.codigo LIKE 'IM-' || v_anio || '-%';
  INSERT INTO incidente_mayor AS im (codigo, titulo, descripcion, severidad, estado, id_ticket, id_problema, id_departamento, sala_virtual, id_usuario_declara, involucrados)
  VALUES ('IM-' || v_anio || '-' || lpad(v_numero::text, GREATEST(4, length(v_numero::text)), '0'), p_titulo, p_descripcion, p_severidad, 'ABIERTO',
    p_id_ticket, p_id_problema, p_id_departamento, p_sala_virtual, p_id_usuario, p_involucrados)
  RETURNING im.id_incidente_mayor, im.codigo, im.titulo, im.severidad, im.estado, im.fecha_declaracion
       INTO sp_incidente_mayor_declarar.id_incidente_mayor, sp_incidente_mayor_declarar.codigo, sp_incidente_mayor_declarar.titulo,
            sp_incidente_mayor_declarar.severidad, sp_incidente_mayor_declarar.estado, sp_incidente_mayor_declarar.fecha_declaracion;
  IF p_id_ticket IS NOT NULL THEN
    INSERT INTO ticket_incidente (id_ticket, es_incidente_mayor) VALUES (p_id_ticket, true)
    ON CONFLICT (id_ticket) DO UPDATE SET es_incidente_mayor = true;
    INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno)
    VALUES (p_id_ticket, p_id_usuario, 'Se declaró el incidente mayor ' || sp_incidente_mayor_declarar.codigo || ' (' || p_severidad || ') a partir de este incidente.', false);
  END IF;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_licencia_asignacion_actualizar(IN p_motivo_devolucion text, IN p_id_asignacion integer, OUT id_asignacion integer, OUT id_licencia integer, OUT id_usuario integer, OUT id_activo integer, OUT fecha_asignacion date, OUT fecha_devolucion date, OUT motivo_devolucion text, OUT id_usuario_registro integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_licencia_asignacion_crear(IN p_id_licencia integer, IN p_id_usuario integer, IN p_id_activo integer, IN p_fecha_asignacion date, IN p_id_usuario_registro integer, OUT id_asignacion integer, OUT id_licencia integer, OUT id_usuario integer, OUT id_activo integer, OUT fecha_asignacion date, OUT fecha_devolucion date, OUT motivo_devolucion text, OUT id_usuario_registro integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_licencia_software_actualizar_asignacion_licencia_crear(IN p_id_licencia integer)
 LANGUAGE sql
AS $procedure$
  UPDATE licencia_software SET cantidad_en_uso = cantidad_en_uso + 1 WHERE id_licencia = p_id_licencia;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_licencia_software_actualizar_renovacion_resolver(IN p_id_licencia integer)
 LANGUAGE sql
AS $procedure$
  UPDATE licencia_software SET fecha_vencimiento = fecha_vencimiento + INTERVAL '1 year'
  WHERE id_licencia = p_id_licencia;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_licencia_software_actualizar_revocar_asignacion_licencia(IN p_id_licencia integer)
 LANGUAGE sql
AS $procedure$
  UPDATE licencia_software SET cantidad_en_uso = GREATEST(cantidad_en_uso - 1, 0) WHERE id_licencia = p_id_licencia;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_login_exito(IN p_id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario SET intentos_fallidos = 0, cuenta_bloqueada = false, bloqueado_hasta = NULL WHERE id_usuario = p_id_usuario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_login_fallo(IN p_id_usuario integer, IN p_correo character varying, IN p_ip character varying, IN p_maximo integer, OUT intentos integer, OUT bloqueado boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario AS u
     SET intentos_fallidos = LEAST(u.intentos_fallidos + 1, p_maximo),
         cuenta_bloqueada = u.cuenta_bloqueada OR u.intentos_fallidos + 1 >= p_maximo,
         bloqueado_hasta = CASE WHEN u.intentos_fallidos + 1 >= p_maximo THEN now() ELSE u.bloqueado_hasta END
   WHERE u.id_usuario = p_id_usuario
  RETURNING u.intentos_fallidos, u.intentos_fallidos >= p_maximo
       INTO sp_login_fallo.intentos, sp_login_fallo.bloqueado;

  CALL sp_acceso_registrar(p_id_usuario, p_correo, false, p_ip);
  IF sp_login_fallo.bloqueado THEN
    CALL sp_auditoria_registrar(p_id_usuario, 'SEGURIDAD', 'BLOQUEO_AUTOMATICO_INTENTOS',
         'Usuario bloqueado preventivamente tras 3 intentos fallidos de autenticación',
         jsonb_build_object('correo', p_correo, 'max_intentos', p_maximo), left(p_ip, 45));
  END IF;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_mantenimiento_activo_actualizar(IN p_estado character varying, IN p_fecha_ejecucion date, IN p_costo numeric, IN p_id_mantenimiento integer, OUT id_mantenimiento integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE mantenimiento_activo
  SET estado = COALESCE(p_estado, estado),
      fecha_ejecucion = COALESCE(p_fecha_ejecucion, fecha_ejecucion),
      costo = COALESCE(p_costo, costo)
  WHERE id_mantenimiento = p_id_mantenimiento AND estado_registro = true
  RETURNING id_mantenimiento, estado
  INTO sp_mantenimiento_activo_actualizar.id_mantenimiento, sp_mantenimiento_activo_actualizar.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_mantenimiento_activo_crear(IN p_id_activo integer, IN p_tipo character varying, IN p_descripcion text, IN p_proveedor character varying, IN p_fecha_programada date, IN p_costo numeric, IN p_id_usuario_responsable integer, OUT id_mantenimiento integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO mantenimiento_activo (id_activo, tipo, descripcion, proveedor, fecha_programada, costo, id_usuario_responsable, usuario_creacion)
  VALUES (p_id_activo, p_tipo, p_descripcion, p_proveedor, p_fecha_programada, p_costo, p_id_usuario_responsable, p_id_usuario_responsable)
  RETURNING id_mantenimiento, estado
  INTO sp_mantenimiento_activo_crear.id_mantenimiento, sp_mantenimiento_activo_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_matriz_guardar_celdas(IN p_entidad character varying, IN p_celdas jsonb)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO matriz_prioridad_institucional (entidad, nivel_impacto, nivel_urgencia, id_prioridad, fecha_modificacion)
  -- Si una celda viene repetida, vale la última.
  SELECT DISTINCT ON (1, 2, 3) p_entidad, (x.c->>'nivel_impacto')::int, (x.c->>'nivel_urgencia')::int, (x.c->>'id_prioridad')::int, now()
    FROM jsonb_array_elements(p_celdas) WITH ORDINALITY AS x(c, n)
   ORDER BY 1, 2, 3, x.n DESC
  ON CONFLICT (entidad, nivel_impacto, nivel_urgencia) DO UPDATE
     SET id_prioridad = EXCLUDED.id_prioridad, fecha_modificacion = now();
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_modelo_activo_crear(IN p_id_tipo_activo integer, IN p_fabricante character varying, IN p_nombre_modelo character varying, IN p_atributos jsonb, IN p_vida_util_meses smallint, IN p_metodo_depreciacion character varying, IN p_valor_residual_pct numeric, IN p_usuario_modificacion integer, OUT id_modelo integer, OUT id_tipo_activo integer, OUT fabricante character varying, OUT nombre_modelo character varying, OUT atributos jsonb, OUT vida_util_meses smallint, OUT metodo_depreciacion character varying, OUT valor_residual_pct numeric, OUT estado_registro boolean, OUT usuario_modificacion integer, OUT fecha_modificacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_perfil_actualizar(IN p_id_perfil integer, IN p_nombre character varying, IN p_descripcion character varying, IN p_opciones integer[], IN p_vistas jsonb)
 LANGUAGE plpgsql
AS $procedure$
DECLARE r RECORD; v_vistas VARCHAR[];
BEGIN
  UPDATE perfiles SET nombre = p_nombre, descripcion = p_descripcion WHERE id_perfil = p_id_perfil;

  IF p_opciones IS NOT NULL THEN
    UPDATE opciones_menu_perfiles o SET estado_registro = false
     WHERE o.id_perfil = p_id_perfil
       AND o.id_opcion_menu NOT IN (SELECT x.id_opcion_menu FROM fn_menu_opciones_con_padres(p_opciones) x);
    CALL sp_perfil_agregar_opciones(p_id_perfil, p_opciones);
  END IF;

  IF p_vistas IS NOT NULL THEN
    FOR r IN SELECT e.key::int AS id_opcion, e.value AS lista FROM jsonb_each(p_vistas) e WHERE jsonb_typeof(e.value) = 'array' LOOP
      SELECT COALESCE(array_agg(x), '{}') INTO v_vistas FROM jsonb_array_elements_text(r.lista) AS x;
      UPDATE opciones_menu_vistas_perfiles v SET estado_registro = false
       WHERE v.id_perfil = p_id_perfil AND v.id_opcion_menu = r.id_opcion AND v.vista <> ALL (v_vistas);
      INSERT INTO opciones_menu_vistas_perfiles (id_opcion_menu, id_perfil, vista, estado_registro)
      SELECT DISTINCT r.id_opcion, p_id_perfil, x, true FROM unnest(v_vistas) AS x
      ON CONFLICT (id_opcion_menu, id_perfil, vista) DO UPDATE SET estado_registro = true;
    END LOOP;
  END IF;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_perfil_agregar_opciones(IN p_id_perfil integer, IN p_opciones integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO opciones_menu_perfiles (id_opcion_menu, id_perfil, orden, estado_registro)
  SELECT x.id_opcion_menu, p_id_perfil, 1, true FROM fn_menu_opciones_con_padres(p_opciones) x
  ON CONFLICT (id_opcion_menu, id_perfil) DO UPDATE SET estado_registro = true;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_perfil_alternar_estado(IN p_id_perfil integer, OUT estado_registro boolean)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE perfiles AS p SET estado_registro = NOT p.estado_registro WHERE p.id_perfil = p_id_perfil
  RETURNING p.estado_registro INTO sp_perfil_alternar_estado.estado_registro;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_perfil_crear(IN p_nombre character varying, IN p_descripcion character varying, IN p_opciones integer[], OUT id_perfil integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO perfiles AS p (nombre, descripcion, estado_registro) VALUES (p_nombre, p_descripcion, true)
  RETURNING p.id_perfil INTO sp_perfil_crear.id_perfil;
  IF p_opciones IS NOT NULL THEN
    CALL sp_perfil_agregar_opciones(sp_perfil_crear.id_perfil, p_opciones);
  END IF;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_actualizar_analisis_guardar(IN p_metodo_analisis character varying, IN p_causa_raiz text, IN p_es_error_conocido boolean, IN p_usuario_modificacion integer, IN p_id_problema integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema
  SET metodo_analisis = p_metodo_analisis,
      causa_raiz = COALESCE(p_causa_raiz, causa_raiz),
      es_error_conocido = COALESCE(p_es_error_conocido, es_error_conocido),
      usuario_modificacion = p_usuario_modificacion,
      fecha_modificacion = now()
  WHERE id_problema = p_id_problema;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_actualizar_equipo_y_tecnico_problema_asignar(IN p_id_departamento integer, IN p_id_usuario_asignado integer, IN p_id_problema integer, OUT id_problema integer, OUT codigo_problema character varying, OUT id_departamento integer, OUT id_usuario_asignado integer)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_actualizar_problema_actualizar(IN p_id_estado integer, IN p_cambia_causa_raiz boolean, IN p_causa_raiz text, IN p_cambia_metodo_analisis boolean, IN p_metodo_analisis character varying, IN p_cambia_solucion_temporal boolean, IN p_solucion_temporal text, IN p_cambia_es_error_conocido boolean, IN p_es_error_conocido boolean, IN p_cambia_solucion_definitiva boolean, IN p_solucion_definitiva text, IN p_cambia_id_ci_afectado boolean, IN p_id_ci_afectado integer, IN p_usuario_modificacion integer, IN p_id_problema integer)
 LANGUAGE sql
AS $procedure$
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
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_actualizar_valor_catalogo_fusionar(IN p_id_categoria integer, IN p_id_categoria_2 integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema SET id_categoria = p_id_categoria WHERE id_categoria = p_id_categoria_2;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_analisis_crear(IN p_id_problema integer, IN p_metodo character varying, IN p_cinco_porques jsonb, IN p_ishikawa jsonb, IN p_linea_tiempo jsonb, IN p_conclusion text, IN p_id_usuario integer, OUT id_analisis integer)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO problema_analisis (id_problema, metodo, cinco_porques, ishikawa, linea_tiempo, conclusion, id_usuario)
  VALUES (p_id_problema, p_metodo, p_cinco_porques, p_ishikawa, p_linea_tiempo, p_conclusion, p_id_usuario)
  RETURNING id_analisis
  INTO sp_problema_analisis_crear.id_analisis;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_cambiar_estado(IN p_id_estado integer, IN p_usuario_modificacion integer, IN p_id_problema integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema SET id_estado = p_id_estado, usuario_modificacion = p_usuario_modificacion, fecha_modificacion = now() WHERE id_problema = p_id_problema;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_categoria_actualizar(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_id_departamento_defecto integer, IN p_id_servicio_defecto integer, IN p_activo boolean, IN p_orden integer, IN p_id_categoria integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_categoria SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    id_departamento_defecto = p_id_departamento_defecto, id_servicio_defecto = p_id_servicio_defecto,
    activo = p_activo, orden = p_orden
  WHERE id_categoria = p_id_categoria;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_categoria_crear(IN p_id_padre integer, IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_id_departamento_defecto integer, IN p_id_servicio_defecto integer, OUT id_categoria integer, OUT id_padre integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT id_departamento_defecto integer, OUT id_usuario_defecto integer, OUT id_servicio_defecto integer, OUT id_plantilla_defecto integer, OUT fecha_creacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_categoria_desactivar(IN p_id_categoria integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_categoria SET activo = false WHERE id_categoria = p_id_categoria;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_categoria_eliminar(IN p_id_categoria integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM problema_categoria WHERE id_categoria = p_id_categoria;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_causa_categoria_asignar(IN p_id_problema integer, IN p_id_causa_categoria integer, IN p_id_usuario integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema
     SET id_causa_categoria = p_id_causa_categoria, usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_problema = p_id_problema;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_causa_raiz_categoria_actualizar(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_sugiere_rfc boolean, IN p_descripcion_ejemplo text, IN p_activo boolean, IN p_orden integer, IN p_id_causa_categoria integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_causa_raiz_categoria SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    sugiere_rfc = p_sugiere_rfc, descripcion_ejemplo = p_descripcion_ejemplo, activo = p_activo, orden = p_orden
  WHERE id_causa_categoria = p_id_causa_categoria;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_causa_raiz_categoria_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_sugiere_rfc boolean, IN p_descripcion_ejemplo text, OUT id_causa_categoria integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT sugiere_rfc boolean, OUT descripcion_ejemplo text)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_causa_raiz_categoria_eliminar(IN p_id_causa_categoria integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM problema_causa_raiz_categoria WHERE id_causa_categoria = p_id_causa_categoria;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_cierre_aprobacion_crear(IN p_id_problema integer, IN p_decision character varying, IN p_riesgo_aceptado text, IN p_comentario text, IN p_id_aprobador integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO problema_cierre_aprobacion (id_problema, decision, riesgo_aceptado, comentario, id_aprobador)
  VALUES (p_id_problema, p_decision, p_riesgo_aceptado, p_comentario, p_id_aprobador);
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_clasificar(IN p_id_problema integer, IN p_id_categoria integer, IN p_origen character varying)
 LANGUAGE sql
AS $procedure$
  UPDATE problema SET id_categoria = p_id_categoria, origen = p_origen WHERE id_problema = p_id_problema;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_codigo_cierre_actualizar(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_requiere_solucion_permanente boolean, IN p_requiere_rfc_cerrada boolean, IN p_requiere_error_conocido boolean, IN p_cuenta_como_exito boolean, IN p_requiere_aprobacion_supervisor boolean, IN p_activo boolean, IN p_orden integer, IN p_id_codigo_cierre integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_codigo_cierre SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    requiere_solucion_permanente = p_requiere_solucion_permanente, requiere_rfc_cerrada = p_requiere_rfc_cerrada,
    requiere_error_conocido = p_requiere_error_conocido, cuenta_como_exito = p_cuenta_como_exito,
    requiere_aprobacion_supervisor = p_requiere_aprobacion_supervisor, activo = p_activo, orden = p_orden
  WHERE id_codigo_cierre = p_id_codigo_cierre;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_codigo_cierre_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_requiere_solucion_permanente boolean, IN p_requiere_rfc_cerrada boolean, IN p_requiere_error_conocido boolean, IN p_cuenta_como_exito boolean, IN p_requiere_aprobacion_supervisor boolean, OUT id_codigo_cierre integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT requiere_solucion_permanente boolean, OUT requiere_rfc_cerrada boolean, OUT requiere_error_conocido boolean, OUT cuenta_como_exito boolean, OUT requiere_aprobacion_supervisor boolean)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_codigo_cierre_eliminar(IN p_id_codigo_cierre integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM problema_codigo_cierre WHERE id_codigo_cierre = p_id_codigo_cierre;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_crear_problema_crear(IN p_codigo_problema character varying, IN p_titulo character varying, IN p_descripcion text, IN p_id_impacto integer, IN p_id_urgencia integer, IN p_id_prioridad integer, IN p_id_estado integer, IN p_metodo_analisis character varying, IN p_id_ci_afectado integer, IN p_id_usuario_asignado integer, IN p_id_departamento integer, IN p_causa_raiz text, IN p_solucion_temporal text, IN p_es_error_conocido boolean, IN p_usuario_creacion integer, OUT id_problema integer, OUT codigo_problema character varying)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_incidente_crear(IN p_id_problema integer, IN p_id_ticket integer)
 LANGUAGE sql
AS $procedure$
  INSERT INTO problema_incidente (id_problema, id_ticket) VALUES (p_id_problema, p_id_ticket) ON CONFLICT DO NOTHING;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_marcar_error_conocido(IN p_id_problema integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema SET es_error_conocido = true, id_estado = 4 WHERE id_problema = p_id_problema;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_metodo_analisis_actualizar(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_plantilla_ayuda text, IN p_activo boolean, IN p_orden integer, IN p_id_metodo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_metodo_analisis SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    plantilla_ayuda = p_plantilla_ayuda, activo = p_activo, orden = p_orden
  WHERE id_metodo = p_id_metodo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_metodo_analisis_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_plantilla_ayuda text, OUT id_metodo integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT plantilla_ayuda text)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_metodo_analisis_eliminar(IN p_id_metodo integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM problema_metodo_analisis WHERE id_metodo = p_id_metodo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_objetivo_tiempo_actualizar(IN p_primera_respuesta_horas integer, IN p_diagnostico_horas integer, IN p_resolucion_total_horas integer, IN p_descripcion_operativa text, IN p_umbrales_alerta jsonb, IN p_id_objetivo integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_objetivo_tiempo
  SET primera_respuesta_horas = p_primera_respuesta_horas,
      diagnostico_horas = p_diagnostico_horas,
      resolucion_total_horas = p_resolucion_total_horas,
      descripcion_operativa = p_descripcion_operativa,
      umbrales_alerta = p_umbrales_alerta,
      fecha_modificacion = now()
  WHERE id_objetivo = p_id_objetivo;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_origen_actualizar(IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_requiere_incidentes boolean, IN p_es_proactivo boolean, IN p_activo boolean, IN p_orden integer, IN p_id_origen integer)
 LANGUAGE sql
AS $procedure$
  UPDATE problema_origen SET
    nombre = p_nombre, descripcion = p_descripcion, color = p_color,
    requiere_incidentes = p_requiere_incidentes, es_proactivo = p_es_proactivo, activo = p_activo, orden = p_orden
  WHERE id_origen = p_id_origen;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_origen_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_descripcion text, IN p_color character varying, IN p_requiere_incidentes boolean, IN p_es_proactivo boolean, OUT id_origen integer, OUT codigo character varying, OUT nombre character varying, OUT descripcion text, OUT color character varying, OUT orden integer, OUT activo boolean, OUT es_sistema boolean, OUT requiere_incidentes boolean, OUT es_proactivo boolean)
 LANGUAGE plpgsql
AS $procedure$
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
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_problema_origen_eliminar(IN p_id_origen integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM problema_origen WHERE id_origen = p_id_origen;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_proveedor_actualizar(IN p_id_proveedor integer, IN p_estado character varying, IN p_observaciones text, IN p_id_usuario integer, OUT id_proveedor integer, OUT codigo_proveedor character varying, OUT nombre character varying, OUT estado character varying, OUT observaciones text)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE proveedor_ti p
     SET estado = p_estado, observaciones = COALESCE(p_observaciones, p.observaciones), usuario_modificacion = p_id_usuario,
         fecha_modificacion = now(), estado_registro = (p_estado <> 'INACTIVO')
   WHERE p.id_proveedor = p_id_proveedor
  RETURNING p.id_proveedor, p.codigo_proveedor, p.nombre, p.estado, p.observaciones
       INTO sp_proveedor_actualizar.id_proveedor, sp_proveedor_actualizar.codigo_proveedor, sp_proveedor_actualizar.nombre,
            sp_proveedor_actualizar.estado, sp_proveedor_actualizar.observaciones;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_proveedor_crear(IN p_codigo character varying, IN p_nombre character varying, IN p_ruc character varying, IN p_tipo_servicio character varying, IN p_contacto_nombre character varying, IN p_contacto_correo character varying, IN p_contacto_telefono character varying, IN p_numero_contrato character varying, IN p_fecha_inicio date, IN p_fecha_vencimiento date, IN p_servicio_soportado character varying, IN p_compromiso_sla text, IN p_evaluacion smallint, IN p_estado character varying, IN p_observaciones text, IN p_id_usuario integer, OUT id_proveedor integer, OUT codigo_proveedor character varying, OUT nombre character varying, OUT ruc character varying, OUT tipo_servicio character varying, OUT numero_contrato character varying, OUT fecha_vencimiento date, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO proveedor_ti AS p (codigo_proveedor, nombre, ruc, tipo_servicio, contacto_nombre, contacto_correo, contacto_telefono, numero_contrato,
    fecha_inicio, fecha_vencimiento, servicio_soportado, compromiso_sla, evaluacion_desempeno, estado, observaciones, usuario_creacion)
  VALUES (p_codigo, p_nombre, p_ruc, p_tipo_servicio, p_contacto_nombre, p_contacto_correo, p_contacto_telefono, p_numero_contrato,
    p_fecha_inicio, p_fecha_vencimiento, p_servicio_soportado, p_compromiso_sla, p_evaluacion, p_estado, p_observaciones, p_id_usuario)
  RETURNING p.id_proveedor, p.codigo_proveedor, p.nombre, p.ruc, p.tipo_servicio, p.numero_contrato, p.fecha_vencimiento, p.estado
       INTO sp_proveedor_crear.id_proveedor, sp_proveedor_crear.codigo_proveedor, sp_proveedor_crear.nombre, sp_proveedor_crear.ruc,
            sp_proveedor_crear.tipo_servicio, sp_proveedor_crear.numero_contrato, sp_proveedor_crear.fecha_vencimiento, sp_proveedor_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_proveedor_datos_tributarios(IN p_id_proveedor integer, IN p_ruc character varying, IN p_razon_social character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE proveedor_ti SET ruc = p_ruc, razon_social = p_razon_social, fecha_modificacion = now() WHERE id_proveedor = p_id_proveedor;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_renovacion_contrato_cambiar_estado(IN p_estado character varying, IN p_comentario text, IN p_id_renovacion integer, OUT id_renovacion integer, OUT id_contrato integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE renovacion_contrato SET estado = p_estado, comentario = COALESCE(p_comentario, comentario)
  WHERE id_renovacion = p_id_renovacion AND estado_registro = true
  RETURNING id_renovacion, id_contrato, estado
  INTO sp_renovacion_contrato_cambiar_estado.id_renovacion, sp_renovacion_contrato_cambiar_estado.id_contrato,
       sp_renovacion_contrato_cambiar_estado.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_renovacion_contrato_crear(IN p_id_contrato integer, IN p_monto_propuesto numeric, IN p_id_usuario_solicita integer, IN p_comentario text, OUT id_renovacion integer, OUT estado character varying, OUT fecha_solicitud timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO renovacion_contrato (id_contrato, monto_propuesto, estado, id_usuario_solicita, comentario)
  VALUES (p_id_contrato, p_monto_propuesto, 'SOLICITADA', p_id_usuario_solicita, p_comentario)
  RETURNING id_renovacion, estado, fecha_solicitud
  INTO sp_renovacion_contrato_crear.id_renovacion, sp_renovacion_contrato_crear.estado,
       sp_renovacion_contrato_crear.fecha_solicitud;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_resolver_aprobacion_ticket(IN p_id_ticket integer, IN p_id_usuario_aprobador integer, IN p_decision character varying, IN p_comentario text, OUT id_ticket integer, OUT nuevo_estado_ticket integer, OUT nuevo_estado_aprobacion character varying, OUT mensaje text)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    v_estado_actual INT;
    v_tipo INT;
    v_nombre_aprobador VARCHAR;
    v_nuevo_estado INT;
    v_nuevo_aprob VARCHAR(30);
    v_nota TEXT;
    v_estado_aprob_actual VARCHAR(30);
    v_id_paso INT;
BEGIN
    -- Bloquea el ticket: dos aprobadores no pueden dictaminar a la vez
    SELECT t.id_estado, t.id_tipo_ticket, CONCAT(u.nombres, ' ', u.apellido_paterno)
    INTO v_estado_actual, v_tipo, v_nombre_aprobador
    FROM ticket t
    JOIN usuario u ON u.id_usuario = p_id_usuario_aprobador
    WHERE t.id_ticket = p_id_ticket
    FOR UPDATE OF t;

    IF v_estado_actual IS NULL THEN
        RAISE EXCEPTION 'Ticket % no encontrado', p_id_ticket;
    END IF;

    IF p_decision NOT IN ('APROBADO', 'RECHAZADO') THEN
        RAISE EXCEPTION 'Decisión inválida: %. Debe ser APROBADO o RECHAZADO', p_decision;
    END IF;

    SELECT ts.estado_aprobacion, ts.id_paso_actual
    INTO v_estado_aprob_actual, v_id_paso
    FROM ticket_solicitud ts WHERE ts.id_ticket = p_id_ticket;

    IF v_estado_aprob_actual IS DISTINCT FROM 'PENDIENTE_APROBACION' THEN
        RAISE EXCEPTION 'La solicitud % ya no está pendiente de aprobación (%).', p_id_ticket, COALESCE(v_estado_aprob_actual, 'sin compuerta');
    END IF;

    -- Registrar en tabla de auditoría ticket_aprobacion (con el paso del flujo dictaminado)
    INSERT INTO ticket_aprobacion (
        id_ticket, id_usuario_aprobador, id_paso_flujo, estado_decision, comentario, fecha_decision
    ) VALUES (
        p_id_ticket, p_id_usuario_aprobador, v_id_paso, p_decision, p_comentario, now()
    );

    IF p_decision = 'RECHAZADO' THEN
        v_nuevo_estado := 7; -- Cancelado
        v_nuevo_aprob := 'RECHAZADO';
        v_nota := 'Compuerta de aprobación RECHAZADA por ' || v_nombre_aprobador || '.';
        IF p_comentario IS NOT NULL AND length(trim(p_comentario)) > 0 THEN
            v_nota := v_nota || ' Motivo: ' || trim(p_comentario);
        END IF;

        UPDATE ticket
        SET id_estado = v_nuevo_estado,
            motivo_cancelacion = v_nota,
            usuario_modificacion = p_id_usuario_aprobador,
            fecha_modificacion = now()
        WHERE ticket.id_ticket = p_id_ticket;
    ELSE
        v_nuevo_estado := 2; -- Asignado
        v_nuevo_aprob := 'APROBADO';
        v_nota := 'Compuerta de aprobación APROBADA por ' || v_nombre_aprobador || '.';
        IF p_comentario IS NOT NULL AND length(trim(p_comentario)) > 0 THEN
            v_nota := v_nota || ' Observación: ' || trim(p_comentario);
        END IF;

        UPDATE ticket
        SET id_estado = v_nuevo_estado,
            usuario_modificacion = p_id_usuario_aprobador,
            fecha_modificacion = now()
        WHERE ticket.id_ticket = p_id_ticket;
    END IF;

    UPDATE ticket_solicitud
    SET estado_aprobacion = v_nuevo_aprob
    WHERE ticket_solicitud.id_ticket = p_id_ticket;

    INSERT INTO comentario_ticket (
        id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado
    ) VALUES (
        p_id_ticket, p_id_usuario_aprobador, v_nota, false, v_nuevo_estado
    );

    id_ticket := p_id_ticket;
    nuevo_estado_ticket := v_nuevo_estado;
    nuevo_estado_aprobacion := v_nuevo_aprob;
    mensaje := v_nota;
END;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_actualizar(IN p_id_servicio integer, IN p_nombre character varying, IN p_descripcion text, IN p_entregable text, IN p_requiere_aprobacion boolean, IN p_sla_resolucion integer, IN p_sla_respuesta integer, IN p_costo numeric, IN p_id_categoria integer, IN p_id_tipo integer, IN p_codigo character varying, IN p_estado boolean, IN p_motivo_inactivacion text, IN p_fecha_inactivacion timestamp with time zone, IN p_usuario_inactivacion integer, IN p_esquema jsonb, IN p_id_departamento_resolutor integer, IN p_reglas_escalamiento jsonb, IN p_perfiles integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE servicio_catalogo
     SET nombre = p_nombre, descripcion_comercial = p_descripcion, entregable = p_entregable,
         requiere_aprobacion = p_requiere_aprobacion, sla_horas_resolucion = p_sla_resolucion,
         sla_horas_respuesta = p_sla_respuesta, costo_referencial = p_costo, id_categoria = p_id_categoria,
         id_tipo_ticket = p_id_tipo, codigo_servicio = p_codigo, estado_registro = p_estado,
         motivo_inactivacion = p_motivo_inactivacion, fecha_inactivacion = p_fecha_inactivacion,
         usuario_inactivacion = p_usuario_inactivacion, esquema_formulario = p_esquema,
         id_departamento_resolutor = p_id_departamento_resolutor, reglas_escalamiento = p_reglas_escalamiento
   WHERE id_servicio = p_id_servicio;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_servicio_guardar_perfiles(p_id_servicio, p_perfiles);
  END IF;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_asignar_categoria(IN p_id_categoria integer, IN p_ids_servicios integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE servicio_catalogo SET id_categoria = p_id_categoria WHERE id_servicio = ANY (p_ids_servicios);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_crear(IN p_codigo character varying, IN p_id_tipo integer, IN p_id_categoria integer, IN p_nombre character varying, IN p_descripcion text, IN p_entregable text, IN p_requiere_aprobacion boolean, IN p_sla_resolucion integer, IN p_sla_respuesta integer, IN p_costo numeric, IN p_icono character varying, IN p_esquema jsonb, IN p_id_departamento_resolutor integer, IN p_reglas_escalamiento jsonb, IN p_perfiles integer[], IN p_pasos jsonb, OUT id_servicio integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE v_pasos JSONB := p_pasos;
BEGIN
  INSERT INTO servicio_catalogo AS s
    (codigo_servicio, id_tipo_ticket, id_categoria, nombre, descripcion_comercial, entregable, requiere_aprobacion,
     sla_horas_resolucion, sla_horas_respuesta, costo_referencial, icono, estado_registro,
     esquema_formulario, id_departamento_resolutor, reglas_escalamiento)
  VALUES (p_codigo, p_id_tipo, p_id_categoria, p_nombre, p_descripcion, p_entregable, p_requiere_aprobacion,
          p_sla_resolucion, p_sla_respuesta, p_costo, p_icono, true,
          p_esquema, p_id_departamento_resolutor, p_reglas_escalamiento)
  RETURNING s.id_servicio INTO sp_servicio_crear.id_servicio;

  CALL sp_servicio_guardar_perfiles(sp_servicio_crear.id_servicio, p_perfiles);

  IF v_pasos IS NULL THEN
    -- Pasos estándar ITIL 4; la aprobación solo si el servicio la exige.
    SELECT jsonb_agg(jsonb_build_object('orden', n, 'codigo_paso', cod, 'nombre_paso', nom, 'rol_ejecutor', rol,
                                        'es_compuerta_aprobacion', compuerta, 'pausa_sla', compuerta))
      INTO v_pasos
      FROM (SELECT row_number() OVER (ORDER BY o) AS n, cod, nom, rol, compuerta
              FROM (VALUES (1, 'SOLICITADO', 'Registro de solicitud o reporte con detalle', 'SOLICITANTE', false),
                           (2, 'PENDIENTE_APROBACION', 'Aprobación formal de Jefatura de Área', 'JEFE_APROBADOR', true),
                           (3, 'ATENCION_TECNICA', 'Diagnóstico y ejecución técnica del servicio', 'SOPORTE_N2', false),
                           (4, 'VERIFICACION_ENTREGA', 'Confirmación de conformidad por el usuario', 'SOLICITANTE', false)
                   ) AS v(o, cod, nom, rol, compuerta)
             WHERE o <> 2 OR p_requiere_aprobacion) e;
  END IF;
  CALL sp_servicio_guardar_flujo(sp_servicio_crear.id_servicio, v_pasos);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_guardar_flujo(IN p_id_servicio integer, IN p_pasos jsonb)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  DELETE FROM servicio_flujo_paso WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_flujo_paso (id_servicio, orden, codigo_paso, nombre_paso, rol_ejecutor, es_compuerta_aprobacion, pausa_sla, estado_registro)
  SELECT p_id_servicio, x.orden, x.codigo_paso, x.nombre_paso, x.rol_ejecutor, x.es_compuerta_aprobacion, x.pausa_sla, true
    FROM jsonb_to_recordset(p_pasos) AS x(orden SMALLINT, codigo_paso VARCHAR, nombre_paso VARCHAR, rol_ejecutor VARCHAR,
         es_compuerta_aprobacion BOOLEAN, pausa_sla BOOLEAN)
   ORDER BY x.orden;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_guardar_perfiles(IN p_id_servicio integer, IN p_perfiles integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  DELETE FROM servicio_catalogo_perfiles WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_catalogo_perfiles (id_servicio, id_perfil)
  SELECT DISTINCT p_id_servicio, x FROM unnest(p_perfiles) AS x;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_servicio_guardar_plantilla(IN p_id_servicio integer, IN p_plantilla jsonb)
 LANGUAGE sql
AS $procedure$
  UPDATE servicio_catalogo SET plantilla = COALESCE(p_plantilla, '{}'::jsonb) WHERE id_servicio = p_id_servicio;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_sla_guardar_objetivos(IN p_prioridades jsonb, IN p_objetivos jsonb, IN p_politica jsonb)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE prioridad_ticket pt
     SET tiempo_primera_respuesta_hrs = x.respuesta, tiempo_resolucion_horas = x.resolucion
    FROM jsonb_to_recordset(p_prioridades) AS x(id_prioridad INT, respuesta INT, resolucion INT)
   WHERE pt.id_prioridad = x.id_prioridad;

  UPDATE problema_objetivo_tiempo o
     SET primera_respuesta_horas = x.respuesta, diagnostico_horas = x.diagnostico,
         resolucion_total_horas = x.resolucion, fecha_modificacion = now()
    FROM jsonb_to_recordset(p_objetivos) AS x(id_prioridad INT, respuesta INT, diagnostico INT, resolucion INT)
   WHERE o.id_prioridad = x.id_prioridad;

  CALL sp_configuracion_guardar('politica_sla_global', 'servicios',
       'Política institucional y objetivos de Acuerdos de Nivel de Servicio (SLA)', p_politica, NULL);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_software_autorizado_cambiar_estado(IN p_estado character varying, IN p_id_software integer, OUT id_software integer, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE software_autorizado SET estado = p_estado WHERE id_software = p_id_software AND estado_registro = true
  RETURNING id_software, estado
  INTO sp_software_autorizado_cambiar_estado.id_software, sp_software_autorizado_cambiar_estado.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_software_autorizado_crear(IN p_nombre character varying, IN p_fabricante character varying, IN p_version character varying, IN p_categoria character varying, IN p_licencia_requerida boolean, IN p_id_usuario_aprueba integer, OUT id_software integer, OUT nombre character varying, OUT estado character varying)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO software_autorizado (nombre, fabricante, version, categoria, licencia_requerida, estado, id_usuario_aprueba, fecha_aprobacion, usuario_creacion)
  VALUES (p_nombre, p_fabricante, p_version, p_categoria, p_licencia_requerida, 'AUTORIZADO', p_id_usuario_aprueba, now(), p_id_usuario_aprueba)
  RETURNING id_software, nombre, estado
  INTO sp_software_autorizado_crear.id_software, sp_software_autorizado_crear.nombre,
       sp_software_autorizado_crear.estado;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_solicitud_baja_activo_actualizar_baja_decidir(IN p_estado character varying, IN p_id_usuario_resuelve integer, IN p_comentario_resolucion text, IN p_id_solicitud integer, OUT id_solicitud integer)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE solicitud_baja_activo
      SET estado = p_estado, id_usuario_resuelve = p_id_usuario_resuelve, comentario_resolucion = p_comentario_resolucion, fecha_resolucion = now()
    WHERE id_solicitud = p_id_solicitud AND estado = 'PENDIENTE'
  RETURNING id_solicitud
  INTO sp_solicitud_baja_activo_actualizar_baja_decidir.id_solicitud;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_solicitud_baja_activo_actualizar_disposicion_registrar(IN p_destino_final character varying, IN p_borrado_seguro boolean, IN p_acta text, IN p_id_solicitud integer, OUT id_solicitud integer, OUT destino_final character varying, OUT borrado_seguro boolean)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  UPDATE solicitud_baja_activo
  SET destino_final = p_destino_final, borrado_seguro = p_borrado_seguro, acta = p_acta, fecha_disposicion = now()
  WHERE id_solicitud = p_id_solicitud AND estado = 'APROBADA' AND destino_final IS NULL AND estado_registro = true
  RETURNING id_solicitud, destino_final, borrado_seguro
  INTO sp_solicitud_baja_activo_actualizar_disposicion_registrar.id_solicitud,
       sp_solicitud_baja_activo_actualizar_disposicion_registrar.destino_final,
       sp_solicitud_baja_activo_actualizar_disposicion_registrar.borrado_seguro;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_solicitud_baja_activo_crear(IN p_id_activo integer, IN p_motivo text, IN p_id_usuario_solicita integer, OUT id_solicitud integer)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO solicitud_baja_activo (id_activo, motivo, estado, id_usuario_solicita)
  VALUES (p_id_activo, p_motivo, 'PENDIENTE', p_id_usuario_solicita)
  RETURNING id_solicitud
  INTO sp_solicitud_baja_activo_crear.id_solicitud;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_tecnico_actualizar(IN p_id_usuario integer, IN p_estado character varying, IN p_id_departamento integer, IN p_nivel integer, IN p_capacidad integer, IN p_especialidad character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE tecnico_detalle
     SET estado_operativo = p_estado, id_departamento = p_id_departamento, nivel_soporte = p_nivel,
         capacidad_maxima_tickets = p_capacidad, especialidad_principal = p_especialidad
   WHERE id_usuario = p_id_usuario AND estado_registro = true;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_tecnico_guardar(IN p_id_usuario integer, IN p_id_departamento integer, IN p_nivel integer, IN p_capacidad integer, IN p_estado character varying, IN p_especialidad character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO usuario_perfiles (id_usuario, id_perfil, estado_registro) VALUES (p_id_usuario, 2, true)
  ON CONFLICT (id_usuario, id_perfil) DO UPDATE SET estado_registro = true;

  INSERT INTO tecnico_detalle (id_usuario, id_departamento, nivel_soporte, capacidad_maxima_tickets, estado_operativo, especialidad_principal, estado_registro)
  VALUES (p_id_usuario, p_id_departamento, p_nivel, p_capacidad, p_estado, p_especialidad, true)
  ON CONFLICT (id_usuario) DO UPDATE
     SET id_departamento = EXCLUDED.id_departamento, nivel_soporte = EXCLUDED.nivel_soporte,
         capacidad_maxima_tickets = EXCLUDED.capacidad_maxima_tickets, estado_operativo = EXCLUDED.estado_operativo,
         especialidad_principal = EXCLUDED.especialidad_principal, estado_registro = true;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_tecnico_retirar(IN p_id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE tecnico_detalle SET estado_registro = false, estado_operativo = 'INACTIVO' WHERE id_usuario = p_id_usuario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ticket_adjuntar_archivo(IN p_id_ticket integer, IN p_nombre character varying, IN p_tipo character varying, IN p_tamano integer, IN p_contenido text, IN p_id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO adjunto_ticket (id_ticket, nombre_archivo, tipo_mime, tamano_bytes, datos_base64, id_usuario_subio)
  VALUES (p_id_ticket, p_nombre, p_tipo, p_tamano, p_contenido, p_id_usuario);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ticket_cerrar_tacitos(OUT p_cerrados integer)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
  v_horas INTEGER;
BEGIN
  SELECT COALESCE(NULLIF(c.valor->>'horas_cierre_tacito', '')::INTEGER, 48)
    INTO v_horas
    FROM configuracion_sistema c
   WHERE c.clave = 'flujo_estados_acciones';
  v_horas := GREATEST(COALESCE(v_horas, 48), 1);

  WITH cerrados AS (
    UPDATE ticket t
       SET id_estado = 6,
           fecha_cierre = now(),
           usuario_modificacion = t.id_usuario_solicitante,
           fecha_modificacion = now()
     WHERE t.id_estado = 5
       AND t.fecha_resolucion IS NOT NULL
       AND t.fecha_resolucion <= now() - make_interval(hours => v_horas)
    RETURNING t.id_ticket, t.id_usuario_solicitante
  ), notas AS (
    INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
    SELECT c.id_ticket, c.id_usuario_solicitante,
           'Cierre tácito: el solicitante no confirmó ni reabrió el ticket dentro de las ' || v_horas || ' horas posteriores a su resolución.',
           false, 6
      FROM cerrados c
    RETURNING 1
  )
  SELECT count(*) INTO p_cerrados FROM notas;
END;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ticket_comentar(IN p_id_ticket integer, IN p_id_usuario integer, IN p_comentario text, IN p_es_interno boolean, OUT id_comentario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO comentario_ticket AS c (id_ticket, id_usuario, comentario, es_interno)
  VALUES (p_id_ticket, p_id_usuario, p_comentario, p_es_interno)
  RETURNING c.id_comentario INTO sp_ticket_comentar.id_comentario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_ticket_incidente_actualizar(IN p_id_problema integer, IN p_id_ticket integer)
 LANGUAGE sql
AS $procedure$
  UPDATE ticket_incidente SET id_problema = p_id_problema WHERE id_ticket = p_id_ticket;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_actualizar(IN p_id_usuario integer, IN p_dni character varying, IN p_nombres character varying, IN p_paterno character varying, IN p_materno character varying, IN p_celular character varying, IN p_correo_personal character varying, IN p_correo character varying, IN p_huella_clave character varying, IN p_id_area integer, IN p_nivel_prioridad integer, IN p_id_usuario_sesion integer, IN p_perfiles integer[], IN p_accion character varying, IN p_descripcion text, IN p_detalles jsonb, IN p_ip character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario
     SET dni = p_dni, nombres = p_nombres, apellido_paterno = p_paterno, apellido_materno = p_materno, celular = p_celular,
         correo_personal = p_correo_personal, correo_electronico = p_correo, clave = COALESCE(p_huella_clave, clave),
         id_departamento_empresa = p_id_area, nivel_prioridad = p_nivel_prioridad,
         usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now(),
         debe_cambiar_clave = debe_cambiar_clave OR p_huella_clave IS NOT NULL
   WHERE id_usuario = p_id_usuario;
  IF p_perfiles IS NOT NULL THEN
    CALL sp_usuario_asignar_perfiles(p_id_usuario, p_perfiles);
  END IF;
  -- Los tickets antiguos sin área toman la del solicitante.
  IF p_id_area IS NOT NULL THEN
    UPDATE ticket SET id_departamento_empresa = p_id_area
     WHERE id_usuario_solicitante = p_id_usuario AND id_departamento_empresa IS NULL;
  END IF;
  CALL sp_auditoria_registrar(p_id_usuario_sesion, 'USUARIOS', p_accion, p_descripcion, p_detalles, p_ip);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_asignar_perfiles(IN p_id_usuario integer, IN p_perfiles integer[])
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario_perfiles SET estado_registro = false WHERE id_usuario = p_id_usuario AND id_perfil <> ALL (p_perfiles);
  INSERT INTO usuario_perfiles (id_usuario, id_perfil, estado_registro)
  SELECT DISTINCT p_id_usuario, x, true FROM unnest(p_perfiles) AS x
  ON CONFLICT (id_usuario, id_perfil) DO UPDATE SET estado_registro = true;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_cambiar_clave(IN p_id_usuario integer, IN p_huella_clave character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario SET clave = p_huella_clave, usuario_modificacion = p_id_usuario, fecha_modificacion = now() WHERE id_usuario = p_id_usuario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_cambiar_estado(IN p_id_usuario integer, IN p_estado boolean, IN p_id_usuario_sesion integer, IN p_descripcion text, IN p_ip character varying)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario SET estado_registro = p_estado, usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now()
   WHERE id_usuario = p_id_usuario;
  CALL sp_auditoria_registrar(p_id_usuario_sesion, 'USUARIOS',
       (CASE WHEN p_estado THEN 'REACTIVAR_USUARIO' ELSE 'SUSPENDER_USUARIO' END)::varchar, p_descripcion,
       jsonb_build_object('id_usuario_afectado', p_id_usuario, 'nuevo_estado', p_estado), p_ip);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_cambiar_foto(IN p_id_usuario integer, IN p_foto text)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario SET foto_perfil = p_foto, usuario_modificacion = p_id_usuario, fecha_modificacion = now() WHERE id_usuario = p_id_usuario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_crear(IN p_dni character varying, IN p_nombres character varying, IN p_paterno character varying, IN p_materno character varying, IN p_celular character varying, IN p_correo_personal character varying, IN p_correo character varying, IN p_huella_clave character varying, IN p_id_area integer, IN p_nivel_prioridad integer, IN p_id_usuario_sesion integer, IN p_perfiles integer[], OUT id_usuario integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  INSERT INTO usuario AS u
    (dni, nombres, apellido_paterno, apellido_materno, celular, correo_personal, correo_electronico, clave,
     id_departamento_empresa, nivel_prioridad, usuario_creacion, estado_registro, debe_cambiar_clave)
  VALUES (p_dni, p_nombres, p_paterno, p_materno, p_celular, p_correo_personal, p_correo, p_huella_clave,
          p_id_area, p_nivel_prioridad, p_id_usuario_sesion, true, true)
  RETURNING u.id_usuario INTO sp_usuario_crear.id_usuario;
  CALL sp_usuario_asignar_perfiles(sp_usuario_crear.id_usuario, p_perfiles);
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_usuario_desbloquear(IN p_id_usuario integer, IN p_id_usuario_sesion integer)
 LANGUAGE plpgsql
AS $procedure$
BEGIN
  UPDATE usuario
     SET intentos_fallidos = 0, cuenta_bloqueada = false, bloqueado_hasta = NULL,
         usuario_modificacion = p_id_usuario_sesion, fecha_modificacion = now()
   WHERE id_usuario = p_id_usuario;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_actualizar_borrador(IN p_instantanea jsonb, IN p_diferencias jsonb, IN p_id_usuario_creacion integer, IN p_motivo text, IN p_id_version integer)
 LANGUAGE sql
AS $procedure$
  UPDATE configuracion_modulo_versiones
  SET instantanea = p_instantanea, diferencias = p_diferencias, fecha_creacion = NOW(), id_usuario_creacion = p_id_usuario_creacion, motivo = p_motivo
  WHERE id_version = p_id_version;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_descartar_borrador(IN p_modulo text, IN p_pantalla text, IN p_pestana text)
 LANGUAGE sql
AS $procedure$
  DELETE FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_eliminar(IN p_id_version integer)
 LANGUAGE sql
AS $procedure$
  DELETE FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_registrar(IN p_modulo character varying, IN p_pantalla character varying, IN p_pestana character varying, IN p_numero_version integer, IN p_es_publicada boolean, IN p_es_borrador boolean, IN p_instantanea jsonb, IN p_diferencias jsonb, IN p_motivo text, IN p_impacto_resumen text, IN p_id_usuario_creacion integer, OUT id_version integer, OUT numero_version integer, OUT fecha_creacion timestamp with time zone)
 LANGUAGE plpgsql
AS $procedure$
#variable_conflict use_column
BEGIN
  INSERT INTO configuracion_modulo_versiones (modulo, pantalla, pestana, numero_version, es_publicada, es_borrador,
    instantanea, diferencias, motivo, impacto_resumen, id_usuario_creacion)
  VALUES (p_modulo, p_pantalla, p_pestana, p_numero_version, p_es_publicada, p_es_borrador, p_instantanea, p_diferencias, p_motivo, p_impacto_resumen, p_id_usuario_creacion)
  RETURNING id_version, numero_version, fecha_creacion
  INTO sp_version_registrar.id_version, sp_version_registrar.numero_version, sp_version_registrar.fecha_creacion;
END $procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_retirar(IN p_id_version integer)
 LANGUAGE sql
AS $procedure$
  UPDATE configuracion_modulo_versiones
  SET es_publicada = false
  WHERE id_version = p_id_version;
$procedure$;

CREATE OR REPLACE PROCEDURE public.sp_version_retirar_publicada(IN p_modulo text, IN p_pantalla text, IN p_pestana text)
 LANGUAGE sql
AS $procedure$
  UPDATE configuracion_modulo_versiones
  SET es_publicada = false
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana;
$procedure$;

COMMIT;
