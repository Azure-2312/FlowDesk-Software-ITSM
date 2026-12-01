-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 22_rutinas_facturacion_incidentes_reportes.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/22_rutinas_facturacion_incidentes_reportes.sql  ####################
-- ============================================================================
-- 22 · RUTINAS DE FACTURACIÓN, PROVEEDORES, INCIDENTES MAYORES Y REPORTES
-- ----------------------------------------------------------------------------
-- Comprobantes electrónicos de proveedores, proveedores, incidentes mayores,
-- reportes gerenciales e informe de supervisión. El código lee con fn_
-- (FUNCTION) y escribe con sp_ (PROCEDURE).
--
-- Requiere 21. Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos se conservan.
-- ---------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'comprobante_proveedor_archivo' AND column_name = 'hash_sha256') THEN
    ALTER TABLE public.comprobante_proveedor_archivo RENAME COLUMN hash_sha256 TO huella_sha256;
  END IF;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_comprobante_listar, fn_comprobante_obtener, fn_comprobante_numero, fn_comprobante_items,
  fn_comprobante_eventos, fn_comprobante_archivos, fn_comprobante_archivo, fn_recepcion_catalogo,
  fn_activo_catalogo, fn_contrato_catalogo, fn_proveedor_listar, fn_proveedor_catalogo, fn_proveedor_facturacion,
  fn_proveedor_ruc, fn_incidente_mayor_listar, fn_incidente_mayor_fila, fn_incidente_mayor_de_ticket,
  fn_incidente_mayor_involucrados, fn_incidente_mayor_incidentes, fn_incidente_mayor_ticket_origen,
  fn_problema_incidentes, fn_problema_abiertos, fn_problema_activo, fn_usuario_nombre, fn_reporte_indicadores,
  fn_reporte_gerencial_indicadores, fn_reporte_gerencial_departamentos, fn_reporte_gerencial_prioridades,
  fn_reporte_gerencial_estados, fn_reporte_gerencial_meses, fn_reporte_departamentos, fn_informe_tickets,
  fn_informe_sla, fn_informe_ola, fn_informe_tecnicos, fn_informe_equipos, fn_informe_gestores_area,
  fn_informe_auditorias, sp_comprobante_registrar, sp_comprobante_anular, sp_comprobante_reservar_numero,
  sp_comprobante_guardar_respuesta, sp_comprobante_marcar_error, sp_comprobante_evento, sp_comprobante_archivo_guardar,
  sp_comprobante_conformidad, sp_proveedor_crear, sp_proveedor_actualizar, sp_proveedor_datos_tributarios,
  sp_incidente_mayor_declarar, sp_incidente_mayor_actualizar;

