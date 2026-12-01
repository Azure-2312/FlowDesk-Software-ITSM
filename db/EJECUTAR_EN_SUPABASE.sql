-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: 02_stored_procedures, 17_rutinas_tickets, 18_rutinas_servicios.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final, todo debe decir OK.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  db/02_stored_procedures.sql  ####################
-- ============================================================================
-- PROCEDIMIENTOS ALMACENADOS, FUNCIONES Y TRIGGERS DE FLOWDESK ITSM v2.0
-- Motor: PostgreSQL 14+ (Supabase / Local)
-- Estándar: ITIL v4 / ISO 20000 / OWASP API Security
--
-- Convención:
--   sp_  -> PROCEDURE (CREATE PROCEDURE). Ejecuta una operación de negocio que
--           modifica datos. Se invoca con CALL y entrega su resultado en
--           parámetros OUT (en el CALL se pasa NULL en su lugar).
--   fn_  -> FUNCTION. Calcula y devuelve un valor, o es la función que ejecuta
--           un trigger (RETURNS trigger).
--   trg_ -> TRIGGER. Se dispara solo ante INSERT/UPDATE/DELETE en una tabla.
--
-- Idempotente: se puede volver a ejecutar sobre una base existente. Todo corre
-- en una transacción, así que si algo falla no queda ningún cambio a medias.
-- ============================================================================



-- ----------------------------------------------------------------------------
-- 1. FUNCIÓN MATRIZ ITIL: fn_calcular_prioridad_itil
-- Calcula el código de prioridad (P1, P2, P3, P4) según la matriz Impacto x Urgencia
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_calcular_prioridad_itil(p_impacto INT, p_urgencia INT)
RETURNS VARCHAR(10) AS $$
DECLARE
    v_imp_nivel INT;
    v_urg_nivel INT;
BEGIN
    SELECT nivel INTO v_imp_nivel FROM impacto_ticket WHERE id_impacto = p_impacto;
    SELECT nivel INTO v_urg_nivel FROM urgencia_ticket WHERE id_urgencia = p_urgencia;
    
    IF v_imp_nivel IS NULL THEN v_imp_nivel := 1; END IF;
    IF v_urg_nivel IS NULL THEN v_urg_nivel := 1; END IF;

    -- Matriz ITIL: 3=Alto, 2=Medio, 1=Bajo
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
$$ LANGUAGE plpgsql;


-- ----------------------------------------------------------------------------
-- 2. PROCEDIMIENTO ALMACENADO: sp_crear_ticket
-- Centraliza generación de correlativo (INC-YYYY-XXXX / SOL-YYYY-XXXX), cálculo de SLA,
-- compuertas de aprobación, inserción atómica e historial de auditoría.
-- ----------------------------------------------------------------------------
DROP ROUTINE IF EXISTS sp_crear_ticket;
CREATE OR REPLACE PROCEDURE sp_crear_ticket(
    p_titulo VARCHAR,
    p_descripcion TEXT,
    p_id_tipo_ticket INT,
    p_id_categoria INT,
    p_id_servicio INT,
    p_id_impacto INT,
    p_id_urgencia INT,
    p_canal_comunicacion VARCHAR,
    p_id_solicitante INT,
    p_id_asignado INT,
    p_id_departamento INT,
    p_id_ci INT,
    p_campos_adicionales JSONB,
    p_usuario_creacion INT,
    OUT id_ticket INT,
    OUT codigo_ticket VARCHAR,
    OUT id_prioridad INT,
    OUT id_estado INT,
    OUT estado_aprobacion VARCHAR,
    OUT fecha_limite_sla TIMESTAMPTZ,
    OUT fecha_limite_respuesta_sla TIMESTAMPTZ
) AS $$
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
$$ LANGUAGE plpgsql;


-- ----------------------------------------------------------------------------
-- 3. PROCEDIMIENTO ALMACENADO: sp_resolver_aprobacion_ticket
-- Procesa el dictamen de un Gestor/Aprobador (APROBADO / RECHAZADO)
-- ----------------------------------------------------------------------------
DROP ROUTINE IF EXISTS sp_resolver_aprobacion_ticket;
CREATE OR REPLACE PROCEDURE sp_resolver_aprobacion_ticket(
    p_id_ticket INT,
    p_id_usuario_aprobador INT,
    p_decision VARCHAR,
    p_comentario TEXT,
    OUT id_ticket INT,
    OUT nuevo_estado_ticket INT,
    OUT nuevo_estado_aprobacion VARCHAR,
    OUT mensaje TEXT
) AS $$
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
$$ LANGUAGE plpgsql;


-- ----------------------------------------------------------------------------
-- 4. PROCEDIMIENTO ALMACENADO: sp_cambiar_estado_ticket
-- Aplica en una sola operación la actualización de un ticket desde su detalle:
-- estado, técnico, departamento, solución, pausas y reanudación del SLA,
-- resolución, cierre, reapertura, paso del flujo, problema vinculado y la
-- nota de bitácora. Los permisos por perfil y las validaciones de negocio los
-- hace la aplicación antes de llamarlo; aquí se calculan las fechas y el SLA.
-- ----------------------------------------------------------------------------
DROP ROUTINE IF EXISTS sp_cambiar_estado_ticket;
CREATE OR REPLACE PROCEDURE sp_cambiar_estado_ticket(
    p_id_ticket INT,
    p_id_usuario INT,
    p_id_estado INT,                  -- estado final decidido por la aplicación
    p_id_usuario_asignado INT,
    p_id_departamento INT,
    p_id_motivo_espera INT,
    p_solucion TEXT,
    p_categoria_resolucion VARCHAR,
    p_motivo_cancelacion TEXT,
    p_id_ci INT,                      -- NULL = no cambia
    p_es_reapertura BOOLEAN,
    p_motivo_reapertura TEXT,
    p_actualizar_paso BOOLEAN,
    p_id_paso_actual INT,
    p_actualizar_problema BOOLEAN,
    p_id_problema INT,
    p_nota TEXT,
    p_nota_interna BOOLEAN,
    OUT id_ticket INT,
    OUT id_estado_anterior INT,
    OUT id_estado_nuevo INT,
    OUT sla_cumplido BOOLEAN,
    OUT fecha_resolucion TIMESTAMPTZ,
    OUT fecha_cierre TIMESTAMPTZ
) AS $$
DECLARE
    v_t ticket%ROWTYPE;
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
    SELECT * INTO v_t FROM ticket t WHERE t.id_ticket = p_id_ticket FOR UPDATE;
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
$$ LANGUAGE plpgsql;


-- ----------------------------------------------------------------------------
-- 5. PROCEDIMIENTO ALMACENADO: sp_evaluar_csat_ticket
-- Registra la encuesta de satisfacción del cliente (1 a 5 estrellas) con validación
-- de titularidad y estado del ticket.
-- ----------------------------------------------------------------------------
DROP ROUTINE IF EXISTS sp_evaluar_csat_ticket;
CREATE OR REPLACE PROCEDURE sp_evaluar_csat_ticket(
    p_id_ticket INT,
    p_id_usuario INT,
    p_calificacion INT,
    p_comentario TEXT,
    OUT id_ticket INT,
    OUT calificacion_registrada INT,
    OUT fecha_evaluacion TIMESTAMPTZ,
    OUT mensaje TEXT
) AS $$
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
$$ LANGUAGE plpgsql;


-- ----------------------------------------------------------------------------
-- 6. TRIGGER DE SUBTIPO: trg_ticket_subtipo
-- Mantiene consistencia de subtipos 1:1 (ticket_incidente vs ticket_solicitud)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_ticket_subtipo() RETURNS trigger AS $$
BEGIN
    IF NEW.id_tipo_ticket = 1 THEN
        INSERT INTO ticket_incidente (id_ticket) VALUES (NEW.id_ticket)
        ON CONFLICT (id_ticket) DO NOTHING;
        DELETE FROM ticket_solicitud WHERE id_ticket = NEW.id_ticket;
    ELSIF NEW.id_tipo_ticket = 2 THEN
        INSERT INTO ticket_solicitud (id_ticket) VALUES (NEW.id_ticket)
        ON CONFLICT (id_ticket) DO NOTHING;
        DELETE FROM ticket_incidente WHERE id_ticket = NEW.id_ticket;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_ticket_subtipo ON ticket;
CREATE TRIGGER trg_ticket_subtipo
AFTER INSERT OR UPDATE OF id_tipo_ticket ON ticket
FOR EACH ROW EXECUTE FUNCTION fn_ticket_subtipo();


