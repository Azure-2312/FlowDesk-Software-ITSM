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

BEGIN;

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
            FROM servicio_workflow_paso swp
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

    -- Registrar en tabla de auditoría ticket_aprobacion (con el paso del workflow dictaminado)
    INSERT INTO ticket_aprobacion (
        id_ticket, id_usuario_aprobador, id_paso_workflow, estado_decision, comentario, fecha_decision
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
-- resolución, cierre, reapertura, paso del workflow, problema vinculado y la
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

COMMIT;