-- ---------------------------------------------------------------------------
-- 1. Comprobantes de proveedores. Alcance: p_todo ve todos; si no, solo los del área p_id_area
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_comprobante_listar(p_todo BOOLEAN, p_id_area INT, p_estado VARCHAR, p_conformidad VARCHAR, p_texto VARCHAR)
RETURNS TABLE (id_comprobante integer, codigo character varying, tipo_documento character varying, serie character varying,
               correlativo character varying, fecha_emision date, moneda character varying, subtotal numeric,
               igv numeric, total numeric, estado character varying, estado_sunat character varying, mensaje_sunat text,
               conformidad character varying, fecha_conformidad timestamp with time zone, id_documento_api integer,
               fecha_creacion timestamp with time zone, id_proveedor integer, proveedor character varying,
               proveedor_ruc character varying, area character varying, recepcion_codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT c.id_comprobante, c.codigo, c.tipo_documento, c.serie, c.correlativo, c.fecha_emision,
         c.moneda, c.subtotal, c.igv, c.total, c.estado, c.estado_sunat, c.mensaje_sunat,
         c.conformidad, c.fecha_conformidad, c.id_documento_api, c.fecha_creacion,
         p.id_proveedor, COALESCE(p.razon_social, p.nombre) AS proveedor, p.ruc AS proveedor_ruc,
         d.nombre AS area, r.codigo AS recepcion_codigo
    FROM comprobante_proveedor c
    JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
    LEFT JOIN departamento_empresa d ON d.id_departamento_empresa = c.id_departamento_empresa
    LEFT JOIN recepcion_activo r ON r.id_recepcion = c.id_recepcion
   WHERE c.estado_registro = true AND (p_todo OR c.id_departamento_empresa = p_id_area)
     AND (p_estado IS NULL OR c.estado = p_estado)
     AND (p_conformidad IS NULL OR c.conformidad = p_conformidad)
     AND (p_texto IS NULL OR c.codigo ILIKE '%' || p_texto || '%' OR p.nombre ILIKE '%' || p_texto || '%' OR p.ruc ILIKE '%' || p_texto || '%'
          OR (c.serie || '-' || COALESCE(c.correlativo, '')) ILIKE '%' || p_texto || '%')
   ORDER BY c.fecha_creacion DESC
   LIMIT 500;
$$;

CREATE FUNCTION fn_comprobante_obtener(p_id_comprobante INT, p_todo BOOLEAN, p_id_area INT)
RETURNS TABLE (id_comprobante integer, codigo character varying, id_proveedor integer, id_recepcion integer,
               id_contrato integer, id_departamento_empresa integer, tipo_documento character varying, serie character varying,
               correlativo character varying, fecha_emision date, fecha_vencimiento date, moneda character varying,
               forma_pago character varying, subtotal numeric, igv numeric, total numeric, estado character varying,
               id_documento_api integer, estado_sunat character varying, codigo_respuesta_sunat character varying,
               mensaje_sunat text, fecha_envio_sunat timestamp with time zone, conformidad character varying,
               observacion_conformidad text, id_usuario_conformidad integer, fecha_conformidad timestamp with time zone,
               observaciones text, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer,
               fecha_modificacion timestamp with time zone, estado_registro boolean, proveedor character varying,
               proveedor_ruc character varying, area character varying, recepcion_codigo character varying,
               contrato_codigo character varying, usuario_conformidad_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT c.id_comprobante, c.codigo, c.id_proveedor, c.id_recepcion, c.id_contrato, c.id_departamento_empresa,
         c.tipo_documento, c.serie, c.correlativo, c.fecha_emision, c.fecha_vencimiento, c.moneda, c.forma_pago,
         c.subtotal, c.igv, c.total, c.estado, c.id_documento_api, c.estado_sunat, c.codigo_respuesta_sunat, c.mensaje_sunat,
         c.fecha_envio_sunat, c.conformidad, c.observacion_conformidad, c.id_usuario_conformidad, c.fecha_conformidad,
         c.observaciones, c.usuario_creacion, c.fecha_creacion, c.usuario_modificacion, c.fecha_modificacion, c.estado_registro,
         COALESCE(p.razon_social, p.nombre) AS proveedor, p.ruc AS proveedor_ruc,
         d.nombre AS area, r.codigo AS recepcion_codigo, ct.codigo AS contrato_codigo,
         uc.nombres AS usuario_conformidad_nombre
    FROM comprobante_proveedor c
    JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
    LEFT JOIN departamento_empresa d ON d.id_departamento_empresa = c.id_departamento_empresa
    LEFT JOIN recepcion_activo r ON r.id_recepcion = c.id_recepcion
    LEFT JOIN contrato_ti ct ON ct.id_contrato = c.id_contrato
    LEFT JOIN usuario uc ON uc.id_usuario = c.id_usuario_conformidad
   WHERE c.id_comprobante = p_id_comprobante AND c.estado_registro = true AND (p_todo OR c.id_departamento_empresa = p_id_area);
$$;

CREATE FUNCTION fn_comprobante_numero(p_id_comprobante INT)
RETURNS TABLE (tipo_documento character varying, serie character varying, correlativo character varying)
LANGUAGE sql STABLE AS $$
  SELECT c.tipo_documento, c.serie, c.correlativo FROM comprobante_proveedor c WHERE c.id_comprobante = p_id_comprobante;
$$;

CREATE FUNCTION fn_comprobante_items(p_id_comprobante INT)
RETURNS TABLE (id_detalle integer, id_comprobante integer, id_activo integer, codigo character varying, descripcion character varying,
               unidad character varying, cantidad numeric, valor_unitario numeric, porcentaje_igv numeric,
               tip_afe_igv character varying, subtotal numeric, igv numeric, total numeric, codigo_patrimonial character varying)
LANGUAGE sql STABLE AS $$
  SELECT dt.id_detalle, dt.id_comprobante, dt.id_activo, dt.codigo, dt.descripcion, dt.unidad, dt.cantidad, dt.valor_unitario,
         dt.porcentaje_igv, dt.tip_afe_igv, dt.subtotal, dt.igv, dt.total, a.codigo_patrimonial
    FROM comprobante_proveedor_detalle dt
    LEFT JOIN activo a ON a.id_activo = dt.id_activo
   WHERE dt.id_comprobante = p_id_comprobante ORDER BY dt.id_detalle;
$$;

CREATE FUNCTION fn_comprobante_eventos(p_id_comprobante INT)
RETURNS TABLE (id_evento integer, accion character varying, estado_anterior character varying, estado_nuevo character varying,
               detalle jsonb, fecha timestamp with time zone, usuario character varying, perfil character varying)
LANGUAGE sql STABLE AS $$
  SELECT e.id_evento, e.accion, e.estado_anterior, e.estado_nuevo, e.detalle, e.fecha,
         u.nombres AS usuario, pf.nombre AS perfil
    FROM comprobante_proveedor_evento e
    LEFT JOIN usuario u ON u.id_usuario = e.id_usuario
    LEFT JOIN perfiles pf ON pf.id_perfil = e.id_perfil
   WHERE e.id_comprobante = p_id_comprobante ORDER BY e.fecha, e.id_evento;
$$;

CREATE FUNCTION fn_comprobante_archivos(p_id_comprobante INT)
RETURNS TABLE (tipo character varying, nombre character varying, tamano_bytes integer, huella_sha256 character,
               fecha_almacenamiento timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT f.tipo, f.nombre, f.tamano_bytes, f.huella_sha256, f.fecha_almacenamiento
    FROM comprobante_proveedor_archivo f WHERE f.id_comprobante = p_id_comprobante
   ORDER BY CASE f.tipo WHEN 'xml' THEN 1 WHEN 'cdr' THEN 2 ELSE 3 END;
$$;

CREATE FUNCTION fn_comprobante_archivo(p_id_comprobante INT, p_tipo VARCHAR)
RETURNS TABLE (nombre character varying, tipo_contenido character varying, huella_sha256 character, contenido bytea)
LANGUAGE sql STABLE AS $$
  SELECT f.nombre, f.tipo_contenido, f.huella_sha256, f.contenido
    FROM comprobante_proveedor_archivo f WHERE f.id_comprobante = p_id_comprobante AND f.tipo = p_tipo;
$$;

CREATE FUNCTION fn_recepcion_catalogo()
RETURNS TABLE (id_recepcion integer, codigo character varying, id_proveedor integer, documento character varying,
               fecha_recepcion date)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recepcion, r.codigo, r.id_proveedor, r.documento, r.fecha_recepcion
    FROM recepcion_activo r WHERE r.estado_registro = true ORDER BY r.fecha_recepcion DESC LIMIT 200;
$$;

CREATE FUNCTION fn_activo_catalogo()
RETURNS TABLE (id_activo integer, codigo_patrimonial character varying, marca character varying, modelo character varying,
               tipo_activo character varying)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.marca, a.modelo, a.tipo_activo
    FROM activo a WHERE a.estado_registro = true ORDER BY a.codigo_patrimonial LIMIT 1000;
$$;

CREATE FUNCTION fn_contrato_catalogo()
RETURNS TABLE (id_contrato integer, codigo character varying, nombre character varying, id_proveedor integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_contrato, c.codigo, c.nombre, c.id_proveedor FROM contrato_ti c WHERE c.estado_registro = true ORDER BY c.codigo;
$$;

-- ---------------------------------------------------------------------------
-- 2. Proveedores
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_proveedor_listar(p_incluir_inactivos BOOLEAN)
RETURNS TABLE (id_proveedor integer, codigo_proveedor character varying, nombre character varying, razon_social character varying,
               ruc character varying, tipo_servicio character varying, contacto_nombre character varying, contacto_correo character varying,
               contacto_telefono character varying, numero_contrato character varying, fecha_inicio date, fecha_vencimiento date,
               servicio_soportado character varying, compromiso_sla text, evaluacion_desempeno smallint, estado character varying,
               observaciones text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT p.id_proveedor, p.codigo_proveedor, p.nombre, p.razon_social, p.ruc, p.tipo_servicio, p.contacto_nombre, p.contacto_correo,
         p.contacto_telefono, p.numero_contrato, p.fecha_inicio, p.fecha_vencimiento, p.servicio_soportado,
         p.compromiso_sla, p.evaluacion_desempeno, p.estado, p.observaciones, p.fecha_creacion
    FROM proveedor_ti p
   WHERE p_incluir_inactivos OR p.estado_registro = true
   ORDER BY p.fecha_vencimiento NULLS LAST, p.nombre;
$$;

CREATE FUNCTION fn_proveedor_catalogo()
RETURNS TABLE (id_proveedor integer, nombre character varying, ruc character varying, habilitado_sunat boolean)
LANGUAGE sql STABLE AS $$
  SELECT p.id_proveedor, COALESCE(p.razon_social, p.nombre) AS nombre, p.ruc, (p.ruc IS NOT NULL) AS habilitado_sunat
    FROM proveedor_ti p WHERE p.estado_registro = true ORDER BY 2;
$$;

CREATE FUNCTION fn_proveedor_facturacion()
RETURNS TABLE (id_proveedor integer, codigo_proveedor character varying, nombre character varying, razon_social character varying,
               ruc character varying, habilitado_sunat boolean, comprobantes integer)
LANGUAGE sql STABLE AS $$
  SELECT p.id_proveedor, p.codigo_proveedor, p.nombre, p.razon_social, p.ruc, (p.ruc IS NOT NULL) AS habilitado_sunat,
         (SELECT COUNT(*)::int FROM comprobante_proveedor c WHERE c.id_proveedor = p.id_proveedor AND c.estado_registro) AS comprobantes
    FROM proveedor_ti p WHERE p.estado_registro = true ORDER BY p.nombre;
$$;

CREATE FUNCTION fn_proveedor_ruc(p_id_proveedor INT)
RETURNS TABLE (ruc character varying)
LANGUAGE sql STABLE AS $$
  SELECT p.ruc FROM proveedor_ti p WHERE p.id_proveedor = p_id_proveedor AND p.estado_registro = true;
$$;

-- ---------------------------------------------------------------------------
-- 3. Incidentes mayores
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_incidente_mayor_listar()
RETURNS TABLE (id_incidente_mayor integer, codigo character varying, titulo character varying, descripcion text,
               severidad character varying, estado character varying, sala_virtual text, comunicados jsonb,
               involucrados jsonb, fecha_declaracion timestamp with time zone, fecha_cierre timestamp with time zone,
               id_ticket integer, codigo_ticket character varying, ticket_titulo character varying, id_problema integer,
               codigo_problema character varying, problema_titulo character varying, id_departamento integer,
               departamento_nombre character varying, declarado_por text)
LANGUAGE sql STABLE AS $$
  SELECT im.id_incidente_mayor, im.codigo, im.titulo, im.descripcion, im.severidad,
         im.estado, im.sala_virtual, im.comunicados, COALESCE(im.involucrados, '[]'::jsonb) AS involucrados,
         im.fecha_declaracion, im.fecha_cierre,
         im.id_ticket, t.codigo_ticket, t.titulo AS ticket_titulo,
         im.id_problema, p.codigo_problema, p.titulo AS problema_titulo,
         im.id_departamento, d.nombre AS departamento_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS declarado_por
    FROM incidente_mayor im
    LEFT JOIN ticket t ON t.id_ticket = im.id_ticket
    LEFT JOIN problema p ON p.id_problema = im.id_problema
    LEFT JOIN departamento_ti d ON d.id_departamento = im.id_departamento
    LEFT JOIN usuario u ON u.id_usuario = im.id_usuario_declara
   WHERE im.estado_registro = true
   ORDER BY (im.estado IN ('ABIERTO', 'MITIGADO')) DESC, im.fecha_declaracion DESC;
$$;

CREATE FUNCTION fn_incidente_mayor_fila(p_id_incidente INT)
RETURNS TABLE (estado character varying, codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT im.estado, im.codigo FROM incidente_mayor im WHERE im.id_incidente_mayor = p_id_incidente AND im.estado_registro = true;
$$;

CREATE FUNCTION fn_incidente_mayor_de_ticket(p_id_ticket INT)
RETURNS TABLE (codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT im.codigo FROM incidente_mayor im
   WHERE im.id_ticket = p_id_ticket AND im.estado_registro = true AND im.estado IN ('ABIERTO', 'MITIGADO');
$$;

CREATE FUNCTION fn_incidente_mayor_involucrados()
RETURNS TABLE (id_usuario integer, nombre text, correo character varying, id_perfil integer, perfil_nombre character varying,
               departamento_nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre, u.correo_electronico AS correo,
         p.id_perfil, p.nombre AS perfil_nombre, d.nombre AS departamento_nombre
    FROM usuario u
    JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
    JOIN perfiles p ON p.id_perfil = up.id_perfil
    LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
   WHERE u.estado_registro = true
   ORDER BY p.id_perfil, u.nombres;
$$;

CREATE FUNCTION fn_incidente_mayor_incidentes()
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, id_departamento integer,
               prioridad character varying)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_departamento, pt.codigo AS prioridad
    FROM ticket t
    JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'INCIDENTE'
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = t.id_prioridad
   WHERE t.estado_registro = true AND (t.id_estado IN (1, 2, 3, 4))
   ORDER BY pt.nivel ASC NULLS LAST, t.fecha_creacion DESC
   LIMIT 200;
$$;

CREATE FUNCTION fn_incidente_mayor_ticket_origen(p_id_ticket INT)
RETURNS TABLE (id_departamento integer, es_incidente boolean, en_atencion boolean)
LANGUAGE sql STABLE AS $$
  SELECT t.id_departamento, (tt.codigo = 'INCIDENTE') AS es_incidente, (t.id_estado IN (1, 2, 3, 4)) AS en_atencion
    FROM ticket t JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$$;

CREATE FUNCTION fn_problema_incidentes(p_ids_problema INT[])
RETURNS TABLE (id_problema integer, id_ticket integer, codigo_ticket character varying, titulo character varying,
               fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT pi.id_problema, t.id_ticket, t.codigo_ticket, t.titulo, t.fecha_creacion
    FROM problema_incidente pi
    JOIN ticket t ON t.id_ticket = pi.id_ticket AND t.estado_registro = true
   WHERE pi.id_problema = ANY(p_ids_problema)
   ORDER BY t.fecha_creacion DESC;
$$;

CREATE FUNCTION fn_problema_abiertos()
RETURNS TABLE (id_problema integer, codigo_problema character varying, titulo character varying)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo FROM problema p
   WHERE p.estado_registro = true AND p.id_estado NOT IN (5, 6)
   ORDER BY p.fecha_creacion DESC
   LIMIT 200;
$$;

CREATE FUNCTION fn_problema_activo(p_id_problema INT)
RETURNS TABLE (id_problema integer)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema FROM problema p WHERE p.id_problema = p_id_problema AND p.estado_registro = true;
$$;

CREATE FUNCTION fn_usuario_nombre(p_id_usuario INT)
RETURNS TABLE (nombre text, correo character varying)
LANGUAGE sql STABLE AS $$
  SELECT TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) AS nombre, u.correo_electronico AS correo
    FROM usuario u WHERE u.id_usuario = p_id_usuario;
$$;

-- ---------------------------------------------------------------------------
-- 4. Reportes. p_id_supervisor limita a sus departamentos; p_id_usuario_area, a su área; NULL no limita
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_reporte_indicadores(p_id_supervisor INT, p_id_usuario_area INT)
RETURNS TABLE (total integer, incidentes integer, solicitudes integer, resueltos_total integer, a_tiempo integer,
               p1 integer, p2 integer, p3 integer, p4 integer, abiertos integer, asignados integer, en_proceso integer,
               en_espera integer, resueltos integer, cerrados integer, inc_resueltos integer, inc_a_tiempo integer,
               sol_resueltos integer, sol_a_tiempo integer, activos_p1 integer, activos_p2 integer, activos_p3 integer,
               activos_p4 integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE tt.codigo = 'INCIDENTE')::int AS incidentes,
         COUNT(*) FILTER (WHERE tt.codigo = 'SOLICITUD')::int AS solicitudes,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos_total,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS a_tiempo,
         COUNT(*) FILTER (WHERE prio.codigo = 'P1')::int AS p1,
         COUNT(*) FILTER (WHERE prio.codigo = 'P2')::int AS p2,
         COUNT(*) FILTER (WHERE prio.codigo = 'P3')::int AS p3,
         COUNT(*) FILTER (WHERE prio.codigo = 'P4')::int AS p4,
         COUNT(*) FILTER (WHERE t.id_estado = 1)::int AS abiertos,
         COUNT(*) FILTER (WHERE t.id_estado = 2)::int AS asignados,
         COUNT(*) FILTER (WHERE t.id_estado = 3)::int AS en_proceso,
         COUNT(*) FILTER (WHERE t.id_estado = 4)::int AS en_espera,
         COUNT(*) FILTER (WHERE t.id_estado = 5)::int AS resueltos,
         COUNT(*) FILTER (WHERE t.id_estado = 6)::int AS cerrados,
         COUNT(*) FILTER (WHERE tt.codigo = 'INCIDENTE' AND t.id_estado IN (5, 6))::int AS inc_resueltos,
         COUNT(*) FILTER (WHERE tt.codigo = 'INCIDENTE' AND t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS inc_a_tiempo,
         COUNT(*) FILTER (WHERE tt.codigo = 'SOLICITUD' AND t.id_estado IN (5, 6))::int AS sol_resueltos,
         COUNT(*) FILTER (WHERE tt.codigo = 'SOLICITUD' AND t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS sol_a_tiempo,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND prio.codigo = 'P1')::int AS activos_p1,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND prio.codigo = 'P2')::int AS activos_p2,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND prio.codigo = 'P3')::int AS activos_p3,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND prio.codigo = 'P4')::int AS activos_p4
    FROM ticket t
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    LEFT JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area));
$$;

CREATE FUNCTION fn_reporte_gerencial_indicadores(p_id_supervisor INT, p_id_usuario_area INT, p_desde DATE, p_hasta DATE, p_id_departamento INT,
  p_id_prioridad INT)
RETURNS TABLE (total integer, incidentes integer, solicitudes integer, activos integer, abiertos integer, asignados integer,
               en_proceso integer, en_espera integer, resueltos_total integer, a_tiempo integer, sla_vencidos integer,
               mttr_horas double precision, mtta_horas double precision, csat_promedio double precision, csat_respondidas integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE tt.codigo = 'INCIDENTE')::int AS incidentes,
         COUNT(*) FILTER (WHERE tt.codigo = 'SOLICITUD')::int AS solicitudes,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS activos,
         COUNT(*) FILTER (WHERE t.id_estado = 1)::int AS abiertos,
         COUNT(*) FILTER (WHERE t.id_estado = 2)::int AS asignados,
         COUNT(*) FILTER (WHERE t.id_estado = 3)::int AS en_proceso,
         COUNT(*) FILTER (WHERE t.id_estado = 4)::int AS en_espera,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos_total,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS a_tiempo,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
             AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')) AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
             THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS sla_vencidos,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600), 2)::float8 AS mttr_horas,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_primera_respuesta - t.fecha_creacion)) / 3600), 2)::float8 AS mtta_horas,
         ROUND(AVG(t.calificacion_csat), 2)::float8 AS csat_promedio,
         COUNT(*) FILTER (WHERE t.calificacion_csat IS NOT NULL)::int AS csat_respondidas
    FROM ticket t
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area))
     AND (p_desde IS NULL OR t.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR t.fecha_creacion < p_hasta + INTERVAL '1 day')
     AND (p_id_departamento IS NULL OR t.id_departamento = p_id_departamento)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad);
