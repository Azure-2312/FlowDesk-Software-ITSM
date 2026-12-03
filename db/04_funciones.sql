-- ============================================================================
-- 04 · FUNCIONES (fn_)
-- ----------------------------------------------------------------------------
-- Funciones de lectura que usa la aplicación a través de llamarFuncion en
-- src/shared/lib/db.ts. Devuelven filas y no modifican datos. Requiere 01.
--
-- 431 rutinas, en orden alfabético. Generado desde la base en producción el 03/12/2026.
-- ============================================================================

SET client_encoding = 'UTF8';
SET client_min_messages = warning;
-- Las rutinas se llaman entre sí: no se valida su cuerpo al crearlas, sino al usarlas.
SET check_function_bodies = false;

BEGIN;

CREATE OR REPLACE FUNCTION public.fn_acceso_listar(p_exitoso boolean, p_buscar character varying)
 RETURNS TABLE(id_registro integer, id_usuario integer, usuario_nombre text, correo_intento character varying, exitoso boolean, ip character varying, fecha timestamp without time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT r.id_registro, r.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, r.correo_intento, r.exitoso, r.ip, r.fecha
    FROM registro_acceso r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario
   WHERE (p_exitoso IS NULL OR r.exitoso = p_exitoso)
     AND (p_buscar IS NULL OR r.correo_intento ILIKE p_buscar OR r.ip ILIKE p_buscar OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_buscar)
   ORDER BY r.fecha DESC LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_acta_entrega_obtener(p_id_activo integer)
 RETURNS TABLE(id_acta integer, id_usuario integer, estado_activo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ae.id_acta, ae.id_usuario, a.estado_activo
   FROM acta_entrega ae JOIN activo a ON a.id_activo = ae.id_activo
  WHERE ae.id_activo = p_id_activo AND ae.estado = 'PENDIENTE' AND ae.id_usuario = a.id_usuario_custodio
  ORDER BY ae.creado_en DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_catalogo()
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, marca character varying, modelo character varying, tipo_activo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.marca, a.modelo, a.tipo_activo
    FROM activo a WHERE a.estado_registro = true ORDER BY a.codigo_patrimonial LIMIT 1000;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_contar()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM activo WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_contar_configuracion_ciclos_vida_transiciones()
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as total FROM activo WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_contar_panel_activos(p_dias_aviso_garantia text)
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM activo
  WHERE estado_registro = true AND fecha_fin_garantia IS NOT NULL
    AND fecha_fin_garantia BETWEEN CURRENT_DATE AND CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_existe_baja_decidir(p_id_departamento integer, p_id_supervisor integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM departamento_ti WHERE id_departamento = p_id_departamento AND id_supervisor = p_id_supervisor AND estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_existe_contrato_crear(p_codigo text)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM contrato_ti WHERE codigo = p_codigo) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_existe_historial_activo(p_id_usuario integer, p_id_activo integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
  SELECT 1 FROM activo a
    JOIN usuario uc ON uc.id_usuario = a.id_usuario_custodio
    JOIN usuario ug ON ug.id_usuario = p_id_usuario
   WHERE a.id_activo = p_id_activo AND uc.id_departamento_empresa IS NOT NULL
     AND uc.id_departamento_empresa = ug.id_departamento_empresa) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_existe_software_crear(p_nombre text, p_version text)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM software_autorizado
    WHERE estado_registro = true AND lower(nombre) = lower(p_nombre) AND COALESCE(version, '') = COALESCE(p_version, '')
  ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_garantias_por_vencer(p_dias_aviso_garantia text)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, fecha_fin_garantia date, dias_restantes integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.fecha_fin_garantia,
         (a.fecha_fin_garantia - CURRENT_DATE) AS dias_restantes
  FROM activo a
  WHERE a.estado_registro = true AND a.fecha_fin_garantia IS NOT NULL
    AND a.fecha_fin_garantia <= CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval
  ORDER BY a.fecha_fin_garantia ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_historial_listar(p_id_activo integer)
 RETURNS TABLE(id_historial integer, id_activo integer, estado_anterior character varying, estado_nuevo character varying, custodio_anterior integer, custodio_anterior_nombre text, custodio_nuevo integer, custodio_nuevo_nombre text, motivo text, id_usuario integer, usuario_registro_nombre text, fecha timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_activos(p_id_usuario_area integer, p_tipo character varying, p_estado character varying)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, numero_serie character varying, tipo_activo character varying, marca character varying, modelo character varying, id_departamento integer, departamento_nombre character varying, id_usuario_custodio integer, custodio_nombre text, estado_activo character varying, fecha_adquisicion date, fecha_fin_garantia date, costo_compra numeric, id_modelo integer, nombre_modelo character varying, modelo_fabricante character varying, atributos jsonb, valor_residual numeric, vida_util_meses smallint, fecha_creacion timestamp with time zone, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, usuario_inactivacion integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_asignaciones()
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, estado_activo character varying, acta_pendiente text, id_departamento integer, departamento_nombre character varying, custodio_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_bajas_disposicion()
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, responsable_nombre text, ci_activos integer, motivo_historial text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_mantenimiento()
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_activo, codigo_patrimonial, tipo_activo, marca, modelo FROM activo WHERE estado_registro = true ORDER BY codigo_patrimonial;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_panel_activos(p_dias_aviso_garantia text)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, fecha_fin_garantia date, dias_restantes integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.fecha_fin_garantia,
         (a.fecha_fin_garantia - CURRENT_DATE) AS dias_restantes
  FROM activo a
  WHERE a.estado_registro = true AND a.fecha_fin_garantia IS NOT NULL
    AND a.fecha_fin_garantia <= CURRENT_DATE + (p_dias_aviso_garantia || ' days')::interval
  ORDER BY a.fecha_fin_garantia ASC LIMIT 10;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_reconciliacion()
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, estado_activo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo, a.estado_activo
  FROM activo a
  WHERE NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo)
  ORDER BY a.codigo_patrimonial ASC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_listar_reportes_activos()
 RETURNS TABLE(tipo_activo character varying, total integer, costo numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT tipo_activo, COUNT(*)::int AS total, COALESCE(SUM(costo_compra), 0)::numeric AS costo
  FROM activo WHERE estado_registro = true GROUP BY tipo_activo ORDER BY total DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_obtener_activo_actualizar(p_id_activo integer)
 RETURNS SETOF activo
 LANGUAGE sql
 STABLE
AS $function$SELECT id_activo, codigo_patrimonial, numero_serie, tipo_activo, marca, modelo, id_departamento, id_usuario_custodio, estado_activo, fecha_adquisicion, fecha_fin_garantia, costo_compra, usuario_creacion, fecha_creacion, usuario_modificacion, fecha_modificacion, estado_registro, motivo_inactivacion, fecha_inactivacion, usuario_inactivacion, id_modelo, atributos, valor_residual, vida_util_meses FROM activo WHERE id_activo = p_id_activo;$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_obtener_baja_solicitar(p_id_activo integer)
 RETURNS TABLE(estado_activo character varying, codigo_patrimonial character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT estado_activo, codigo_patrimonial FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_obtener_mantenimiento_crear(p_id_activo integer)
 RETURNS TABLE(id_activo integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_activo FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_obtener_movimiento_activo_registrar(p_id_activo integer)
 RETURNS TABLE(id_activo integer, estado_activo character varying, id_usuario_custodio integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_activo, estado_activo, id_usuario_custodio FROM activo WHERE id_activo = p_id_activo AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_obtener_reportes_activos()
 RETURNS TABLE(total integer, en_operacion integer, en_stock integer, en_reparacion integer, en_baja integer, costo_total numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
    COUNT(*)::int AS total,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_OPERACION')::int AS en_operacion,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_STOCK')::int AS en_stock,
    COUNT(*) FILTER (WHERE estado_activo = 'EN_REPARACION')::int AS en_reparacion,
    COUNT(*) FILTER (WHERE estado_activo = 'BAJA')::int AS en_baja,
    COALESCE(SUM(costo_compra), 0)::numeric AS costo_total
  FROM activo WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_reporte_antiguedad()
 RETURNS TABLE(rango text, total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT CASE
           WHEN fecha_adquisicion IS NULL THEN 'Sin dato'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '1 year' THEN 'Menos de 1 año'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '3 years' THEN '1 a 3 años'
           WHEN fecha_adquisicion > CURRENT_DATE - INTERVAL '5 years' THEN '3 a 5 años'
           ELSE 'Más de 5 años'
         END AS rango,
         COUNT(*)::int AS total
  FROM activo WHERE estado_registro = true GROUP BY 1 ORDER BY 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_activo_reporte_garantias()
 RETURNS TABLE(vigentes integer, vencidas integer, sin_dato integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NOT NULL AND fecha_fin_garantia >= CURRENT_DATE)::int AS vigentes,
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NOT NULL AND fecha_fin_garantia < CURRENT_DATE)::int AS vencidas,
    COUNT(*) FILTER (WHERE fecha_fin_garantia IS NULL)::int AS sin_dato
  FROM activo WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_contar_solicitantes(p_correo character varying)
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FROM fn_api_listar_solicitantes(p_correo, NULL, 0);
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_credencial_por_cliente(p_identificador_cliente character varying)
 RETURNS TABLE(id_credencial integer, nombre_grupo character varying, huella_secreto character varying, permisos jsonb, estado boolean, fecha_expiracion timestamp with time zone, ips_permitidas text[], limite_por_minuto integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_credencial, c.nombre_grupo, c.huella_secreto, c.permisos, c.estado,
         c.fecha_expiracion, c.ips_permitidas, c.limite_por_minuto
    FROM api_credenciales_externas c WHERE c.identificador_cliente = p_identificador_cliente;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_detalle_importacion(p_id_bitacora bigint)
 RETURNS TABLE(fila integer, id_externo character varying, dni character varying, nombres character varying, apellidos character varying, correo_personal character varying, telefono character varying, resultado character varying, motivo character varying, id_usuario integer, correo_corporativo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT i.fila, COALESCE(i.id_externo, ''), COALESCE(i.dni, ''), i.nombres, i.apellidos,
         COALESCE(i.correo_personal, ''), COALESCE(i.telefono, ''),
         i.resultado, i.motivo, i.id_usuario, i.correo_corporativo
    FROM api_importacion_usuario i
   WHERE i.id_bitacora = p_id_bitacora
   ORDER BY CASE i.resultado WHEN 'INSERTADO' THEN 1 WHEN 'YA_EXISTE' THEN 2 WHEN 'DUPLICADO_LOTE' THEN 3 ELSE 4 END,
            i.fila;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_fallos_recientes(p_ip character varying, p_cliente character varying, p_minutos integer)
 RETURNS TABLE(por_ip bigint, por_cliente bigint, ultimo timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE l.ip_origen = p_ip),
         COUNT(*) FILTER (WHERE p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente),
         MAX(l.fecha_registro)
    FROM api_bitacora l
   WHERE l.direccion = 'ENTRANTE'
     AND l.codigo_estado = 401
     AND l.fecha_registro > now() - make_interval(mins => p_minutos)
     AND (l.ip_origen = p_ip OR (p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente));
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_listar_bitacora(p_direccion character varying, p_resultado character varying)
 RETURNS TABLE(id_bitacora bigint, direccion character varying, grupo_identificado character varying, metodo character varying, ruta character varying, codigo_estado integer, ip_origen character varying, tiempo_respuesta_ms integer, mensaje_error text, detalle character varying, fecha_registro timestamp with time zone, usuario text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT l.id_bitacora, l.direccion, l.grupo_identificado, l.metodo, l.ruta, l.codigo_estado, l.ip_origen,
         l.tiempo_respuesta_ms, l.mensaje_error, l.detalle, l.fecha_registro,
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno))
    FROM api_bitacora l
    LEFT JOIN usuario u ON u.id_usuario = l.id_usuario
   WHERE (p_direccion IS NULL OR l.direccion = p_direccion)
     AND (p_resultado IS NULL
          OR (p_resultado = 'exito' AND l.codigo_estado < 400)
          OR (p_resultado = 'error' AND l.codigo_estado >= 400))
   ORDER BY l.fecha_registro DESC
   LIMIT 300;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_listar_credenciales()
 RETURNS TABLE(id_credencial integer, nombre_grupo character varying, contacto character varying, identificador_cliente character varying, permisos jsonb, limite_por_minuto integer, estado boolean, fecha_creacion timestamp with time zone, fecha_expiracion timestamp with time zone, fecha_rotacion timestamp with time zone, fecha_revocacion timestamp with time zone, ultimo_acceso timestamp with time zone, total_peticiones integer, ips_permitidas text[], vigente boolean, tokens_activos integer, creado_por text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_credencial, c.nombre_grupo, c.contacto, c.identificador_cliente, c.permisos, c.limite_por_minuto,
         c.estado, c.fecha_creacion, c.fecha_expiracion, c.fecha_rotacion, c.fecha_revocacion,
         c.ultimo_acceso, c.total_peticiones, c.ips_permitidas,
         (c.estado AND (c.fecha_expiracion IS NULL OR c.fecha_expiracion > now())),
         (SELECT COUNT(*)::int FROM api_token_acceso t
           WHERE t.id_credencial = c.id_credencial AND t.revocado = false AND t.fecha_expiracion > now()),
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno))
    FROM api_credenciales_externas c
    LEFT JOIN usuario u ON u.id_usuario = c.id_usuario_creacion
   WHERE c.identificador_cliente IS NOT NULL
   ORDER BY c.estado DESC, c.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_listar_solicitantes(p_correo character varying, p_limite integer, p_desde integer)
 RETURNS TABLE(id_usuario integer, dni character varying, nombres character varying, apellido_paterno character varying, apellido_materno character varying, correo_electronico character varying, celular character varying, departamento character varying, fecha_creacion timestamp without time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno,
         u.correo_electronico, u.celular, d.nombre, u.fecha_creacion
    FROM usuario u
    LEFT JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.estado_registro = true
     AND u.cuenta_bloqueada = false
     -- Los que importamos del Equipo 10 no se les devuelven (evita que "reboten").
     AND COALESCE(u.creado_por_grupo, 'SISTEMA_LOCAL') <> 'EQUIPO10'
     AND EXISTS (SELECT 1 FROM usuario_perfiles up
                  WHERE up.id_usuario = u.id_usuario AND up.id_perfil = 3 AND up.estado_registro = true)
     AND (p_correo IS NULL OR lower(u.correo_electronico) = p_correo)
   ORDER BY u.id_usuario
   LIMIT p_limite OFFSET p_desde;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_obtener_credencial(p_id_credencial integer)
 RETURNS TABLE(id_credencial integer, nombre_grupo character varying, estado boolean, identificador_cliente character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_credencial, c.nombre_grupo, c.estado, c.identificador_cliente
    FROM api_credenciales_externas c
   WHERE c.id_credencial = p_id_credencial AND c.identificador_cliente IS NOT NULL;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_peticiones_ultimo_minuto(p_id_credencial integer)
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FROM api_bitacora l
   WHERE l.id_credencial = p_id_credencial AND l.direccion = 'ENTRANTE'
     AND l.fecha_registro > now() - interval '1 minute';
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_registro_bitacora(p_id_bitacora bigint)
 RETURNS TABLE(id_bitacora bigint, direccion character varying, grupo_identificado character varying, metodo character varying, ruta character varying, codigo_estado integer, ip_origen character varying, tiempo_respuesta_ms integer, mensaje_error text, detalle character varying, fecha_registro timestamp with time zone, usuario text, usuario_correo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT l.id_bitacora, l.direccion, l.grupo_identificado, l.metodo, l.ruta, l.codigo_estado, l.ip_origen,
         l.tiempo_respuesta_ms, l.mensaje_error, l.detalle, l.fecha_registro,
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)), u.correo_electronico
    FROM api_bitacora l
    LEFT JOIN usuario u ON u.id_usuario = l.id_usuario
   WHERE l.id_bitacora = p_id_bitacora;
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_resumen_bitacora_24h()
 RETURNS TABLE(exitosas integer, rechazadas integer, bloqueadas integer, extracciones integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE l.codigo_estado < 400)::int,
         COUNT(*) FILTER (WHERE l.codigo_estado IN (401, 403))::int,
         COUNT(*) FILTER (WHERE l.codigo_estado = 429)::int,
         COUNT(*) FILTER (WHERE l.direccion = 'SALIENTE')::int
    FROM api_bitacora l
   WHERE l.fecha_registro > now() - interval '24 hours';
$function$;

CREATE OR REPLACE FUNCTION public.fn_api_token_vigente(p_huella_token character varying)
 RETURNS TABLE(id_token bigint, id_credencial integer, nombre_grupo character varying, permisos jsonb, ips_permitidas text[], limite_por_minuto integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_token, c.id_credencial, c.nombre_grupo, c.permisos, c.ips_permitidas, c.limite_por_minuto
    FROM api_token_acceso t
    JOIN api_credenciales_externas c ON c.id_credencial = t.id_credencial
   WHERE t.huella_token = p_huella_token
     AND t.revocado = false
     AND t.fecha_expiracion > now()
     AND c.estado = true
     AND (c.fecha_expiracion IS NULL OR c.fecha_expiracion > now());
$function$;

CREATE OR REPLACE FUNCTION public.fn_aprobacion_listar(p_id_usuario integer, p_solo_su_area boolean, p_historial boolean)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text, id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer, id_estado integer, id_usuario_solicitante integer, id_departamento integer, id_departamento_empresa integer, fecha_creacion timestamp with time zone, fecha_limite_sla timestamp with time zone, estado_aprobacion character varying, id_paso_actual integer, solicitante_nombre text, solicitante_correo character varying, categoria_nombre character varying, prioridad_codigo character varying, estado_nombre character varying, estado_color character varying, estado_decision character varying, comentario_decision text, fecha_decision timestamp with time zone, aprobador_nombre text, es_solicitante_propietario boolean, puede_dictaminar boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.descripcion, t.id_tipo_ticket, t.id_categoria, t.id_impacto, t.id_urgencia,
         t.id_prioridad, t.id_estado, t.id_usuario_solicitante, t.id_departamento, t.id_departamento_empresa, t.fecha_creacion,
         t.fecha_limite_sla, ts.estado_aprobacion, ts.id_paso_actual,
         u.nombres || ' ' || u.apellido_paterno AS solicitante_nombre,
         u.correo_electronico AS solicitante_correo,
         c.nombre AS categoria_nombre, p.codigo AS prioridad_codigo, et.nombre AS estado_nombre, et.color AS estado_color,
         ult_ap.estado_decision, ult_ap.comentario AS comentario_decision, ult_ap.fecha_decision, ult_ap.aprobador_nombre,
         (t.id_usuario_solicitante = p_id_usuario) AS es_solicitante_propietario,
         (t.id_usuario_solicitante <> p_id_usuario) AS puede_dictaminar
    FROM ticket t
    INNER JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket
    INNER JOIN usuario u ON u.id_usuario = t.id_usuario_solicitante
    INNER JOIN categoria_ticket c ON c.id_categoria = t.id_categoria
    INNER JOIN prioridad_ticket p ON p.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN LATERAL (
      SELECT ta.estado_decision, ta.comentario, ta.fecha_decision,
             CONCAT(uap.nombres, ' ', uap.apellido_paterno) AS aprobador_nombre
        FROM ticket_aprobacion ta
        LEFT JOIN usuario uap ON uap.id_usuario = ta.id_usuario_aprobador
       WHERE ta.id_ticket = t.id_ticket AND ta.estado_registro = true
       ORDER BY ta.fecha_decision DESC
       LIMIT 1
    ) ult_ap ON true
   WHERE t.estado_registro = true
     AND CASE WHEN p_historial THEN ts.estado_aprobacion IN ('APROBADO', 'RECHAZADO') ELSE ts.estado_aprobacion = 'PENDIENTE_APROBACION' END
     AND (NOT p_solo_su_area
          OR t.id_departamento_empresa = (SELECT ux.id_departamento_empresa FROM usuario ux WHERE ux.id_usuario = p_id_usuario))
   ORDER BY CASE WHEN p_historial THEN COALESCE(ult_ap.fecha_decision, t.fecha_modificacion, t.fecha_creacion) END DESC,
            CASE WHEN NOT p_historial THEN p.nivel END ASC,
            CASE WHEN NOT p_historial THEN t.fecha_creacion END ASC
   LIMIT CASE WHEN p_historial THEN 100 END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_aprobacion_monto_listar()
 RETURNS TABLE(id_aprobacion_monto integer, decision character varying, comentario text, monto numeric, fecha_decision timestamp with time zone, id_licencia integer, nombre_software character varying, fabricante character varying, aprobador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT am.id_aprobacion_monto, am.decision, am.comentario, am.monto, am.fecha_decision,
        ls.id_licencia, ls.nombre_software, ls.fabricante,
        CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
   FROM aprobacion_monto am
   JOIN licencia_software ls ON ls.id_licencia = am.id_referencia
   LEFT JOIN usuario u ON u.id_usuario = am.id_aprobador
  WHERE am.tipo = 'RENOVACION'
  ORDER BY am.fecha_decision DESC
  LIMIT 30;
$function$;

CREATE OR REPLACE FUNCTION public.fn_aprobacion_solicitud(p_id_ticket integer)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_tipo_ticket integer, id_usuario_solicitante integer, id_departamento_empresa integer, id_estado integer, estado_aprobacion character varying, id_paso_actual integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_tipo_ticket, t.id_usuario_solicitante, t.id_departamento_empresa,
         t.id_estado, ts.estado_aprobacion, ts.id_paso_actual
    FROM ticket t
    INNER JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_activos(p_id_area integer)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, estado_activo character varying, fecha_adquisicion date, fecha_fin_garantia date, custodio_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.estado_activo, a.fecha_adquisicion, a.fecha_fin_garantia,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS custodio_nombre
    FROM activo a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario_custodio
   WHERE a.estado_registro = true
     AND a.id_usuario_custodio IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY a.codigo_patrimonial ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_aprobaciones_negocio(p_id_area integer, p_id_usuario integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, justificacion text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, fecha_creacion timestamp with time zone, solicitante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.justificacion,
         c.ventana_inicio, c.ventana_fin, c.fecha_creacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_estado = 2
     AND (c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento_empresa = p_id_area)
            OR c.id_incidente_origen IN (SELECT t.id_ticket FROM ticket t WHERE t.id_departamento_empresa = p_id_area))
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
          WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario AND ca.estado_registro = true)
   ORDER BY c.fecha_creacion ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_cambios(p_id_area integer, p_dias_atras integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, impacto_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 3 THEN 'Aprobado' WHEN 4 THEN 'En Planificación' WHEN 5 THEN 'En Ejecución' ELSE 'Programado' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin, it.nombre AS impacto_nombre
    FROM cambio c
    LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
   WHERE c.estado_registro = true AND c.id_estado IN (3, 4, 5)
     AND c.ventana_fin >= now() - make_interval(days => p_dias_atras)
     AND (c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento_empresa = p_id_area)
            OR c.id_incidente_origen IN (SELECT t.id_ticket FROM ticket t WHERE t.id_departamento_empresa = p_id_area))
   ORDER BY c.ventana_inicio ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_costo_licencias(p_id_area integer)
 RETURNS TABLE(costo_referencial numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(SUM(DISTINCT ls.costo_anual), 0) AS costo_referencial
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
   WHERE la.fecha_devolucion IS NULL AND ls.estado_registro = true
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area);
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_de_usuario(p_id_usuario integer)
 RETURNS TABLE(id_departamento_empresa integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_departamento_empresa, d.nombre
    FROM usuario u
    JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.id_usuario = p_id_usuario AND d.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_historial_decisiones(p_id_usuario integer)
 RETURNS TABLE(id_cambio_aprobacion integer, id_cambio integer, decision character varying, comentario text, fecha_decision timestamp with time zone, codigo_cambio character varying, titulo character varying, tipo_cambio character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ca.id_cambio_aprobacion, ca.id_cambio, ca.decision, ca.comentario, ca.fecha_decision,
         c.codigo_cambio, c.titulo, c.tipo_cambio
    FROM cambio_aprobacion ca
    JOIN cambio c ON c.id_cambio = ca.id_cambio
   WHERE ca.id_usuario_aprobador = p_id_usuario AND ca.estado_registro = true
   ORDER BY ca.fecha_decision DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_indicadores(p_id_area integer)
 RETURNS TABLE(abiertos integer, cerrados integer, aprobaciones_pendientes integer, vencidos integer, csat_promedio numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE NOT (t.id_estado IN (1, 2, 3, 4)))::int AS cerrados,
         COUNT(*) FILTER (WHERE t.estado_aprobacion = 'PENDIENTE_APROBACION')::int AS aprobaciones_pendientes,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM vista_ticket t
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_licencias(p_id_area integer)
 RETURNS TABLE(id_asignacion integer, id_licencia integer, nombre_software character varying, fabricante character varying, tipo_licencia character varying, fecha_vencimiento date, cantidad_adquirida integer, cantidad_en_uso integer, fecha_asignacion date, usuario_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT la.id_asignacion, ls.id_licencia, ls.nombre_software, ls.fabricante, ls.tipo_licencia,
         ls.fecha_vencimiento, ls.cantidad_adquirida, ls.cantidad_en_uso, la.fecha_asignacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
    LEFT JOIN usuario u ON u.id_usuario = la.id_usuario
   WHERE ls.estado_registro = true AND la.fecha_devolucion IS NULL
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY ls.nombre_software ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_resumen(p_id_area integer)
 RETURNS TABLE(total integer, sla_cumplidos integer, evaluados integer, csat_promedio numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.sla_cumplido = true)::int AS sla_cumplidos,
         COUNT(*) FILTER (WHERE t.calificacion_csat IS NOT NULL)::int AS evaluados,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM vista_ticket t
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area;
$function$;

CREATE OR REPLACE FUNCTION public.fn_area_tickets_por_servicio(p_id_area integer)
 RETURNS TABLE(servicio character varying, tickets integer, abiertos integer, vencidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(s.nombre, 'Sin servicio') AS servicio,
         COUNT(*)::int AS tickets,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM ticket t
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area
   GROUP BY s.nombre
   ORDER BY tickets DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_articulo_acceso(p_id_articulo integer, p_id_perfil integer)
 RETURNS TABLE(estado_editorial character varying, id_autor integer, en_audiencia boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.estado_editorial, a.id_autor, (p_id_perfil = ANY (COALESCE(a.audiencia_perfiles, '{}'))) AS en_audiencia
    FROM articulo_conocimiento a WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_articulo_detalle(p_id_articulo integer, p_id_usuario integer)
 RETURNS TABLE(id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text, id_categoria integer, categoria_nombre character varying, id_problema_origen integer, estado_editorial character varying, id_autor integer, autor_nombre text, visitas integer, utilidad_positiva integer, utilidad_negativa integer, fecha_publicacion timestamp with time zone, fecha_creacion timestamp with time zone, mi_voto text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.contenido_markdown, a.id_categoria, cat.nombre AS categoria_nombre,
         a.id_problema_origen, a.estado_editorial, a.id_autor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS autor_nombre,
         a.visitas, a.utilidad_positiva, a.utilidad_negativa, a.fecha_publicacion, a.fecha_creacion,
         (SELECT CASE WHEN f.es_positivo THEN 'POSITIVO' ELSE 'NEGATIVO' END
            FROM articulo_conocimiento_valoracion f
           WHERE f.id_articulo = a.id_articulo AND f.id_usuario = p_id_usuario
           ORDER BY f.fecha DESC LIMIT 1) AS mi_voto
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario u ON u.id_usuario = a.id_autor
   WHERE a.id_articulo = p_id_articulo AND a.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_articulo_listar(p_vista character varying, p_id_usuario integer, p_id_perfil integer, p_id_categoria integer, p_buscar character varying)
 RETURNS TABLE(id_articulo integer, codigo_articulo character varying, titulo character varying, contenido_markdown text, id_categoria integer, categoria_nombre character varying, id_problema_origen integer, estado_editorial character varying, id_autor integer, autor_nombre text, visitas integer, utilidad_positiva integer, utilidad_negativa integer, fecha_publicacion timestamp with time zone, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.contenido_markdown, a.id_categoria, cat.nombre AS categoria_nombre,
         a.id_problema_origen, a.estado_editorial, a.id_autor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS autor_nombre,
         a.visitas, a.utilidad_positiva, a.utilidad_negativa, a.fecha_publicacion, a.fecha_creacion
    FROM articulo_conocimiento a
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = a.id_categoria
    LEFT JOIN usuario u ON u.id_usuario = a.id_autor
   WHERE a.estado_registro = true
     AND CASE p_vista
           WHEN 'mis_articulos' THEN a.id_autor = p_id_usuario
           WHEN 'revisiones' THEN a.estado_editorial = 'EN_REVISION'
           WHEN 'aprobados' THEN a.estado_editorial = 'APROBADO'
           ELSE a.estado_editorial = 'PUBLICADO' AND (p_id_perfil = 1 OR p_id_perfil = ANY (a.audiencia_perfiles))
         END
     AND (p_id_categoria IS NULL OR a.id_categoria = p_id_categoria)
     AND (p_buscar IS NULL OR a.titulo ILIKE p_buscar OR a.contenido_markdown ILIKE p_buscar)
   ORDER BY a.utilidad_positiva DESC, a.visitas DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_articulo_resumen(p_ids integer[])
 RETURNS TABLE(id_articulo integer, codigo_articulo character varying, titulo character varying, estado_editorial character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_articulo, a.codigo_articulo, a.titulo, a.estado_editorial
    FROM articulo_conocimiento a WHERE a.id_articulo = ANY (p_ids) ORDER BY a.id_articulo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_actividad_reciente()
 RETURNS TABLE(id_auditoria integer, tecnico text, modulo character varying, accion character varying, descripcion text, fecha timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_auditoria, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico, a.modulo, a.accion, a.descripcion, a.fecha_creacion AS fecha
    FROM auditoria_sistema a
    JOIN usuario u ON u.id_usuario = a.id_usuario
   ORDER BY a.fecha_creacion DESC LIMIT 20;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_autoaprobaciones(p_limite integer)
 RETURNS TABLE(codigo_ticket character varying, titulo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.codigo_ticket, t.titulo
    FROM ticket_aprobacion ta
    JOIN ticket t ON t.id_ticket = ta.id_ticket
   WHERE ta.estado_registro = true AND ta.estado_decision = 'APROBADO' AND ta.id_usuario_aprobador = t.id_usuario_solicitante
   ORDER BY ta.fecha_decision DESC LIMIT p_limite;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_bajas_sin_motivo(p_limite integer)
 RETURNS TABLE(codigo_patrimonial character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.codigo_patrimonial FROM activo a
   WHERE a.estado_registro = true AND a.estado_activo = 'BAJA' AND (a.motivo_inactivacion IS NULL OR btrim(a.motivo_inactivacion) = '')
   ORDER BY a.fecha_inactivacion DESC NULLS LAST LIMIT p_limite;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_cambios_irregulares(p_limite integer)
 RETURNS TABLE(codigo_cambio character varying, titulo character varying, id_estado integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.codigo_cambio, c.titulo, c.id_estado FROM cambio c
   WHERE c.estado_registro = true AND c.id_estado IN (5, 6)
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.decision = 'APROBADO' AND ca.estado_registro = true)
   ORDER BY c.id_cambio DESC LIMIT p_limite;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_indicadores()
 RETURNS TABLE(eventos_auditoria integer, accesos_fallidos integer, cambios_sin_aprobacion integer, bajas_mes integer, informes_abiertos integer, cmdb_inconsistencias integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (SELECT COUNT(*)::int FROM auditoria_sistema l WHERE l.fecha_creacion >= now() - interval '30 days') AS eventos_auditoria,
         (SELECT COUNT(*)::int FROM registro_acceso la WHERE la.exitoso = false AND la.fecha >= now() - interval '7 days') AS accesos_fallidos,
         (SELECT COUNT(*)::int FROM cambio c WHERE c.estado_registro = true AND c.id_estado IN (5, 6)
     AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca WHERE ca.id_cambio = c.id_cambio AND ca.decision = 'APROBADO' AND ca.estado_registro = true)) AS cambios_sin_aprobacion,
         (SELECT COUNT(*)::int FROM activo a WHERE a.estado_registro = true AND a.estado_activo = 'BAJA'
             AND a.fecha_inactivacion >= date_trunc('month', now())) AS bajas_mes,
         (SELECT COUNT(*)::int FROM informe_auditoria i WHERE i.estado_registro = true AND i.estado <> 'CERRADO') AS informes_abiertos,
         ((SELECT COUNT(*) FROM activo a WHERE a.estado_registro = true
              AND NOT EXISTS (SELECT 1 FROM elemento_configuracion ci WHERE ci.id_activo = a.id_activo AND ci.estado_registro = true))
          + (SELECT COUNT(*) FROM elemento_configuracion ci WHERE ci.estado_registro = true AND ci.id_activo IS NULL)
          + (SELECT COUNT(*) FROM elemento_configuracion ci WHERE ci.estado_registro = true
                AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci)))::int AS cmdb_inconsistencias;
$function$;

CREATE OR REPLACE FUNCTION public.fn_auditoria_listar(p_modulo character varying, p_accion character varying, p_desde timestamp with time zone, p_hasta date, p_buscar character varying)
 RETURNS TABLE(id_auditoria integer, id_usuario integer, usuario_nombre text, usuario_correo character varying, modulo character varying, accion character varying, descripcion text, detalles jsonb, direccion_ip character varying, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_auditoria, a.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre, u.correo_electronico AS usuario_correo,
         a.modulo, a.accion, a.descripcion, a.detalles, a.direccion_ip, a.fecha_creacion
    FROM auditoria_sistema a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
   WHERE (p_modulo IS NULL OR a.modulo = p_modulo)
     AND (p_accion IS NULL OR a.accion = p_accion)
     AND (p_desde IS NULL OR a.fecha_creacion >= p_desde)
     AND (p_hasta IS NULL OR a.fecha_creacion <= p_hasta + interval '1 day')
     AND (p_buscar IS NULL OR a.descripcion ILIKE p_buscar OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_buscar
          OR a.modulo ILIKE p_buscar OR a.accion ILIKE p_buscar)
   ORDER BY a.fecha_creacion DESC LIMIT 200;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ausencia_cruzada(p_id_tecnico integer, p_desde date, p_hasta date, p_id_excluir integer)
 RETURNS TABLE(id_ausencia integer, motivo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_ausencia, a.motivo FROM tecnico_ausencias a
   WHERE a.id_usuario_tecnico = p_id_tecnico AND COALESCE(a.estado_registro, true) = true
     AND a.fecha_desde::date <= p_hasta AND a.fecha_hasta::date >= p_desde
     AND (p_id_excluir IS NULL OR a.id_ausencia <> p_id_excluir)
   LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ausencia_fila(p_id_ausencia integer)
 RETURNS SETOF tecnico_ausencias
 LANGUAGE sql
 STABLE
AS $function$SELECT a.id_ausencia, a.id_usuario_tecnico, a.fecha_desde, a.fecha_hasta, a.motivo, a.registrado_por, a.fecha_registro, a.estado_registro, a.id_usuario_reemplazo FROM tecnico_ausencias a WHERE a.id_ausencia = p_id_ausencia AND COALESCE(a.estado_registro, true) = true;$function$;

CREATE OR REPLACE FUNCTION public.fn_ausencia_listar(p_id_supervisor integer)
 RETURNS TABLE(id_ausencia integer, id_usuario_tecnico integer, fecha_desde timestamp with time zone, fecha_hasta timestamp with time zone, motivo character varying, registrado_por integer, fecha_registro timestamp with time zone, estado_registro boolean, id_usuario_reemplazo integer, tecnico_nombre text, reemplazo_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_ausencia, a.id_usuario_tecnico, a.fecha_desde, a.fecha_hasta, a.motivo, a.registrado_por,
         a.fecha_registro, a.estado_registro, a.id_usuario_reemplazo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_nombre,
         CASE WHEN ur.id_usuario IS NULL THEN NULL ELSE CONCAT(ur.nombres, ' ', ur.apellido_paterno) END AS reemplazo_nombre
    FROM tecnico_ausencias a
    JOIN usuario u ON u.id_usuario = a.id_usuario_tecnico
    LEFT JOIN usuario ur ON ur.id_usuario = a.id_usuario_reemplazo
   WHERE COALESCE(a.estado_registro, true) = true
     AND (p_id_supervisor IS NULL OR a.id_usuario_tecnico IN (SELECT td.id_usuario FROM tecnico_detalle td
            INNER JOIN departamento_ti d ON d.id_departamento = td.id_departamento
            WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true AND td.estado_registro = true))
   ORDER BY a.fecha_desde DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cab_reunion_listar()
 RETURNS TABLE(id_reunion integer, titulo character varying, fecha_reunion timestamp with time zone, tipo character varying, estado character varying, agenda jsonb, acta text, fecha_creacion timestamp with time zone, convocante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT r.id_reunion, r.titulo, r.fecha_reunion, r.tipo, r.estado, r.agenda, r.acta, r.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS convocante_nombre
  FROM cab_reunion r
  LEFT JOIN usuario u ON u.id_usuario = r.id_convocante
  WHERE r.estado_registro = true
  ORDER BY r.fecha_reunion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cab_reunion_obtener_panel_aprobador()
 RETURNS TABLE(id_reunion integer, titulo character varying, fecha_reunion timestamp with time zone, tipo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_reunion, titulo, fecha_reunion, tipo FROM cab_reunion
  WHERE estado_registro = true AND estado = 'PROGRAMADA' AND fecha_reunion >= now()
  ORDER BY fecha_reunion ASC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cab_reunion_obtener_reunion_actualizar(p_id_reunion integer)
 RETURNS TABLE(id_reunion integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_reunion FROM cab_reunion WHERE id_reunion = p_id_reunion AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_calcular_prioridad_itil(p_impacto integer, p_urgencia integer)
 RETURNS character varying
 LANGUAGE plpgsql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_aprobacion_conteo_cab(p_id_cambio integer)
 RETURNS TABLE(aprobados integer, rechazados integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE ca.decision = 'APROBADO')::int AS aprobados,
        COUNT(*) FILTER (WHERE ca.decision = 'RECHAZADO')::int AS rechazados
   FROM cambio_aprobacion ca
  WHERE ca.id_cambio = p_id_cambio AND ca.estado_registro = true AND EXISTS (SELECT 1 FROM usuario_perfiles upv
                                 WHERE upv.id_usuario = ca.id_usuario_aprobador
                                   AND upv.id_perfil = 7 AND upv.estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_aprobacion_listar_autorizaciones()
 RETURNS TABLE(id_cambio integer, decision character varying, comentario text, fecha_decision timestamp with time zone, aprobador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ca.id_cambio, ca.decision, ca.comentario, ca.fecha_decision,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
  FROM cambio_aprobacion ca
  LEFT JOIN usuario u ON u.id_usuario = ca.id_usuario_aprobador
  WHERE ca.estado_registro = true
  ORDER BY ca.fecha_decision DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_aprobacion_listar_detalle_cambio(p_id_cambio integer)
 RETURNS TABLE(id_cambio_aprobacion integer, id_cambio integer, id_usuario_aprobador integer, aprobador_nombre text, decision character varying, comentario text, fecha_decision timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_aprobacion_listar_panel_aprobador(p_id_usuario_aprobador integer)
 RETURNS TABLE(id_cambio_aprobacion integer, decision character varying, fecha_decision timestamp with time zone, codigo_cambio character varying, titulo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ca.id_cambio_aprobacion, ca.decision, ca.fecha_decision,
         c.codigo_cambio, c.titulo
  FROM cambio_aprobacion ca
  JOIN cambio c ON c.id_cambio = ca.id_cambio
  WHERE ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true
  ORDER BY ca.fecha_decision DESC LIMIT 5;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_aprobacion_obtener_voto_cab_registrar(p_id_cambio integer, p_id_usuario_aprobador integer)
 RETURNS TABLE(id_cambio_aprobacion integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_cambio_aprobacion FROM cambio_aprobacion WHERE id_cambio = p_id_cambio AND id_usuario_aprobador = p_id_usuario_aprobador AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_catalogo_elemento_con_padre()
 RETURNS TABLE(id_elemento integer, catalogo character varying, id_padre integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, atributos jsonb, cantidad_usos integer, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, padre_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_elemento, c.catalogo, c.id_padre, c.codigo, c.nombre, c.descripcion, c.color, c.orden, c.activo,
       c.es_sistema, c.atributos, c.cantidad_usos, c.usuario_creacion, c.fecha_creacion,
       c.usuario_modificacion, c.fecha_modificacion, p.nombre as padre_nombre
  FROM cambio_catalogo_elemento c
  LEFT JOIN cambio_catalogo_elemento p ON p.id_elemento = c.id_padre
  ORDER BY c.catalogo, c.orden, c.id_elemento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_catalogo_elemento_listar_catalogos_cambio(p_catalogo text)
 RETURNS TABLE(id_elemento integer, catalogo character varying, id_padre integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, atributos jsonb, cantidad_usos integer, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, padre_nombre character varying, creador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_elemento, c.catalogo, c.id_padre, c.codigo, c.nombre, c.descripcion, c.color, c.orden, c.activo,
     c.es_sistema, c.atributos, c.cantidad_usos, c.usuario_creacion, c.fecha_creacion,
     c.usuario_modificacion, c.fecha_modificacion, p.nombre as padre_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM cambio_catalogo_elemento c
  LEFT JOIN cambio_catalogo_elemento p ON p.id_elemento = c.id_padre
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.catalogo = p_catalogo
  ORDER BY c.orden, c.id_elemento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear(p_id_elemento integer)
 RETURNS SETOF cambio_catalogo_elemento
 LANGUAGE sql
 STABLE
AS $function$SELECT id_elemento, catalogo, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema, atributos, cantidad_usos, usuario_creacion, fecha_creacion, usuario_modificacion, fecha_modificacion FROM cambio_catalogo_elemento WHERE id_elemento = p_id_elemento;$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar(p_id_padre integer)
 RETURNS TABLE(id_elemento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_elemento FROM cambio_catalogo_elemento WHERE id_padre = p_id_padre LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_catalogo_elemento_por_codigo(p_catalogo text, p_codigo text)
 RETURNS TABLE(id_elemento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_elemento FROM cambio_catalogo_elemento WHERE catalogo = p_catalogo AND codigo = p_codigo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_cambio_crear(p_year numeric)
 RETURNS TABLE(c bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as c FROM cambio WHERE EXTRACT(YEAR FROM fecha_creacion) = p_year;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_colisiones()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio a
  JOIN cambio b ON a.id_cambio < b.id_cambio
  WHERE a.estado_registro = true AND b.estado_registro = true
    AND a.id_estado IN (3, 4, 5) AND b.id_estado IN (3, 4, 5)
    AND a.ventana_inicio IS NOT NULL AND a.ventana_fin IS NOT NULL
    AND b.ventana_inicio IS NOT NULL AND b.ventana_fin IS NOT NULL
    AND a.ventana_inicio < b.ventana_fin AND b.ventana_inicio < a.ventana_fin;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_configuracion_flujo_evaluacion()
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as total FROM cambio
  WHERE estado_registro = true AND (id_estado IS NULL OR id_estado NOT IN (10, 11, 12));
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_configuracion_formulario_publicar()
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as total FROM cambio
  WHERE id_estado NOT IN (10, 11, 12) -- No estados finales: Cerrado, Rechazado, Cancelado;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_emergencias()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND tipo_cambio = 'EMERGENCIA' AND id_estado NOT IN (6, 7, 8);
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_en_cab()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio WHERE estado_registro = true AND id_estado = 2;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_hoy()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND id_estado IN (4, 5) AND ventana_inicio::date = CURRENT_DATE;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_panel_aprobador(p_id_usuario_aprobador integer)
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio c
  WHERE c.estado_registro = true AND c.id_estado = 2
    AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
                    WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_panel_gestion()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio WHERE estado_registro = true AND id_estado = 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_por_votar_proximos(p_id_usuario_aprobador integer)
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio c
  WHERE c.estado_registro = true AND c.id_estado = 2
    AND c.ventana_inicio <= now() + interval '48 hours'
    AND NOT EXISTS (SELECT 1 FROM cambio_aprobacion ca
                    WHERE ca.id_cambio = c.id_cambio AND ca.id_usuario_aprobador = p_id_usuario_aprobador AND ca.estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_contar_sin_pir(p_plazo_pir_dias text)
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cambio
  WHERE estado_registro = true AND id_estado IN (6, 7) AND resultado_pir IS NULL
    AND COALESCE(fecha_modificacion, fecha_creacion) < now() - (p_plazo_pir_dias || ' days')::interval;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_es_del_supervisor(p_id_cambio integer, p_id_supervisor integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM cambio c
    JOIN usuario u ON u.id_usuario = c.id_usuario_solicitante
    JOIN departamento_ti d ON d.id_departamento = u.id_departamento
    WHERE c.id_cambio = p_id_cambio AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true
  ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_existe_aprobacion_negocio_resolver(p_id_cambio integer, p_id_departamento_empresa integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
         SELECT 1 FROM cambio c
         WHERE c.id_cambio = p_id_cambio AND c.estado_registro = true AND (
    c.id_usuario_solicitante IN (SELECT id_usuario FROM usuario WHERE id_departamento_empresa = p_id_departamento_empresa)
    OR c.id_incidente_origen IN (SELECT id_ticket FROM ticket WHERE id_departamento_empresa = p_id_departamento_empresa)
  )
       ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_existe_detalle_cambio(p_id_usuario integer, p_id_cambio integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM cambio c
      JOIN usuario ug ON ug.id_usuario = p_id_usuario AND ug.id_departamento_empresa IS NOT NULL
     WHERE c.id_cambio = p_id_cambio
       AND (c.id_usuario_solicitante IN (SELECT id_usuario FROM usuario WHERE id_departamento_empresa = ug.id_departamento_empresa)
            OR c.id_incidente_origen IN (SELECT id_ticket FROM ticket WHERE id_departamento_empresa = ug.id_departamento_empresa))
  ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_existe_emergencia_resolver(p_id_cambio integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM ecab_decision WHERE id_cambio = p_id_cambio AND estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_existe_proponer_modelo(p_codigo text)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM cambio_modelo_estandar WHERE codigo = p_codigo) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_autorizaciones()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, estado_nombre text, fecha_creacion timestamp with time zone, fecha_modificacion timestamp with time zone, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, impacto_nombre character varying, dias_pendiente numeric, aprobados integer, rechazados integer, observados integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_cambios(p_estados integer[], p_sin_asignar boolean, p_solo_propios boolean, p_id_usuario integer, p_solo_su_area boolean, p_solo_sus_departamentos boolean, p_tipo_cambio character varying, p_id_estado integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, id_impacto integer, impacto_nombre character varying, id_urgencia integer, urgencia_nombre character varying, id_prioridad integer, prioridad_nombre character varying, id_estado integer, estado_nombre text, justificacion text, plan_implementacion text, plan_reversion text, plan_pruebas text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, id_ci_afectado integer, codigo_ci character varying, ci_nombre character varying, id_problema_origen integer, codigo_problema character varying, id_incidente_origen integer, incidente_codigo character varying, id_solicitud_origen integer, solicitud_codigo character varying, solicitud_titulo character varying, id_usuario_solicitante integer, solicitante_nombre text, solicitante_email character varying, id_usuario_responsable integer, responsable_nombre text, resultado_pir text, incidentes_inducidos integer, campos_adicionales jsonb, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_cambios_para_agenda()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, impacto_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.ventana_inicio, c.ventana_fin,
         it.nombre AS impacto_nombre
  FROM cambio c
  LEFT JOIN impacto_ticket it ON it.id_impacto = c.id_impacto
  WHERE c.estado_registro = true AND c.id_estado IN (2, 3)
  ORDER BY c.ventana_inicio ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_cambios_pendientes(p_id_usuario_solicitante integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, estado_nombre text, justificacion text, plan_implementacion text, plan_reversion text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, fecha_creacion timestamp with time zone, impacto_nombre character varying, impacto_nivel smallint, prioridad_nombre character varying, prioridad_nivel smallint, ci_codigo character varying, ci_nombre character varying, solicitante_nombre text, es_excepcion boolean)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_cambios_sin_asignar()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, id_estado integer, fecha_creacion timestamp with time zone, impacto_nombre character varying, prioridad_nombre character varying, solicitante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_datos_equipo_trabajo(p_id_usuario_responsable integer, p_id_departamento integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, id_estado integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, plan_implementacion text, plan_reversion text, codigo_ci character varying, nombre_ci character varying, solicitante text, responsable text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_ejecucion()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, ventana_excedida boolean, responsable_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_emergencias()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, justificacion text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, fecha_creacion timestamp with time zone, impacto_nombre character varying, solicitante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_evaluacion()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, estado_nombre text, justificacion text, fecha_creacion timestamp with time zone, impacto_nombre character varying, impacto_nivel smallint, prioridad_nombre character varying, prioridad_nivel smallint, codigo_ci character varying, ci_nombre character varying, solicitante_nombre text, evaluador_nombre text, votos integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_historial_decisiones(p_id_usuario_aprobador integer)
 RETURNS TABLE(tipo text, referencia character varying, codigo_cambio character varying, id_cambio integer, tipo_cambio character varying, titulo character varying, decision character varying, comentario text, fecha_decision timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_impacto_analizar(p_id_ci_afectado integer[])
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, id_ci_afectado integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.id_ci_afectado, c.fecha_creacion
  FROM cambio c
  WHERE c.estado_registro = true AND c.id_ci_afectado = ANY(p_id_ci_afectado::int[])
  ORDER BY c.fecha_creacion DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_panel_gestion()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, tipo_cambio character varying, responsable_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_pir()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, estado_nombre text, resultado_pir text, incidentes_inducidos integer, fecha_modificacion timestamp with time zone, fecha_creacion timestamp with time zone, dias_desde_cierre numeric, responsable_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_programacion()
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, fecha_creacion timestamp with time zone, codigo_ci character varying, ci_nombre character varying, responsable_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_programacion_validar(p_id_cambio integer, p_ventana_inicio timestamp with time zone, p_inicio timestamp with time zone)
 RETURNS TABLE(codigo_cambio character varying, titulo character varying, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, mismo_ci boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.codigo_cambio, c.titulo, c.ventana_inicio, c.ventana_fin,
         (c.id_ci_afectado IS NOT NULL AND c.id_ci_afectado = x.id_ci_afectado) AS mismo_ci
  FROM cambio c
  JOIN cambio x ON x.id_cambio = p_id_cambio
  WHERE c.id_cambio <> p_id_cambio AND c.estado_registro = true AND c.id_estado IN (3, 4, 5)
    AND c.ventana_inicio IS NOT NULL AND c.ventana_fin IS NOT NULL
    AND c.ventana_inicio < p_ventana_inicio AND p_inicio < c.ventana_fin;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_reportes_cambios()
 RETURNS TABLE(tipo_cambio character varying, total integer, exitosos integer, fallidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT tipo_cambio, COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE id_estado = 6)::int AS exitosos,
         COUNT(*) FILTER (WHERE id_estado = 7)::int AS fallidos
  FROM cambio WHERE estado_registro = true
  GROUP BY tipo_cambio ORDER BY total DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_listar_todos_los_equipos_trabajo()
 RETURNS TABLE(id_departamento integer, total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_departamento, COUNT(c.id_cambio)::int AS total
  FROM cambio c
  JOIN usuario u ON u.id_usuario = c.id_usuario_responsable
  WHERE c.estado_registro = true AND c.id_estado IN (2, 3, 4)
  GROUP BY u.id_departamento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_listar_modelos()
 RETURNS TABLE(id_modelo integer, codigo character varying, nombre character varying, descripcion text, estado character varying, version_modelo integer, riesgo_fijo character varying, autorizacion_automatica boolean, veces_usado integer, veces_exitoso integer, veces_fallido integer, umbral_tasa_fallo_pct numeric, umbral_fallos_consecutivos integer, ultimo_uso timestamp with time zone, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_modelo, codigo, nombre, descripcion, estado, version_modelo,
         riesgo_fijo, autorizacion_automatica, veces_usado, veces_exitoso, veces_fallido,
         umbral_tasa_fallo_pct, umbral_fallos_consecutivos, ultimo_uso, fecha_creacion
  FROM cambio_modelo_estandar
  ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_listar_modelos_estandar(p_solo_aprobados boolean, p_estado character varying, p_categoria_id integer, p_nombre character varying)
 RETURNS TABLE(id_modelo integer, codigo character varying, nombre character varying, descripcion text, categoria_id integer, estado character varying, version_modelo integer, propietario_id integer, vigencia_desde date, vigencia_hasta date, servicios_aplicables jsonb, clases_ci_aplicables jsonb, entornos_permitidos jsonb, riesgo_fijo character varying, autorizacion_automatica boolean, etapa_minima_id character varying, lista_elegibilidad jsonb, contenido_prellenado jsonb, campos_bloqueados jsonb, ventanas_permitidas jsonb, anticipacion_horas integer, limite_frecuencia_ci integer, paquete_tareas jsonb, lista_verificacion jsonb, control_calidad_activo boolean, umbral_tasa_fallo_pct numeric, umbral_fallos_consecutivos integer, dias_observacion_calidad integer, revision_periodica_meses integer, fecha_ultima_revision timestamp with time zone, veces_usado integer, veces_exitoso integer, veces_fallido integer, incidentes_asociados integer, ultimo_uso timestamp with time zone, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, categoria_nombre character varying, propietario_nombre text, creador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_obtener_cambio_crear(p_id_modelo integer)
 RETURNS SETOF cambio_modelo_estandar
 LANGUAGE sql
 STABLE
AS $function$SELECT id_modelo, codigo, nombre, descripcion, categoria_id, estado, version_modelo, propietario_id, vigencia_desde, vigencia_hasta, servicios_aplicables, clases_ci_aplicables, entornos_permitidos, riesgo_fijo, autorizacion_automatica, etapa_minima_id, lista_elegibilidad, contenido_prellenado, campos_bloqueados, ventanas_permitidas, anticipacion_horas, limite_frecuencia_ci, paquete_tareas, lista_verificacion, control_calidad_activo, umbral_tasa_fallo_pct, umbral_fallos_consecutivos, dias_observacion_calidad, revision_periodica_meses, fecha_ultima_revision, veces_usado, veces_exitoso, veces_fallido, incidentes_asociados, ultimo_uso, usuario_creacion, fecha_creacion, usuario_modificacion, fecha_modificacion FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_obtener_modelo_estandar_crear(p_codigo text)
 RETURNS TABLE(id_modelo integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_modelo FROM cambio_modelo_estandar WHERE codigo = p_codigo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar(p_id_modelo integer)
 RETURNS TABLE(id_modelo integer, veces_usado integer, codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_modelo, veces_usado, codigo FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_modelo_estandar_obtener_modelos_estandar(p_id_modelo integer)
 RETURNS TABLE(id_modelo integer, codigo character varying, nombre character varying, descripcion text, categoria_id integer, estado character varying, version_modelo integer, propietario_id integer, vigencia_desde date, vigencia_hasta date, servicios_aplicables jsonb, clases_ci_aplicables jsonb, entornos_permitidos jsonb, riesgo_fijo character varying, autorizacion_automatica boolean, etapa_minima_id character varying, lista_elegibilidad jsonb, contenido_prellenado jsonb, campos_bloqueados jsonb, ventanas_permitidas jsonb, anticipacion_horas integer, limite_frecuencia_ci integer, paquete_tareas jsonb, lista_verificacion jsonb, control_calidad_activo boolean, umbral_tasa_fallo_pct numeric, umbral_fallos_consecutivos integer, dias_observacion_calidad integer, revision_periodica_meses integer, fecha_ultima_revision timestamp with time zone, veces_usado integer, veces_exitoso integer, veces_fallido integer, incidentes_asociados integer, ultimo_uso timestamp with time zone, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, categoria_nombre character varying, propietario_nombre text, creador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_cambio_actualizar(p_id_cambio integer)
 RETURNS TABLE(id_cambio integer, id_usuario_solicitante integer, id_usuario_responsable integer, id_estado integer, codigo_cambio character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_cambio, id_usuario_solicitante, id_usuario_responsable, id_estado, codigo_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_cambio_crear(p_id_ci_afectado integer, p_ventana_inicio timestamp with time zone, p_ventana_fin timestamp with time zone)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo
  FROM cambio c
  WHERE c.estado_registro = true
    AND c.id_ci_afectado = p_id_ci_afectado
    AND c.id_estado IN (3, 4, 5)
    AND c.ventana_inicio < p_ventana_fin
    AND c.ventana_fin > p_ventana_inicio
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_datos_equipo_trabajo(p_id_usuario_responsable integer, p_id_departamento integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, id_estado integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, plan_implementacion text, plan_reversion text, codigo_ci character varying, nombre_ci character varying, solicitante text, responsable text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_detalle_cambio(p_id_cambio integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, descripcion text, tipo_cambio character varying, id_impacto integer, impacto_nombre character varying, id_urgencia integer, urgencia_nombre character varying, id_prioridad integer, prioridad_nombre character varying, id_estado integer, estado_nombre text, justificacion text, plan_implementacion text, plan_reversion text, plan_pruebas text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, id_ci_afectado integer, codigo_ci character varying, ci_nombre character varying, id_problema_origen integer, codigo_problema character varying, id_incidente_origen integer, incidente_codigo character varying, id_solicitud_origen integer, solicitud_codigo character varying, solicitud_titulo character varying, id_usuario_solicitante integer, solicitante_nombre text, solicitante_email character varying, id_usuario_responsable integer, responsable_nombre text, resultado_pir text, incidentes_inducidos integer, campos_adicionales jsonb, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_emergencia_resolver(p_id_cambio integer)
 RETURNS TABLE(id_estado integer, tipo_cambio character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_estado, tipo_cambio FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_evaluador_asignar(p_id_cambio integer)
 RETURNS TABLE(id_estado integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_estado FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_extender_ventana(p_id_cambio integer)
 RETURNS TABLE(codigo_cambio character varying, id_estado integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT codigo_cambio, id_estado FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_reportes_cambios()
 RETURNS TABLE(total integer, exitosos integer, fallidos integer, emergencias integer, incidentes_inducidos integer, horas_ciclo_promedio numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
    COUNT(*)::int AS total,
    COUNT(*) FILTER (WHERE id_estado = 6)::int AS exitosos,
    COUNT(*) FILTER (WHERE id_estado = 7)::int AS fallidos,
    COUNT(*) FILTER (WHERE tipo_cambio = 'EMERGENCIA')::int AS emergencias,
    COALESCE(SUM(incidentes_inducidos), 0)::int AS incidentes_inducidos,
    ROUND(AVG(EXTRACT(EPOCH FROM (COALESCE(fecha_modificacion, fecha_creacion) - fecha_creacion)) / 3600)::numeric, 1) AS horas_ciclo_promedio
  FROM cambio WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_obtener_voto_cab_registrar(p_id_cambio integer)
 RETURNS TABLE(id_estado integer, id_usuario_solicitante integer, id_usuario_responsable integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_estado, id_usuario_solicitante, id_usuario_responsable FROM cambio WHERE id_cambio = p_id_cambio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cambio_reporte_ventanas()
 RETURNS TABLE(cerrados_con_ventana integer, dentro_de_ventana integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
    COUNT(*) FILTER (WHERE id_estado = 6 AND ventana_inicio IS NOT NULL AND ventana_fin IS NOT NULL)::int AS cerrados_con_ventana,
    COUNT(*) FILTER (WHERE id_estado = 6 AND ventana_inicio IS NOT NULL AND ventana_fin IS NOT NULL
                           AND COALESCE(fecha_modificacion, fecha_creacion) <= ventana_fin)::int AS dentro_de_ventana
  FROM cambio WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campana_inventario_contar()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM campana_inventario WHERE estado_registro = true AND estado = 'ABIERTA';
$function$;

CREATE OR REPLACE FUNCTION public.fn_campana_inventario_listar_panel_activos()
 RETURNS TABLE(id_campana integer, codigo character varying, nombre character varying, alcance character varying, fecha_fin date, estado character varying, items integer, verificados integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_campana, c.codigo, c.nombre, c.alcance, c.fecha_fin, c.estado,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true) AS items,
         (SELECT COUNT(*)::int FROM campana_inventario_elemento i WHERE i.id_campana = c.id_campana AND i.estado_registro = true AND i.estado_verificacion <> 'PENDIENTE') AS verificados
  FROM campana_inventario c
  WHERE c.estado_registro = true AND c.estado = 'ABIERTA'
  ORDER BY c.fecha_fin ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_contar(p_entidad text)
 RETURNS TABLE(total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int as total FROM campo_personalizado WHERE entidad = p_entidad;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_listar_campos_personalizados(p_entidad text)
 RETURNS TABLE(id_campo integer, entidad character varying, codigo character varying, etiqueta character varying, descripcion text, tipo character varying, activo boolean, propiedades jsonb, formularios_visibles jsonb, pestana_vista character varying, seccion character varying, obligatorio character varying, reglas_condicionales jsonb, orden integer, veces_usado integer, usuario_creacion integer, fecha_creacion timestamp with time zone, creador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_campo, c.entidad, c.codigo, c.etiqueta, c.descripcion, c.tipo, c.activo, c.propiedades,
      c.formularios_visibles, c.pestana_vista, c.seccion, c.obligatorio, c.reglas_condicionales, c.orden,
      c.veces_usado, c.usuario_creacion, c.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM campo_personalizado c
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.entidad = p_entidad
  ORDER BY c.orden, c.id_campo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_listar_campos_personalizados_cambio()
 RETURNS TABLE(id_campo integer, entidad character varying, codigo character varying, etiqueta character varying, descripcion text, tipo character varying, activo boolean, propiedades jsonb, formularios_visibles jsonb, pestana_vista character varying, seccion character varying, obligatorio character varying, reglas_condicionales jsonb, orden integer, veces_usado integer, usuario_creacion integer, fecha_creacion timestamp with time zone, creador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_campo, c.entidad, c.codigo, c.etiqueta, c.descripcion, c.tipo, c.activo, c.propiedades,
      c.formularios_visibles, c.pestana_vista, c.seccion, c.obligatorio, c.reglas_condicionales, c.orden,
      c.veces_usado, c.usuario_creacion, c.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as creador_nombre
  FROM campo_personalizado c
  LEFT JOIN usuario u ON u.id_usuario = c.usuario_creacion
  WHERE c.entidad = 'cambio'
  ORDER BY c.orden, c.id_campo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_obtener_campo_personalizado(p_id_campo integer)
 RETURNS SETOF campo_personalizado
 LANGUAGE sql
 STABLE
AS $function$SELECT id_campo, entidad, codigo, etiqueta, descripcion, tipo, activo, propiedades, formularios_visibles, pestana_vista, seccion, obligatorio, reglas_condicionales, orden, veces_usado, usuario_creacion, fecha_creacion FROM campo_personalizado WHERE id_campo = p_id_campo;$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_obtener_campo_personalizado_crear(p_entidad text, p_codigo text)
 RETURNS TABLE(id_campo integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_campo FROM campo_personalizado WHERE entidad = p_entidad AND codigo = p_codigo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_campo_personalizado_obtener_campo_personalizado_eliminar(p_id_campo integer)
 RETURNS TABLE(veces_usado integer, codigo character varying, etiqueta character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT veces_usado, codigo, etiqueta FROM campo_personalizado WHERE id_campo = p_id_campo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_activa(p_id_categoria integer)
 RETURNS TABLE(id_tipo_ticket integer, codigo_corto character varying, sla_predeterminado_respuesta integer, sla_predeterminado_resolucion integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_tipo_ticket, c.codigo_corto, c.sla_predeterminado_respuesta, c.sla_predeterminado_resolucion
    FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_articulos_activos(p_id_categoria integer)
 RETURNS TABLE(total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS total FROM articulo_conocimiento a WHERE a.id_categoria = p_id_categoria AND a.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_conocimiento_listar()
 RETURNS TABLE(id_categoria integer, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, nombre character varying, descripcion character varying, codigo_corto character varying, sla_predeterminado_respuesta integer, sla_predeterminado_resolucion integer, estado_registro boolean, id_padre integer, total_servicios integer, servicios_activos integer, total_articulos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_categoria, c.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo, c.nombre, c.descripcion, c.codigo_corto,
         c.sla_predeterminado_respuesta, c.sla_predeterminado_resolucion, c.estado_registro, c.id_padre,
         COUNT(DISTINCT s.id_servicio)::int AS total_servicios,
         COUNT(DISTINCT s.id_servicio) FILTER (WHERE s.estado_registro = true)::int AS servicios_activos,
         COUNT(DISTINCT a.id_articulo) FILTER (WHERE a.estado_registro = true)::int AS total_articulos
    FROM categoria_ticket c
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = c.id_tipo_ticket
    LEFT JOIN servicio_catalogo s ON s.id_categoria = c.id_categoria
    LEFT JOIN articulo_conocimiento a ON a.id_categoria = c.id_categoria AND a.estado_registro = true
   GROUP BY c.id_categoria, tt.nombre, tt.codigo
   ORDER BY c.nombre ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_dependencias(p_id_categoria integer)
 RETURNS TABLE(servicios integer, tickets integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (SELECT COUNT(*)::int FROM servicio_catalogo s WHERE s.id_categoria = p_id_categoria) AS servicios,
         (SELECT COUNT(*)::int FROM ticket t WHERE t.id_categoria = p_id_categoria) AS tickets;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_fila(p_id_categoria integer)
 RETURNS SETOF categoria_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT c.id_categoria, c.id_tipo_ticket, c.nombre, c.descripcion, c.estado_registro, c.id_padre, c.codigo_corto, c.sla_predeterminado_respuesta, c.sla_predeterminado_resolucion FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria;$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_por_codigo(p_id_tipo integer, p_codigo character varying, p_id_excluir integer)
 RETURNS TABLE(id_categoria integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND c.codigo_corto = p_codigo AND c.id_categoria <> p_id_excluir;
$function$;

CREATE OR REPLACE FUNCTION public.fn_categoria_por_nombre(p_id_tipo integer, p_nombre character varying, p_id_excluir integer)
 RETURNS TABLE(id_categoria integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND LOWER(c.nombre) = LOWER(p_nombre) AND c.id_categoria <> p_id_excluir;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ci_relacion_listar_cmdb()
 RETURNS TABLE(id_ci_padre integer, padre_codigo character varying, padre_nombre character varying, id_ci_hijo integer, hijo_codigo character varying, hijo_nombre character varying, tipo_relacion character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_ci_relacion_listar_topologia(p_id_ci_padre integer, p_nivel integer)
 RETURNS TABLE(id_ci_padre integer, id_ci_hijo integer, tipo_relacion character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_actualizacion_listar_historial_ci(p_id_ci integer)
 RETURNS TABLE(id_actualizacion integer, tipo_operacion character varying, detalle text, estado character varying, fecha_creacion timestamp with time zone, fecha_aplicacion timestamp with time zone, codigo_cambio character varying, cambio_titulo character varying, usuario text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_afectados(p_id_ci_padre integer)
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, ambiente character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_inexactitud_contar()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM cmdb_inexactitud WHERE estado_registro = true AND estado <> 'RESUELTA';
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_inexactitud_listar_historial_ci(p_id_ci integer)
 RETURNS TABLE(id_inexactitud integer, descripcion text, estado character varying, fecha_creacion timestamp with time zone, fecha_resolucion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT i.id_inexactitud, i.descripcion, i.estado, i.fecha_creacion, i.fecha_resolucion
  FROM cmdb_inexactitud i
  WHERE i.id_ci = p_id_ci AND i.estado_registro = true
  ORDER BY i.fecha_creacion DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_linea_base_listar_historial_ci(p_id_ci integer)
 RETURNS TABLE(id_linea_base integer, nombre character varying, descripcion text, total_elementos integer, fecha_creacion timestamp with time zone, usuario text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT lb.id_linea_base, lb.nombre, lb.descripcion, lb.total_elementos, lb.fecha_creacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS usuario
  FROM cmdb_linea_base lb
  LEFT JOIN usuario us ON us.id_usuario = lb.id_usuario_creacion
  WHERE lb.id_ci = p_id_ci AND lb.estado_registro = true
  ORDER BY lb.fecha_creacion DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_listar_topologia(p_id_ci_padre integer, p_nivel integer)
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, ambiente character varying, criticidad character varying, es_raiz boolean, nivel_desc integer, nivel_asc integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_obtener()
 RETURNS TABLE(total_ci integer, total_activos integer, total_relaciones integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
  (SELECT COUNT(*) FROM elemento_configuracion WHERE estado_registro = true)::int AS total_ci,
  (SELECT COUNT(*) FROM activo)::int AS total_activos,
  (SELECT COUNT(*) FROM ci_relacion)::int AS total_relaciones;
$function$;

CREATE OR REPLACE FUNCTION public.fn_cmdb_origenes(p_id_ci_hijo integer)
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, ambiente character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_archivo(p_id_comprobante integer, p_tipo character varying)
 RETURNS TABLE(nombre character varying, tipo_contenido character varying, huella_sha256 character, contenido bytea)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT f.nombre, f.tipo_contenido, f.huella_sha256, f.contenido
    FROM comprobante_proveedor_archivo f WHERE f.id_comprobante = p_id_comprobante AND f.tipo = p_tipo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_archivos(p_id_comprobante integer)
 RETURNS TABLE(tipo character varying, nombre character varying, tamano_bytes integer, huella_sha256 character, fecha_almacenamiento timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT f.tipo, f.nombre, f.tamano_bytes, f.huella_sha256, f.fecha_almacenamiento
    FROM comprobante_proveedor_archivo f WHERE f.id_comprobante = p_id_comprobante
   ORDER BY CASE f.tipo WHEN 'xml' THEN 1 WHEN 'cdr' THEN 2 ELSE 3 END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_eventos(p_id_comprobante integer)
 RETURNS TABLE(id_evento integer, accion character varying, estado_anterior character varying, estado_nuevo character varying, detalle jsonb, fecha timestamp with time zone, usuario character varying, perfil character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT e.id_evento, e.accion, e.estado_anterior, e.estado_nuevo, e.detalle, e.fecha,
         u.nombres AS usuario, pf.nombre AS perfil
    FROM comprobante_proveedor_evento e
    LEFT JOIN usuario u ON u.id_usuario = e.id_usuario
    LEFT JOIN perfiles pf ON pf.id_perfil = e.id_perfil
   WHERE e.id_comprobante = p_id_comprobante ORDER BY e.fecha, e.id_evento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_items(p_id_comprobante integer)
 RETURNS TABLE(id_detalle integer, id_comprobante integer, id_activo integer, codigo character varying, descripcion character varying, unidad character varying, cantidad numeric, valor_unitario numeric, porcentaje_igv numeric, tip_afe_igv character varying, subtotal numeric, igv numeric, total numeric, codigo_patrimonial character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT dt.id_detalle, dt.id_comprobante, dt.id_activo, dt.codigo, dt.descripcion, dt.unidad, dt.cantidad, dt.valor_unitario,
         dt.porcentaje_igv, dt.tip_afe_igv, dt.subtotal, dt.igv, dt.total, a.codigo_patrimonial
    FROM comprobante_proveedor_detalle dt
    LEFT JOIN activo a ON a.id_activo = dt.id_activo
   WHERE dt.id_comprobante = p_id_comprobante ORDER BY dt.id_detalle;
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_listar(p_todo boolean, p_id_area integer, p_estado character varying, p_conformidad character varying, p_texto character varying)
 RETURNS TABLE(id_comprobante integer, codigo character varying, tipo_documento character varying, serie character varying, correlativo character varying, fecha_emision date, moneda character varying, subtotal numeric, igv numeric, total numeric, estado character varying, estado_sunat character varying, mensaje_sunat text, conformidad character varying, fecha_conformidad timestamp with time zone, id_documento_api integer, fecha_creacion timestamp with time zone, id_proveedor integer, proveedor character varying, proveedor_ruc character varying, area character varying, recepcion_codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_numero(p_id_comprobante integer)
 RETURNS TABLE(tipo_documento character varying, serie character varying, correlativo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.tipo_documento, c.serie, c.correlativo FROM comprobante_proveedor c WHERE c.id_comprobante = p_id_comprobante;
$function$;

CREATE OR REPLACE FUNCTION public.fn_comprobante_obtener(p_id_comprobante integer, p_todo boolean, p_id_area integer)
 RETURNS TABLE(id_comprobante integer, codigo character varying, id_proveedor integer, id_recepcion integer, id_contrato integer, id_departamento_empresa integer, tipo_documento character varying, serie character varying, correlativo character varying, fecha_emision date, fecha_vencimiento date, moneda character varying, forma_pago character varying, subtotal numeric, igv numeric, total numeric, estado character varying, id_documento_api integer, estado_sunat character varying, codigo_respuesta_sunat character varying, mensaje_sunat text, fecha_envio_sunat timestamp with time zone, conformidad character varying, observacion_conformidad text, id_usuario_conformidad integer, fecha_conformidad timestamp with time zone, observaciones text, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, estado_registro boolean, proveedor character varying, proveedor_ruc character varying, area character varying, recepcion_codigo character varying, contrato_codigo character varying, usuario_conformidad_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_configuracion_limite_campos()
 RETURNS TABLE(valor jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT valor FROM configuracion_sistema WHERE clave = 'limite_campos_personalizados_cambio';
$function$;

CREATE OR REPLACE FUNCTION public.fn_configuracion_limite_campos_problema()
 RETURNS TABLE(valor jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT valor FROM configuracion_sistema WHERE clave = 'limite_campos_personalizados_problema';
$function$;

CREATE OR REPLACE FUNCTION public.fn_configuracion_listar(p_clave character varying, p_categoria character varying)
 RETURNS TABLE(clave character varying, categoria character varying, descripcion character varying, valor jsonb, fecha_modificacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.clave, c.categoria, c.descripcion, c.valor, c.fecha_modificacion
    FROM configuracion_sistema c
   WHERE (p_clave IS NULL OR c.clave = p_clave) AND (p_categoria IS NULL OR c.categoria = p_categoria)
   ORDER BY c.categoria, c.clave;
$function$;

CREATE OR REPLACE FUNCTION public.fn_configuracion_rfc_obtener_cambio_crear()
 RETURNS TABLE(perfiles_solicitantes smallint[], tipos_rfc text[], exige_ci boolean, exige_plan_pruebas boolean, permite_emergencia boolean, campos_personalizados jsonb, exige_reversion boolean, duracion_maxima_horas smallint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT perfiles_solicitantes,tipos_rfc,exige_ci,exige_plan_pruebas,permite_emergencia,campos_personalizados,exige_reversion,duracion_maxima_horas FROM configuracion_rfc WHERE id_configuracion=1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_configuracion_valor(p_clave character varying)
 RETURNS TABLE(valor jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.valor FROM configuracion_sistema c WHERE c.clave = p_clave;
$function$;

CREATE OR REPLACE FUNCTION public.fn_contrato_catalogo()
 RETURNS TABLE(id_contrato integer, codigo character varying, nombre character varying, id_proveedor integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_contrato, c.codigo, c.nombre, c.id_proveedor FROM contrato_ti c WHERE c.estado_registro = true ORDER BY c.codigo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_contrato_catalogo_por_nombre()
 RETURNS TABLE(id_contrato integer, codigo character varying, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_contrato, codigo, nombre FROM contrato_ti WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_contrato_listar_contratos()
 RETURNS TABLE(id_contrato integer, codigo character varying, nombre character varying, tipo character varying, descripcion text, fecha_inicio date, fecha_fin date, monto numeric, moneda character varying, cobertura text, renovacion_automatica boolean, dias_aviso integer, estado character varying, proveedor_nombre character varying, dias_para_vencer integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_contrato, c.codigo, c.nombre, c.tipo, c.descripcion, c.fecha_inicio, c.fecha_fin,
         c.monto, c.moneda, c.cobertura, c.renovacion_automatica, c.dias_aviso, c.estado,
         p.nombre AS proveedor_nombre,
         (c.fecha_fin - CURRENT_DATE) AS dias_para_vencer
  FROM contrato_ti c
  LEFT JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
  WHERE c.estado_registro = true
  ORDER BY c.fecha_fin ASC NULLS LAST;
$function$;

CREATE OR REPLACE FUNCTION public.fn_contrato_listar_renovaciones()
 RETURNS TABLE(id_contrato integer, codigo character varying, nombre character varying, fecha_fin date, monto numeric, moneda character varying, renovacion_automatica boolean, dias_aviso integer, proveedor_nombre character varying, dias_para_vencer integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_contrato, c.codigo, c.nombre, c.fecha_fin, c.monto, c.moneda, c.renovacion_automatica,
         c.dias_aviso, p.nombre AS proveedor_nombre,
         (c.fecha_fin - CURRENT_DATE) AS dias_para_vencer
  FROM contrato_ti c
  LEFT JOIN proveedor_ti p ON p.id_proveedor = c.id_proveedor
  WHERE c.estado_registro = true AND c.fecha_fin IS NOT NULL
    AND c.fecha_fin <= CURRENT_DATE + (c.dias_aviso || ' days')::interval
  ORDER BY c.fecha_fin ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_contrato_obtener(p_id_contrato integer)
 RETURNS TABLE(id_contrato integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_contrato FROM contrato_ti WHERE id_contrato = p_id_contrato AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_activos()
 RETURNS TABLE(id_departamento_empresa integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento_empresa, d.nombre FROM departamento_empresa d WHERE d.estado_registro = true ORDER BY d.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_fila(p_id integer)
 RETURNS SETOF departamento_empresa
 LANGUAGE sql
 STABLE
AS $function$SELECT d.id_departamento_empresa, d.codigo, d.nombre, d.descripcion, d.estado_registro, d.fecha_creacion FROM departamento_empresa d WHERE d.id_departamento_empresa = p_id;$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_listar()
 RETURNS TABLE(id_departamento_empresa integer, codigo character varying, nombre character varying, descripcion text, estado_registro boolean, fecha_creacion timestamp with time zone, colaboradores integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento_empresa, d.codigo, d.nombre, d.descripcion, d.estado_registro,
         d.fecha_creacion,
         COUNT(u.id_usuario)::int AS colaboradores
    FROM departamento_empresa d
    LEFT JOIN usuario u ON u.id_departamento_empresa = d.id_departamento_empresa AND u.estado_registro = true
   GROUP BY d.id_departamento_empresa ORDER BY d.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_listar_configuracion_flujo()
 RETURNS TABLE(id_departamento integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento_empresa as id_departamento, nombre
  FROM departamento_empresa
  WHERE estado_registro = true
  ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_listar_configuracion_tipos_modelos()
 RETURNS TABLE(id_departamento integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento_empresa as id_departamento, nombre
  FROM departamento_empresa
  WHERE estado_registro = true
  ORDER BY nombre ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_empresa_usuarios(p_id integer)
 RETURNS TABLE(total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS total FROM usuario u WHERE u.id_departamento_empresa = p_id AND u.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_listar_asignaciones()
 RETURNS TABLE(id_departamento integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento, nombre FROM departamento_ti WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_listar_catalogos_problemas()
 RETURNS TABLE(id_departamento integer, codigo character varying, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento, codigo, nombre FROM departamento_ti WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_listar_problema_crear(p_id_supervisor integer)
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento FROM departamento_ti WHERE id_supervisor = p_id_supervisor AND estado_registro = true ORDER BY id_departamento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_listar_todos_los_equipos_trabajo()
 RETURNS TABLE(id_departamento integer, codigo character varying, nombre character varying, descripcion text, supervisor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion,
         CONCAT(s.nombres, ' ', s.apellido_paterno) AS supervisor_nombre
  FROM departamento_ti d
  LEFT JOIN usuario s ON s.id_usuario = d.id_supervisor
  WHERE d.estado_registro = true
  ORDER BY d.nombre ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_obtener_problema_crear(p_id_departamento integer)
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento FROM departamento_ti WHERE id_departamento = p_id_departamento AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_primero()
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento FROM departamento_ti WHERE estado_registro = true ORDER BY id_departamento LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_activo(p_id_departamento integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d WHERE d.id_departamento = p_id_departamento AND d.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_detalle(p_id_departamento integer)
 RETURNS TABLE(id_departamento integer, codigo character varying, nombre character varying, descripcion text, id_supervisor integer, supervisor_nombre text, tiempo_ola_horas integer, tiempo_ola_critico_hrs integer, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS supervisor_nombre,
         d.tiempo_ola_horas, d.tiempo_ola_critico_hrs, d.estado_registro
    FROM departamento_ti d
    LEFT JOIN usuario u ON u.id_usuario = d.id_supervisor
   WHERE d.id_departamento = p_id_departamento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_fila(p_id_departamento integer)
 RETURNS SETOF departamento_ti
 LANGUAGE sql
 STABLE
AS $function$SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, d.estado_registro, d.tiempo_ola_horas, d.tiempo_ola_critico_hrs FROM departamento_ti d WHERE d.id_departamento = p_id_departamento;$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_listar(p_id_supervisor integer, p_id_tecnico integer)
 RETURNS TABLE(id_departamento integer, codigo character varying, nombre character varying, descripcion text, id_supervisor integer, supervisor_nombre text, supervisor_correo character varying, cantidad_tecnicos integer, tiempo_ola_horas integer, tiempo_ola_critico_hrs integer, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, CONCAT(u.nombres, ' ', u.apellido_paterno) AS supervisor_nombre,
         u.correo_electronico AS supervisor_correo, COUNT(t.id_tecnico_detalle)::int AS cantidad_tecnicos,
         d.tiempo_ola_horas, d.tiempo_ola_critico_hrs, d.estado_registro
    FROM departamento_ti d
    LEFT JOIN usuario u ON u.id_usuario = d.id_supervisor
    LEFT JOIN tecnico_detalle t ON t.id_departamento = d.id_departamento AND t.estado_registro = true
   WHERE d.estado_registro = true
     AND (p_id_supervisor IS NULL OR d.id_supervisor = p_id_supervisor)
     AND (p_id_tecnico IS NULL OR d.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td
                                                         WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true))
   GROUP BY d.id_departamento, u.nombres, u.apellido_paterno, u.correo_electronico
   ORDER BY d.id_departamento ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_por_codigo(p_codigo character varying, p_id_excluir integer)
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT d.id_departamento FROM departamento_ti d
   WHERE d.codigo = p_codigo AND (p_id_excluir IS NULL OR d.id_departamento <> p_id_excluir);
$function$;

CREATE OR REPLACE FUNCTION public.fn_departamento_ti_tecnicos(p_id_departamento integer)
 RETURNS TABLE(id_tecnico_detalle integer, id_usuario integer, nombres character varying, apellido_paterno character varying, nombre_completo text, correo_electronico character varying, celular character varying, nivel_soporte smallint, capacidad_maxima_tickets integer, estado_operativo character varying, especialidad_principal character varying, tickets_activos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre_completo, u.correo_electronico, u.celular,
         td.nivel_soporte, td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos
    FROM tecnico_detalle td
    INNER JOIN usuario u ON u.id_usuario = td.id_usuario
    LEFT JOIN ticket t ON t.id_usuario_asignado = td.id_usuario
   WHERE td.id_departamento = p_id_departamento AND td.estado_registro = true AND u.estado_registro = true
   GROUP BY td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, u.celular, td.nivel_soporte,
            td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal
   ORDER BY td.nivel_soporte ASC, u.nombres ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ecab_decision_listar()
 RETURNS TABLE(id_ecab integer, id_cambio integer, decision character varying, condiciones text, plazo_horas integer, revision_retroactiva boolean, fecha_decision timestamp with time zone, codigo_cambio character varying, titulo character varying, aprobador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT e.id_ecab, e.id_cambio, e.decision, e.condiciones, e.plazo_horas, e.revision_retroactiva, e.fecha_decision,
         c.codigo_cambio, c.titulo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
  FROM ecab_decision e
  JOIN cambio c ON c.id_cambio = e.id_cambio
  LEFT JOIN usuario u ON u.id_usuario = e.id_aprobador
  WHERE e.estado_registro = true
  ORDER BY e.fecha_decision DESC LIMIT 20;
$function$;

CREATE OR REPLACE FUNCTION public.fn_edicion_bloqueo(p_recurso text)
 RETURNS TABLE(id_bloqueo integer, id_usuario integer, fecha_expiracion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_bloqueo, id_usuario, fecha_expiracion FROM bloqueo_edicion_concurrente WHERE recurso = p_recurso;
$function$;

CREATE OR REPLACE FUNCTION public.fn_edicion_bloqueo_detalle(p_recurso text)
 RETURNS TABLE(id_bloqueo integer, id_usuario integer, fecha_bloqueo timestamp with time zone, fecha_expiracion timestamp with time zone, nombre_completo text, correo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT b.id_bloqueo, b.id_usuario, b.fecha_bloqueo, b.fecha_expiracion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico as correo
  FROM bloqueo_edicion_concurrente b
  LEFT JOIN usuario u ON b.id_usuario = u.id_usuario
  WHERE b.recurso = p_recurso AND b.fecha_expiracion > NOW();
$function$;

CREATE OR REPLACE FUNCTION public.fn_edicion_usuario_vigente(p_recurso text)
 RETURNS TABLE(id_usuario integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_usuario FROM bloqueo_edicion_concurrente
  WHERE recurso = p_recurso AND fecha_expiracion > NOW();
$function$;

CREATE OR REPLACE FUNCTION public.fn_edicion_usuario_y_expiracion(p_recurso text)
 RETURNS TABLE(id_usuario integer, fecha_expiracion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_usuario, fecha_expiracion FROM bloqueo_edicion_concurrente
  WHERE recurso = p_recurso AND fecha_expiracion > NOW();
$function$;

CREATE OR REPLACE FUNCTION public.fn_edicion_vigente(p_recurso text)
 RETURNS TABLE(id_usuario integer, nombres text, fecha_bloqueo timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT b.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombres, b.fecha_bloqueo
  FROM bloqueo_edicion_concurrente b
  JOIN usuario u ON u.id_usuario = b.id_usuario
  WHERE b.recurso = p_recurso AND b.fecha_expiracion > NOW();
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_contar_configuracion_cmdb()
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as total FROM elemento_configuracion WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_listar_cmdb(p_estado_registro boolean, p_tipo_ci character varying, p_criticidad character varying)
 RETURNS TABLE(id_ci integer, id_activo integer, activo_codigo character varying, codigo_ci character varying, nombre character varying, tipo_ci character varying, ambiente character varying, ip_principal character varying, version_software character varying, criticidad character varying, id_departamento_soporte integer, departamento_soporte_nombre character varying, fecha_creacion timestamp with time zone, estado_registro boolean, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_obtener_cambio_crear(p_id_ci integer)
 RETURNS TABLE(id_ci integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_ci, nombre FROM elemento_configuracion WHERE id_ci = p_id_ci AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_obtener_ci_actualizar(p_id_ci integer)
 RETURNS SETOF elemento_configuracion
 LANGUAGE sql
 STABLE
AS $function$SELECT id_ci, id_activo, codigo_ci, nombre, tipo_ci, ambiente, ip_principal, version_software, criticidad, id_departamento_soporte, usuario_creacion, fecha_creacion, estado_registro, motivo_inactivacion, fecha_inactivacion, usuario_inactivacion FROM elemento_configuracion WHERE id_ci = p_id_ci;$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_obtener_reportes_activos()
 RETURNS TABLE(total_ci integer, incompletos integer, sin_relaciones integer, inexactitudes integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
    COUNT(*)::int AS total_ci,
    COUNT(*) FILTER (WHERE ip_principal IS NULL OR version_software IS NULL)::int AS incompletos,
    (SELECT COUNT(*)::int FROM elemento_configuracion c
     WHERE c.estado_registro = true
       AND NOT EXISTS (SELECT 1 FROM ci_relacion r WHERE r.id_ci_padre = c.id_ci OR r.id_ci_hijo = c.id_ci))::int AS sin_relaciones,
    (SELECT COUNT(*)::int FROM cmdb_inexactitud i WHERE i.estado_registro = true AND i.estado <> 'RESUELTA')::int AS inexactitudes
  FROM elemento_configuracion WHERE estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_obtener_topologia(p_id_ci integer)
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, ambiente character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_ci, codigo_ci, nombre, tipo_ci, ambiente, criticidad
  FROM elemento_configuracion WHERE id_ci = p_id_ci;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_sin_activo()
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.id_activo IS NULL
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_sin_relaciones()
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true
    AND NOT EXISTS (
      SELECT 1 FROM ci_relacion r
      WHERE r.id_ci_padre = ci.id_ci OR r.id_ci_hijo = ci.id_ci
    )
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_elemento_configuracion_sin_soporte()
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying, criticidad character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ci.id_ci, ci.codigo_ci, ci.nombre, ci.tipo_ci, ci.criticidad
  FROM elemento_configuracion ci
  WHERE ci.estado_registro = true AND ci.id_departamento_soporte IS NULL
  ORDER BY ci.codigo_ci ASC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_error_conocido_contar()
 RETURNS TABLE(c bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as c FROM error_conocido;
$function$;

CREATE OR REPLACE FUNCTION public.fn_error_conocido_listar_panel_problemas()
 RETURNS TABLE(id_error_conocido integer, codigo_kedb character varying, titulo character varying, fecha_publicacion timestamp with time zone, codigo_problema character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT e.id_error_conocido, e.codigo_kedb, e.titulo, e.fecha_publicacion, p.codigo_problema
  FROM error_conocido e
  LEFT JOIN problema p ON p.id_problema = e.id_problema
  WHERE e.estado_registro = true
  ORDER BY e.fecha_publicacion DESC NULLS LAST, e.id_error_conocido DESC
  LIMIT 8;
$function$;

CREATE OR REPLACE FUNCTION public.fn_error_conocido_listar_problema(p_id_problema integer)
 RETURNS TABLE(id_error_conocido integer, codigo_kedb character varying, titulo character varying, sintomas text, solucion_temporal text, solucion_definitiva text, fecha_publicacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_error_conocido, codigo_kedb, titulo, sintomas, solucion_temporal, solucion_definitiva, fecha_publicacion
  FROM error_conocido
  WHERE id_problema = p_id_problema AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_importacion_activos_listar()
 RETURNS TABLE(id_importacion integer, nombre_archivo character varying, total_filas integer, filas_validas integer, filas_invalidas integer, estado character varying, fecha_creacion timestamp with time zone, fecha_aplicacion timestamp with time zone, usuario_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT i.id_importacion, i.nombre_archivo, i.total_filas, i.filas_validas, i.filas_invalidas,
         i.estado, i.fecha_creacion, i.fecha_aplicacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
  FROM importacion_activos i
  LEFT JOIN usuario u ON u.id_usuario = i.id_usuario
  WHERE i.estado_registro = true
  ORDER BY i.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_importacion_activos_obtener(p_id_importacion integer)
 RETURNS TABLE(estado character varying, detalle jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT estado, detalle FROM importacion_activos WHERE id_importacion = p_id_importacion AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_importacion_usuarios_existentes()
 RETURNS TABLE(id_usuario integer, dni character varying, correo_electronico character varying, correo_personal character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.dni, u.correo_electronico, u.correo_personal FROM usuario u;
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_contar()
 RETURNS TABLE(activos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS activos
  FROM incidente_mayor im
  WHERE im.estado_registro = true AND (im.estado IN ('ABIERTO', 'MITIGADO'));
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_de_ticket(p_id_ticket integer)
 RETURNS TABLE(codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT im.codigo FROM incidente_mayor im
   WHERE im.id_ticket = p_id_ticket AND im.estado_registro = true AND im.estado IN ('ABIERTO', 'MITIGADO');
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_fila(p_id_incidente integer)
 RETURNS TABLE(estado character varying, codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT im.estado, im.codigo FROM incidente_mayor im WHERE im.id_incidente_mayor = p_id_incidente AND im.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_incidentes()
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_departamento integer, prioridad character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_departamento, pt.codigo AS prioridad
    FROM ticket t
    JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'INCIDENTE'
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = t.id_prioridad
   WHERE t.estado_registro = true AND (t.id_estado IN (1, 2, 3, 4))
   ORDER BY pt.nivel ASC NULLS LAST, t.fecha_creacion DESC
   LIMIT 200;
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_involucrados()
 RETURNS TABLE(id_usuario integer, nombre text, correo character varying, id_perfil integer, perfil_nombre character varying, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre, u.correo_electronico AS correo,
         p.id_perfil, p.nombre AS perfil_nombre, d.nombre AS departamento_nombre
    FROM usuario u
    JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
    JOIN perfiles p ON p.id_perfil = up.id_perfil
    LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
   WHERE u.estado_registro = true
   ORDER BY p.id_perfil, u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_listar()
 RETURNS TABLE(id_incidente_mayor integer, codigo character varying, titulo character varying, descripcion text, severidad character varying, estado character varying, sala_virtual text, comunicados jsonb, involucrados jsonb, fecha_declaracion timestamp with time zone, fecha_cierre timestamp with time zone, id_ticket integer, codigo_ticket character varying, ticket_titulo character varying, id_problema integer, codigo_problema character varying, problema_titulo character varying, id_departamento integer, departamento_nombre character varying, declarado_por text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_obtener()
 RETURNS TABLE(total integer, activos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE (im.estado IN ('ABIERTO', 'MITIGADO')))::int AS activos
  FROM incidente_mayor im WHERE im.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_incidente_mayor_ticket_origen(p_id_ticket integer)
 RETURNS TABLE(id_departamento integer, es_incidente boolean, en_atencion boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_departamento, (tt.codigo = 'INCIDENTE') AS es_incidente, (t.id_estado IN (1, 2, 3, 4)) AS en_atencion
    FROM ticket t JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_auditorias()
 RETURNS TABLE(id_informe integer, codigo_informe character varying, titulo character varying, periodo character varying, hallazgos text, recomendaciones text, estado character varying, fecha timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT i.id_informe, i.codigo_informe, i.titulo, i.periodo, i.hallazgos, i.recomendaciones, i.estado, i.fecha_creacion AS fecha
    FROM informe_auditoria i
   WHERE i.estado_registro = true
   ORDER BY i.fecha_creacion DESC
   LIMIT 6;
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_equipos()
 RETURNS TABLE(id_departamento integer, codigo character varying, nombre character varying, supervisor text, total_especialistas integer, incidentes_activos integer, solicitudes_activas integer, cambios_activos integer, problemas_activos integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_gestores_area()
 RETURNS TABLE(id_departamento_empresa integer, codigo character varying, nombre_area character varying, gestor_nombre text, gestor_correo character varying, estado text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT de.id_departamento_empresa, de.codigo, de.nombre AS nombre_area,
         COALESCE(NULLIF(TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)), ''), 'Gestor no asignado') AS gestor_nombre,
         COALESCE(u.correo_electronico, '—') AS gestor_correo, 'Activo' AS estado
    FROM departamento_empresa de
    LEFT JOIN usuario u ON u.id_departamento_empresa = de.id_departamento_empresa AND u.id_usuario IN (
         SELECT up.id_usuario FROM usuario_perfiles up WHERE up.id_perfil = 5 AND up.estado_registro = true)
   WHERE de.estado_registro = true
   ORDER BY de.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_ola()
 RETURNS TABLE(evaluados integer, horas_promedio double precision, cumplidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS evaluados,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_primera_respuesta - t.fecha_creacion)) / 3600), 1)::float8 AS horas_promedio,
         COUNT(*) FILTER (WHERE t.fecha_primera_respuesta <= t.fecha_creacion + make_interval(hours => d.tiempo_ola_horas))::int AS cumplidos
    FROM ticket t
    JOIN departamento_ti d ON d.id_departamento = t.id_departamento
   WHERE t.estado_registro = true AND t.fecha_primera_respuesta IS NOT NULL AND d.tiempo_ola_horas IS NOT NULL;
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_sla()
 RETURNS TABLE(total integer, cump_resolucion integer, cump_respuesta integer, evaluados_resolucion integer, evaluados_respuesta integer, vencidos integer, en_riesgo integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_tecnicos()
 RETURNS TABLE(id_usuario integer, nombre text, correo character varying, departamento character varying, nivel text, asignados integer, resueltos integer, cancelados integer, en_atencion integer, horas_promedio double precision, resueltos_en_sla integer, csat_promedio double precision)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_informe_tickets()
 RETURNS TABLE(total integer, abiertos integer, resueltos integer, cancelados integer, p1_criticos integer, p2_altos integer, p3_medios integer, p4_bajos integer, incidentes integer, solicitudes integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_asignacion_listar(p_id_licencia integer, p_valor_2 boolean)
 RETURNS TABLE(id_asignacion integer, id_licencia integer, nombre_software character varying, fabricante character varying, tipo_licencia character varying, id_usuario integer, usuario_nombre text, usuario_correo character varying, id_activo integer, activo_codigo character varying, activo_modelo character varying, fecha_asignacion date, fecha_devolucion date, motivo_devolucion text, usuario_registro_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_asignacion_obtener(p_id_asignacion integer)
 RETURNS TABLE(id_asignacion integer, id_licencia integer, fecha_devolucion date)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_asignacion, id_licencia, fecha_devolucion FROM licencia_asignacion WHERE id_asignacion = p_id_asignacion;
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_contar()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM licencia_software
  WHERE estado_registro = true AND cantidad_en_uso > cantidad_adquirida;
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_listar_licencias()
 RETURNS TABLE(id_licencia integer, nombre_software character varying, fabricante character varying, tipo_licencia character varying, cantidad_adquirida integer, cantidad_en_uso integer, licencias_disponibles integer, porcentaje_uso numeric, fecha_vencimiento date, estado_cumplimiento text, costo_anual numeric, fecha_creacion timestamp with time zone, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_listar_renovaciones(p_umbral_monto numeric)
 RETURNS TABLE(id_licencia integer, nombre_software character varying, fabricante character varying, tipo_licencia character varying, cantidad_adquirida integer, cantidad_en_uso integer, fecha_vencimiento date, costo_anual numeric, dias_restantes integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_obtener_asignacion_licencia_crear(p_id_licencia integer)
 RETURNS TABLE(id_licencia integer, cantidad_adquirida integer, cantidad_en_uso integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_licencia, cantidad_adquirida, cantidad_en_uso FROM licencia_software WHERE id_licencia = p_id_licencia AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_obtener_renovacion_resolver(p_id_licencia integer)
 RETURNS TABLE(id_licencia integer, costo_anual numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_licencia, COALESCE(costo_anual, 0) AS costo_anual FROM licencia_software
  WHERE id_licencia = p_id_licencia AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_licencia_software_renovacion_en_ventana(p_id_licencia integer)
 RETURNS TABLE(en_ventana boolean, decidida boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (ls.fecha_vencimiento IS NOT NULL AND ls.fecha_vencimiento <= CURRENT_DATE + INTERVAL '90 days') AS en_ventana,
              EXISTS (
    SELECT 1 FROM aprobacion_monto am
     WHERE am.tipo = 'RENOVACION' AND am.id_referencia = ls.id_licencia
       AND am.fecha_decision >= ls.fecha_vencimiento - INTERVAL '1 year'
  ) AS decidida
         FROM licencia_software ls WHERE ls.id_licencia = p_id_licencia;
$function$;

CREATE OR REPLACE FUNCTION public.fn_login_usuario(p_correo character varying)
 RETURNS TABLE(id_usuario integer, nombres character varying, correo_electronico character varying, clave character varying, intentos_fallidos smallint, bloqueado_hasta timestamp without time zone, cuenta_bloqueada boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.nombres, u.correo_electronico, u.clave, u.intentos_fallidos, u.bloqueado_hasta, u.cuenta_bloqueada
    FROM usuario u WHERE LOWER(u.correo_electronico) = p_correo AND u.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_mantenimiento_activo_listar()
 RETURNS TABLE(id_mantenimiento integer, tipo character varying, descripcion text, proveedor character varying, fecha_programada date, fecha_ejecucion date, costo numeric, estado character varying, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, responsable_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT m.id_mantenimiento, m.tipo, m.descripcion, m.proveedor, m.fecha_programada, m.fecha_ejecucion,
         m.costo, m.estado, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS responsable_nombre
  FROM mantenimiento_activo m
  JOIN activo a ON a.id_activo = m.id_activo
  LEFT JOIN usuario u ON u.id_usuario = m.id_usuario_responsable
  WHERE m.estado_registro = true
  ORDER BY (m.estado = 'PROGRAMADO') DESC, m.fecha_programada ASC NULLS LAST;
$function$;

CREATE OR REPLACE FUNCTION public.fn_matriz_celdas(p_entidad character varying)
 RETURNS SETOF matriz_prioridad_institucional
 LANGUAGE sql
 STABLE
AS $function$SELECT m.id_celda, m.entidad, m.nivel_impacto, m.nivel_urgencia, m.id_prioridad, m.fecha_modificacion FROM matriz_prioridad_institucional m WHERE m.entidad = p_entidad ORDER BY m.nivel_impacto DESC, m.nivel_urgencia DESC;$function$;

CREATE OR REPLACE FUNCTION public.fn_matriz_prioridades()
 RETURNS TABLE(id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, color character varying, tiempo_resolucion_horas integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_prioridad, codigo, nombre, nivel, color, tiempo_resolucion_horas FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_admin_listar()
 RETURNS TABLE(id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying, id_padre integer, nivel smallint, orden smallint, estado_registro boolean, nombre_padre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden, om.estado_registro,
         padre.nombre AS nombre_padre
    FROM opciones_menu om
    LEFT JOIN opciones_menu padre ON padre.id_opcion_menu = om.id_padre
   ORDER BY om.nivel ASC, om.orden ASC, om.id_opcion_menu ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_admin_vistas()
 RETURNS TABLE(id_opcion_menu integer, id_perfil integer, vista character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.id_opcion_menu, v.id_perfil, v.vista FROM opciones_menu_vistas_perfiles v
   WHERE v.estado_registro = true ORDER BY v.id_opcion_menu, v.id_perfil, v.vista;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_opciones_con_padres(p_opciones integer[])
 RETURNS TABLE(id_opcion_menu integer)
 LANGUAGE sql
 STABLE
AS $function$
  WITH RECURSIVE cadena AS (
      SELECT DISTINCT x AS id_opcion_menu FROM unnest(p_opciones) AS x
      UNION
      SELECT o.id_padre FROM cadena c
        JOIN opciones_menu o ON o.id_opcion_menu = c.id_opcion_menu AND o.estado_registro = true
       WHERE o.id_padre IS NOT NULL)
  SELECT c.id_opcion_menu FROM cadena c;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_por_perfil(p_id_perfil integer)
 RETURNS TABLE(id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying, id_padre integer, nivel smallint, orden smallint, contador_clave character varying, bloqueado boolean, abierto_por_defecto boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT DISTINCT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden,
         om.contador_clave, om.bloqueado, om.abierto_por_defecto
    FROM opciones_menu om
    INNER JOIN opciones_menu_perfiles omp ON omp.id_opcion_menu = om.id_opcion_menu
   WHERE omp.id_perfil = p_id_perfil AND omp.estado_registro = true AND om.estado_registro = true
   ORDER BY om.nivel, om.orden;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_por_usuario(p_id_usuario integer)
 RETURNS TABLE(id_opcion_menu integer, nombre character varying, url_menu character varying, descripcion character varying, id_padre integer, nivel smallint, orden smallint, contador_clave character varying, bloqueado boolean, abierto_por_defecto boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT DISTINCT om.id_opcion_menu, om.nombre, om.url_menu, om.descripcion, om.id_padre, om.nivel, om.orden,
         om.contador_clave, om.bloqueado, om.abierto_por_defecto
    FROM opciones_menu om
    INNER JOIN opciones_menu_perfiles omp ON omp.id_opcion_menu = om.id_opcion_menu
    INNER JOIN usuario_perfiles up ON up.id_perfil = omp.id_perfil
   WHERE up.id_usuario = p_id_usuario AND up.estado_registro = true AND omp.estado_registro = true AND om.estado_registro = true
   ORDER BY om.nivel, om.orden;
$function$;

CREATE OR REPLACE FUNCTION public.fn_menu_vistas_perfil(p_url character varying, p_id_opcion integer, p_id_perfil integer)
 RETURNS TABLE(vista character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.vista FROM opciones_menu_vistas_perfiles v
    INNER JOIN opciones_menu om ON om.id_opcion_menu = v.id_opcion_menu
   WHERE (om.url_menu = p_url OR om.id_opcion_menu = p_id_opcion)
     AND v.id_perfil = p_id_perfil AND v.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_mi_cuenta(p_id_usuario integer)
 RETURNS TABLE(id_usuario integer, dni character varying, nombres character varying, apellido_paterno character varying, apellido_materno character varying, celular character varying, correo_electronico character varying, correo_personal character varying, estado_registro boolean, nivel_prioridad integer, foto_perfil text, id_departamento_empresa integer, departamento_empresa_nombre character varying, departamento_empresa_codigo character varying, id_departamento integer, departamento_ti_nombre character varying, departamento_ti_codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno, u.celular, u.correo_electronico, u.correo_personal,
         u.estado_registro, COALESCE(u.nivel_prioridad, 5) AS nivel_prioridad, u.foto_perfil, u.id_departamento_empresa,
         de.nombre AS departamento_empresa_nombre, de.codigo AS departamento_empresa_codigo,
         u.id_departamento, dt.nombre AS departamento_ti_nombre, dt.codigo AS departamento_ti_codigo
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
    LEFT JOIN departamento_ti dt ON dt.id_departamento = u.id_departamento
   WHERE u.id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_mi_cuenta_perfiles(p_id_usuario integer)
 RETURNS TABLE(id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro
    FROM perfiles p
    INNER JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   WHERE up.id_usuario = p_id_usuario AND up.estado_registro = true AND p.estado_registro = true
   ORDER BY p.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_mi_cuenta_tecnico(p_id_usuario integer)
 RETURNS TABLE(nivel_soporte smallint, especialidad_principal character varying, capacidad_maxima_tickets integer, estado_operativo character varying, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT td.nivel_soporte, td.especialidad_principal, td.capacidad_maxima_tickets, td.estado_operativo, d.nombre AS departamento_nombre
    FROM tecnico_detalle td
    LEFT JOIN departamento_ti d ON d.id_departamento = td.id_departamento
   WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_modelo_activo_listar()
 RETURNS TABLE(id_modelo integer, id_tipo_activo integer, tipo_codigo character varying, tipo_nombre character varying, tipo_clase character varying, fabricante character varying, nombre_modelo character varying, atributos jsonb, vida_util_meses smallint, metodo_depreciacion character varying, valor_residual_pct numeric, estado_registro boolean, fecha_modificacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_admin_accesos()
 RETURNS TABLE(id_registro integer, correo_intento character varying, exitoso boolean, ip character varying, fecha timestamp without time zone, usuario_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT r.id_registro, r.correo_intento, r.exitoso, r.ip, r.fecha, CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM registro_acceso r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario
   ORDER BY r.fecha DESC LIMIT 8;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_admin_auditoria()
 RETURNS TABLE(id_auditoria integer, modulo character varying, accion character varying, descripcion text, detalles jsonb, direccion_ip character varying, fecha_creacion timestamp with time zone, admin_nombre text, admin_correo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_auditoria, a.modulo, a.accion, a.descripcion, a.detalles, a.direccion_ip, a.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS admin_nombre, u.correo_electronico AS admin_correo
    FROM auditoria_sistema a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
   ORDER BY a.fecha_creacion DESC LIMIT 8;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_admin_indicadores()
 RETURNS TABLE(usuarios_activos integer, accesos_fallidos integer, logins_hoy integer, cambios_configuracion_30d integer, usuarios_sin_perfil integer, perfiles_activos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (SELECT COUNT(*) FROM usuario u WHERE u.estado_registro = true)::int AS usuarios_activos,
         (SELECT COUNT(*) FROM registro_acceso r WHERE r.exitoso = false AND r.fecha >= now() - interval '7 days')::int AS accesos_fallidos,
         (SELECT COUNT(*) FROM registro_acceso r WHERE r.exitoso = true AND r.fecha >= date_trunc('day', now()))::int AS logins_hoy,
         (SELECT COUNT(*) FROM auditoria_sistema a WHERE a.fecha_creacion >= now() - interval '30 days')::int AS cambios_configuracion_30d,
         (SELECT COUNT(*) FROM usuario u WHERE u.estado_registro = true
             AND NOT EXISTS (SELECT 1 FROM usuario_perfiles up WHERE up.id_usuario = u.id_usuario AND up.estado_registro))::int AS usuarios_sin_perfil,
         (SELECT COUNT(*) FROM perfiles p WHERE p.estado_registro = true)::int AS perfiles_activos;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_admin_usuarios_modificados()
 RETURNS TABLE(id_usuario integer, nombre_completo text, correo_electronico character varying, celular character varying, fecha_modificacion timestamp without time zone, fecha_creacion timestamp without time zone, modificado_por text, perfiles_asignados text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno, ' ', COALESCE(u.apellido_materno, '')) AS nombre_completo,
         u.correo_electronico, u.celular, u.fecha_modificacion, u.fecha_creacion, CONCAT(um.nombres, ' ', um.apellido_paterno) AS modificado_por,
         COALESCE((SELECT string_agg(p.nombre, ', ') FROM perfiles p
                     JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
                    WHERE up.id_usuario = u.id_usuario AND up.estado_registro = true), 'Sin perfiles') AS perfiles_asignados
    FROM usuario u
    LEFT JOIN usuario um ON um.id_usuario = u.usuario_modificacion
   WHERE u.estado_registro = true
   ORDER BY COALESCE(u.fecha_modificacion, u.fecha_creacion) DESC LIMIT 6;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_admin_usuarios_sin_perfil()
 RETURNS TABLE(id_usuario integer, nombre text, correo_electronico character varying, fecha_creacion timestamp without time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT_WS(' ', u.nombres, u.apellido_paterno) AS nombre, u.correo_electronico, u.fecha_creacion
    FROM usuario u
   WHERE u.estado_registro = true
     AND NOT EXISTS (SELECT 1 FROM usuario_perfiles up WHERE up.id_usuario = u.id_usuario AND up.estado_registro)
   ORDER BY u.fecha_creacion DESC LIMIT 5;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_solicitante_articulos()
 RETURNS TABLE(id_articulo integer, titulo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_articulo, a.titulo FROM articulo_conocimiento a
   WHERE a.estado_registro = true AND a.estado_editorial = 'PUBLICADO'
   ORDER BY a.visitas DESC NULLS LAST, a.fecha_publicacion DESC NULLS LAST LIMIT 4;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_solicitante_indicadores(p_id_usuario integer)
 RETURNS TABLE(abiertos integer, en_espera integer, resueltos_30d integer, vencidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE t.id_estado IN (1, 2, 3, 4))::int AS abiertos,
         COUNT(*) FILTER (WHERE t.id_estado = 4)::int AS en_espera,
         COUNT(*) FILTER (WHERE t.id_estado IN (5, 6) AND COALESCE(t.fecha_resolucion, t.fecha_cierre) >= now() - interval '30 days')::int AS resueltos_30d,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM ticket t
   WHERE t.estado_registro = true AND t.id_usuario_solicitante = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_panel_solicitante_recientes(p_id_usuario integer)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, tipo character varying, estado character varying, color_estado character varying, fecha_creacion timestamp with time zone, fecha_limite_sla timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, tt.nombre AS tipo, et.nombre AS estado, et.color AS color_estado,
         t.fecha_creacion, t.fecha_limite_sla
    FROM ticket t
    LEFT JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    LEFT JOIN estado_ticket et ON et.id_estado = t.id_estado
   WHERE t.estado_registro = true AND t.id_usuario_solicitante = p_id_usuario
   ORDER BY t.fecha_creacion DESC LIMIT 6;
$function$;

CREATE OR REPLACE FUNCTION public.fn_perfil_activos()
 RETURNS TABLE(id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro FROM perfiles p WHERE p.estado_registro = true ORDER BY p.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_perfil_listar()
 RETURNS TABLE(id_perfil integer, nombre character varying, descripcion character varying, estado_registro boolean, cantidad_usuarios bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil, p.nombre, p.descripcion, p.estado_registro,
         COUNT(DISTINCT up.id_usuario) FILTER (WHERE up.estado_registro = true) AS cantidad_usuarios
    FROM perfiles p
    LEFT JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   GROUP BY p.id_perfil, p.nombre, p.descripcion, p.estado_registro
   ORDER BY p.id_perfil ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_perfil_listar_activos()
 RETURNS TABLE(id_perfil integer, nombre character varying, descripcion character varying, codigo text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil, p.nombre, p.descripcion, LOWER(REPLACE(p.nombre, ' ', '_')) AS codigo
    FROM perfiles p WHERE p.estado_registro = true ORDER BY p.id_perfil ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_perfil_opciones()
 RETURNS TABLE(id_perfil integer, id_opcion_menu integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT o.id_perfil, o.id_opcion_menu FROM opciones_menu_perfiles o WHERE o.estado_registro = true ORDER BY o.id_perfil, o.id_opcion_menu;
$function$;

CREATE OR REPLACE FUNCTION public.fn_perfil_por_nombre(p_nombre character varying, p_id_excluir integer)
 RETURNS TABLE(id_perfil integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil FROM perfiles p
   WHERE LOWER(TRIM(p.nombre)) = LOWER(TRIM(p_nombre)) AND (p_id_excluir IS NULL OR p.id_perfil <> p_id_excluir);
$function$;

CREATE OR REPLACE FUNCTION public.fn_prioridad_ticket_listar_objetivos()
 RETURNS TABLE(id_prioridad integer, nombre character varying, nivel smallint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_prioridad, nombre, nivel FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_abiertos()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema, p.codigo_problema, p.titulo FROM problema p
   WHERE p.estado_registro = true AND p.id_estado NOT IN (5, 6)
   ORDER BY p.fecha_creacion DESC
   LIMIT 200;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_activo(p_id_problema integer)
 RETURNS TABLE(id_problema integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema FROM problema p WHERE p.id_problema = p_id_problema AND p.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_analisis_listar(p_id_problema integer)
 RETURNS TABLE(id_analisis integer, id_problema integer, metodo character varying, cinco_porques jsonb, ishikawa jsonb, linea_tiempo jsonb, conclusion text, id_usuario integer, fecha_creacion timestamp with time zone, estado_registro boolean, autor text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_analisis, a.id_problema, a.metodo, a.cinco_porques, a.ishikawa, a.linea_tiempo, a.conclusion,
    a.id_usuario, a.fecha_creacion, a.estado_registro, TRIM(CONCAT_WS(' ', u.nombres, u.apellido_paterno, u.apellido_materno)) AS autor
  FROM problema_analisis a
  LEFT JOIN usuario u ON u.id_usuario = a.id_usuario
  WHERE a.id_problema = p_id_problema AND a.estado_registro = true
  ORDER BY a.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_catalogo_en_uso(p_catalogo character varying, p_id integer)
 RETURNS TABLE(en_uso boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT CASE p_catalogo
    WHEN 'origenes' THEN EXISTS (SELECT 1 FROM problema p JOIN problema_origen o ON o.codigo = p.origen WHERE o.id_origen = p_id)
    WHEN 'metodos_analisis' THEN
      EXISTS (SELECT 1 FROM problema p JOIN problema_metodo_analisis m ON m.codigo = p.metodo_analisis WHERE m.id_metodo = p_id)
      OR EXISTS (SELECT 1 FROM problema_analisis a JOIN problema_metodo_analisis m ON m.codigo = a.metodo WHERE m.id_metodo = p_id)
    WHEN 'causas_raiz' THEN EXISTS (SELECT 1 FROM problema p WHERE p.id_causa_categoria = p_id)
    ELSE false END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_categoria_contar(p_id_padre integer)
 RETURNS TABLE(count bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as count FROM problema_categoria WHERE id_padre = p_id_padre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_categoria_listar()
 RETURNS TABLE(id_categoria integer, id_padre integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, id_departamento_defecto integer, id_usuario_defecto integer, id_servicio_defecto integer, id_plantilla_defecto integer, fecha_creacion timestamp with time zone, padre_nombre character varying, departamento_nombre character varying, servicio_nombre character varying, usos_tickets bigint)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_categoria_obtener(p_id_categoria integer)
 RETURNS SETOF problema_categoria
 LANGUAGE sql
 STABLE
AS $function$SELECT id_categoria, id_padre, codigo, nombre, descripcion, color, orden, activo, es_sistema, id_departamento_defecto, id_usuario_defecto, id_servicio_defecto, id_plantilla_defecto, fecha_creacion FROM problema_categoria WHERE id_categoria = p_id_categoria;$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_causa_categoria(p_id_problema integer)
 RETURNS TABLE(id_causa_categoria integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_causa_categoria, c.nombre
    FROM problema p
    LEFT JOIN problema_causa_raiz_categoria c ON c.id_causa_categoria = p.id_causa_categoria
   WHERE p.id_problema = p_id_problema;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_causa_raiz_categoria_activas()
 RETURNS TABLE(id_causa_categoria integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, sugiere_rfc boolean, descripcion_ejemplo text, usos_tickets integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT cr.id_causa_categoria, cr.codigo, cr.nombre, cr.descripcion, cr.color, cr.orden, cr.activo,
     cr.es_sistema, cr.sugiere_rfc, cr.descripcion_ejemplo, 0 as usos_tickets
  FROM problema_causa_raiz_categoria cr
  ORDER BY cr.orden, cr.id_causa_categoria;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_causa_raiz_categoria_listar_catalogos_problemas()
 RETURNS TABLE(id_causa_categoria integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, sugiere_rfc boolean, descripcion_ejemplo text, usos_tickets bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT cr.id_causa_categoria, cr.codigo, cr.nombre, cr.descripcion, cr.color, cr.orden, cr.activo,
     cr.es_sistema, cr.sugiere_rfc, cr.descripcion_ejemplo,
         (SELECT COUNT(*) FROM problema prob WHERE prob.metodo_analisis = cr.codigo) as usos_tickets
  FROM problema_causa_raiz_categoria cr
  ORDER BY cr.orden, cr.id_causa_categoria;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_causa_raiz_categoria_obtener(p_id_causa_categoria integer)
 RETURNS SETOF problema_causa_raiz_categoria
 LANGUAGE sql
 STABLE
AS $function$SELECT id_causa_categoria, codigo, nombre, descripcion, color, orden, activo, es_sistema, sugiere_rfc, descripcion_ejemplo FROM problema_causa_raiz_categoria WHERE id_causa_categoria = p_id_causa_categoria;$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_cierre_aprobacion_listar()
 RETURNS TABLE(id_cierre integer, decision character varying, riesgo_aceptado text, comentario text, fecha_decision timestamp with time zone, id_problema integer, codigo_problema character varying, titulo character varying, aprobador_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT pc.id_cierre, pc.decision, pc.riesgo_aceptado, pc.comentario, pc.fecha_decision,
        p.id_problema, p.codigo_problema, p.titulo,
        CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprobador_nombre
   FROM problema_cierre_aprobacion pc
   JOIN problema p ON p.id_problema = pc.id_problema
   LEFT JOIN usuario u ON u.id_usuario = pc.id_aprobador
  ORDER BY pc.fecha_decision DESC
  LIMIT 30;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_codigo_cierre_activos()
 RETURNS TABLE(id_codigo_cierre integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, requiere_solucion_permanente boolean, requiere_rfc_cerrada boolean, requiere_error_conocido boolean, cuenta_como_exito boolean, requiere_aprobacion_supervisor boolean, usos_tickets integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT cc.id_codigo_cierre, cc.codigo, cc.nombre, cc.descripcion, cc.color, cc.orden, cc.activo,
     cc.es_sistema, cc.requiere_solucion_permanente, cc.requiere_rfc_cerrada, cc.requiere_error_conocido,
     cc.cuenta_como_exito, cc.requiere_aprobacion_supervisor, 0 as usos_tickets
  FROM problema_codigo_cierre cc
  ORDER BY cc.orden, cc.id_codigo_cierre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_codigo_cierre_listar_catalogos_problemas()
 RETURNS TABLE(id_codigo_cierre integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, requiere_solucion_permanente boolean, requiere_rfc_cerrada boolean, requiere_error_conocido boolean, cuenta_como_exito boolean, requiere_aprobacion_supervisor boolean, usos_tickets bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT cc.id_codigo_cierre, cc.codigo, cc.nombre, cc.descripcion, cc.color, cc.orden, cc.activo,
     cc.es_sistema, cc.requiere_solucion_permanente, cc.requiere_rfc_cerrada, cc.requiere_error_conocido,
     cc.cuenta_como_exito, cc.requiere_aprobacion_supervisor,
         (SELECT COUNT(*) FROM problema prob WHERE prob.codigo_problema = cc.codigo) as usos_tickets
  FROM problema_codigo_cierre cc
  ORDER BY cc.orden, cc.id_codigo_cierre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_codigo_cierre_obtener(p_id_codigo_cierre integer)
 RETURNS SETOF problema_codigo_cierre
 LANGUAGE sql
 STABLE
AS $function$SELECT id_codigo_cierre, codigo, nombre, descripcion, color, orden, activo, es_sistema, requiere_solucion_permanente, requiere_rfc_cerrada, requiere_error_conocido, cuenta_como_exito, requiere_aprobacion_supervisor FROM problema_codigo_cierre WHERE id_codigo_cierre = p_id_codigo_cierre;$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_contar_panel_aprobador()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM problema p
  LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
  LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.estado_registro = true AND (it.nivel = 3 OR pt.nivel = 1)
    AND NOT EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc WHERE pc.id_problema = p.id_problema);
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_contar_problema_crear(p_year numeric)
 RETURNS TABLE(c bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as c FROM problema WHERE EXTRACT(YEAR FROM fecha_creacion) = p_year;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_contar_valor_catalogo_eliminar(p_id_categoria integer)
 RETURNS TABLE(count bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) as count FROM problema WHERE id_categoria = p_id_categoria;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_es_del_supervisor(p_id_problema integer, p_id_supervisor integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM problema p JOIN departamento_ti d ON d.id_departamento = p.id_departamento
  WHERE p.id_problema = p_id_problema AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_estado_listar()
 RETURNS TABLE(id_estado integer, codigo character varying, nombre character varying, color character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT e.id_estado, e.codigo, e.nombre, e.color FROM problema_estado e ORDER BY e.orden;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_existe_problema(p_id_problema integer, p_id_usuario integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM problema p JOIN tecnico_detalle td ON td.id_departamento = p.id_departamento
  WHERE p.id_problema = p_id_problema AND td.id_usuario = p_id_usuario AND td.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_existe_problema_actualizar(p_id_problema integer, p_id_perfil integer, p_id_usuario integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM problema p
     WHERE p.id_problema = p_id_problema
       AND CASE p_id_perfil::int
             WHEN 2 THEN EXISTS (SELECT 1 FROM tecnico_detalle td WHERE td.id_departamento = p.id_departamento AND td.id_usuario = p_id_usuario AND td.estado_registro = true)
             WHEN 4 THEN EXISTS (SELECT 1 FROM departamento_ti d WHERE d.id_departamento = p.id_departamento AND d.id_supervisor = p_id_usuario AND d.estado_registro = true)
             ELSE p.estado_registro END
  ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_existe_problema_crear(p_id_ticket integer, p_id_departamento integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM ticket WHERE id_ticket = p_id_ticket AND id_departamento = p_id_departamento AND estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_incidentes(p_ids_problema integer[])
 RETURNS TABLE(id_problema integer, id_ticket integer, codigo_ticket character varying, titulo character varying, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT pi.id_problema, t.id_ticket, t.codigo_ticket, t.titulo, t.fecha_creacion
    FROM problema_incidente pi
    JOIN ticket t ON t.id_ticket = pi.id_ticket AND t.estado_registro = true
   WHERE pi.id_problema = ANY(p_ids_problema)
   ORDER BY t.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_analisis()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, estado_nombre text, causa_raiz text, metodo_analisis character varying, es_error_conocido boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
            p.causa_raiz, p.metodo_analisis, p.es_error_conocido
     FROM problema p
     WHERE p.estado_registro = true
     ORDER BY p.id_problema DESC
     LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_de_tecnicos(p_id_usuario_asignado integer, p_id_departamento integer)
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_estado integer, causa_raiz text, solucion_temporal text, metodo_analisis character varying, fecha_creacion timestamp with time zone, tecnico_asignado text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_del_departamento(p_id_usuario_asignado integer, p_id_departamento integer)
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_estado integer, causa_raiz text, solucion_temporal text, metodo_analisis character varying, fecha_creacion timestamp with time zone, tecnico_asignado text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_impacto_analizar(p_id_ci_afectado integer[])
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, id_ci_afectado integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.id_ci_afectado, p.fecha_creacion
  FROM problema p
  WHERE p.estado_registro = true AND p.id_ci_afectado = ANY(p_id_ci_afectado::int[])
  ORDER BY p.fecha_creacion DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_problemas(p_id_estado integer, p_solo_kedb boolean, p_solo_mios boolean, p_id_usuario integer, p_id_perfil integer)
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_impacto integer, impacto_nombre character varying, id_urgencia integer, urgencia_nombre character varying, id_prioridad integer, prioridad_nombre character varying, es_mayor boolean, cierre_autorizado boolean, ultima_devolucion text, id_estado integer, estado_nombre text, causa_raiz text, metodo_analisis character varying, solucion_temporal text, es_error_conocido boolean, id_ci_afectado integer, codigo_ci character varying, ci_nombre character varying, id_usuario_asignado integer, tecnico_asignado_nombre text, id_departamento integer, departamento_nombre character varying, solucion_definitiva text, fecha_creacion timestamp with time zone, incidentes_asociados json, id_categoria integer, origen character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
       (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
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
       ) AS incidentes_asociados,
       p.id_categoria,
       p.origen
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_problemas_mayores()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, causa_raiz text, solucion_temporal text, solucion_definitiva text, fecha_creacion timestamp with time zone, fecha_modificacion timestamp with time zone, impacto_nombre character varying, prioridad_nombre character varying, asignado_nombre text, devoluciones integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_problemas_sin_asignar()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_estado integer, id_prioridad integer, fecha_creacion timestamp with time zone, prioridad_nombre character varying, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_listar_todos_los_equipos_problemas()
 RETURNS TABLE(id_departamento integer, total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_departamento, COUNT(p.id_problema)::int AS total
  FROM problema p
  WHERE p.estado_registro = true AND p.id_estado IN (1, 2, 3, 4) AND p.id_departamento IS NOT NULL
  GROUP BY p.id_departamento;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_mayor_y_autorizado(p_id_problema integer)
 RETURNS TABLE(es_mayor boolean, autorizado boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor,
        EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc
                 WHERE pc.id_problema = p.id_problema AND pc.decision = 'APROBADO') AS autorizado
   FROM problema p
   LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
   LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.id_problema = p_id_problema;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_metodo_analisis_activos()
 RETURNS TABLE(id_metodo integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, plantilla_ayuda text, usos_tickets integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ma.id_metodo, ma.codigo, ma.nombre, ma.descripcion, ma.color, ma.orden, ma.activo, ma.es_sistema,
     ma.plantilla_ayuda, 0 as usos_tickets
  FROM problema_metodo_analisis ma
  ORDER BY ma.orden, ma.id_metodo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_metodo_analisis_listar_catalogos_problemas()
 RETURNS TABLE(id_metodo integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, plantilla_ayuda text, usos_tickets bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT ma.id_metodo, ma.codigo, ma.nombre, ma.descripcion, ma.color, ma.orden, ma.activo, ma.es_sistema,
     ma.plantilla_ayuda,
         (SELECT COUNT(*) FROM problema prob WHERE prob.metodo_analisis = ma.codigo) as usos_tickets
  FROM problema_metodo_analisis ma
  ORDER BY ma.orden, ma.id_metodo;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_mismo_grupo_que_ticket(p_id_problema integer, p_id_ticket integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM problema p JOIN ticket t ON t.id_departamento = p.id_departamento
    WHERE p.id_problema = p_id_problema AND t.id_ticket = p_id_ticket AND t.estado_registro = true
  ) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_objetivo_tiempo_listar()
 RETURNS TABLE(id_objetivo integer, id_prioridad integer, prioridad_nombre character varying, color character varying, nivel smallint, primera_respuesta_horas integer, diagnostico_horas integer, resolucion_total_horas integer, descripcion_operativa text, umbrales_alerta jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT o.id_objetivo, o.id_prioridad, pr.nombre AS prioridad_nombre, pr.color, pr.nivel,
         o.primera_respuesta_horas, o.diagnostico_horas, o.resolucion_total_horas,
         o.descripcion_operativa, o.umbrales_alerta
  FROM problema_objetivo_tiempo o
  LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = o.id_prioridad
  ORDER BY pr.nivel ASC NULLS LAST, o.id_objetivo ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_obtener_panel_problemas()
 RETURNS TABLE(abiertos integer, sin_asignar integer, vencidos integer, por_vencer integer, kedb_marcados integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_obtener_problema(p_id_problema integer)
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_impacto integer, impacto_nombre character varying, id_urgencia integer, urgencia_nombre character varying, id_prioridad integer, prioridad_nombre character varying, es_mayor boolean, cierre_autorizado boolean, ultima_devolucion text, id_estado integer, estado_nombre text, causa_raiz text, metodo_analisis character varying, solucion_temporal text, es_error_conocido boolean, id_ci_afectado integer, codigo_ci character varying, ci_nombre character varying, id_usuario_asignado integer, tecnico_asignado_nombre text, id_departamento integer, departamento_nombre character varying, solucion_definitiva text, fecha_creacion timestamp with time zone, incidentes_asociados json)
 LANGUAGE sql
 STABLE
AS $function$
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
       (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_obtener_problema_actualizar(p_id_problema integer)
 RETURNS TABLE(id_estado integer, solucion_definitiva text, solucion_temporal text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_estado, solucion_definitiva, solucion_temporal FROM problema WHERE id_problema = p_id_problema;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_obtener_problema_resolver(p_id_problema integer)
 RETURNS TABLE(id_estado integer, es_mayor boolean, id_usuario_asignado integer, autorizado boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_estado, (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor, p.id_usuario_asignado,
        EXISTS (SELECT 1 FROM problema_cierre_aprobacion pc
                 WHERE pc.id_problema = p.id_problema AND pc.decision = 'APROBADO') AS autorizado
   FROM problema p
   LEFT JOIN impacto_ticket it ON it.id_impacto = p.id_impacto
   LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
  WHERE p.id_problema = p_id_problema AND p.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_obtener_reportes_problemas()
 RETURNS TABLE(total integer, abiertos integer, cerrados integer, kedb integer, con_causa_raiz integer, dias_cierre_promedio numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
     COUNT(*)::int AS total,
     COUNT(*) FILTER (WHERE p.id_estado NOT IN (5,6))::int AS abiertos,
     COUNT(*) FILTER (WHERE p.id_estado IN (5,6))::int AS cerrados,
     COUNT(*) FILTER (WHERE p.es_error_conocido = true)::int AS kedb,
     COUNT(*) FILTER (WHERE p.causa_raiz IS NOT NULL AND p.causa_raiz <> '')::int AS con_causa_raiz,
     ROUND(AVG(EXTRACT(EPOCH FROM (p.fecha_modificacion - p.fecha_creacion))/86400) FILTER (WHERE p.id_estado IN (5,6))::numeric, 2) AS dias_cierre_promedio
  FROM problema p
  WHERE p.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_origen_listar()
 RETURNS TABLE(id_origen integer, codigo character varying, nombre character varying, descripcion text, color character varying, orden integer, activo boolean, es_sistema boolean, requiere_incidentes boolean, es_proactivo boolean, usos_tickets bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT o.id_origen, o.codigo, o.nombre, o.descripcion, o.color, o.orden, o.activo, o.es_sistema,
     o.requiere_incidentes, o.es_proactivo,
         (SELECT COUNT(*) FROM problema prob WHERE prob.origen = o.codigo) as usos_tickets
  FROM problema_origen o
  ORDER BY o.orden, o.id_origen;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_origen_obtener(p_id_origen integer)
 RETURNS SETOF problema_origen
 LANGUAGE sql
 STABLE
AS $function$SELECT id_origen, codigo, nombre, descripcion, color, orden, activo, es_sistema, requiere_incidentes, es_proactivo FROM problema_origen WHERE id_origen = p_id_origen;$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_panel_por_vencer()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, estado_nombre text, prioridad_nombre character varying, asignado text, fecha_objetivo timestamp with time zone, horas_restantes integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema, p.codigo_problema, p.titulo,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_panel_sin_asignar()
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, prioridad_nombre character varying, estado_nombre text, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_problema, p.codigo_problema, p.titulo, pr.nombre AS prioridad_nombre,
            (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre, p.fecha_creacion
     FROM problema p
     LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
     WHERE p.estado_registro = true AND p.id_estado NOT IN (5,6) AND p.id_usuario_asignado IS NULL
     ORDER BY p.fecha_creacion ASC
     LIMIT 10;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_reporte_estados()
 RETURNS TABLE(estado text, total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT e.nombre::text AS estado, COUNT(*)::int AS total
     FROM problema p
     JOIN problema_estado e ON e.id_estado = p.id_estado
    WHERE p.estado_registro = true
    GROUP BY e.nombre, e.orden
    ORDER BY 2 DESC, e.orden;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_reporte_prioridades()
 RETURNS TABLE(prioridad character varying, total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(pr.nombre,'Sin prioridad') AS prioridad, COUNT(*)::int AS total
  FROM problema p
  LEFT JOIN prioridad_ticket pr ON pr.id_prioridad = p.id_prioridad
  WHERE p.estado_registro = true
  GROUP BY 1 ORDER BY 2 DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_problema_titulo(p_id_problema integer)
 RETURNS TABLE(titulo character varying, descripcion text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT titulo, descripcion FROM problema WHERE id_problema = p_id_problema;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proveedor_catalogo()
 RETURNS TABLE(id_proveedor integer, nombre character varying, ruc character varying, habilitado_sunat boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_proveedor, COALESCE(p.razon_social, p.nombre) AS nombre, p.ruc, (p.ruc IS NOT NULL) AS habilitado_sunat
    FROM proveedor_ti p WHERE p.estado_registro = true ORDER BY 2;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proveedor_facturacion()
 RETURNS TABLE(id_proveedor integer, codigo_proveedor character varying, nombre character varying, razon_social character varying, ruc character varying, habilitado_sunat boolean, comprobantes integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_proveedor, p.codigo_proveedor, p.nombre, p.razon_social, p.ruc, (p.ruc IS NOT NULL) AS habilitado_sunat,
         (SELECT COUNT(*)::int FROM comprobante_proveedor c WHERE c.id_proveedor = p.id_proveedor AND c.estado_registro) AS comprobantes
    FROM proveedor_ti p WHERE p.estado_registro = true ORDER BY p.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proveedor_listar(p_incluir_inactivos boolean)
 RETURNS TABLE(id_proveedor integer, codigo_proveedor character varying, nombre character varying, razon_social character varying, ruc character varying, tipo_servicio character varying, contacto_nombre character varying, contacto_correo character varying, contacto_telefono character varying, numero_contrato character varying, fecha_inicio date, fecha_vencimiento date, servicio_soportado character varying, compromiso_sla text, evaluacion_desempeno smallint, estado character varying, observaciones text, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_proveedor, p.codigo_proveedor, p.nombre, p.razon_social, p.ruc, p.tipo_servicio, p.contacto_nombre, p.contacto_correo,
         p.contacto_telefono, p.numero_contrato, p.fecha_inicio, p.fecha_vencimiento, p.servicio_soportado,
         p.compromiso_sla, p.evaluacion_desempeno, p.estado, p.observaciones, p.fecha_creacion
    FROM proveedor_ti p
   WHERE p_incluir_inactivos OR p.estado_registro = true
   ORDER BY p.fecha_vencimiento NULLS LAST, p.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proveedor_listar_contratos()
 RETURNS TABLE(id_proveedor integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_proveedor, nombre FROM proveedor_ti WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proveedor_ruc(p_id_proveedor integer)
 RETURNS TABLE(ruc character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.ruc FROM proveedor_ti p WHERE p.id_proveedor = p_id_proveedor AND p.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_recepcion_catalogo()
 RETURNS TABLE(id_recepcion integer, codigo character varying, id_proveedor integer, documento character varying, fecha_recepcion date)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT r.id_recepcion, r.codigo, r.id_proveedor, r.documento, r.fecha_recepcion
    FROM recepcion_activo r WHERE r.estado_registro = true ORDER BY r.fecha_recepcion DESC LIMIT 200;
$function$;

CREATE OR REPLACE FUNCTION public.fn_recordatorio_listar(p_id_usuario integer)
 RETURNS SETOF tecnico_recordatorios
 LANGUAGE sql
 STABLE
AS $function$SELECT r.id_recordatorio, r.id_usuario, r.titulo, r.fecha_hora, r.repeticion, r.objeto_tipo, r.objeto_id, r.completado, r.fecha_creacion FROM tecnico_recordatorios r WHERE r.id_usuario = p_id_usuario ORDER BY r.fecha_hora ASC;$function$;

CREATE OR REPLACE FUNCTION public.fn_renovacion_contrato_listar()
 RETURNS TABLE(id_renovacion integer, fecha_solicitud timestamp with time zone, monto_propuesto numeric, estado character varying, comentario text, contrato_codigo character varying, contrato_nombre character varying, solicita_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT r.id_renovacion, r.fecha_solicitud, r.monto_propuesto, r.estado, r.comentario,
         c.codigo AS contrato_codigo, c.nombre AS contrato_nombre,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicita_nombre
  FROM renovacion_contrato r
  JOIN contrato_ti c ON c.id_contrato = r.id_contrato
  LEFT JOIN usuario u ON u.id_usuario = r.id_usuario_solicita
  WHERE r.estado_registro = true
  ORDER BY r.fecha_solicitud DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_reporte_indicadores(p_id_supervisor integer, p_id_usuario_area integer)
 RETURNS TABLE(total integer, incidentes integer, solicitudes integer, resueltos_total integer, a_tiempo integer, p1 integer, p2 integer, p3 integer, p4 integer, abiertos integer, asignados integer, en_proceso integer, en_espera integer, resueltos integer, cerrados integer, inc_resueltos integer, inc_a_tiempo integer, sol_resueltos integer, sol_a_tiempo integer, activos_p1 integer, activos_p2 integer, activos_p3 integer, activos_p4 integer)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_audiencias(p_ids_servicios integer[])
 RETURNS TABLE(id_servicio integer, perfiles_habilitados integer[])
 LANGUAGE sql
 STABLE
AS $function$
  SELECT sp.id_servicio, array_agg(sp.id_perfil ORDER BY sp.id_perfil)::int[] AS perfiles_habilitados
    FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = ANY (p_ids_servicios) GROUP BY sp.id_servicio;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_catalogo_listar_catalogos_problemas()
 RETURNS TABLE(id_servicio integer, codigo_servicio character varying, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_servicio, codigo_servicio, nombre FROM servicio_catalogo WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_catalogo_obtener(p_id_servicio integer)
 RETURNS TABLE(id_servicio integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_servicio, nombre FROM servicio_catalogo WHERE id_servicio = p_id_servicio AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_detalle(p_id_servicio integer)
 RETURNS TABLE(id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying, descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer, sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb, id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text, plantilla jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre,
         s.plantilla
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE s.id_servicio = p_id_servicio;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_fila(p_id_servicio integer)
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio;$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_listar(p_estado character varying, p_id_tipo integer, p_id_categoria integer, p_sin_categoria boolean, p_buscar character varying)
 RETURNS TABLE(id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying, descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer, sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb, id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    LEFT JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE CASE p_estado WHEN 'inactivos' THEN s.estado_registro = false WHEN 'todos' THEN true ELSE s.estado_registro = true END
     AND (p_id_tipo IS NULL OR s.id_tipo_ticket = p_id_tipo)
     AND (NOT p_sin_categoria OR s.id_categoria IS NULL)
     AND (p_id_categoria IS NULL OR s.id_categoria = p_id_categoria)
     AND (p_buscar IS NULL OR s.nombre ILIKE p_buscar OR s.codigo_servicio ILIKE p_buscar OR s.descripcion_comercial ILIKE p_buscar)
   ORDER BY s.id_tipo_ticket ASC, s.id_servicio ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_pasos(p_id_servicio integer)
 RETURNS TABLE(id_paso integer, id_servicio integer, orden smallint, codigo_paso character varying, nombre_paso character varying, rol_ejecutor character varying, es_compuerta_aprobacion boolean, pausa_sla boolean, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_paso, p.id_servicio, p.orden, p.codigo_paso, p.nombre_paso, p.rol_ejecutor,
         p.es_compuerta_aprobacion, p.pausa_sla, p.estado_registro
    FROM servicio_flujo_paso p
   WHERE p.estado_registro = true AND (p_id_servicio IS NULL OR p.id_servicio = p_id_servicio)
   ORDER BY p.id_servicio, p.orden ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_perfiles(p_id_servicio integer)
 RETURNS TABLE(id_perfil integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT sp.id_perfil FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = p_id_servicio ORDER BY sp.id_perfil;
$function$;

CREATE OR REPLACE FUNCTION public.fn_servicio_siguiente_numero(p_id_tipo integer, p_id_categoria integer, p_id_servicio_excluir integer)
 RETURNS TABLE(siguiente integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(MAX(substring(s.codigo_servicio from '([0-9]+)$')::int), 0) + 1 AS siguiente
    FROM servicio_catalogo s
   WHERE s.id_tipo_ticket = p_id_tipo
     AND s.id_categoria IS NOT DISTINCT FROM p_id_categoria
     AND (p_id_servicio_excluir IS NULL OR s.id_servicio <> p_id_servicio_excluir)
     AND s.codigo_servicio ~ '[0-9]+$';
$function$;

CREATE OR REPLACE FUNCTION public.fn_sla_motivos_espera()
 RETURNS TABLE(id_motivo_espera integer, nombre character varying, descripcion character varying, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_motivo_espera, nombre, descripcion, estado_registro FROM motivo_espera_ticket
   WHERE estado_registro = true ORDER BY id_motivo_espera ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_sla_objetivos_problema()
 RETURNS TABLE(id_objetivo integer, id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying, prioridad_color character varying, primera_respuesta_horas integer, diagnostico_horas integer, resolucion_total_horas integer, descripcion_operativa text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT pot.id_objetivo, pot.id_prioridad, pt.codigo AS prioridad_codigo, pt.nombre AS prioridad_nombre, pt.color AS prioridad_color,
         pot.primera_respuesta_horas, pot.diagnostico_horas, pot.resolucion_total_horas, pot.descripcion_operativa
    FROM problema_objetivo_tiempo pot
    JOIN prioridad_ticket pt ON pt.id_prioridad = pot.id_prioridad
   ORDER BY pt.nivel ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_sla_prioridades()
 RETURNS TABLE(id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, tiempo_primera_respuesta_hrs integer, tiempo_resolucion_horas integer, color character varying, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_prioridad, codigo, nombre, nivel, tiempo_primera_respuesta_hrs, tiempo_resolucion_horas, color, estado_registro
    FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_software_autorizado_listar()
 RETURNS TABLE(id_software integer, nombre character varying, fabricante character varying, version character varying, categoria character varying, licencia_requerida boolean, estado character varying, fecha_aprobacion timestamp with time zone, aprueba_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_software, s.nombre, s.fabricante, s.version, s.categoria, s.licencia_requerida,
         s.estado, s.fecha_aprobacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS aprueba_nombre
  FROM software_autorizado s
  LEFT JOIN usuario u ON u.id_usuario = s.id_usuario_aprueba
  WHERE s.estado_registro = true
  ORDER BY s.estado, s.nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_contar_panel_activos()
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM solicitud_baja_activo WHERE estado_registro = true AND estado = 'APROBADA' AND acta IS NULL;
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_contar_panel_aprobador(p_umbral_monto numeric)
 RETURNS TABLE(c integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS c FROM solicitud_baja_activo s
  JOIN activo a ON a.id_activo = s.id_activo
  WHERE s.estado_registro = true AND s.estado = 'PENDIENTE' AND COALESCE(a.costo_compra, 0) >= p_umbral_monto;
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_listar_bajas()
 RETURNS TABLE(id_solicitud integer, motivo text, estado character varying, fecha_solicitud timestamp with time zone, comentario_resolucion text, destino_final character varying, borrado_seguro boolean, acta text, fecha_disposicion timestamp with time zone, id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, solicitante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_solicitud, s.motivo, s.estado, s.fecha_solicitud, s.comentario_resolucion,
         s.destino_final, s.borrado_seguro, s.acta, s.fecha_disposicion,
         a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS solicitante_nombre
  FROM solicitud_baja_activo s
  JOIN activo a ON a.id_activo = s.id_activo
  LEFT JOIN usuario u ON u.id_usuario = s.id_usuario_solicita
  WHERE s.estado_registro = true
  ORDER BY (s.estado = 'PENDIENTE') DESC, s.fecha_solicitud DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_listar_bajas_aprobaciones(p_historial numeric, p_umbral boolean, p_alcance character varying, p_id_departamento_empresa integer, p_id_supervisor integer)
 RETURNS TABLE(id_solicitud integer, id_activo integer, motivo text, estado character varying, comentario_resolucion text, fecha_solicitud timestamp with time zone, fecha_resolucion timestamp with time zone, destino_final character varying, fecha_disposicion timestamp with time zone, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, costo_compra numeric, requiere_aprobador boolean, solicitante_nombre text, custodio_nombre text, resolutor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_listar_bajas_por_monto(p_umbral_monto numeric)
 RETURNS TABLE(id_solicitud integer, id_activo integer, motivo text, fecha_solicitud timestamp with time zone, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, costo_compra numeric, solicitante_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_obtener_baja_decidir(p_id_solicitud integer)
 RETURNS TABLE(id_solicitud integer, id_activo integer, estado character varying, id_usuario_solicita integer, motivo text, costo numeric, estado_activo character varying, id_usuario_custodio integer, id_departamento integer, area_custodio integer, area_solicitante integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_solicitud, s.id_activo, s.estado, s.id_usuario_solicita, s.motivo,
        COALESCE(a.costo_compra, 0) AS costo, a.estado_activo, a.id_usuario_custodio, a.id_departamento,
        uc.id_departamento_empresa AS area_custodio, us.id_departamento_empresa AS area_solicitante
   FROM solicitud_baja_activo s
   JOIN activo a ON a.id_activo = s.id_activo
   LEFT JOIN usuario uc ON uc.id_usuario = a.id_usuario_custodio
   LEFT JOIN usuario us ON us.id_usuario = s.id_usuario_solicita
  WHERE s.id_solicitud = p_id_solicitud AND s.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_solicitud_baja_activo_obtener_baja_solicitar(p_id_activo integer)
 RETURNS TABLE(id_solicitud integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_solicitud FROM solicitud_baja_activo
  WHERE id_activo = p_id_activo AND estado = 'PENDIENTE' AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_alertas(p_id_supervisor integer)
 RETURNS TABLE(incidentes_mayores integer, p1p2_sin_asignar integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (SELECT COUNT(*)::int FROM incidente_mayor im
           WHERE im.estado IN ('ABIERTO', 'MITIGADO') AND im.estado_registro = true) AS incidentes_mayores,
         (SELECT COUNT(*)::int FROM ticket t
           WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
             AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND t.id_usuario_asignado IS NULL AND t.id_prioridad IN (1, 2)) AS p1p2_sin_asignar;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_aprobaciones_tecnicas(p_id_supervisor integer)
 RETURNS TABLE(id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying, id_estado integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone, justificacion text, solicitante_nombre text, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado, c.ventana_inicio, c.ventana_fin, c.justificacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre, c.fecha_creacion
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AND c.id_estado = 2
     AND NOT (COALESCE(c.campos_adicionales, '{}'::jsonb) ? 'aprobacion_tecnica')
   ORDER BY c.fecha_creacion ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_escalamientos(p_id_supervisor integer)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_estado integer, estado_nombre character varying, id_prioridad integer, prioridad_nombre character varying, fecha_limite_sla timestamp with time zone, riesgo text, asignado_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_estado, et.nombre AS estado_nombre,
         t.id_prioridad, pt.nombre AS prioridad_nombre,
         (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) AS fecha_limite_sla,
         CASE WHEN (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now() THEN 'VENCIDO' ELSE 'EN_RIESGO' END AS riesgo,
         CONCAT(ua.nombres, ' ', ua.apellido_paterno) AS asignado_nombre
    FROM ticket t
    LEFT JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = t.id_prioridad
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
     AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) <= now() + interval '4 hours'
   ORDER BY fecha_limite_sla ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_incumplidos_por_servicio(p_id_supervisor integer)
 RETURNS TABLE(servicio character varying, vencidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(s.nombre, 'Sin servicio') AS servicio, COUNT(*)::int AS vencidos
    FROM ticket t
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))
   GROUP BY s.nombre
   ORDER BY vencidos DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_incumplidos_por_tecnico(p_id_supervisor integer)
 RETURNS TABLE(tecnico text, vencidos integer, aun_abiertos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(CONCAT(u.nombres, ' ', u.apellido_paterno), 'Sin asignar') AS tecnico,
         COUNT(*)::int AS vencidos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS aun_abiertos
    FROM ticket t
    LEFT JOIN usuario u ON u.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
     AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY vencidos DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_incumplidos_total(p_id_supervisor integer)
 RETURNS TABLE(vencidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*)::int AS vencidos FROM ticket t
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()));
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_indicadores(p_id_supervisor integer)
 RETURNS TABLE(abiertos integer, sin_asignar integer, vencidos integer, por_vencer integer, csat_promedio numeric)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS abiertos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)) AND t.id_usuario_asignado IS NULL AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')))::int AS sin_asignar,
         COUNT(*) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos,
         COUNT(*) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
                            AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) BETWEEN now() AND now() + interval '4 hours')::int AS por_vencer,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM ticket t
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_productividad(p_id_supervisor integer)
 RETURNS TABLE(id_usuario integer, tecnico text, resueltos integer, horas_promedio numeric, csat_promedio numeric, sla_incumplidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico,
         COUNT(t.id_ticket) FILTER (WHERE t.fecha_resolucion IS NOT NULL)::int AS resueltos,
         ROUND(AVG(EXTRACT(EPOCH FROM (t.fecha_resolucion - t.fecha_creacion)) / 3600)::numeric, 1) AS horas_promedio,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio,
         COUNT(t.id_ticket) FILTER (WHERE t.sla_cumplido = false)::int AS sla_incumplidos
    FROM usuario u
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario AND t.estado_registro = true
   WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY resueltos DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervision_tecnicos(p_id_supervisor integer)
 RETURNS TABLE(id_usuario integer, nombre text, asignados_abiertos integer, vencidos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         COUNT(t.id_ticket) FILTER (WHERE (t.id_estado IN (1, 2, 3, 4)))::int AS asignados_abiertos,
         COUNT(t.id_ticket) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()))::int AS vencidos
    FROM usuario u
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario AND t.estado_registro = true
   WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND u.estado_registro = true
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno
   ORDER BY asignados_abiertos DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_supervisor_tiene_departamento(p_id_departamento integer, p_id_supervisor integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d
          WHERE d.id_departamento = p_id_departamento AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_activo(p_id_tecnico integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM tecnico_detalle td INNER JOIN usuario u ON u.id_usuario = td.id_usuario
          WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true AND u.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_carga(p_id_tecnico integer, p_id_ticket_excluir integer)
 RETURNS TABLE(total bigint)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(t.id_ticket) AS total
    FROM ticket t
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
   WHERE t.id_usuario_asignado = p_id_tecnico
     AND t.estado_registro = true
     AND t.id_estado IN (1, 2, 3, 4) -- en atención
     AND (p_id_ticket_excluir IS NULL OR t.id_ticket <> p_id_ticket_excluir);
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_contadores(p_id_usuario integer)
 RETURNS TABLE(asignados integer, asignados_vencidos integer, pendientes integer, pendientes_criticos integer, problemas integer, candidatos_problema integer, cambios_implementar integer, cambios_en_ejecucion integer, mis_cambios integer, articulos_revision integer)
 LANGUAGE sql
 STABLE
AS $function$
  WITH grupo AS (
      SELECT (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true) AS id_departamento)
  SELECT (SELECT COUNT(*)::int FROM ticket t WHERE t.id_usuario_asignado = p_id_usuario AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true) AS asignados,
         (SELECT COUNT(*)::int FROM ticket t WHERE t.id_usuario_asignado = p_id_usuario AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true
             AND ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now())) AS asignados_vencidos,
         pen.pendientes, pen.pendientes_criticos,
         (SELECT COUNT(*)::int FROM problema p WHERE p.id_usuario_asignado = p_id_usuario AND p.id_estado NOT IN (5, 6) AND p.estado_registro = true) AS problemas,
         -- Servicios con 3 o más incidentes en los últimos 7 días.
         (SELECT COUNT(*)::int FROM (SELECT t.id_servicio FROM ticket t
              WHERE t.id_tipo_ticket = 1 AND t.id_servicio IS NOT NULL AND t.fecha_creacion >= now() - interval '7 days' AND t.estado_registro = true
              GROUP BY t.id_servicio HAVING COUNT(*) >= 3) s) AS candidatos_problema,
         cam.por_implementar AS cambios_implementar, cam.en_ejecucion AS cambios_en_ejecucion,
         (SELECT COUNT(*)::int FROM cambio c WHERE c.id_usuario_solicitante = p_id_usuario AND c.id_estado NOT IN (6, 7, 8) AND c.estado_registro = true) AS mis_cambios,
         (SELECT COUNT(*)::int FROM articulo_conocimiento a WHERE a.id_autor = p_id_usuario AND a.estado_editorial = 'EN_REVISION' AND a.estado_registro = true) AS articulos_revision
    FROM grupo g
   CROSS JOIN LATERAL (SELECT COUNT(*)::int AS pendientes, COUNT(*) FILTER (WHERE t.id_prioridad IN (1, 2))::int AS pendientes_criticos
                         FROM ticket t
                        WHERE t.id_usuario_asignado IS NULL AND t.id_estado NOT IN (5, 6, 7) AND t.estado_registro = true
                          AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
                                           AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
                          AND (g.id_departamento IS NULL OR t.id_departamento = g.id_departamento)) pen
   CROSS JOIN LATERAL (SELECT COUNT(*)::int AS por_implementar, COUNT(*) FILTER (WHERE c.id_estado = 5)::int AS en_ejecucion
                         FROM cambio c
                        WHERE c.id_usuario_responsable = p_id_usuario AND c.id_estado IN (3, 4, 5) AND c.estado_registro = true) cam;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_del_supervisor(p_id_tecnico integer, p_id_supervisor integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM tecnico_detalle td INNER JOIN departamento_ti d ON d.id_departamento = td.id_departamento
          WHERE td.id_usuario = p_id_tecnico AND td.estado_registro = true AND d.estado_registro = true
            AND d.id_supervisor = p_id_supervisor) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_departamento(p_id_usuario integer)
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento FROM tecnico_detalle WHERE id_usuario = p_id_usuario AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_fila(p_id_usuario integer)
 RETURNS SETOF tecnico_detalle
 LANGUAGE sql
 STABLE
AS $function$SELECT td.id_tecnico_detalle, td.id_usuario, td.id_departamento, td.nivel_soporte, td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal, td.estado_registro FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true;$function$;

CREATE OR REPLACE FUNCTION public.fn_tecnico_listar(p_id_departamento integer, p_nivel integer, p_id_supervisor integer)
 RETURNS TABLE(id_tecnico_detalle integer, id_usuario integer, nombres character varying, apellido_paterno character varying, nombre_completo text, correo_electronico character varying, celular character varying, id_departamento integer, departamento_nombre character varying, departamento_codigo character varying, nivel_soporte smallint, capacidad_maxima_tickets integer, estado_operativo character varying, especialidad_principal character varying, estado_registro boolean, ausencia_vigente boolean, motivo_ausencia character varying, tickets_activos integer, tickets_resueltos integer, tickets_criticos integer, tickets_sla_vencido integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre_completo, u.correo_electronico, u.celular,
         td.id_departamento, dep.nombre AS departamento_nombre, dep.codigo AS departamento_codigo, td.nivel_soporte,
         td.capacidad_maxima_tickets, td.estado_operativo, td.especialidad_principal, td.estado_registro,
         -- Ausencia vigente: se calcula al leer para no depender de un proceso nocturno.
         EXISTS (SELECT 1 FROM tecnico_ausencias a
                  WHERE a.id_usuario_tecnico = td.id_usuario AND COALESCE(a.estado_registro, true) = true
                    AND CURRENT_DATE BETWEEN a.fecha_desde::date AND a.fecha_hasta::date) AS ausencia_vigente,
         (SELECT a.motivo FROM tecnico_ausencias a
           WHERE a.id_usuario_tecnico = td.id_usuario AND COALESCE(a.estado_registro, true) = true
             AND CURRENT_DATE BETWEEN a.fecha_desde::date AND a.fecha_hasta::date
           ORDER BY a.fecha_desde DESC LIMIT 1) AS motivo_ausencia,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (5, 6) AND t.estado_registro = true)::int AS tickets_resueltos,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.id_prioridad IN (1, 2) AND t.estado_registro = true)::int AS tickets_criticos,
         COUNT(t.id_ticket) FILTER (WHERE ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) AND t.estado_registro = true)::int AS tickets_sla_vencido
    FROM tecnico_detalle td
    INNER JOIN usuario u ON u.id_usuario = td.id_usuario
    INNER JOIN departamento_ti dep ON dep.id_departamento = td.id_departamento
    LEFT JOIN ticket t ON t.id_usuario_asignado = td.id_usuario
   WHERE td.estado_registro = true AND u.estado_registro = true
     AND (p_id_departamento IS NULL OR td.id_departamento = p_id_departamento)
     AND (p_nivel IS NULL OR td.nivel_soporte = p_nivel)
     AND (p_id_supervisor IS NULL OR td.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d
                                                             WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true))
   GROUP BY td.id_tecnico_detalle, td.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, u.celular, td.id_departamento,
            dep.id_departamento, dep.nombre, dep.codigo, td.nivel_soporte, td.capacidad_maxima_tickets, td.estado_operativo,
            td.especialidad_principal, td.estado_registro
   ORDER BY dep.id_departamento ASC, td.nivel_soporte ASC, u.nombres ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_activos_usuario(p_id_usuario integer)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying, modelo character varying, ubicacion text, es_propio boolean, id_ci integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.atributos->>'ubicacion' AS ubicacion,
         a.id_usuario_custodio IS NOT NULL AS es_propio,
         (SELECT e.id_ci FROM elemento_configuracion e
           WHERE e.id_activo = a.id_activo AND e.estado_registro ORDER BY e.id_ci LIMIT 1) AS id_ci
    FROM activo a
   WHERE a.estado_registro
     AND a.estado_activo IN ('EN_OPERACION', 'MANTENIMIENTO')
     AND (a.id_usuario_custodio = p_id_usuario OR a.id_usuario_custodio IS NULL)
   ORDER BY (a.id_usuario_custodio IS NULL), a.tipo_activo, a.codigo_patrimonial;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_adjuntos(p_id_ticket integer)
 RETURNS TABLE(id_adjunto integer, id_ticket integer, nombre_archivo character varying, tipo_mime character varying, tamano_bytes integer, datos_base64 text, id_usuario_subio integer, usuario_nombre text, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
      a.id_adjunto,
      a.id_ticket,
      a.nombre_archivo,
      a.tipo_mime,
      a.tamano_bytes,
      a.datos_base64,
      a.id_usuario_subio,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as usuario_nombre,
      a.fecha_creacion
    FROM adjunto_ticket a
    INNER JOIN usuario u ON u.id_usuario = a.id_usuario_subio
    WHERE a.id_ticket = p_id_ticket AND a.estado_registro = true
    ORDER BY a.fecha_creacion ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_aprobaciones(p_id_ticket integer)
 RETURNS TABLE(id_ticket_aprobacion integer, id_ticket integer, id_usuario_aprobador integer, aprobador_nombre text, aprobador_correo character varying, id_paso_flujo integer, estado_decision character varying, comentario text, fecha_decision timestamp with time zone, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
      ta.id_ticket_aprobacion,
      ta.id_ticket,
      ta.id_usuario_aprobador,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as aprobador_nombre,
      u.correo_electronico as aprobador_correo,
      ta.id_paso_flujo,
      ta.estado_decision,
      ta.comentario,
      ta.fecha_decision,
      ta.estado_registro
    FROM ticket_aprobacion ta
    INNER JOIN usuario u ON u.id_usuario = ta.id_usuario_aprobador
    WHERE ta.id_ticket = p_id_ticket AND ta.estado_registro = true
    ORDER BY ta.fecha_decision ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_categorias()
 RETURNS SETOF categoria_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_categoria, x.id_tipo_ticket, x.nombre, x.descripcion, x.estado_registro, x.id_padre, x.codigo_corto, x.sla_predeterminado_respuesta, x.sla_predeterminado_resolucion FROM categoria_ticket x WHERE x.estado_registro = true ORDER BY x.id_categoria;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_ci()
 RETURNS TABLE(id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_ci, codigo_ci, nombre, tipo_ci FROM elemento_configuracion WHERE estado_registro = true ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_departamentos(p_id_supervisor integer)
 RETURNS SETOF departamento_ti
 LANGUAGE sql
 STABLE
AS $function$SELECT d.id_departamento, d.codigo, d.nombre, d.descripcion, d.id_supervisor, d.estado_registro, d.tiempo_ola_horas, d.tiempo_ola_critico_hrs FROM departamento_ti d WHERE d.estado_registro = true AND d.id_supervisor = p_id_supervisor ORDER BY d.id_departamento;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_estados()
 RETURNS SETOF estado_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_estado, x.codigo, x.nombre, x.orden, x.es_terminal, x.pausa_sla, x.color, x.estado_registro FROM estado_ticket x WHERE x.estado_registro = true ORDER BY x.orden;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_impactos()
 RETURNS SETOF impacto_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_impacto, x.nivel, x.nombre, x.descripcion, x.estado_registro FROM impacto_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_motivos_espera()
 RETURNS SETOF motivo_espera_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_motivo_espera, x.nombre, x.descripcion, x.estado_registro FROM motivo_espera_ticket x WHERE x.estado_registro = true ORDER BY x.id_motivo_espera;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_prioridades()
 RETURNS SETOF prioridad_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_prioridad, x.codigo, x.nombre, x.nivel, x.tiempo_resolucion_horas, x.tiempo_primera_respuesta_hrs, x.color, x.estado_registro FROM prioridad_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_servicios()
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s LEFT JOIN categoria_ticket c ON c.id_categoria = s.id_categoria WHERE s.estado_registro = true AND (s.id_categoria IS NULL OR c.estado_registro = true) ORDER BY s.codigo_servicio;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_tecnicos(p_id_supervisor integer)
 RETURNS TABLE(id_usuario integer, nombre text, correo character varying, id_departamento integer, departamento_nombre character varying, nivel_soporte smallint, estado_operativo character varying, capacidad_maxima_tickets integer, tickets_activos integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT DISTINCT u.id_usuario,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo,
         td.id_departamento,
         dep.nombre AS departamento_nombre,
         td.nivel_soporte,
         COALESCE(td.estado_operativo, 'DISPONIBLE') AS estado_operativo,
         COALESCE(td.capacidad_maxima_tickets, 8) AS capacidad_maxima_tickets,
         COUNT(t.id_ticket) FILTER (WHERE t.id_estado IN (1, 2, 3, 4) AND t.estado_registro = true)::int AS tickets_activos
    FROM usuario u
    INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
    LEFT JOIN tecnico_detalle td ON td.id_usuario = u.id_usuario AND td.estado_registro = true
    LEFT JOIN departamento_ti dep ON dep.id_departamento = td.id_departamento
    LEFT JOIN ticket t ON t.id_usuario_asignado = u.id_usuario
   WHERE up.id_perfil = 2
     AND up.estado_registro = true
     AND u.estado_registro = true
     AND td.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
   GROUP BY u.id_usuario, u.nombres, u.apellido_paterno, u.correo_electronico, td.id_departamento, dep.nombre, td.nivel_soporte, td.estado_operativo, td.capacidad_maxima_tickets
   ORDER BY nombre;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_tipos()
 RETURNS SETOF tipo_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_tipo_ticket, x.codigo, x.nombre, x.descripcion, x.prefijo_codigo, x.estado_registro FROM tipo_ticket x WHERE x.estado_registro = true ORDER BY x.id_tipo_ticket;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_catalogo_urgencias()
 RETURNS SETOF urgencia_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT x.id_urgencia, x.nivel, x.nombre, x.descripcion, x.estado_registro FROM urgencia_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_clasificacion(p_id_impacto integer, p_id_urgencia integer, p_id_tipo_ticket integer, p_id_categoria integer)
 RETURNS TABLE(nivel_impacto smallint, nivel_urgencia smallint, prefijo_codigo character varying, id_tipo_categoria integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (SELECT i.nivel FROM impacto_ticket i WHERE i.id_impacto = p_id_impacto) AS nivel_impacto,
         (SELECT u.nivel FROM urgencia_ticket u WHERE u.id_urgencia = p_id_urgencia) AS nivel_urgencia,
         (SELECT tt.prefijo_codigo FROM tipo_ticket tt WHERE tt.id_tipo_ticket = p_id_tipo_ticket) AS prefijo_codigo,
         (SELECT c.id_tipo_ticket FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true) AS id_tipo_categoria;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_comentario(p_id_comentario integer)
 RETURNS SETOF comentario_ticket
 LANGUAGE sql
 STABLE
AS $function$SELECT c.id_comentario, c.id_ticket, c.id_usuario, c.comentario, c.es_interno, c.id_estado_cambiado, c.fecha_creacion, c.estado_registro FROM comentario_ticket c WHERE c.id_comentario = p_id_comentario;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_comentarios(p_id_ticket integer, p_con_internos boolean)
 RETURNS TABLE(id_comentario integer, id_ticket integer, id_usuario integer, usuario_nombre text, usuario_correo character varying, comentario text, es_interno boolean, id_estado_cambiado integer, estado_nombre character varying, fecha_creacion timestamp with time zone, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
      c.id_comentario,
      c.id_ticket,
      c.id_usuario,
      CONCAT(u.nombres, ' ', u.apellido_paterno) as usuario_nombre,
      u.correo_electronico as usuario_correo,
      c.comentario,
      c.es_interno,
      c.id_estado_cambiado,
      et.nombre as estado_nombre,
      c.fecha_creacion,
      c.estado_registro
    FROM comentario_ticket c
    INNER JOIN usuario u ON u.id_usuario = c.id_usuario
    LEFT JOIN estado_ticket et ON et.id_estado = c.id_estado_cambiado
   WHERE c.id_ticket = p_id_ticket AND c.estado_registro = true
     AND (p_con_internos OR c.es_interno = false)
   ORDER BY c.fecha_creacion ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_detalle(p_id_ticket integer)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, id_servicio integer, servicio_nombre character varying, servicio_codigo character varying, servicio_requiere_aprobacion boolean, id_departamento integer, id_departamento_empresa integer, departamento_empresa_nombre character varying, departamento_nombre character varying, departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying, id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying, calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer, fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying, impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint, id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying, prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying, estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean, id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer, solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer, tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text, fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone, fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone, fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone, fecha_modificacion timestamp with time zone, campos_adicionales jsonb, id_problema integer, es_incidente_mayor boolean, cambios_vinculados json, codigo_problema character varying, problema_titulo character varying, id_ci integer, codigo_ci character varying, ci_nombre character varying, fecha_reapertura timestamp with time zone, motivo_reapertura text, conteo_reaperturas integer, estado_registro boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
      t.id_ticket,
      t.codigo_ticket,
      t.titulo,
      t.descripcion,
      t.id_tipo_ticket,
      tt.nombre as tipo_nombre,
      tt.codigo as tipo_codigo,
      t.id_categoria,
      cat.nombre as categoria_nombre,
      t.id_servicio,
      s.nombre as servicio_nombre,
      s.codigo_servicio as servicio_codigo,
      s.requiere_aprobacion as servicio_requiere_aprobacion,
      t.id_departamento,
      t.id_departamento_empresa,
      de.nombre as departamento_empresa_nombre,
      dep.nombre as departamento_nombre,
      dep.codigo as departamento_codigo,
      t.canal_comunicacion,
      t.estado_aprobacion,
      t.id_paso_actual,
      swp.nombre_paso as paso_actual_nombre,
      t.categoria_resolucion,
      t.calificacion_csat,
      t.comentario_csat,
      t.fecha_csat,
      t.tiempo_pausado_minutos,
      t.fecha_ultima_pausa,
      t.id_impacto,
      imp.nombre as impacto_nombre,
      imp.nivel as impacto_nivel,
      t.id_urgencia,
      urg.nombre as urgencia_nombre,
      urg.nivel as urgencia_nivel,
      t.id_prioridad,
      prio.codigo as prioridad_codigo,
      prio.nombre as prioridad_nombre,
      prio.color as prioridad_color,
      prio.tiempo_resolucion_horas,
      t.id_estado,
      et.codigo as estado_codigo,
      et.nombre as estado_nombre,
      et.color as estado_color,
      et.pausa_sla,
      et.es_terminal,
      t.id_motivo_espera,
      me.nombre as motivo_espera_nombre,
      t.id_usuario_solicitante,
      CONCAT(us.nombres, ' ', us.apellido_paterno) as solicitante_nombre,
      us.correo_electronico as solicitante_correo,
      t.id_usuario_asignado,
      CONCAT(ua.nombres, ' ', ua.apellido_paterno) as tecnico_nombre,
      ua.correo_electronico as tecnico_correo,
      t.solucion_aplicada,
      t.motivo_cancelacion,
      t.fecha_limite_sla,
      t.fecha_limite_respuesta_sla,
      t.fecha_primera_respuesta,
      t.fecha_resolucion,
      t.fecha_cierre,
      t.sla_cumplido,
      t.fecha_creacion,
      t.fecha_modificacion,
      t.campos_adicionales,
      t.id_problema,
      t.es_incidente_mayor,
      (SELECT COALESCE(json_agg(json_build_object(
                'id_cambio', c.id_cambio, 'codigo_cambio', c.codigo_cambio, 'titulo', c.titulo,
                'estado', CASE c.id_estado WHEN 1 THEN 'Registrado' WHEN 2 THEN 'Evaluación CAB' WHEN 3 THEN 'Aprobado'
                          WHEN 4 THEN 'En planificación' WHEN 5 THEN 'En ejecución' WHEN 6 THEN 'Exitoso'
                          WHEN 7 THEN 'Fallido' WHEN 8 THEN 'Cancelado' END)
              ORDER BY c.id_cambio), '[]'::json)
         FROM cambio c
        WHERE c.estado_registro = true
          AND (c.id_solicitud_origen = t.id_ticket OR c.id_incidente_origen = t.id_ticket)) AS cambios_vinculados,
      p.codigo_problema,
      p.titulo as problema_titulo,
      t.id_ci,
      ci.codigo_ci,
      ci.nombre as ci_nombre,
      t.fecha_reapertura,
      t.motivo_reapertura,
      COALESCE(t.conteo_reaperturas, 0) as conteo_reaperturas,
      t.estado_registro
    FROM vista_ticket t
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = t.id_categoria
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
    LEFT JOIN departamento_ti dep ON dep.id_departamento = t.id_departamento
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = t.id_departamento_empresa
    LEFT JOIN servicio_flujo_paso swp ON swp.id_paso = t.id_paso_actual
    INNER JOIN impacto_ticket imp ON imp.id_impacto = t.id_impacto
    INNER JOIN urgencia_ticket urg ON urg.id_urgencia = t.id_urgencia
    INNER JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN motivo_espera_ticket me ON me.id_motivo_espera = t.id_motivo_espera
    INNER JOIN usuario us ON us.id_usuario = t.id_usuario_solicitante
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
    LEFT JOIN problema p ON p.id_problema = t.id_problema
    LEFT JOIN elemento_configuracion ci ON ci.id_ci = t.id_ci
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_listar(p_id_usuario integer, p_id_perfil integer, p_vista character varying, p_id_tipo integer, p_id_prioridad integer, p_id_estado integer, p_id_departamento integer, p_id_servicio integer, p_estado_aprobacion character varying, p_sla_vencido boolean, p_solicitante character varying, p_tecnico character varying, p_solo_asignados boolean, p_buscar character varying)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, id_servicio integer, servicio_nombre character varying, servicio_codigo character varying, id_departamento integer, departamento_nombre character varying, departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying, id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying, calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer, fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying, impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint, id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying, prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying, estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean, id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer, solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer, tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text, fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone, fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone, fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone, fecha_modificacion timestamp with time zone, campos_adicionales jsonb, estado_registro boolean, comentarios_cantidad integer, adjuntos_cantidad integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
      t.id_ticket,
      t.codigo_ticket,
      t.titulo,
      t.descripcion,
      t.id_tipo_ticket,
      tt.nombre as tipo_nombre,
      tt.codigo as tipo_codigo,
      t.id_categoria,
      cat.nombre as categoria_nombre,
      t.id_servicio,
      s.nombre as servicio_nombre,
      s.codigo_servicio as servicio_codigo,
      t.id_departamento,
      dep.nombre as departamento_nombre,
      dep.codigo as departamento_codigo,
      t.canal_comunicacion,
      t.estado_aprobacion,
      t.id_paso_actual,
      swp.nombre_paso as paso_actual_nombre,
      t.categoria_resolucion,
      t.calificacion_csat,
      t.comentario_csat,
      t.fecha_csat,
      t.tiempo_pausado_minutos,
      t.fecha_ultima_pausa,
      t.id_impacto,
      imp.nombre as impacto_nombre,
      imp.nivel as impacto_nivel,
      t.id_urgencia,
      urg.nombre as urgencia_nombre,
      urg.nivel as urgencia_nivel,
      t.id_prioridad,
      prio.codigo as prioridad_codigo,
      prio.nombre as prioridad_nombre,
      prio.color as prioridad_color,
      prio.tiempo_resolucion_horas,
      t.id_estado,
      et.codigo as estado_codigo,
      et.nombre as estado_nombre,
      et.color as estado_color,
      et.pausa_sla,
      et.es_terminal,
      t.id_motivo_espera,
      me.nombre as motivo_espera_nombre,
      t.id_usuario_solicitante,
      CONCAT(us.nombres, ' ', us.apellido_paterno) as solicitante_nombre,
      us.correo_electronico as solicitante_correo,
      t.id_usuario_asignado,
      CONCAT(ua.nombres, ' ', ua.apellido_paterno) as tecnico_nombre,
      ua.correo_electronico as tecnico_correo,
      t.solucion_aplicada,
      t.motivo_cancelacion,
      t.fecha_limite_sla,
      t.fecha_limite_respuesta_sla,
      t.fecha_primera_respuesta,
      t.fecha_resolucion,
      t.fecha_cierre,
      t.sla_cumplido,
      t.fecha_creacion,
      t.fecha_modificacion,
      t.campos_adicionales,
      t.estado_registro,
      (SELECT COUNT(*) FROM comentario_ticket c WHERE c.id_ticket = t.id_ticket AND c.estado_registro = true)::int as comentarios_cantidad,
      (SELECT COUNT(*) FROM adjunto_ticket a WHERE a.id_ticket = t.id_ticket AND a.estado_registro = true)::int as adjuntos_cantidad
    FROM vista_ticket t
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = t.id_categoria
    LEFT JOIN servicio_catalogo s ON s.id_servicio = t.id_servicio
      LEFT JOIN departamento_ti dep ON dep.id_departamento = t.id_departamento
    LEFT JOIN servicio_flujo_paso swp ON swp.id_paso = t.id_paso_actual
    INNER JOIN impacto_ticket imp ON imp.id_impacto = t.id_impacto
    INNER JOIN urgencia_ticket urg ON urg.id_urgencia = t.id_urgencia
    INNER JOIN prioridad_ticket prio ON prio.id_prioridad = t.id_prioridad
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
    LEFT JOIN motivo_espera_ticket me ON me.id_motivo_espera = t.id_motivo_espera
    INNER JOIN usuario us ON us.id_usuario = t.id_usuario_solicitante
    LEFT JOIN usuario ua ON ua.id_usuario = t.id_usuario_asignado
   WHERE t.estado_registro = true
     -- Técnico: solo su departamento resolutor (salvo en "mios")
     AND (p_id_perfil IS DISTINCT FROM 2 OR p_vista = 'mios'
          OR t.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true))
     -- Gestor de Área: solo su área de negocio
     AND (p_id_perfil IS DISTINCT FROM 5
          OR t.id_departamento_empresa = (SELECT u1.id_departamento_empresa FROM usuario u1 WHERE u1.id_usuario = p_id_usuario)
          OR t.id_usuario_solicitante IN (SELECT u2.id_usuario FROM usuario u2
               WHERE u2.id_departamento_empresa = (SELECT u3.id_departamento_empresa FROM usuario u3 WHERE u3.id_usuario = p_id_usuario)))
     -- Supervisor: solo los grupos de TI que supervisa (salvo en "mios")
     AND (p_id_perfil IS DISTINCT FROM 4 OR p_vista = 'mios'
          OR t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_usuario AND d.estado_registro = true))
     -- Solicitante: solo sus propios tickets
     AND (p_id_perfil IS DISTINCT FROM 3 OR t.id_usuario_solicitante = p_id_usuario OR t.usuario_creacion = p_id_usuario)
     -- Vista
     AND CASE p_vista
           WHEN 'mios' THEN (t.id_usuario_solicitante = p_id_usuario OR t.usuario_creacion = p_id_usuario)
           WHEN 'asignados' THEN t.id_usuario_asignado = p_id_usuario AND (t.id_estado IN (1, 2, 3, 4))
           WHEN 'bandeja' THEN t.id_usuario_asignado IS NULL AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
           WHEN 'en_atencion' THEN (t.id_estado IN (1, 2, 3, 4))
           WHEN 'resueltos' THEN t.id_estado IN (5, 6)
           WHEN 'aprobaciones' THEN t.estado_aprobacion = 'PENDIENTE_APROBACION'
                AND (p_id_perfil IS DISTINCT FROM 5
                     OR t.id_departamento_empresa = (SELECT u4.id_departamento_empresa FROM usuario u4 WHERE u4.id_usuario = p_id_usuario))
           WHEN 'departamento' THEN p_id_departamento IS NULL OR t.id_departamento = p_id_departamento
           ELSE true
         END
     -- Filtros opcionales
     AND (p_id_tipo IS NULL OR t.id_tipo_ticket = p_id_tipo)
     AND (p_id_prioridad IS NULL OR t.id_prioridad = p_id_prioridad)
     AND (p_id_estado IS NULL OR t.id_estado = p_id_estado)
     AND (p_id_departamento IS NULL OR p_vista = 'departamento' OR p_id_perfil IN (2, 5) OR t.id_departamento = p_id_departamento)
     AND (p_id_servicio IS NULL OR t.id_servicio = p_id_servicio)
     AND (p_estado_aprobacion IS NULL OR t.estado_aprobacion = p_estado_aprobacion)
     AND (p_sla_vencido IS NULL OR CASE WHEN p_sla_vencido THEN ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) ELSE NOT ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()) END)
     AND (p_solicitante IS NULL OR CONCAT(us.nombres, ' ', us.apellido_paterno) ILIKE p_solicitante OR us.correo_electronico ILIKE p_solicitante)
     AND (p_tecnico IS NULL OR CONCAT(ua.nombres, ' ', ua.apellido_paterno) ILIKE p_tecnico OR ua.correo_electronico ILIKE p_tecnico)
     AND (NOT p_solo_asignados OR t.id_usuario_asignado = p_id_usuario)
     AND (p_buscar IS NULL OR t.codigo_ticket ILIKE p_buscar OR t.titulo ILIKE p_buscar OR t.descripcion ILIKE p_buscar)
   ORDER BY CASE WHEN p_vista = 'mios' THEN t.fecha_creacion END DESC,
            prio.nivel ASC, t.fecha_limite_sla ASC, t.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_listar_impacto_analizar(p_id_ci integer[])
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_ci integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_ci, t.fecha_creacion
  FROM ticket t
  WHERE t.estado_registro = true AND t.id_ci = ANY(p_id_ci::int[])
  ORDER BY t.fecha_creacion DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_listar_incidentes_cargar(p_dias text, p_solo_sin_problema boolean)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, servicio character varying, categoria character varying, ci character varying, resolucion character varying, fecha timestamp with time zone, prioridad_nivel smallint)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_listar_incidentes_para_relacion()
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_prioridad integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_prioridad, t.fecha_creacion
  FROM ticket t
  JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'INCIDENTE'
  WHERE t.estado_registro = true
  ORDER BY t.id_ticket DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_listar_solicitudes_para_relacion()
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, id_prioridad integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_prioridad
  FROM ticket t
  JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket AND tt.codigo = 'SOLICITUD'
  WHERE t.estado_registro = true AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
   AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
  ORDER BY t.id_ticket DESC
  LIMIT 100;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_matriz_prioridad()
 RETURNS TABLE(nivel_impacto integer, nivel_urgencia integer, codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT m.nivel_impacto, m.nivel_urgencia, p.codigo
    FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida';
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_obtener(p_id_ticket integer, p_solo_activo boolean)
 RETURNS TABLE(id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text, id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer, id_estado integer, id_motivo_espera integer, id_usuario_solicitante integer, id_usuario_asignado integer, solucion_aplicada text, motivo_cancelacion text, fecha_limite_sla timestamp with time zone, fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone, fecha_cierre timestamp with time zone, sla_cumplido boolean, usuario_creacion integer, fecha_creacion timestamp with time zone, usuario_modificacion integer, fecha_modificacion timestamp with time zone, estado_registro boolean, id_servicio integer, id_departamento integer, canal_comunicacion character varying, categoria_resolucion character varying, calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer, fecha_ultima_pausa timestamp with time zone, campos_adicionales jsonb, id_ci integer, fecha_reapertura timestamp with time zone, motivo_reapertura text, conteo_reaperturas integer, id_departamento_empresa integer, fecha_limite_respuesta_sla timestamp with time zone, id_problema integer, es_incidente_mayor boolean, estado_aprobacion character varying, id_paso_actual integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.id_ticket, v.codigo_ticket, v.titulo, v.descripcion, v.id_tipo_ticket, v.id_categoria,
         v.id_impacto, v.id_urgencia, v.id_prioridad, v.id_estado, v.id_motivo_espera,
         v.id_usuario_solicitante, v.id_usuario_asignado, v.solucion_aplicada, v.motivo_cancelacion,
         v.fecha_limite_sla, v.fecha_primera_respuesta, v.fecha_resolucion, v.fecha_cierre,
         v.sla_cumplido, v.usuario_creacion, v.fecha_creacion, v.usuario_modificacion,
         v.fecha_modificacion, v.estado_registro, v.id_servicio, v.id_departamento, v.canal_comunicacion,
         v.categoria_resolucion, v.calificacion_csat, v.comentario_csat, v.fecha_csat,
         v.tiempo_pausado_minutos, v.fecha_ultima_pausa, v.campos_adicionales, v.id_ci,
         v.fecha_reapertura, v.motivo_reapertura, v.conteo_reaperturas, v.id_departamento_empresa,
         v.fecha_limite_respuesta_sla, v.id_problema, v.es_incidente_mayor, v.estado_aprobacion,
         v.id_paso_actual
    FROM vista_ticket v WHERE v.id_ticket = p_id_ticket AND (NOT p_solo_activo OR v.estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_obtener_problema_crear(p_id_ticket integer)
 RETURNS TABLE(id_departamento integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_obtener_solicitud_origen_validar(p_id_ticket integer)
 RETURNS TABLE(es_solicitud boolean, en_atencion boolean, espera boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT (tt.codigo = 'SOLICITUD') AS es_solicitud,
         (t.id_estado IN (1, 2, 3, 4)) AS en_atencion,
         EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
  AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO')) AS espera
  FROM ticket t JOIN tipo_ticket tt ON tt.id_tipo_ticket = t.id_tipo_ticket
  WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_para_comentar(p_id_ticket integer)
 RETURNS TABLE(id_ticket integer, id_usuario_solicitante integer, id_usuario_asignado integer, id_departamento integer, id_departamento_empresa integer, id_estado integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_ticket, id_usuario_solicitante, id_usuario_asignado, id_departamento, id_departamento_empresa, id_estado
    FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_prioridad_por_matriz(p_nivel_impacto integer, p_nivel_urgencia integer)
 RETURNS TABLE(codigo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.codigo FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida' AND m.nivel_impacto = p_nivel_impacto AND m.nivel_urgencia = p_nivel_urgencia;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_servicio_activo(p_id_servicio integer)
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_tipo(p_id_ticket integer)
 RETURNS TABLE(id_tipo_ticket integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_tipo_ticket FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_tipo_por_codigo(p_codigo character varying)
 RETURNS TABLE(id_tipo_ticket integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_tipo_ticket FROM tipo_ticket WHERE codigo = p_codigo AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_tipo_activo_catalogo_listar()
 RETURNS SETOF tipo_activo_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT id_tipo_activo, codigo, nombre, clase, atributos, estado_registro, usuario_modificacion, fecha_modificacion FROM tipo_activo_catalogo WHERE estado_registro = true ORDER BY clase ASC, nombre ASC;$function$;

CREATE OR REPLACE FUNCTION public.fn_transicion_activo_obtener(p_estado_origen text, p_estado_destino text)
 RETURNS TABLE(requiere_motivo boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT requiere_motivo FROM transicion_activo WHERE estado_origen = p_estado_origen AND estado_destino = p_estado_destino AND estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_ubicacion_listar()
 RETURNS TABLE(id_ubicacion integer, codigo character varying, nombre character varying, tipo_nivel character varying, ruta_completa text, capacidad_u integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_ubicacion, codigo, nombre, tipo_nivel, ruta_completa, capacidad_u
  FROM ubicacion
  WHERE activo = true
  ORDER BY ruta_completa ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_area(p_id_usuario integer, p_solo_activo boolean)
 RETURNS TABLE(id_departamento_empresa integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento_empresa FROM usuario
   WHERE id_usuario = p_id_usuario AND (NOT p_solo_activo OR estado_registro = true);
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_buscar(p_termino character varying)
 RETURNS TABLE(id_usuario integer, nombres character varying, apellido_paterno character varying, apellido_materno character varying, correo_electronico character varying, numero_documento character varying, telefono character varying, nivel_prioridad integer, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.nombres, u.apellido_paterno, u.apellido_materno, u.correo_electronico,
         u.dni AS numero_documento, u.celular AS telefono, COALESCE(u.nivel_prioridad, 5) AS nivel_prioridad,
         de.nombre AS departamento_nombre
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.estado_registro = true
     AND (p_termino IS NULL OR u.nombres ILIKE p_termino OR u.apellido_paterno ILIKE p_termino OR u.apellido_materno ILIKE p_termino
          OR CONCAT(u.nombres, ' ', u.apellido_paterno) ILIKE p_termino
          OR CONCAT(u.nombres, ' ', u.apellido_paterno, ' ', COALESCE(u.apellido_materno, '')) ILIKE p_termino
          OR u.correo_electronico ILIKE p_termino OR u.dni ILIKE p_termino)
   ORDER BY u.nombres ASC LIMIT 30;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_clave(p_id_usuario integer)
 RETURNS TABLE(clave character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.clave FROM usuario u WHERE u.id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_estado(p_id_usuario integer)
 RETURNS TABLE(estado_registro boolean, correo_electronico character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.estado_registro, u.correo_electronico FROM usuario u WHERE u.id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar()
 RETURNS TABLE(id_usuario integer, dni character varying, nombres character varying, apellido_paterno character varying, apellido_materno character varying, celular character varying, correo_personal character varying, correo_electronico character varying, estado_registro boolean, intentos_fallidos smallint, cuenta_bloqueada boolean, id_departamento_empresa integer, nivel_prioridad integer, departamento_empresa_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.dni, u.nombres, u.apellido_paterno, u.apellido_materno, u.celular, u.correo_personal, u.correo_electronico,
         u.estado_registro, u.intentos_fallidos, u.cuenta_bloqueada, u.id_departamento_empresa, u.nivel_prioridad,
         de.nombre AS departamento_empresa_nombre
    FROM usuario u
    LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
   ORDER BY u.fecha_creacion DESC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_aprobadores_emergencia()
 RETURNS TABLE(id_usuario integer, nombre_completo text, correo_electronico character varying, perfil_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT DISTINCT u.id_usuario, TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) as nombre_completo, u.correo_electronico, p.nombre as perfil_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON u.id_usuario = up.id_usuario
  JOIN perfiles p ON up.id_perfil = p.id_perfil
  WHERE u.estado_registro = true
    AND up.estado_registro = true
    AND up.id_perfil IN (1, 4, 7, 8)
  ORDER BY nombre_completo ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_asignaciones()
 RETURNS TABLE(id_usuario integer, nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre
  FROM usuario u WHERE u.estado_registro = true ORDER BY u.apellido_paterno, u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_configuracion_flujo_evaluacion()
 RETURNS TABLE(id_usuario integer, nombre_completo text, correo_electronico character varying, perfil character varying, id_perfil integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico,
         p.nombre as perfil, p.id_perfil
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres, u.apellido_paterno;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_configuracion_tipos_modelos_atributos()
 RETURNS TABLE(id_usuario integer, nombre_completo text, correo_electronico character varying, perfil character varying, id_perfil integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) as nombre_completo, u.correo_electronico,
         p.nombre as perfil, p.id_perfil
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres ASC;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_datos_equipo_trabajo(p_id_departamento integer)
 RETURNS TABLE(id_usuario integer, nombre_completo text, correo character varying, cargo character varying)
 LANGUAGE sql
 STABLE
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_departamentos_y_tecnicos()
 RETURNS TABLE(id_usuario integer, nombre text, correo character varying, id_departamento integer, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo, u.id_departamento, d.nombre AS departamento_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 4, 10)
  ORDER BY u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_evaluadores()
 RETURNS TABLE(id_usuario integer, nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 8)
  ORDER BY u.apellido_paterno, u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_tecnicos_disponibles()
 RETURNS TABLE(id_usuario integer, nombre text, correo character varying, id_departamento integer, departamento_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo, u.id_departamento, d.nombre AS departamento_nombre
  FROM usuario u
  JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.estado_registro = true AND up.id_perfil IN (2, 4, 8)
  ORDER BY u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_listar_todos_los_equipos_trabajo()
 RETURNS TABLE(id_usuario integer, id_departamento integer, nombre text, correo character varying, cargo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, u.id_departamento,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS nombre,
         u.correo_electronico AS correo,
         COALESCE(p.nombre, 'Técnico') AS cargo
  FROM usuario u
  LEFT JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario AND up.estado_registro = true
  LEFT JOIN perfiles p ON p.id_perfil = up.id_perfil
  WHERE u.estado_registro = true
  ORDER BY u.nombres;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_nivel_prioridad(p_id_usuario integer)
 RETURNS TABLE(nivel_prioridad integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(nivel_prioridad, 5) AS nivel_prioridad FROM usuario WHERE id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_nombre(p_id_usuario integer)
 RETURNS TABLE(nombre text, correo character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) AS nombre, u.correo_electronico AS correo
    FROM usuario u WHERE u.id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_obtener_alcance_perfil(p_id_usuario integer)
 RETURNS TABLE(id_departamento_empresa integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_departamento_empresa FROM usuario WHERE id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_obtener_cambio_crear(p_id_usuario integer)
 RETURNS TABLE(id_usuario integer, nombre_completo text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_usuario, TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)) as nombre_completo
  FROM usuario u
  JOIN usuario_perfiles up ON u.id_usuario = up.id_usuario
  WHERE u.id_usuario = p_id_usuario AND u.estado_registro = true AND up.estado_registro = true AND up.id_perfil IN (1, 4, 7, 8)
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_obtener_datos_equipo_trabajo(p_id_usuario integer)
 RETURNS TABLE(id_departamento integer, depto_nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT u.id_departamento, COALESCE(d.nombre, 'Equipo Técnico de Soporte') AS depto_nombre
  FROM usuario u
  LEFT JOIN departamento_ti d ON d.id_departamento = u.id_departamento
  WHERE u.id_usuario = p_id_usuario;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_otro_con_perfil(p_id_perfil integer, p_id_excluir integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM usuario u INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
          WHERE u.estado_registro = true AND up.estado_registro = true
            AND up.id_perfil = p_id_perfil AND u.id_usuario <> p_id_excluir) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_perfiles_activos(p_id_usuario integer, p_id_perfil integer)
 RETURNS TABLE(id_perfil integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT p.id_perfil, p.nombre
    FROM perfiles p
    INNER JOIN usuario_perfiles up ON up.id_perfil = p.id_perfil
   WHERE up.id_usuario = p_id_usuario AND (p_id_perfil IS NULL OR up.id_perfil = p_id_perfil)
     AND up.estado_registro = true AND p.estado_registro = true
   ORDER BY p.id_perfil;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_perfiles_contar()
 RETURNS TABLE(total integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COUNT(DISTINCT up.id_usuario)::int AS total
   FROM usuario_perfiles up JOIN usuario u ON u.id_usuario = up.id_usuario
  WHERE up.id_perfil = 7 AND up.estado_registro = true AND u.estado_registro = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_perfiles_todos()
 RETURNS TABLE(id_usuario integer, id_perfil integer, nombre character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT up.id_usuario, p.id_perfil, p.nombre
    FROM usuario_perfiles up
    INNER JOIN perfiles p ON p.id_perfil = up.id_perfil
   WHERE up.estado_registro = true AND p.estado_registro = true
   ORDER BY up.id_usuario, p.id_perfil;
$function$;

CREATE OR REPLACE FUNCTION public.fn_usuario_tiene_perfil(p_id_usuario integer, p_id_perfil integer)
 RETURNS TABLE(existe boolean)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT EXISTS (SELECT 1 FROM usuario u INNER JOIN usuario_perfiles up ON up.id_usuario = u.id_usuario
          WHERE u.id_usuario = p_id_usuario AND u.estado_registro = true
            AND up.id_perfil = p_id_perfil AND up.estado_registro = true) AS existe;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_borrador(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, instantanea jsonb, diferencias jsonb, fecha_creacion timestamp with time zone, motivo text, id_usuario_creacion integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, instantanea, diferencias, fecha_creacion, motivo, id_usuario_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true
  ORDER BY id_version DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_borrador_con_autor(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, modulo character varying, pantalla character varying, pestana character varying, numero_version integer, es_publicada boolean, es_borrador boolean, instantanea jsonb, diferencias jsonb, motivo text, impacto_resumen text, id_usuario_creacion integer, fecha_creacion timestamp with time zone, autor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.id_version, v.modulo, v.pantalla, v.pestana, v.numero_version, v.es_publicada, v.es_borrador,
       v.instantanea, v.diferencias, v.motivo, v.impacto_resumen, v.id_usuario_creacion, v.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_borrador = true
  ORDER BY v.id_version DESC
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_borrador_contenido(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, instantanea jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_borrador_detalle(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, instantanea jsonb, diferencias jsonb, motivo text, id_usuario_creacion integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, instantanea, diferencias, motivo, id_usuario_creacion, fecha_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true
  ORDER BY id_version DESC
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_borrador_id(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_borrador = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_contenido(p_id_version integer)
 RETURNS TABLE(instantanea jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT instantanea FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_contenido_y_numero(p_id_version integer)
 RETURNS TABLE(instantanea jsonb, numero_version integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT instantanea, numero_version FROM configuracion_modulo_versiones
  WHERE id_version = p_id_version;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_historial(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, es_publicada boolean, es_borrador boolean, fecha_creacion timestamp with time zone, motivo text, impacto_resumen text, id_usuario_creacion integer, autor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT cmv.id_version, cmv.numero_version, cmv.es_publicada, cmv.es_borrador, cmv.fecha_creacion, cmv.motivo, cmv.impacto_resumen, cmv.id_usuario_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones cmv
  LEFT JOIN usuario u ON u.id_usuario = cmv.id_usuario_creacion
  WHERE cmv.modulo = p_modulo AND cmv.pantalla = p_pantalla AND cmv.pestana = p_pestana
  ORDER BY cmv.id_version DESC LIMIT 20;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_historial_con_autor(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, es_publicada boolean, es_borrador boolean, fecha_creacion timestamp with time zone, motivo text, impacto_resumen text, id_usuario_creacion integer, autor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, es_publicada, es_borrador, fecha_creacion, motivo, impacto_resumen, id_usuario_creacion,
         (SELECT CONCAT(nombres, ' ', apellido_paterno) FROM usuario WHERE id_usuario = configuracion_modulo_versiones.id_usuario_creacion) as autor_nombre
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana
  ORDER BY id_version DESC LIMIT 20;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_historial_publicadas(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, es_publicada boolean, motivo text, impacto_resumen text, fecha_creacion timestamp with time zone, autor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.id_version, v.numero_version, v.es_publicada, v.motivo, v.impacto_resumen, v.fecha_creacion,
        CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_publicada = true
  ORDER BY v.numero_version DESC
  LIMIT 10;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, instantanea jsonb, fecha_creacion timestamp with time zone, motivo text, impacto_resumen text, id_usuario_creacion integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, instantanea, fecha_creacion, motivo, impacto_resumen, id_usuario_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada_con_autor(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, modulo character varying, pantalla character varying, pestana character varying, numero_version integer, es_publicada boolean, es_borrador boolean, instantanea jsonb, diferencias jsonb, motivo text, impacto_resumen text, id_usuario_creacion integer, fecha_creacion timestamp with time zone, autor_nombre text)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT v.id_version, v.modulo, v.pantalla, v.pestana, v.numero_version, v.es_publicada, v.es_borrador,
       v.instantanea, v.diferencias, v.motivo, v.impacto_resumen, v.id_usuario_creacion, v.fecha_creacion, CONCAT(u.nombres, ' ', u.apellido_paterno) as autor_nombre
  FROM configuracion_modulo_versiones v
  LEFT JOIN usuario u ON u.id_usuario = v.id_usuario_creacion
  WHERE v.modulo = p_modulo AND v.pantalla = p_pantalla AND v.pestana = p_pestana AND v.es_publicada = true
  ORDER BY v.numero_version DESC
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada_contenido(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(instantanea jsonb, numero_version integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT instantanea, numero_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada_detalle(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, instantanea jsonb, motivo text, impacto_resumen text, id_usuario_creacion integer, fecha_creacion timestamp with time zone)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, instantanea, motivo, impacto_resumen, id_usuario_creacion, fecha_creacion
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC
  LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada_numero(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(numero_version integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT numero_version FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_publicada_resumen(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(id_version integer, numero_version integer, instantanea jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT id_version, numero_version, instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true
  ORDER BY numero_version DESC LIMIT 1;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_ultimo_numero(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(max_version integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT COALESCE(MAX(numero_version), 0) as max_version
  FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana AND es_publicada = true;
$function$;

CREATE OR REPLACE FUNCTION public.fn_version_vigente_contenido(p_modulo text, p_pantalla text, p_pestana text)
 RETURNS TABLE(instantanea jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT instantanea FROM configuracion_modulo_versiones
  WHERE modulo = p_modulo AND pantalla = p_pantalla AND pestana = p_pestana
  ORDER BY es_borrador DESC, numero_version DESC
  LIMIT 1;
$function$;

COMMIT;
