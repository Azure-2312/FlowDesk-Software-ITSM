-- ============================================================================
-- 35 · SIN TURNOS NI NOTIFICACIONES; CIERRE TÁCITO Y PASOS DEL FLUJO
-- ----------------------------------------------------------------------------
-- Se eliminan por completo:
--   - Turnos de técnicos: tabla tecnico_turnos y fn_turno_en_rango. Las
--     ausencias con reemplazo se mantienen.
--   - Notificaciones internas: tabla notificaciones, sus 3 rutinas y la opción
--     de menú "Notificaciones" (21265).
--   - Ajustes de envío por correo, SMS, Slack, Teams y WhatsApp que nada usaba:
--     claves plantillas_correo_html y canales_comunicacion.
--   - Recordar/Escalar de las RFC en autorización, que solo dejaban una fila en
--     la auditoría sin avisar a nadie: fn_cambio_obtener_recordatorio_registrar.
--
-- Se completan:
--   - Cierre tácito: sp_ticket_cerrar_tacitos cierra los tickets Resueltos que
--     el solicitante no confirmó ni reabrió dentro del plazo configurado
--     (flujo_estados_acciones.horas_cierre_tacito, 48 h por defecto). Deja la
--     nota en la bitácora a nombre del solicitante (aceptación tácita). La
--     aplicación la llama al consultar tickets.
--   - Pasos del flujo: toda solicitud cuyo servicio tiene pasos nace en el
--     primero (antes solo las que requerían aprobación).
--
-- Requiere 34. Idempotente, en una transacción.
-- Ejecutar DESPUÉS de publicar el código que ya no usa lo que se borra.
-- ============================================================================
BEGIN;

-- 1. Rutinas y tablas que se eliminan --------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma, p.prokind
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY['fn_turno_en_rango', 'fn_notificacion_contar', 'fn_notificacion_listar', 'sp_notificacion_marcar_leida', 'fn_cambio_obtener_recordatorio_registrar'])
  LOOP
    EXECUTE format('DROP %s IF EXISTS %s', CASE r.prokind WHEN 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END, r.firma);
  END LOOP;
END $$;

DROP TABLE IF EXISTS tecnico_turnos;
DROP TABLE IF EXISTS notificaciones;

-- 2. Menú "Notificaciones" ---------------------------------------------------------
DELETE FROM opciones_menu_vistas_perfiles WHERE id_opcion_menu = 21265;
DELETE FROM opciones_menu_perfiles WHERE id_opcion_menu = 21265;
DELETE FROM opciones_menu WHERE id_opcion_menu = 21265;

-- 3. Ajustes de canales externos sin uso -------------------------------------------
DELETE FROM configuracion_sistema WHERE clave IN ('plantillas_correo_html', 'canales_comunicacion');

-- 4. Cierre tácito -----------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_ticket_cerrar_tacitos(OUT p_cerrados INTEGER)
LANGUAGE plpgsql AS $$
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
$$;

-- 5. Toda solicitud con pasos en su servicio nace en el primero ---------------------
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

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN NOT EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
                              AND c.relname IN ('tecnico_turnos', 'notificaciones'))
             AND NOT EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
                              AND p.proname IN ('fn_turno_en_rango', 'fn_notificacion_contar', 'fn_notificacion_listar', 'sp_notificacion_marcar_leida', 'fn_cambio_obtener_recordatorio_registrar'))
             AND NOT EXISTS (SELECT 1 FROM opciones_menu WHERE id_opcion_menu = 21265)
             AND NOT EXISTS (SELECT 1 FROM configuracion_sistema WHERE clave IN ('plantillas_correo_html', 'canales_comunicacion'))
             AND EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'sp_ticket_cerrar_tacitos')
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