$$;

CREATE FUNCTION fn_reporte_gerencial_departamentos(p_id_supervisor INT, p_id_usuario_area INT, p_desde DATE, p_hasta DATE, p_id_departamento INT,
  p_id_prioridad INT)
RETURNS TABLE (id_departamento integer, departamento character varying, total integer, activos integer, resueltos integer,
               a_tiempo integer, mttr_horas double precision, mtta_horas double precision)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento, COALESCE(d.nombre, 'Sin departamento TI') AS departamento, COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS activos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS a_tiempo,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600), 2)::float8 AS mttr_horas,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_primera_respuesta - t.fecha_creacion)) / 3600), 2)::float8 AS mtta_horas
    FROM ticket t
    LEFT JOIN departamento_ti d ON d.id_departamento = t.id_departamento
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area))
     AND (p_desde IS NULL OR t.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR t.fecha_creacion < p_hasta + INTERVAL '1 day')
     AND (p_id_departamento IS NULL OR t.id_departamento = p_id_departamento)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
   GROUP BY d.id_departamento, d.nombre
   ORDER BY 3 DESC, 2 ASC;
$$;

CREATE FUNCTION fn_reporte_gerencial_prioridades(p_id_supervisor INT, p_id_usuario_area INT, p_desde DATE, p_hasta DATE, p_id_departamento INT,
  p_id_prioridad INT)