-- ----------------------------------------------------------------------------
-- 7. BITÁCORA DE LA API INMUTABLE (bloquea UPDATE y DELETE)
-- Desde db/16 la tabla se llama api_bitacora y su trigger lo crea ese script;
-- aquí solo se protege una base a la que todavía no se le aplicó.
-- ----------------------------------------------------------------------------
DO $bitacora$
BEGIN
    IF to_regclass('public.api_bitacora') IS NULL AND to_regclass('public.api_log_auditoria') IS NOT NULL THEN
        CREATE OR REPLACE FUNCTION fn_prevenir_modificacion_log_auditoria()
        RETURNS TRIGGER AS $$
        BEGIN
            RAISE EXCEPTION 'VIOLACIÓN DE INTEGRIDAD: La bitácora api_log_auditoria es inmutable. No se permite UPDATE ni DELETE.';
        END;
        $$ LANGUAGE plpgsql;

        DROP TRIGGER IF EXISTS trg_proteger_log_auditoria ON api_log_auditoria;
        CREATE TRIGGER trg_proteger_log_auditoria
        BEFORE UPDATE OR DELETE ON api_log_auditoria
        FOR EACH STATEMENT EXECUTE FUNCTION fn_prevenir_modificacion_log_auditoria();
    END IF;
END $bitacora$;
-- Nombre anterior, sin prefijo fn_
DROP FUNCTION IF EXISTS prevenir_modificacion_log_auditoria();


-- ----------------------------------------------------------------------------
-- Procedimientos retirados: la aplicación no los usa (los clientes del
-- Equipo 10 se importan con su propio proceso y los usuarios se editan desde
-- Identidades). Se eliminan para no dejar código sin uso en la base.
-- ----------------------------------------------------------------------------
DROP ROUTINE IF EXISTS sp_registrar_usuario_cliente;
DROP ROUTINE IF EXISTS sp_actualizar_usuario_cliente;



-- ####################  db/17_rutinas_tickets.sql  ####################
-- ============================================================================
-- 17 · RUTINAS DE TICKETS, SOLICITUDES Y APROBACIONES
-- ----------------------------------------------------------------------------
-- El código ya no lleva consultas de estos módulos: lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). Los permisos por perfil y las validaciones de
-- datos siguen en la aplicación.
--
-- Requiere 02, 10 y 11. Idempotente y en una sola transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos y relaciones se conservan.
--    Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.servicio_workflow_paso') IS NOT NULL AND to_regclass('public.servicio_flujo_paso') IS NULL THEN
    ALTER TABLE servicio_workflow_paso RENAME TO servicio_flujo_paso;
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns
              WHERE table_schema = 'public' AND table_name = 'ticket_aprobacion' AND column_name = 'id_paso_workflow') THEN
    ALTER TABLE ticket_aprobacion RENAME COLUMN id_paso_workflow TO id_paso_flujo;
  END IF;
  -- Restricciones, secuencia e índices que conservaban el nombre anterior.
  FOR r IN SELECT c.conname, c.conrelid::regclass::text AS tabla FROM pg_constraint c
            WHERE c.connamespace = 'public'::regnamespace AND (c.conname LIKE '%servicio\_workflow\_paso%' OR c.conname LIKE '%id\_paso\_workflow%')
  LOOP
    EXECUTE format('ALTER TABLE %s RENAME CONSTRAINT %I TO %I', r.tabla, r.conname,
                   replace(replace(r.conname, 'servicio_workflow_paso', 'servicio_flujo_paso'), 'id_paso_workflow', 'id_paso_flujo'));
  END LOOP;
  FOR r IN SELECT c.relname, c.relkind FROM pg_class c
            WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('i', 'S')
              AND (c.relname LIKE '%servicio\_workflow\_paso%' OR c.relname LIKE '%id\_paso\_workflow%')
  LOOP
    EXECUTE format('ALTER %s public.%I RENAME TO %I', CASE r.relkind WHEN 'S' THEN 'SEQUENCE' ELSE 'INDEX' END, r.relname,
                   replace(replace(r.relname, 'servicio_workflow_paso', 'servicio_flujo_paso'), 'id_paso_workflow', 'id_paso_flujo'));
  END LOOP;
END $$;

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_ticket_catalogo_tipos, fn_ticket_catalogo_impactos, fn_ticket_catalogo_urgencias, fn_ticket_catalogo_prioridades,
  fn_ticket_catalogo_estados, fn_ticket_catalogo_motivos_espera, fn_ticket_catalogo_categorias,
  fn_ticket_catalogo_servicios, fn_ticket_catalogo_departamentos, fn_ticket_catalogo_ci, fn_ticket_catalogo_tecnicos,
  fn_ticket_matriz_prioridad, fn_ticket_prioridad_por_matriz, fn_ticket_prioridad_por_codigo,
  fn_ticket_clasificacion, fn_ticket_tipo_por_codigo, fn_ticket_servicio_activo, fn_ticket_servicio_primer_paso,
  fn_tecnico_departamento, fn_supervisor_tiene_departamento, fn_usuario_area, fn_usuario_nivel_prioridad,
  fn_tecnico_carga, fn_ticket_listar, fn_ticket_detalle, fn_ticket_obtener, fn_ticket_tipo, fn_ticket_para_comentar,
  fn_ticket_comentarios, fn_ticket_comentario, fn_ticket_aprobaciones, fn_ticket_adjuntos, fn_aprobacion_listar,
  fn_aprobacion_solicitud, fn_area_de_usuario, fn_area_indicadores, fn_area_cambios, fn_area_aprobaciones_negocio,
  fn_area_historial_decisiones, fn_area_activos, fn_area_licencias, fn_area_tickets_por_servicio,
  fn_area_resumen, fn_area_costo_licencias, sp_ticket_adjuntar_archivo, sp_ticket_comentar, sp_ticket_tomar;

-- ---------------------------------------------------------------------------
-- 1. Reglas y catálogos
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_ticket_catalogo_tipos()
RETURNS SETOF tipo_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM tipo_ticket x WHERE x.estado_registro = true ORDER BY x.id_tipo_ticket;
$$;

CREATE FUNCTION fn_ticket_catalogo_impactos()
RETURNS SETOF impacto_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM impacto_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_urgencias()
RETURNS SETOF urgencia_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM urgencia_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_prioridades()
RETURNS SETOF prioridad_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM prioridad_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;
$$;

CREATE FUNCTION fn_ticket_catalogo_estados()
RETURNS SETOF estado_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM estado_ticket x WHERE x.estado_registro = true ORDER BY x.orden;
$$;

CREATE FUNCTION fn_ticket_catalogo_motivos_espera()
RETURNS SETOF motivo_espera_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM motivo_espera_ticket x WHERE x.estado_registro = true ORDER BY x.id_motivo_espera;
$$;

CREATE FUNCTION fn_ticket_catalogo_categorias()
RETURNS SETOF categoria_ticket
LANGUAGE sql STABLE AS $$
  SELECT x.* FROM categoria_ticket x WHERE x.estado_registro = true ORDER BY x.id_categoria;
$$;

CREATE FUNCTION fn_ticket_catalogo_servicios()
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s LEFT JOIN categoria_ticket c ON c.id_categoria = s.id_categoria
   WHERE s.estado_registro = true AND (s.id_categoria IS NULL OR c.estado_registro = true)
   ORDER BY s.codigo_servicio;
$$;

CREATE FUNCTION fn_ticket_catalogo_departamentos(p_id_supervisor INT)
RETURNS SETOF departamento_ti
LANGUAGE sql STABLE AS $$
  SELECT d.* FROM departamento_ti d
   WHERE d.estado_registro = true AND d.id_supervisor = p_id_supervisor ORDER BY d.id_departamento;
$$;

CREATE FUNCTION fn_ticket_catalogo_ci()
RETURNS TABLE (id_ci integer, codigo_ci character varying, nombre character varying, tipo_ci character varying)
LANGUAGE sql STABLE AS $$
  SELECT id_ci, codigo_ci, nombre, tipo_ci FROM elemento_configuracion WHERE estado_registro = true ORDER BY nombre;
$$;