RETURNS TABLE (id_prioridad integer, codigo character varying, prioridad character varying, color character varying,
               total integer, activos integer, resueltos integer, a_tiempo integer, mttr_horas double precision)
LANGUAGE sql STABLE AS $$
  SELECT prio.id_prioridad, prio.codigo, prio.nombre AS prioridad, prio.color, COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS activos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS a_tiempo,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600), 2)::float8 AS mttr_horas
    FROM ticket t
    LEFT JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area))
     AND (p_desde IS NULL OR t.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR t.fecha_creacion < p_hasta + INTERVAL '1 day')
     AND (p_id_departamento IS NULL OR t.id_departamento = p_id_departamento)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
   GROUP BY prio.id_prioridad, prio.codigo, prio.nombre, prio.color, prio.nivel
   ORDER BY prio.nivel ASC;
$$;

CREATE FUNCTION fn_reporte_gerencial_estados(p_id_supervisor INT, p_id_usuario_area INT, p_desde DATE, p_hasta DATE, p_id_departamento INT,
  p_id_prioridad INT)
RETURNS TABLE (id_estado integer, estado character varying, orden smallint, color character varying, total integer)
LANGUAGE sql STABLE AS $$
  SELECT e.id_estado, e.nombre AS estado, e.orden, e.color, COUNT(*)::int AS total
    FROM ticket t
    LEFT JOIN estado_ticket e ON e.id_estado = t.id_estado
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area))
     AND (p_desde IS NULL OR t.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR t.fecha_creacion < p_hasta + INTERVAL '1 day')
     AND (p_id_departamento IS NULL OR t.id_departamento = p_id_departamento)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
   GROUP BY e.id_estado, e.nombre, e.orden, e.color
   ORDER BY e.orden ASC;
$$;

CREATE FUNCTION fn_reporte_gerencial_meses(p_id_supervisor INT, p_id_usuario_area INT, p_desde DATE, p_hasta DATE, p_id_departamento INT,
  p_id_prioridad INT)
RETURNS TABLE (mes text, total integer, resueltos integer, a_tiempo integer, mttr_horas double precision)
LANGUAGE sql STABLE AS $$
  SELECT TO_CHAR(t.fecha_creacion, 'YYYY-MM') AS mes, COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido = true)::int AS a_tiempo,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600), 2)::float8 AS mttr_horas
    FROM ticket t
   WHERE t.estado_registro = true
     AND (p_id_supervisor IS NULL OR t.id_departamento IN (
           SELECT ds.id_departamento FROM departamento_ti ds WHERE ds.id_supervisor = p_id_supervisor AND ds.estado_registro = true))
     AND (p_id_usuario_area IS NULL OR t.id_departamento_empresa = (
           SELECT u.id_departamento_empresa FROM usuario u WHERE u.id_usuario = p_id_usuario_area))
     AND (p_desde IS NULL OR t.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR t.fecha_creacion < p_hasta + INTERVAL '1 day')
     AND (p_id_departamento IS NULL OR t.id_departamento = p_id_departamento)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
   GROUP BY 1
   ORDER BY 1 ASC;
$$;

CREATE FUNCTION fn_reporte_departamentos()
RETURNS TABLE (id integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento AS id, d.nombre FROM departamento_ti d WHERE d.estado_registro = true ORDER BY d.nombre ASC;
$$;

-- ---------------------------------------------------------------------------
-- 5. Informe de supervisión
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_informe_tickets()
RETURNS TABLE (total integer, abiertos integer, resueltos integer, cancelados integer, p1_criticos integer,
               p2_altos integer, p3_medios integer, p4_bajos integer, incidentes integer, solicitudes integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS abiertos,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos,
         COUNT(*) FILTER (WHERE t.id_estado = 7)::int AS cancelados,
         COUNT(*) FILTER (WHERE t.id_prioridad = 1)::int AS p1_criticos,
         COUNT(*) FILTER (WHERE t.id_prioridad = 2)::int AS p2_altos,
         COUNT(*) FILTER (WHERE t.id_prioridad = 3)::int AS p3_medios,
         COUNT(*) FILTER (WHERE t.id_prioridad = 4)::int AS p4_bajos,
         COUNT(*) FILTER (WHERE t.id_tipo_ticket = 1)::int AS incidentes,
         COUNT(*) FILTER (WHERE t.id_tipo_ticket = 2)::int AS solicitudes
    FROM ticket t
   WHERE t.estado_registro = true;
$$;

CREATE FUNCTION fn_informe_sla()
RETURNS TABLE (total integer, cump_resolucion integer, cump_respuesta integer, evaluados_resolucion integer,
               evaluados_respuesta integer, vencidos integer, en_riesgo integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.sla_cumplido = true)::int AS cump_resolucion,
         COUNT(*) FILTER (WHERE t.fecha_primera_respuesta IS NOT NULL
           AND (t.fecha_limite_respuesta_sla IS NULL OR t.fecha_primera_respuesta <= t.fecha_limite_respuesta_sla))::int AS cump_respuesta,
         COUNT(*) FILTER (WHERE t.sla_cumplido IS NOT NULL)::int AS evaluados_resolucion,
         COUNT(*) FILTER (WHERE t.fecha_primera_respuesta IS NOT NULL)::int AS evaluados_respuesta,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
             AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')) AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
             THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
             AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')) AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
             THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) BETWEEN now() AND now() + interval '4 hours'))::int AS en_riesgo
    FROM ticket t
   WHERE t.estado_registro = true;
$$;

CREATE FUNCTION fn_informe_ola()
RETURNS TABLE (evaluados integer, horas_promedio double precision, cumplidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS evaluados,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_primera_respuesta - t.fecha_creacion)) / 3600), 1)::float8 AS horas_promedio,
         COUNT(*) FILTER (WHERE t.fecha_primera_respuesta <= t.fecha_creacion + make_interval(hours => d.tiempo_ola_horas))::int AS cumplidos
    FROM ticket t
    JOIN departamento_ti d ON d.id_departamento = t.id_departamento
   WHERE t.estado_registro = true AND t.fecha_primera_respuesta IS NOT NULL AND d.tiempo_ola_horas IS NOT NULL;