CREATE FUNCTION fn_ticket_catalogo_tecnicos(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, nombre text, correo character varying, id_departamento integer, departamento_nombre character varying,
               nivel_soporte smallint, estado_operativo character varying, capacidad_maxima_tickets integer,
               tickets_activos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_ticket_matriz_prioridad()
RETURNS TABLE (nivel_impacto integer, nivel_urgencia integer, codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT m.nivel_impacto, m.nivel_urgencia, p.codigo
    FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida';
$$;

CREATE FUNCTION fn_ticket_prioridad_por_matriz(p_nivel_impacto INT, p_nivel_urgencia INT)
RETURNS TABLE (codigo character varying)
LANGUAGE sql STABLE AS $$
  SELECT p.codigo FROM matriz_prioridad_institucional m
    JOIN prioridad_ticket p ON p.id_prioridad = m.id_prioridad
   WHERE m.entidad = 'compartida' AND m.nivel_impacto = p_nivel_impacto AND m.nivel_urgencia = p_nivel_urgencia;
$$;

CREATE FUNCTION fn_ticket_prioridad_por_codigo(p_codigo VARCHAR)
RETURNS TABLE (id_prioridad integer, tiempo_resolucion_horas integer, tiempo_primera_respuesta_hrs integer)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, tiempo_resolucion_horas, tiempo_primera_respuesta_hrs FROM prioridad_ticket WHERE codigo = p_codigo;
$$;

CREATE FUNCTION fn_ticket_clasificacion(p_id_impacto INT, p_id_urgencia INT, p_id_tipo_ticket INT, p_id_categoria INT)
RETURNS TABLE (nivel_impacto smallint, nivel_urgencia smallint, prefijo_codigo character varying, id_tipo_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT i.nivel FROM impacto_ticket i WHERE i.id_impacto = p_id_impacto) AS nivel_impacto,
         (SELECT u.nivel FROM urgencia_ticket u WHERE u.id_urgencia = p_id_urgencia) AS nivel_urgencia,
         (SELECT tt.prefijo_codigo FROM tipo_ticket tt WHERE tt.id_tipo_ticket = p_id_tipo_ticket) AS prefijo_codigo,
         (SELECT c.id_tipo_ticket FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true) AS id_tipo_categoria;
$$;

CREATE FUNCTION fn_ticket_tipo_por_codigo(p_codigo VARCHAR)
RETURNS TABLE (id_tipo_ticket integer)
LANGUAGE sql STABLE AS $$
  SELECT id_tipo_ticket FROM tipo_ticket WHERE codigo = p_codigo AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_servicio_activo(p_id_servicio INT)
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_servicio_primer_paso(p_id_servicio INT)
RETURNS TABLE (id_paso integer)
LANGUAGE sql STABLE AS $$
  SELECT id_paso FROM servicio_flujo_paso WHERE id_servicio = p_id_servicio AND estado_registro = true ORDER BY orden ASC LIMIT 1;
$$;

-- ---------------------------------------------------------------------------
-- 2. Alcance del usuario
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_tecnico_departamento(p_id_usuario INT)
RETURNS TABLE (id_departamento integer)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento FROM tecnico_detalle WHERE id_usuario = p_id_usuario AND estado_registro = true;
$$;

CREATE FUNCTION fn_supervisor_tiene_departamento(p_id_departamento INT, p_id_supervisor INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d
          WHERE d.id_departamento = p_id_departamento AND d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AS existe;
$$;

CREATE FUNCTION fn_usuario_area(p_id_usuario INT, p_solo_activo BOOLEAN)
RETURNS TABLE (id_departamento_empresa integer)
LANGUAGE sql STABLE AS $$
  SELECT id_departamento_empresa FROM usuario
   WHERE id_usuario = p_id_usuario AND (NOT p_solo_activo OR estado_registro = true);
$$;

CREATE FUNCTION fn_usuario_nivel_prioridad(p_id_usuario INT)
RETURNS TABLE (nivel_prioridad integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(nivel_prioridad, 5) AS nivel_prioridad FROM usuario WHERE id_usuario = p_id_usuario;
$$;

CREATE FUNCTION fn_tecnico_carga(p_id_tecnico INT, p_id_ticket_excluir INT)
RETURNS TABLE (total bigint)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(t.id_ticket) AS total
    FROM ticket t
    INNER JOIN estado_ticket et ON et.id_estado = t.id_estado
   WHERE t.id_usuario_asignado = p_id_tecnico
     AND t.estado_registro = true
     AND t.id_estado IN (1, 2, 3, 4) -- en atención
     AND (p_id_ticket_excluir IS NULL OR t.id_ticket <> p_id_ticket_excluir);
$$;

-- ---------------------------------------------------------------------------
-- 3. Bandejas y detalle del ticket
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_ticket_listar(p_id_usuario INT, p_id_perfil INT, p_vista VARCHAR, p_id_tipo INT, p_id_prioridad INT, p_id_estado INT,
  p_id_departamento INT, p_id_servicio INT, p_estado_aprobacion VARCHAR, p_sla_vencido BOOLEAN,
  p_solicitante VARCHAR, p_tecnico VARCHAR, p_solo_asignados BOOLEAN, p_buscar VARCHAR)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer,
               categoria_nombre character varying, id_servicio integer, servicio_nombre character varying,
               servicio_codigo character varying, id_departamento integer, departamento_nombre character varying,
               departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying,
               id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying,
               impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint,
               id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying,
               estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean,
               id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer,
               solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer,
               tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text,
               fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone,
               fecha_modificacion timestamp with time zone, campos_adicionales jsonb, estado_registro boolean,
               comentarios_cantidad integer, adjuntos_cantidad integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_ticket_detalle(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer,
               categoria_nombre character varying, id_servicio integer, servicio_nombre character varying,
               servicio_codigo character varying, servicio_requiere_aprobacion boolean, id_departamento integer,
               id_departamento_empresa integer, departamento_empresa_nombre character varying, departamento_nombre character varying,
               departamento_codigo character varying, canal_comunicacion character varying, estado_aprobacion character varying,
               id_paso_actual integer, paso_actual_nombre character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, id_impacto integer, impacto_nombre character varying,
               impacto_nivel smallint, id_urgencia integer, urgencia_nombre character varying, urgencia_nivel smallint,
               id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, tiempo_resolucion_horas integer, id_estado integer, estado_codigo character varying,
               estado_nombre character varying, estado_color character varying, pausa_sla boolean, es_terminal boolean,
               id_motivo_espera integer, motivo_espera_nombre character varying, id_usuario_solicitante integer,
               solicitante_nombre text, solicitante_correo character varying, id_usuario_asignado integer,
               tecnico_nombre text, tecnico_correo character varying, solucion_aplicada text, motivo_cancelacion text,
               fecha_limite_sla timestamp with time zone, fecha_limite_respuesta_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, fecha_creacion timestamp with time zone,
               fecha_modificacion timestamp with time zone, campos_adicionales jsonb, id_problema integer,
               es_incidente_mayor boolean, cambios_vinculados json, codigo_problema character varying, problema_titulo character varying,
               id_ci integer, codigo_ci character varying, ci_nombre character varying, fecha_reapertura timestamp with time zone,
               motivo_reapertura text, conteo_reaperturas integer, estado_registro boolean)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_ticket_obtener(p_id_ticket INT, p_solo_activo BOOLEAN)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer,
               id_estado integer, id_motivo_espera integer, id_usuario_solicitante integer, id_usuario_asignado integer,
               solucion_aplicada text, motivo_cancelacion text, fecha_limite_sla timestamp with time zone,
               fecha_primera_respuesta timestamp with time zone, fecha_resolucion timestamp with time zone,
               fecha_cierre timestamp with time zone, sla_cumplido boolean, usuario_creacion integer, fecha_creacion timestamp with time zone,
               usuario_modificacion integer, fecha_modificacion timestamp with time zone, estado_registro boolean,
               id_servicio integer, id_departamento integer, canal_comunicacion character varying, categoria_resolucion character varying,
               calificacion_csat smallint, comentario_csat text, fecha_csat timestamp with time zone, tiempo_pausado_minutos integer,
               fecha_ultima_pausa timestamp with time zone, campos_adicionales jsonb, id_ci integer, fecha_reapertura timestamp with time zone,
               motivo_reapertura text, conteo_reaperturas integer, id_departamento_empresa integer, fecha_limite_respuesta_sla timestamp with time zone,
               id_problema integer, es_incidente_mayor boolean, estado_aprobacion character varying, id_paso_actual integer)
LANGUAGE sql STABLE AS $$
  SELECT v.* FROM vista_ticket v WHERE v.id_ticket = p_id_ticket AND (NOT p_solo_activo OR v.estado_registro = true);
$$;

CREATE FUNCTION fn_ticket_tipo(p_id_ticket INT)
RETURNS TABLE (id_tipo_ticket integer)
LANGUAGE sql STABLE AS $$
  SELECT id_tipo_ticket FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_para_comentar(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, id_usuario_solicitante integer, id_usuario_asignado integer, id_departamento integer,
               id_departamento_empresa integer, id_estado integer)
LANGUAGE sql STABLE AS $$
  SELECT id_ticket, id_usuario_solicitante, id_usuario_asignado, id_departamento, id_departamento_empresa, id_estado
    FROM ticket WHERE id_ticket = p_id_ticket AND estado_registro = true;
$$;

CREATE FUNCTION fn_ticket_comentarios(p_id_ticket INT, p_con_internos BOOLEAN)
RETURNS TABLE (id_comentario integer, id_ticket integer, id_usuario integer, usuario_nombre text, usuario_correo character varying,
               comentario text, es_interno boolean, id_estado_cambiado integer, estado_nombre character varying,
               fecha_creacion timestamp with time zone, estado_registro boolean)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_ticket_comentario(p_id_comentario INT)
RETURNS SETOF comentario_ticket
LANGUAGE sql STABLE AS $$
  SELECT c.* FROM comentario_ticket c WHERE c.id_comentario = p_id_comentario;
$$;

CREATE FUNCTION fn_ticket_aprobaciones(p_id_ticket INT)
RETURNS TABLE (id_ticket_aprobacion integer, id_ticket integer, id_usuario_aprobador integer, aprobador_nombre text,
               aprobador_correo character varying, id_paso_flujo integer, estado_decision character varying,
               comentario text, fecha_decision timestamp with time zone, estado_registro boolean)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_ticket_adjuntos(p_id_ticket INT)
RETURNS TABLE (id_adjunto integer, id_ticket integer, nombre_archivo character varying, tipo_mime character varying,
               tamano_bytes integer, datos_base64 text, id_usuario_subio integer, usuario_nombre text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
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
$$;

-- ---------------------------------------------------------------------------
-- 4. Aprobaciones de solicitudes
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_aprobacion_listar(p_id_usuario INT, p_solo_su_area BOOLEAN, p_historial BOOLEAN)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, descripcion text,
               id_tipo_ticket integer, id_categoria integer, id_impacto integer, id_urgencia integer, id_prioridad integer,
               id_estado integer, id_usuario_solicitante integer, id_departamento integer, id_departamento_empresa integer,
               fecha_creacion timestamp with time zone, fecha_limite_sla timestamp with time zone, estado_aprobacion character varying,
               id_paso_actual integer, solicitante_nombre text, solicitante_correo character varying, categoria_nombre character varying,
               prioridad_codigo character varying, estado_nombre character varying, estado_color character varying,
               estado_decision character varying, comentario_decision text, fecha_decision timestamp with time zone,
               aprobador_nombre text, es_solicitante_propietario boolean, puede_dictaminar boolean)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_aprobacion_solicitud(p_id_ticket INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, id_tipo_ticket integer,
               id_usuario_solicitante integer, id_departamento_empresa integer, id_estado integer, estado_aprobacion character varying,
               id_paso_actual integer)
LANGUAGE sql STABLE AS $$
  SELECT t.id_ticket, t.codigo_ticket, t.titulo, t.id_tipo_ticket, t.id_usuario_solicitante, t.id_departamento_empresa,
         t.id_estado, ts.estado_aprobacion, ts.id_paso_actual
    FROM ticket t
    INNER JOIN ticket_solicitud ts ON ts.id_ticket = t.id_ticket
   WHERE t.id_ticket = p_id_ticket AND t.estado_registro = true;
$$;

-- ---------------------------------------------------------------------------
-- 5. Portal del Gestor de Área
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_area_de_usuario(p_id_usuario INT)
RETURNS TABLE (id_departamento_empresa integer, nombre character varying)
LANGUAGE sql STABLE AS $$
  SELECT u.id_departamento_empresa, d.nombre
    FROM usuario u
    JOIN departamento_empresa d ON d.id_departamento_empresa = u.id_departamento_empresa
   WHERE u.id_usuario = p_id_usuario AND d.estado_registro = true;
$$;

CREATE FUNCTION fn_area_indicadores(p_id_area INT)
RETURNS TABLE (abiertos integer, cerrados integer, aprobaciones_pendientes integer, vencidos integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_area_cambios(p_id_area INT, p_dias_atras INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               impacto_nombre character varying)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_area_aprobaciones_negocio(p_id_area INT, p_id_usuario INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               justificacion text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               fecha_creacion timestamp with time zone, solicitante_nombre text)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_area_historial_decisiones(p_id_usuario INT)
RETURNS TABLE (id_cambio_aprobacion integer, id_cambio integer, decision character varying, comentario text,
               fecha_decision timestamp with time zone, codigo_cambio character varying, titulo character varying,
               tipo_cambio character varying)
LANGUAGE sql STABLE AS $$
  SELECT ca.id_cambio_aprobacion, ca.id_cambio, ca.decision, ca.comentario, ca.fecha_decision,
         c.codigo_cambio, c.titulo, c.tipo_cambio
    FROM cambio_aprobacion ca
    JOIN cambio c ON c.id_cambio = ca.id_cambio
   WHERE ca.id_usuario_aprobador = p_id_usuario AND ca.estado_registro = true
   ORDER BY ca.fecha_decision DESC;
$$;

CREATE FUNCTION fn_area_activos(p_id_area INT)
RETURNS TABLE (id_activo integer, codigo_patrimonial character varying, tipo_activo character varying, marca character varying,
               modelo character varying, estado_activo character varying, fecha_adquisicion date, fecha_fin_garantia date,
               custodio_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.estado_activo, a.fecha_adquisicion, a.fecha_fin_garantia,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS custodio_nombre
    FROM activo a
    LEFT JOIN usuario u ON u.id_usuario = a.id_usuario_custodio
   WHERE a.estado_registro = true
     AND a.id_usuario_custodio IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY a.codigo_patrimonial ASC;
$$;

CREATE FUNCTION fn_area_licencias(p_id_area INT)
RETURNS TABLE (id_asignacion integer, id_licencia integer, nombre_software character varying, fabricante character varying,
               tipo_licencia character varying, fecha_vencimiento date, cantidad_adquirida integer, cantidad_en_uso integer,
               fecha_asignacion date, usuario_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT la.id_asignacion, ls.id_licencia, ls.nombre_software, ls.fabricante, ls.tipo_licencia,
         ls.fecha_vencimiento, ls.cantidad_adquirida, ls.cantidad_en_uso, la.fecha_asignacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS usuario_nombre
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
    LEFT JOIN usuario u ON u.id_usuario = la.id_usuario
   WHERE ls.estado_registro = true AND la.fecha_devolucion IS NULL
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area)
   ORDER BY ls.nombre_software ASC;
$$;

CREATE FUNCTION fn_area_tickets_por_servicio(p_id_area INT)
RETURNS TABLE (servicio character varying, tickets integer, abiertos integer, vencidos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_area_resumen(p_id_area INT)
RETURNS TABLE (total integer, sla_cumplidos integer, evaluados integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS total,
         COUNT(*) FILTER (WHERE t.sla_cumplido = true)::int AS sla_cumplidos,
         COUNT(*) FILTER (WHERE t.calificacion_csat IS NOT NULL)::int AS evaluados,
         ROUND(AVG(t.calificacion_csat)::numeric, 2) AS csat_promedio
    FROM vista_ticket t
   WHERE t.estado_registro = true AND t.id_departamento_empresa = p_id_area;
$$;

CREATE FUNCTION fn_area_costo_licencias(p_id_area INT)
RETURNS TABLE (costo_referencial numeric)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(SUM(DISTINCT ls.costo_anual), 0) AS costo_referencial
    FROM licencia_asignacion la
    JOIN licencia_software ls ON ls.id_licencia = la.id_licencia
   WHERE la.fecha_devolucion IS NULL AND ls.estado_registro = true
     AND la.id_usuario IN (SELECT ux.id_usuario FROM usuario ux WHERE ux.id_departamento_empresa = p_id_area);
$$;

-- ---------------------------------------------------------------------------
-- 6. Escritura
-- ---------------------------------------------------------------------------

CREATE PROCEDURE sp_ticket_adjuntar_archivo(p_id_ticket INT, p_nombre VARCHAR, p_tipo VARCHAR, p_tamano INT, p_contenido TEXT, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO adjunto_ticket (id_ticket, nombre_archivo, tipo_mime, tamano_bytes, datos_base64, id_usuario_subio)
  VALUES (p_id_ticket, p_nombre, p_tipo, p_tamano, p_contenido, p_id_usuario);
END $$;

CREATE PROCEDURE sp_ticket_comentar(p_id_ticket INT, p_id_usuario INT, p_comentario TEXT, p_es_interno BOOLEAN, OUT id_comentario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO comentario_ticket AS c (id_ticket, id_usuario, comentario, es_interno)
  VALUES (p_id_ticket, p_id_usuario, p_comentario, p_es_interno)
  RETURNING c.id_comentario INTO sp_ticket_comentar.id_comentario;
END $$;

-- Toma atómica: si otro técnico la ganó o no está disponible, id_ticket vuelve NULL y no se cambia nada.
CREATE PROCEDURE sp_ticket_tomar(p_id_ticket INT, p_id_tecnico INT, p_id_departamento INT, p_comentario TEXT,
  OUT id_ticket INT, OUT codigo_ticket VARCHAR, OUT titulo VARCHAR, OUT id_estado INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE ticket AS t
     SET id_usuario_asignado = p_id_tecnico,
         id_estado = CASE WHEN t.id_estado = 1 THEN 2 ELSE t.id_estado END,
         usuario_modificacion = p_id_tecnico,
         fecha_modificacion = now()
   WHERE t.id_ticket = p_id_ticket
     AND t.id_usuario_asignado IS NULL
     AND t.id_departamento = p_id_departamento
     AND t.estado_registro = true
     AND (t.id_estado IN (1, 2, 3, 4))
     AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
             AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
  RETURNING t.id_ticket, t.codigo_ticket, t.titulo, t.id_estado
       INTO sp_ticket_tomar.id_ticket, sp_ticket_tomar.codigo_ticket, sp_ticket_tomar.titulo, sp_ticket_tomar.id_estado;

  IF sp_ticket_tomar.id_ticket IS NOT NULL THEN
    INSERT INTO comentario_ticket (id_ticket, id_usuario, comentario, es_interno, id_estado_cambiado)
    VALUES (p_id_ticket, p_id_tecnico, p_comentario, false, sp_ticket_tomar.id_estado);
  END IF;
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
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_ticket_catalogo_tipos', 'fn_ticket_catalogo_impactos', 'fn_ticket_catalogo_urgencias', 'fn_ticket_catalogo_prioridades',
                'fn_ticket_catalogo_estados', 'fn_ticket_catalogo_motivos_espera', 'fn_ticket_catalogo_categorias',
                'fn_ticket_catalogo_servicios', 'fn_ticket_catalogo_departamentos', 'fn_ticket_catalogo_ci',
                'fn_ticket_catalogo_tecnicos', 'fn_ticket_matriz_prioridad', 'fn_ticket_prioridad_por_matriz',
                'fn_ticket_prioridad_por_codigo', 'fn_ticket_clasificacion', 'fn_ticket_tipo_por_codigo', 'fn_ticket_servicio_activo',
                'fn_ticket_servicio_primer_paso', 'fn_tecnico_departamento', 'fn_supervisor_tiene_departamento',
                'fn_usuario_area', 'fn_usuario_nivel_prioridad', 'fn_tecnico_carga', 'fn_ticket_listar', 'fn_ticket_detalle',
                'fn_ticket_obtener', 'fn_ticket_tipo', 'fn_ticket_para_comentar', 'fn_ticket_comentarios', 'fn_ticket_comentario',
                'fn_ticket_aprobaciones', 'fn_ticket_adjuntos', 'fn_aprobacion_listar', 'fn_aprobacion_solicitud',
                'fn_area_de_usuario', 'fn_area_indicadores', 'fn_area_cambios', 'fn_area_aprobaciones_negocio',
                'fn_area_historial_decisiones', 'fn_area_activos', 'fn_area_licencias', 'fn_area_tickets_por_servicio',
                'fn_area_resumen', 'fn_area_costo_licencias', 'sp_ticket_adjuntar_archivo', 'sp_ticket_comentar',
                'sp_ticket_tomar']))
  LOOP
    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.firma);
    FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP
      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.firma, rol);
      END IF;
    END LOOP;
  END LOOP;
END $$;



-- ####################  db/18_rutinas_servicios.sql  ####################
-- ============================================================================
-- 18 · RUTINAS DE SERVICIOS, CATEGORÍAS, SLA Y SUPERVISIÓN
-- ----------------------------------------------------------------------------
-- El código ya no lleva consultas de estos módulos: lee con fn_ (FUNCTION) y
-- escribe con sp_ (PROCEDURE). Los permisos por perfil y las validaciones de
-- datos siguen en la aplicación.
--
-- Requiere 17 (nombres en español de los pasos). Idempotente, en una transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_servicio_detalle, fn_servicio_listar, fn_servicio_fila, fn_servicio_pasos, fn_servicio_perfiles,
  fn_servicio_audiencias, fn_servicio_siguiente_numero, fn_departamento_ti_activo, fn_categoria_activa,
  fn_categoria_fila, fn_categoria_detalle, fn_categoria_servicios, fn_categoria_por_codigo, fn_categoria_por_nombre,
  fn_categoria_dependencias, fn_sla_prioridades, fn_sla_motivos_espera, fn_sla_objetivos_problema,
  fn_matriz_prioridades, fn_matriz_celdas, fn_supervision_indicadores, fn_supervision_tecnicos,
  fn_supervision_alertas, fn_supervision_escalamientos, fn_supervision_incumplidos_por_servicio,
  fn_supervision_incumplidos_por_tecnico, fn_supervision_incumplidos_total, fn_supervision_productividad,
  fn_supervision_aprobaciones_tecnicas, fn_supervision_cambios_programables, fn_supervision_recursos,
  fn_supervision_recurso, fn_supervision_problemas, fn_supervision_alcanza_problema, sp_auditoria_registrar,
  sp_configuracion_guardar, sp_servicio_guardar_flujo, sp_servicio_guardar_perfiles, sp_servicio_crear,
  sp_servicio_actualizar, sp_servicio_asignar_categoria, sp_categoria_cambiar_estado, sp_categoria_actualizar,
  sp_categoria_eliminar, sp_sla_guardar_objetivos, sp_matriz_guardar_celdas, sp_equipo_recurso_crear,
  sp_equipo_recurso_eliminar, sp_supervision_asignar_problema;

-- ---------------------------------------------------------------------------
-- 1. Catálogo de servicios
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_servicio_detalle(p_id_servicio INT)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying,
               tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying,
               descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer,
               sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb,
               id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text,
               fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE s.id_servicio = p_id_servicio;
$$;

CREATE FUNCTION fn_servicio_listar(p_estado VARCHAR, p_id_tipo INT, p_id_categoria INT, p_sin_categoria BOOLEAN, p_buscar VARCHAR)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying,
               tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying,
               descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer,
               sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb,
               id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text,
               fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_servicio_fila(p_id_servicio INT)
RETURNS SETOF servicio_catalogo
LANGUAGE sql STABLE AS $$
  SELECT s.* FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio;
$$;

CREATE FUNCTION fn_servicio_pasos(p_id_servicio INT)
RETURNS TABLE (id_paso integer, id_servicio integer, orden smallint, codigo_paso character varying, nombre_paso character varying,
               rol_ejecutor character varying, es_compuerta_aprobacion boolean, pausa_sla boolean, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT p.id_paso, p.id_servicio, p.orden, p.codigo_paso, p.nombre_paso, p.rol_ejecutor,
         p.es_compuerta_aprobacion, p.pausa_sla, p.estado_registro
    FROM servicio_flujo_paso p
   WHERE p.estado_registro = true AND (p_id_servicio IS NULL OR p.id_servicio = p_id_servicio)
   ORDER BY p.id_servicio, p.orden ASC;
$$;

CREATE FUNCTION fn_servicio_perfiles(p_id_servicio INT)
RETURNS TABLE (id_perfil integer)
LANGUAGE sql STABLE AS $$
  SELECT sp.id_perfil FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = p_id_servicio ORDER BY sp.id_perfil;
$$;

CREATE FUNCTION fn_servicio_audiencias(p_ids_servicios INT[])
RETURNS TABLE (id_servicio integer, perfiles_habilitados integer[])
LANGUAGE sql STABLE AS $$
  SELECT sp.id_servicio, array_agg(sp.id_perfil ORDER BY sp.id_perfil)::int[] AS perfiles_habilitados
    FROM servicio_catalogo_perfiles sp WHERE sp.id_servicio = ANY (p_ids_servicios) GROUP BY sp.id_servicio;
$$;

CREATE FUNCTION fn_servicio_siguiente_numero(p_id_tipo INT, p_id_categoria INT, p_id_servicio_excluir INT)
RETURNS TABLE (siguiente integer)
LANGUAGE sql STABLE AS $$
  SELECT COALESCE(MAX(substring(s.codigo_servicio from '([0-9]+)$')::int), 0) + 1 AS siguiente
    FROM servicio_catalogo s
   WHERE s.id_tipo_ticket = p_id_tipo
     AND s.id_categoria IS NOT DISTINCT FROM p_id_categoria
     AND (p_id_servicio_excluir IS NULL OR s.id_servicio <> p_id_servicio_excluir)
     AND s.codigo_servicio ~ '[0-9]+$';
$$;

CREATE FUNCTION fn_departamento_ti_activo(p_id_departamento INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM departamento_ti d WHERE d.id_departamento = p_id_departamento AND d.estado_registro = true) AS existe;
$$;

-- ---------------------------------------------------------------------------
-- 2. Categorías
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_categoria_activa(p_id_categoria INT)
RETURNS TABLE (id_tipo_ticket integer, codigo_corto character varying, sla_default_respuesta integer, sla_default_resolucion integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_tipo_ticket, c.codigo_corto, c.sla_default_respuesta, c.sla_default_resolucion
    FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria AND c.estado_registro = true;
$$;

CREATE FUNCTION fn_categoria_fila(p_id_categoria INT)
RETURNS SETOF categoria_ticket
LANGUAGE sql STABLE AS $$
  SELECT c.* FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria;
$$;

CREATE FUNCTION fn_categoria_detalle(p_id_categoria INT)
RETURNS TABLE (id_categoria integer, id_tipo_ticket integer, nombre character varying, descripcion character varying,
               estado_registro boolean, id_padre integer, codigo_corto character varying, sla_default_respuesta integer,
               sla_default_resolucion integer, tipo_nombre character varying, tipo_codigo character varying,
               categoria_padre_nombre character varying, total_servicios integer, total_tickets integer)
LANGUAGE sql STABLE AS $$
  SELECT c.*, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo, cp.nombre AS categoria_padre_nombre,
         COUNT(DISTINCT s.id_servicio)::int AS total_servicios,
         COUNT(DISTINCT t.id_ticket)::int AS total_tickets
    FROM categoria_ticket c
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = c.id_tipo_ticket
    LEFT JOIN categoria_ticket cp ON cp.id_categoria = c.id_padre
    LEFT JOIN servicio_catalogo s ON s.id_categoria = c.id_categoria
    LEFT JOIN ticket t ON t.id_categoria = c.id_categoria
   WHERE c.id_categoria = p_id_categoria
   GROUP BY c.id_categoria, tt.nombre, tt.codigo, cp.nombre;
$$;

CREATE FUNCTION fn_categoria_servicios(p_id_categoria INT)
RETURNS TABLE (id_servicio integer, codigo_servicio character varying, nombre character varying, entregable text,
               sla_horas_resolucion integer, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT s.id_servicio, s.codigo_servicio, s.nombre, s.entregable, s.sla_horas_resolucion, s.estado_registro
    FROM servicio_catalogo s WHERE s.id_categoria = p_id_categoria ORDER BY s.nombre ASC;
$$;

CREATE FUNCTION fn_categoria_por_codigo(p_id_tipo INT, p_codigo VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND c.codigo_corto = p_codigo AND c.id_categoria <> p_id_excluir;
$$;

CREATE FUNCTION fn_categoria_por_nombre(p_id_tipo INT, p_nombre VARCHAR, p_id_excluir INT)
RETURNS TABLE (id_categoria integer)
LANGUAGE sql STABLE AS $$
  SELECT c.id_categoria FROM categoria_ticket c
   WHERE c.id_tipo_ticket = p_id_tipo AND LOWER(c.nombre) = LOWER(p_nombre) AND c.id_categoria <> p_id_excluir;
$$;

CREATE FUNCTION fn_categoria_dependencias(p_id_categoria INT)
RETURNS TABLE (servicios integer, tickets integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*)::int FROM servicio_catalogo s WHERE s.id_categoria = p_id_categoria) AS servicios,
         (SELECT COUNT(*)::int FROM ticket t WHERE t.id_categoria = p_id_categoria) AS tickets;
$$;

-- ---------------------------------------------------------------------------
-- 3. Objetivos de SLA y matriz de prioridad
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_sla_prioridades()
RETURNS TABLE (id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, tiempo_primera_respuesta_hrs integer,
               tiempo_resolucion_horas integer, color character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, codigo, nombre, nivel, tiempo_primera_respuesta_hrs, tiempo_resolucion_horas, color, estado_registro
    FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_sla_motivos_espera()
RETURNS TABLE (id_motivo_espera integer, nombre character varying, descripcion character varying, estado_registro boolean)
LANGUAGE sql STABLE AS $$
  SELECT id_motivo_espera, nombre, descripcion, estado_registro FROM motivo_espera_ticket
   WHERE estado_registro = true ORDER BY id_motivo_espera ASC;
$$;

CREATE FUNCTION fn_sla_objetivos_problema()
RETURNS TABLE (id_objetivo integer, id_prioridad integer, prioridad_codigo character varying, prioridad_nombre character varying,
               prioridad_color character varying, primera_respuesta_horas integer, diagnostico_horas integer,
               resolucion_total_horas integer, descripcion_operativa text)
LANGUAGE sql STABLE AS $$
  SELECT pot.id_objetivo, pot.id_prioridad, pt.codigo AS prioridad_codigo, pt.nombre AS prioridad_nombre, pt.color AS prioridad_color,
         pot.primera_respuesta_horas, pot.diagnostico_horas, pot.resolucion_total_horas, pot.descripcion_operativa
    FROM problema_objetivo_tiempo pot
    JOIN prioridad_ticket pt ON pt.id_prioridad = pot.id_prioridad
   ORDER BY pt.nivel ASC;
$$;

CREATE FUNCTION fn_matriz_prioridades()
RETURNS TABLE (id_prioridad integer, codigo character varying, nombre character varying, nivel smallint, color character varying,
               tiempo_resolucion_horas integer)
LANGUAGE sql STABLE AS $$
  SELECT id_prioridad, codigo, nombre, nivel, color, tiempo_resolucion_horas FROM prioridad_ticket WHERE estado_registro = true ORDER BY nivel ASC;
$$;

CREATE FUNCTION fn_matriz_celdas(p_entidad VARCHAR)
RETURNS SETOF matriz_prioridad_institucional
LANGUAGE sql STABLE AS $$
  SELECT m.* FROM matriz_prioridad_institucional m WHERE m.entidad = p_entidad ORDER BY m.nivel_impacto DESC, m.nivel_urgencia DESC;
$$;

-- ---------------------------------------------------------------------------
-- 4. Supervisión
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_supervision_indicadores(p_id_supervisor INT)
RETURNS TABLE (abiertos integer, sin_asignar integer, vencidos integer, por_vencer integer, csat_promedio numeric)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_tecnicos(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, nombre text, asignados_abiertos integer, vencidos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_alertas(p_id_supervisor INT)
RETURNS TABLE (incidentes_mayores integer, p1p2_sin_asignar integer)
LANGUAGE sql STABLE AS $$
  SELECT (SELECT COUNT(*)::int FROM incidente_mayor im
           WHERE im.estado IN ('ABIERTO', 'MITIGADO') AND im.estado_registro = true) AS incidentes_mayores,
         (SELECT COUNT(*)::int FROM ticket t
           WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
             AND (t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND t.id_usuario_asignado IS NULL AND t.id_prioridad IN (1, 2)) AS p1p2_sin_asignar;
$$;

CREATE FUNCTION fn_supervision_escalamientos(p_id_supervisor INT)
RETURNS TABLE (id_ticket integer, codigo_ticket character varying, titulo character varying, id_estado integer,
               estado_nombre character varying, id_prioridad integer, prioridad_nombre character varying, fecha_limite_sla timestamp with time zone,
               riesgo text, asignado_nombre text)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_incumplidos_por_servicio(p_id_supervisor INT)
RETURNS TABLE (servicio character varying, vencidos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_incumplidos_por_tecnico(p_id_supervisor INT)
RETURNS TABLE (tecnico text, vencidos integer, aun_abiertos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_incumplidos_total(p_id_supervisor INT)
RETURNS TABLE (vencidos integer)
LANGUAGE sql STABLE AS $$
  SELECT COUNT(*)::int AS vencidos FROM ticket t
   WHERE t.estado_registro = true AND t.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) AND (t.sla_cumplido = false OR ((t.id_estado IN (1, 2, 3, 4)) AND NOT EXISTS (SELECT 1 FROM ticket_solicitud ts_ap WHERE ts_ap.id_ticket = t.id_ticket
               AND ts_ap.estado_aprobacion IN ('PENDIENTE_APROBACION', 'RECHAZADO'))
             AND (t.fecha_limite_sla + CASE WHEN t.id_estado = 4 AND t.fecha_ultima_pausa IS NOT NULL
               THEN now() - t.fecha_ultima_pausa ELSE interval '0' END) < now()));
$$;

CREATE FUNCTION fn_supervision_productividad(p_id_supervisor INT)
RETURNS TABLE (id_usuario integer, tecnico text, resueltos integer, horas_promedio numeric, csat_promedio numeric,
               sla_incumplidos integer)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_supervision_aprobaciones_tecnicas(p_id_supervisor INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               justificacion text, solicitante_nombre text, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado, c.ventana_inicio, c.ventana_fin, c.justificacion,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre, c.fecha_creacion
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AND c.id_estado = 2
     AND NOT (COALESCE(c.campos_adicionales, '{}'::jsonb) ? 'aprobacion_tecnica')
   ORDER BY c.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_supervision_cambios_programables(p_id_supervisor INT)
RETURNS TABLE (id_cambio integer, codigo_cambio character varying, titulo character varying, tipo_cambio character varying,
               id_estado integer, estado_nombre text, ventana_inicio timestamp with time zone, ventana_fin timestamp with time zone,
               solicitante_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo, c.tipo_cambio, c.id_estado,
         CASE c.id_estado WHEN 3 THEN 'Aprobado' WHEN 4 THEN 'En Planificación' ELSE 'Programado' END AS estado_nombre,
         c.ventana_inicio, c.ventana_fin,
         CONCAT(us.nombres, ' ', us.apellido_paterno) AS solicitante_nombre
    FROM cambio c
    LEFT JOIN usuario us ON us.id_usuario = c.id_usuario_solicitante
   WHERE c.estado_registro = true AND c.id_usuario_solicitante IN (SELECT u.id_usuario FROM usuario u WHERE u.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AND c.id_estado IN (3, 4)
   ORDER BY c.ventana_inicio ASC;
$$;

CREATE FUNCTION fn_supervision_recursos(p_id_supervisor INT, p_tipo VARCHAR)
RETURNS TABLE (id_recurso integer, tipo character varying, nombre character varying, contenido jsonb, fecha_creacion timestamp with time zone,
               creador_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recurso, r.tipo, r.nombre, r.contenido, r.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS creador_nombre
    FROM equipo_recurso_compartido r
    LEFT JOIN usuario u ON u.id_usuario = r.id_usuario_creacion
   WHERE r.estado_registro = true
     AND (r.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true) OR r.id_departamento IS NULL)
     AND (p_tipo IS NULL OR r.tipo = p_tipo)
   ORDER BY r.tipo, r.nombre;
$$;

CREATE FUNCTION fn_supervision_recurso(p_id_recurso INT)
RETURNS TABLE (id_recurso integer, tipo character varying, nombre character varying, contenido jsonb, fecha_creacion timestamp with time zone)
LANGUAGE sql STABLE AS $$
  SELECT r.id_recurso, r.tipo, r.nombre, r.contenido, r.fecha_creacion FROM equipo_recurso_compartido r WHERE r.id_recurso = p_id_recurso;
$$;

CREATE FUNCTION fn_supervision_problemas(p_id_supervisor INT)
RETURNS TABLE (id_problema integer, codigo_problema character varying, titulo character varying, id_estado integer,
               prioridad_nombre character varying, fecha_creacion timestamp with time zone, asignado_nombre text)
LANGUAGE sql STABLE AS $$
  SELECT p.id_problema, p.codigo_problema, p.titulo, p.id_estado, pt.nombre AS prioridad_nombre, p.fecha_creacion,
         CONCAT(u.nombres, ' ', u.apellido_paterno) AS asignado_nombre
    FROM problema p
    LEFT JOIN prioridad_ticket pt ON pt.id_prioridad = p.id_prioridad
    LEFT JOIN usuario u ON u.id_usuario = p.id_usuario_asignado
   WHERE p.estado_registro = true AND p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)
   ORDER BY (p.id_usuario_asignado IS NULL) DESC, p.fecha_creacion ASC;
$$;

CREATE FUNCTION fn_supervision_alcanza_problema(p_id_problema INT, p_id_supervisor INT)
RETURNS TABLE (existe boolean)
LANGUAGE sql STABLE AS $$
  SELECT EXISTS (SELECT 1 FROM problema p
          WHERE p.id_problema = p_id_problema AND p.estado_registro = true AND p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_supervisor AND d.estado_registro = true)) AS existe;
$$;

-- ---------------------------------------------------------------------------
-- 5. Escritura
-- ---------------------------------------------------------------------------

-- Generales: los usan varios módulos.
CREATE PROCEDURE sp_auditoria_registrar(p_id_usuario INT, p_modulo VARCHAR, p_accion VARCHAR, p_descripcion TEXT, p_detalles JSONB, p_ip VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO log_auditoria_sistema (id_usuario, modulo, accion, descripcion, detalles, direccion_ip)
  VALUES (p_id_usuario, p_modulo, p_accion, p_descripcion, p_detalles, p_ip);
END $$;

-- Si no se indica usuario, conserva el último que la modificó.
CREATE PROCEDURE sp_configuracion_guardar(p_clave VARCHAR, p_categoria VARCHAR, p_descripcion VARCHAR, p_valor JSONB, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO configuracion_sistema AS c (clave, categoria, descripcion, valor, usuario_modificacion, fecha_modificacion)
  VALUES (p_clave, p_categoria, p_descripcion, p_valor, p_id_usuario, now())
  ON CONFLICT (clave) DO UPDATE
     SET valor = EXCLUDED.valor,
         usuario_modificacion = COALESCE(EXCLUDED.usuario_modificacion, c.usuario_modificacion),
         fecha_modificacion = now();
END $$;

-- Reemplaza todos los pasos del servicio: si uno falla, quedan los anteriores.
CREATE PROCEDURE sp_servicio_guardar_flujo(p_id_servicio INT, p_pasos JSONB)
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM servicio_flujo_paso WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_flujo_paso (id_servicio, orden, codigo_paso, nombre_paso, rol_ejecutor, es_compuerta_aprobacion, pausa_sla, estado_registro)
  SELECT p_id_servicio, x.orden, x.codigo_paso, x.nombre_paso, x.rol_ejecutor, x.es_compuerta_aprobacion, x.pausa_sla, true
    FROM jsonb_to_recordset(p_pasos) AS x(orden SMALLINT, codigo_paso VARCHAR, nombre_paso VARCHAR, rol_ejecutor VARCHAR,
         es_compuerta_aprobacion BOOLEAN, pausa_sla BOOLEAN)
   ORDER BY x.orden;
END $$;

CREATE PROCEDURE sp_servicio_guardar_perfiles(p_id_servicio INT, p_perfiles INT[])
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM servicio_catalogo_perfiles WHERE id_servicio = p_id_servicio;
  INSERT INTO servicio_catalogo_perfiles (id_servicio, id_perfil)
  SELECT DISTINCT p_id_servicio, x FROM unnest(p_perfiles) AS x;
END $$;

-- Crea el servicio con su audiencia y sus pasos (los estándar si p_pasos es NULL).
CREATE PROCEDURE sp_servicio_crear(
  p_codigo VARCHAR, p_id_tipo INT, p_id_categoria INT, p_nombre VARCHAR, p_descripcion TEXT, p_entregable TEXT,
  p_requiere_aprobacion BOOLEAN, p_sla_resolucion INT, p_sla_respuesta INT, p_costo NUMERIC, p_icono VARCHAR,
  p_esquema JSONB, p_id_departamento_resolutor INT, p_reglas_escalamiento JSONB, p_perfiles INT[], p_pasos JSONB,
  OUT id_servicio INT)
LANGUAGE plpgsql AS $$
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
END $$;

-- p_perfiles NULL: no cambia la audiencia.
CREATE PROCEDURE sp_servicio_actualizar(
  p_id_servicio INT, p_nombre VARCHAR, p_descripcion TEXT, p_entregable TEXT, p_requiere_aprobacion BOOLEAN,
  p_sla_resolucion INT, p_sla_respuesta INT, p_costo NUMERIC, p_id_categoria INT, p_id_tipo INT, p_codigo VARCHAR,
  p_estado BOOLEAN, p_motivo_inactivacion TEXT, p_fecha_inactivacion TIMESTAMPTZ, p_usuario_inactivacion INT,
  p_esquema JSONB, p_id_departamento_resolutor INT, p_reglas_escalamiento JSONB, p_perfiles INT[])
LANGUAGE plpgsql AS $$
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
END $$;

CREATE PROCEDURE sp_servicio_asignar_categoria(p_id_categoria INT, p_ids_servicios INT[])
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE servicio_catalogo SET id_categoria = p_id_categoria WHERE id_servicio = ANY (p_ids_servicios);
END $$;

CREATE PROCEDURE sp_categoria_cambiar_estado(p_id_categoria INT, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE categoria_ticket SET estado_registro = p_estado WHERE id_categoria = p_id_categoria;
END $$;

CREATE PROCEDURE sp_categoria_actualizar(
  p_id_categoria INT, p_nombre VARCHAR, p_codigo VARCHAR, p_descripcion VARCHAR, p_id_tipo INT,
  p_sla_respuesta INT, p_sla_resolucion INT, p_id_padre INT, p_estado BOOLEAN)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE categoria_ticket
     SET nombre = p_nombre, codigo_corto = p_codigo, descripcion = p_descripcion, id_tipo_ticket = p_id_tipo,
         sla_default_respuesta = p_sla_respuesta, sla_default_resolucion = p_sla_resolucion,
         id_padre = p_id_padre, estado_registro = p_estado
   WHERE id_categoria = p_id_categoria;
END $$;

CREATE PROCEDURE sp_categoria_eliminar(p_id_categoria INT)
LANGUAGE plpgsql AS $$
BEGIN
  DELETE FROM categoria_ticket WHERE id_categoria = p_id_categoria;
END $$;

-- Guarda en una sola operación los tiempos por prioridad, los de problemas y la política.
CREATE PROCEDURE sp_sla_guardar_objetivos(p_prioridades JSONB, p_objetivos JSONB, p_politica JSONB)
LANGUAGE plpgsql AS $$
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
END $$;

CREATE PROCEDURE sp_matriz_guardar_celdas(p_entidad VARCHAR, p_celdas JSONB)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO matriz_prioridad_institucional (entidad, nivel_impacto, nivel_urgencia, id_prioridad, fecha_modificacion)
  -- Si una celda viene repetida, vale la última.
  SELECT DISTINCT ON (1, 2, 3) p_entidad, (x.c->>'nivel_impacto')::int, (x.c->>'nivel_urgencia')::int, (x.c->>'id_prioridad')::int, now()
    FROM jsonb_array_elements(p_celdas) WITH ORDINALITY AS x(c, n)
   ORDER BY 1, 2, 3, x.n DESC
  ON CONFLICT (entidad, nivel_impacto, nivel_urgencia) DO UPDATE
     SET id_prioridad = EXCLUDED.id_prioridad, fecha_modificacion = now();
END $$;

CREATE PROCEDURE sp_equipo_recurso_crear(p_tipo VARCHAR, p_nombre VARCHAR, p_contenido JSONB, p_id_departamento INT, p_id_usuario INT, OUT id_recurso INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO equipo_recurso_compartido AS r (tipo, nombre, contenido, id_departamento, id_usuario_creacion)
  VALUES (p_tipo, p_nombre, p_contenido, p_id_departamento, p_id_usuario)
  RETURNING r.id_recurso INTO sp_equipo_recurso_crear.id_recurso;
END $$;

-- id_recurso vuelve NULL si no existía o ya estaba eliminado.
CREATE PROCEDURE sp_equipo_recurso_eliminar(p_id_recurso INT, OUT id_recurso INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE equipo_recurso_compartido AS r SET estado_registro = false
   WHERE r.id_recurso = p_id_recurso AND r.estado_registro = true
  RETURNING r.id_recurso INTO sp_equipo_recurso_eliminar.id_recurso;
END $$;

CREATE PROCEDURE sp_supervision_asignar_problema(p_id_problema INT, p_id_asignado INT, p_id_usuario INT,
  OUT id_problema INT, OUT codigo_problema VARCHAR, OUT id_usuario_asignado INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE problema AS p
     SET id_usuario_asignado = p_id_asignado, usuario_modificacion = p_id_usuario, fecha_modificacion = now()
   WHERE p.id_problema = p_id_problema
  RETURNING p.id_problema, p.codigo_problema, p.id_usuario_asignado
       INTO sp_supervision_asignar_problema.id_problema, sp_supervision_asignar_problema.codigo_problema,
            sp_supervision_asignar_problema.id_usuario_asignado;
END $$;

-- ---------------------------------------------------------------------------
-- 6. Solo la aplicación puede ejecutarlas (Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita).
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^sp_' OR p.proname = ANY (ARRAY['fn_servicio_detalle', 'fn_servicio_listar', 'fn_servicio_fila', 'fn_servicio_pasos', 'fn_servicio_perfiles',
                'fn_servicio_audiencias', 'fn_servicio_siguiente_numero', 'fn_departamento_ti_activo', 'fn_categoria_activa',
                'fn_categoria_fila', 'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_categoria_por_codigo',
                'fn_categoria_por_nombre', 'fn_categoria_dependencias', 'fn_sla_prioridades', 'fn_sla_motivos_espera',
                'fn_sla_objetivos_problema', 'fn_matriz_prioridades', 'fn_matriz_celdas', 'fn_supervision_indicadores',
                'fn_supervision_tecnicos', 'fn_supervision_alertas', 'fn_supervision_escalamientos', 'fn_supervision_incumplidos_por_servicio',
                'fn_supervision_incumplidos_por_tecnico', 'fn_supervision_incumplidos_total', 'fn_supervision_productividad',
                'fn_supervision_aprobaciones_tecnicas', 'fn_supervision_cambios_programables', 'fn_supervision_recursos',
                'fn_supervision_recurso', 'fn_supervision_problemas', 'fn_supervision_alcanza_problema', 'sp_auditoria_registrar',
                'sp_configuracion_guardar', 'sp_servicio_guardar_flujo', 'sp_servicio_guardar_perfiles', 'sp_servicio_crear',
                'sp_servicio_actualizar', 'sp_servicio_asignar_categoria', 'sp_categoria_cambiar_estado', 'sp_categoria_actualizar',
                'sp_categoria_eliminar', 'sp_sla_guardar_objetivos', 'sp_matriz_guardar_celdas', 'sp_equipo_recurso_crear',
                'sp_equipo_recurso_eliminar', 'sp_supervision_asignar_problema']))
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
       CASE WHEN to_regclass('public.servicio_flujo_paso') IS NOT NULL AND to_regclass('public.servicio_workflow_paso') IS NULL THEN 'OK' ELSE 'REVISAR' END AS resultado,
       'tabla servicio_flujo_paso' AS detalle
UNION ALL
(SELECT 'Rutinas de tickets y solicitudes' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 44 AND COUNT(*) FILTER (WHERE prokind = 'p') = 3 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 44 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 3 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_ticket_catalogo_tipos', 'fn_ticket_catalogo_impactos', 'fn_ticket_catalogo_urgencias', 'fn_ticket_catalogo_prioridades',
                'fn_ticket_catalogo_estados', 'fn_ticket_catalogo_motivos_espera', 'fn_ticket_catalogo_categorias',
                'fn_ticket_catalogo_servicios', 'fn_ticket_catalogo_departamentos', 'fn_ticket_catalogo_ci',
                'fn_ticket_catalogo_tecnicos', 'fn_ticket_matriz_prioridad', 'fn_ticket_prioridad_por_matriz',
                'fn_ticket_prioridad_por_codigo', 'fn_ticket_clasificacion', 'fn_ticket_tipo_por_codigo', 'fn_ticket_servicio_activo',
                'fn_ticket_servicio_primer_paso', 'fn_tecnico_departamento', 'fn_supervisor_tiene_departamento',
                'fn_usuario_area', 'fn_usuario_nivel_prioridad', 'fn_tecnico_carga', 'fn_ticket_listar', 'fn_ticket_detalle',
                'fn_ticket_obtener', 'fn_ticket_tipo', 'fn_ticket_para_comentar', 'fn_ticket_comentarios', 'fn_ticket_comentario',
                'fn_ticket_aprobaciones', 'fn_ticket_adjuntos', 'fn_aprobacion_listar', 'fn_aprobacion_solicitud',
                'fn_area_de_usuario', 'fn_area_indicadores', 'fn_area_cambios', 'fn_area_aprobaciones_negocio',
                'fn_area_historial_decisiones', 'fn_area_activos', 'fn_area_licencias', 'fn_area_tickets_por_servicio',
                'fn_area_resumen', 'fn_area_costo_licencias', 'sp_ticket_adjuntar_archivo', 'sp_ticket_comentar',
                'sp_ticket_tomar']))
UNION ALL
(SELECT 'Rutinas de servicios' AS parte,
       CASE WHEN COUNT(*) FILTER (WHERE prokind = 'f') = 34 AND COUNT(*) FILTER (WHERE prokind = 'p') = 15 THEN 'OK' ELSE 'REVISAR' END AS resultado,
       COUNT(*) FILTER (WHERE prokind = 'f') || ' de 34 funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' de 15 procedimientos' AS detalle
  FROM pg_proc
 WHERE pronamespace = 'public'::regnamespace
   AND proname = ANY (ARRAY['fn_servicio_detalle', 'fn_servicio_listar', 'fn_servicio_fila', 'fn_servicio_pasos', 'fn_servicio_perfiles',
                'fn_servicio_audiencias', 'fn_servicio_siguiente_numero', 'fn_departamento_ti_activo', 'fn_categoria_activa',
                'fn_categoria_fila', 'fn_categoria_detalle', 'fn_categoria_servicios', 'fn_categoria_por_codigo',
                'fn_categoria_por_nombre', 'fn_categoria_dependencias', 'fn_sla_prioridades', 'fn_sla_motivos_espera',
                'fn_sla_objetivos_problema', 'fn_matriz_prioridades', 'fn_matriz_celdas', 'fn_supervision_indicadores',
                'fn_supervision_tecnicos', 'fn_supervision_alertas', 'fn_supervision_escalamientos', 'fn_supervision_incumplidos_por_servicio',
                'fn_supervision_incumplidos_por_tecnico', 'fn_supervision_incumplidos_total', 'fn_supervision_productividad',
                'fn_supervision_aprobaciones_tecnicas', 'fn_supervision_cambios_programables', 'fn_supervision_recursos',
                'fn_supervision_recurso', 'fn_supervision_problemas', 'fn_supervision_alcanza_problema', 'sp_auditoria_registrar',
                'sp_configuracion_guardar', 'sp_servicio_guardar_flujo', 'sp_servicio_guardar_perfiles', 'sp_servicio_crear',
                'sp_servicio_actualizar', 'sp_servicio_asignar_categoria', 'sp_categoria_cambiar_estado', 'sp_categoria_actualizar',
                'sp_categoria_eliminar', 'sp_sla_guardar_objetivos', 'sp_matriz_guardar_celdas', 'sp_equipo_recurso_crear',
                'sp_equipo_recurso_eliminar', 'sp_supervision_asignar_problema']));