$$;

CREATE FUNCTION fn_informe_tecnicos()
RETURNS TABLE (id_usuario integer, nombre text, correo character varying, departamento character varying, nivel text,
               asignados integer, resueltos integer, cancelados integer, en_atencion integer, horas_promedio double precision,
               resueltos_en_sla integer, csat_promedio double precision)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre, u.correo_electronico AS correo,
         COALESCE(d.nombre, 'Mesa de Servicio TI') AS departamento,
         CASE td.nivel_soporte WHEN 2 THEN 'N2' WHEN 3 THEN 'N3' ELSE 'N1' END AS nivel,
         COUNT(t.id_ticket)::int AS asignados,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (5, 6))::int AS resueltos,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado = 7)::int AS cancelados,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (2, 3, 4))::int AS en_atencion,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600), 1)::float8 AS horas_promedio,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (5, 6) AND t.sla_cumplido IS DISTINCT FROM false)::int AS resueltos_en_sla,
         ROUND(AVG(t.calificacion_csat), 1)::float8 AS csat_promedio
    FROM usuario u
    JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.id_perfil = 2 AND up.estado_registro = true
    LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
    LEFT JOIN tecnico_detalle td ON td.id_usuario = u.id_usuario AND td.estado_registro = true
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario AND t.estado_registro = true
   WHERE u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, d.nombre, td.nivel_soporte
   ORDER BY 7 DESC, 6 DESC, 2;
$$;

CREATE FUNCTION fn_informe_equipos()
RETURNS TABLE (id_departamento integer, codigo character varying, nombre character varying, supervisor text,
               total_especialistas integer, incidentes_activos integer, solicitudes_activas integer, cambios_activos integer,
               problemas_activos integer)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento, d.codigo, d.nombre, NULLIF(TRIM(CONCAT(s.nombres, ' ', s.apellido_paterno)), '') AS supervisor,
         (SELECT COUNT(*)::int FROM usuario u WHERE u.id_departamento = d.id_departamento AND u.estado_registro = true) AS total_especialistas,
         (SELECT COUNT(*)::int FROM ticket t JOIN usuario u ON u.id_usuario = t.id_usuario_asignado
           WHERE u.id_departamento = d.id_departamento AND t.estado_registro = true AND t.id_tipo_ticket = 1 AND t.id_estado IN (2, 3, 4)) AS incidentes_activos,
         (SELECT COUNT(*)::int FROM ticket t JOIN usuario u ON u.id_usuario = t.id_usuario_asignado
           WHERE u.id_departamento = d.id_departamento AND t.estado_registro = true AND t.id_tipo_ticket = 2 AND t.id_estado IN (2, 3, 4)) AS solicitudes_activas,
         (SELECT COUNT(*)::int FROM cambio c JOIN usuario u ON u.id_usuario = c.id_usuario_responsable
           WHERE u.id_departamento = d.id_departamento AND c.estado_registro = true AND c.id_estado IN (2, 3, 4)) AS cambios_activos,
         (SELECT COUNT(*)::int FROM problema p
           WHERE p.id_departamento = d.id_departamento AND p.estado_registro = true AND p.id_estado IN (1, 2, 3, 4)) AS problemas_activos
    FROM departamento_ti d
    LEFT JOIN usuario s ON s.id_usuario = d.id_supervisor
   WHERE d.estado_registro = true
   ORDER BY d.nombre;
$$;

CREATE FUNCTION fn_informe_gestores_area()
RETURNS TABLE (id_departamento_empresa integer, codigo character varying, nombre_area character varying, gestor_nombre text,
               gestor_correo character varying, estado text)
LANGUAGE sql STABLE AS $$
  SELECT de.id_departamento_empresa, de.codigo, de.nombre AS nombre_area,
         COALESCE(NULLIF(TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)), ''), 'Gestor no asignado') AS gestor_nombre,
         COALESCE(u.correo_electronico, '—') AS gestor_correo, 'Activo' AS estado
    FROM departamento_empresa de
    LEFT JOIN usuario u ON u.id_departamento_empresa = de.id_departamento_empresa AND u.id_usuario IN (
         SELECT up.id_usuario FROM usuario_perfiles up WHERE up.id_perfil = 5 AND up.estado_registro = true)
   WHERE de.estado_registro = true
   ORDER BY de.nombre;
$$;

CREATE FUNCTION fn_informe_auditorias()
RETURNS TABLE (id_informe integer, codigo_informe character varying, titulo character varying, periodo character varying,
               hallazgos text, recomendaciones text, estado character varying, fecha timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT i.id_informe, i.codigo_informe, i.titulo, i.periodo, i.hallazgos, i.recomendaciones, i.estado, i.fecha_creacion AS fecha
    FROM informe_auditoria i
   WHERE i.estado_registro = true
   ORDER BY i.fecha_creacion DESC
   LIMIT 6;
$$;

-- ---------------------------------------------------------------------------
-- 6. Escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_comprobante_registrar(p_id_proveedor INT, p_id_recepcion INT, p_id_contrato INT, p_id_area INT, p_tipo VARCHAR, p_serie VARCHAR,
  p_fecha_emision DATE, p_fecha_vencimiento DATE, p_moneda VARCHAR, p_forma_pago VARCHAR, p_subtotal NUMERIC, p_igv NUMERIC, p_total NUMERIC,
  p_observaciones TEXT, p_items JSONB, p_id_usuario INT, p_id_perfil INT, OUT id_comprobante INT, OUT codigo VARCHAR)
LANGUAGE plpgsql AS $$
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
END $$;

CREATE PROCEDURE sp_comprobante_anular(p_id_comprobante INT, p_id_usuario INT, p_id_perfil INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE comprobante_proveedor SET estado = 'ANULADO', usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, 'ANULACION', 'BORRADOR', 'ANULADO', NULL, p_id_usuario, p_id_perfil);
END $$;

-- Siguiente número de la serie; el bloqueo evita que dos emisiones tomen el mismo.
CREATE PROCEDURE sp_comprobante_reservar_numero(p_id_comprobante INT, p_tipo VARCHAR, p_serie VARCHAR, p_minimo INT, OUT numero INT)
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('cpe:' || p_tipo || ':' || p_serie));
  SELECT GREATEST(COALESCE(MAX(c.correlativo::int), 0) + 1, p_minimo) INTO numero
    FROM comprobante_proveedor c
   WHERE c.tipo_documento = p_tipo AND c.serie = p_serie AND c.correlativo ~ '^[0-9]{1,8}$' AND c.id_comprobante <> p_id_comprobante;
  UPDATE comprobante_proveedor SET serie = p_serie, correlativo = numero::text WHERE id_comprobante = p_id_comprobante;
END $$;

-- Guarda lo que respondió Nubefact/SUNAT y deja el evento.
CREATE PROCEDURE sp_comprobante_guardar_respuesta(p_id_comprobante INT, p_estado VARCHAR, p_estado_sunat VARCHAR, p_codigo_respuesta VARCHAR, p_mensaje TEXT,
  p_id_documento INT, p_fecha_emision DATE, p_accion VARCHAR, p_estado_anterior VARCHAR, p_detalle JSONB, p_id_usuario INT, p_id_perfil INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE comprobante_proveedor c
     SET estado = p_estado, estado_sunat = p_estado_sunat, codigo_respuesta_sunat = p_codigo_respuesta, mensaje_sunat = p_mensaje,
         id_documento_api = COALESCE(p_id_documento, c.id_documento_api), fecha_emision = COALESCE(p_fecha_emision, c.fecha_emision),
         fecha_envio_sunat = COALESCE(c.fecha_envio_sunat, now()), usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE c.id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, p_estado, p_detalle, p_id_usuario, p_id_perfil);
END $$;

CREATE PROCEDURE sp_comprobante_marcar_error(p_id_comprobante INT, p_accion VARCHAR, p_estado_anterior VARCHAR, p_mensaje TEXT, p_id_usuario INT, p_id_perfil INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE comprobante_proveedor
     SET estado = 'ERROR', mensaje_sunat = LEFT(p_mensaje, 1000), usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE id_comprobante = p_id_comprobante;
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, 'ERROR', jsonb_build_object('mensaje', p_mensaje), p_id_usuario, p_id_perfil);
END $$;

CREATE PROCEDURE sp_comprobante_evento(p_id_comprobante INT, p_accion VARCHAR, p_estado_anterior VARCHAR, p_estado_nuevo VARCHAR, p_detalle JSONB, p_id_usuario INT, p_id_perfil INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO comprobante_proveedor_evento (id_comprobante, accion, estado_anterior, estado_nuevo, detalle, id_usuario, id_perfil)
  VALUES (p_id_comprobante, p_accion, p_estado_anterior, p_estado_nuevo, p_detalle, p_id_usuario, p_id_perfil);
END $$;

-- Cada archivo se guarda una sola vez: si ya existe, "guardado" es false.
CREATE PROCEDURE sp_comprobante_archivo_guardar(p_id_comprobante INT, p_tipo VARCHAR, p_nombre VARCHAR, p_tipo_contenido VARCHAR, p_huella VARCHAR,
  p_contenido BYTEA, p_origen VARCHAR, p_id_usuario INT, OUT guardado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO comprobante_proveedor_archivo (id_comprobante, tipo, nombre, tipo_contenido, tamano_bytes, huella_sha256, contenido, origen, id_usuario)
  VALUES (p_id_comprobante, p_tipo, p_nombre, p_tipo_contenido, octet_length(p_contenido), p_huella, p_contenido, p_origen, p_id_usuario)
  ON CONFLICT (id_comprobante, tipo) DO NOTHING;
  guardado := FOUND;
END $$;

-- Conformidad del área. Con p_actualizar_costo, el costo de cada activo es su valor unitario con IGV.
CREATE PROCEDURE sp_comprobante_conformidad(p_id_comprobante INT, p_decision VARCHAR, p_observacion TEXT, p_actualizar_costo BOOLEAN, p_id_usuario INT, p_id_perfil INT)
LANGUAGE plpgsql AS $$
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
END $$;

CREATE PROCEDURE sp_proveedor_crear(p_codigo VARCHAR, p_nombre VARCHAR, p_ruc VARCHAR, p_tipo_servicio VARCHAR, p_contacto_nombre VARCHAR, p_contacto_correo VARCHAR,
  p_contacto_telefono VARCHAR, p_numero_contrato VARCHAR, p_fecha_inicio DATE, p_fecha_vencimiento DATE, p_servicio_soportado VARCHAR, p_compromiso_sla TEXT,
  p_evaluacion SMALLINT, p_estado VARCHAR, p_observaciones TEXT, p_id_usuario INT, OUT id_proveedor INT, OUT codigo_proveedor VARCHAR, OUT nombre VARCHAR,
  OUT ruc VARCHAR, OUT tipo_servicio VARCHAR, OUT numero_contrato VARCHAR, OUT fecha_vencimiento DATE, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO proveedor_ti AS p (codigo_proveedor, nombre, ruc, tipo_servicio, contacto_nombre, contacto_correo, contacto_telefono, numero_contrato,
    fecha_inicio, fecha_vencimiento, servicio_soportado, compromiso_sla, evaluacion_desempeno, estado, observaciones, usuario_creacion)
  VALUES (p_codigo, p_nombre, p_ruc, p_tipo_servicio, p_contacto_nombre, p_contacto_correo, p_contacto_telefono, p_numero_contrato,
    p_fecha_inicio, p_fecha_vencimiento, p_servicio_soportado, p_compromiso_sla, p_evaluacion, p_estado, p_observaciones, p_id_usuario)
  RETURNING p.id_proveedor, p.codigo_proveedor, p.nombre, p.ruc, p.tipo_servicio, p.numero_contrato, p.fecha_vencimiento, p.estado
       INTO sp_proveedor_crear.id_proveedor, sp_proveedor_crear.codigo_proveedor, sp_proveedor_crear.nombre, sp_proveedor_crear.ruc,
            sp_proveedor_crear.tipo_servicio, sp_proveedor_crear.numero_contrato, sp_proveedor_crear.fecha_vencimiento, sp_proveedor_crear.estado;
END $$;

CREATE PROCEDURE sp_proveedor_actualizar(p_id_proveedor INT, p_estado VARCHAR, p_observaciones TEXT, p_id_usuario INT,
  OUT id_proveedor INT, OUT codigo_proveedor VARCHAR, OUT nombre VARCHAR, OUT estado VARCHAR, OUT observaciones TEXT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE proveedor_ti p
     SET estado = p_estado, observaciones = COALESCE(p_observaciones, p.observaciones), usuario_modificacion = p_id_usuario,
         fecha_modificacion = now(), estado_registro = (p_estado <> 'INACTIVO')
   WHERE p.id_proveedor = p_id_proveedor
  RETURNING p.id_proveedor, p.codigo_proveedor, p.nombre, p.estado, p.observaciones
       INTO sp_proveedor_actualizar.id_proveedor, sp_proveedor_actualizar.codigo_proveedor, sp_proveedor_actualizar.nombre,
            sp_proveedor_actualizar.estado, sp_proveedor_actualizar.observaciones;
END $$;

CREATE PROCEDURE sp_proveedor_datos_tributarios(p_id_proveedor INT, p_ruc VARCHAR, p_razon_social VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE proveedor_ti SET ruc = p_ruc, razon_social = p_razon_social, fecha_modificacion = now() WHERE id_proveedor = p_id_proveedor;
END $$;

-- Declara el incidente mayor (IM-AAAA-NNNN), marca el ticket de origen y lo comenta.
CREATE PROCEDURE sp_incidente_mayor_declarar(p_titulo VARCHAR, p_descripcion TEXT, p_severidad VARCHAR, p_id_ticket INT, p_id_problema INT, p_id_departamento INT,
  p_sala_virtual TEXT, p_involucrados JSONB, p_id_usuario INT, OUT id_incidente_mayor INT, OUT codigo VARCHAR, OUT titulo VARCHAR, OUT severidad VARCHAR,
  OUT estado VARCHAR, OUT fecha_declaracion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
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
END $$;

-- Los datos NULL conservan su valor; el problema solo cambia con p_cambia_problema.
CREATE PROCEDURE sp_incidente_mayor_actualizar(p_id_incidente INT, p_estado VARCHAR, p_descripcion TEXT, p_sala_virtual TEXT, p_involucrados JSONB, p_comunicado JSONB,
  p_cambia_problema BOOLEAN, p_id_problema INT, p_id_usuario INT, OUT id_incidente_mayor INT, OUT codigo VARCHAR, OUT estado VARCHAR)
LANGUAGE plpgsql AS $$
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
END $$;

-- ---------------------------------------------------------------------------
-- 7. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_comprobante_listar', 'fn_comprobante_obtener', 'fn_comprobante_numero', 'fn_comprobante_items',
                'fn_comprobante_eventos', 'fn_comprobante_archivos', 'fn_comprobante_archivo', 'fn_recepcion_catalogo',
                'fn_activo_catalogo', 'fn_contrato_catalogo', 'fn_proveedor_listar', 'fn_proveedor_catalogo',
                'fn_proveedor_facturacion', 'fn_proveedor_ruc', 'fn_incidente_mayor_listar', 'fn_incidente_mayor_fila',
                'fn_incidente_mayor_de_ticket', 'fn_incidente_mayor_involucrados', 'fn_incidente_mayor_incidentes',
                'fn_incidente_mayor_ticket_origen', 'fn_problema_incidentes', 'fn_problema_abiertos', 'fn_problema_activo',
                'fn_usuario_nombre', 'fn_reporte_indicadores', 'fn_reporte_gerencial_indicadores', 'fn_reporte_gerencial_departamentos',
                'fn_reporte_gerencial_prioridades', 'fn_reporte_gerencial_estados', 'fn_reporte_gerencial_meses',
                'fn_reporte_departamentos', 'fn_informe_tickets', 'fn_informe_sla', 'fn_informe_ola', 'fn_informe_tecnicos',
                'fn_informe_equipos', 'fn_informe_gestores_area', 'fn_informe_auditorias', 'sp_comprobante_registrar',
                'sp_comprobante_anular', 'sp_comprobante_reservar_numero', 'sp_comprobante_guardar_respuesta',
                'sp_comprobante_marcar_error', 'sp_comprobante_evento', 'sp_comprobante_archivo_guardar', 'sp_comprobante_conformidad',
                'sp_proveedor_crear', 'sp_proveedor_actualizar', 'sp_proveedor_datos_tributarios', 'sp_incidente_mayor_declarar',
                'sp_incidente_mayor_actualizar']))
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
       CASE WHEN EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'comprobante_proveedor_archivo' AND column_name = 'huella_sha256') THEN 'OK' ELSE 'REVISAR' END AS resultado,
       'huella_sha256' AS detalle
UNION ALL
(SELECT 'Rutinas de facturación, incidentes y reportes' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 38 AND COUNT(*) FILTER (WHERE prokind = 'p') = 13 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 38 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 13 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_comprobante_listar', 'fn_comprobante_obtener', 'fn_comprobante_numero', 'fn_comprobante_items',
                'fn_comprobante_eventos', 'fn_comprobante_archivos', 'fn_comprobante_archivo', 'fn_recepcion_catalogo',
                'fn_activo_catalogo', 'fn_contrato_catalogo', 'fn_proveedor_listar', 'fn_proveedor_catalogo',
                'fn_proveedor_facturacion', 'fn_proveedor_ruc', 'fn_incidente_mayor_listar', 'fn_incidente_mayor_fila',
                'fn_incidente_mayor_de_ticket', 'fn_incidente_mayor_involucrados', 'fn_incidente_mayor_incidentes',
                'fn_incidente_mayor_ticket_origen', 'fn_problema_incidentes', 'fn_problema_abiertos', 'fn_problema_activo',
                'fn_usuario_nombre', 'fn_reporte_indicadores', 'fn_reporte_gerencial_indicadores', 'fn_reporte_gerencial_departamentos',
                'fn_reporte_gerencial_prioridades', 'fn_reporte_gerencial_estados', 'fn_reporte_gerencial_meses',
                'fn_reporte_departamentos', 'fn_informe_tickets', 'fn_informe_sla', 'fn_informe_ola', 'fn_informe_tecnicos',
                'fn_informe_equipos', 'fn_informe_gestores_area', 'fn_informe_auditorias', 'sp_comprobante_registrar',
                'sp_comprobante_anular', 'sp_comprobante_reservar_numero', 'sp_comprobante_guardar_respuesta',
                'sp_comprobante_marcar_error', 'sp_comprobante_evento', 'sp_comprobante_archivo_guardar', 'sp_comprobante_conformidad',
                'sp_proveedor_crear', 'sp_proveedor_actualizar', 'sp_proveedor_datos_tributarios', 'sp_incidente_mayor_declarar',
                'sp_incidente_mayor_actualizar']));
