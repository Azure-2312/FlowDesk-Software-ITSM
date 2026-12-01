-- ============================================================================
-- TODO EN UN SOLO SCRIPT · pegar completo en Supabase → SQL Editor → Run
-- ----------------------------------------------------------------------------
-- Reúne, en orden: db/02, db/14, db/15, asignar_ruc_proveedores y db/16.
-- Va en UNA transacción: si algo falla, no se cambia nada.
-- Se puede ejecutar más de una vez. Al final muestra el resultado de cada parte.
-- Requiere que ya estén db/06 y db/07.
-- Se genera a partir de esos archivos: los cambios se hacen en ellos.
-- ============================================================================
BEGIN;

-- ####################  PARTE 1 · db/02  ####################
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



-- ####################  PARTE 2 · db/14  ####################
-- ============================================================================
-- 14 · IMPORTACIÓN DE CLIENTES DE LA EMPRESA EXTERNA (Equipo 10) COMO USUARIOS
-- ----------------------------------------------------------------------------
-- · Botón «Agregar todos a FlowDesk» en Plataforma → Integraciones API → Clientes
--   de empresa externa: registra a cada cliente como Solicitante (perfil 3), con el
--   correo corporativo de FlowDesk y su correo del Equipo 10 como correo personal.
-- · Cada importación queda en la bitácora (api_log_auditoria) y el resultado de cada
--   fila (ingresado, ya existía, duplicado en el lote, inválido) en esta tabla, que
--   alimenta el reporte PDF descargable desde la bitácora.
-- · Igual que la bitácora, el detalle es de solo inserción.
-- Requiere 07_api_integraciones_seguras.sql. Idempotente.
-- ============================================================================

CREATE TABLE IF NOT EXISTS api_importacion_usuario (
  id_detalle          BIGSERIAL PRIMARY KEY,
  id_log              BIGINT NOT NULL REFERENCES api_log_auditoria(id_log),
  fila                INTEGER NOT NULL,
  id_externo          VARCHAR(40),
  dni                 VARCHAR(15),
  nombres             VARCHAR(120),
  apellidos           VARCHAR(120),
  correo_personal     VARCHAR(150),
  telefono            VARCHAR(30),
  resultado           VARCHAR(20) NOT NULL
                      CHECK (resultado IN ('INSERTADO', 'YA_EXISTE', 'DUPLICADO_LOTE', 'INVALIDO')),
  motivo              VARCHAR(255),
  id_usuario          INTEGER REFERENCES usuario(id_usuario),
  correo_corporativo  VARCHAR(60),
  fecha_registro      TIMESTAMPTZ NOT NULL DEFAULT now()
);
DO $$
BEGIN
  IF to_regclass('public.ix_api_importacion_usuario_log') IS NULL THEN
    CREATE INDEX ix_api_importacion_usuario_log ON api_importacion_usuario (id_log, fila);
  END IF;
END $$;

CREATE OR REPLACE FUNCTION fn_bloquear_modificacion_importacion()
RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'El detalle de importaciones (api_importacion_usuario) es inmutable: no se permite UPDATE ni DELETE.';
END;
$$ LANGUAGE plpgsql;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'trg_proteger_importacion_usuario'
                   AND tgrelid = 'api_importacion_usuario'::regclass) THEN
    CREATE TRIGGER trg_proteger_importacion_usuario
      BEFORE UPDATE OR DELETE ON api_importacion_usuario
      FOR EACH STATEMENT EXECUTE FUNCTION fn_bloquear_modificacion_importacion();
  END IF;
END $$;


-- ####################  PARTE 3 · db/15  ####################
-- ============================================================================
-- 15 · RUC DEL PROVEEDOR EN UN SOLO LUGAR (proveedor_ti.ruc)
-- ----------------------------------------------------------------------------
-- Antes, el módulo Proveedores guardaba el RUC como texto en observaciones
-- ("RUC: 20...") mientras Facturación electrónica leía la columna ruc. Desde
-- ahora ambos usan la columna ruc.
-- Este script:
--   1. Pasa a la columna ruc los RUC que estaban en observaciones (si el
--      proveedor aún no tiene RUC y ningún otro proveedor activo usa ese número)
--      y quita ese texto de observaciones.
--   2. Hace que la base rechace un RUC que no tenga 11 dígitos con prefijo 10,
--      15, 17 o 20. El dígito verificador lo valida la aplicación.
-- Requiere 06_facturacion_electronica_proveedores.sql. Idempotente.
-- ============================================================================



-- 1. Migrar RUC escritos en observaciones -------------------------------------
WITH candidatos AS (
  SELECT p.id_proveedor,
         substring(p.observaciones FROM 'RUC:\s*(\d{11})') AS ruc
    FROM proveedor_ti p
   WHERE p.ruc IS NULL
     AND p.observaciones ~ 'RUC:\s*\d{11}'
), validos AS (
  SELECT c.* FROM candidatos c
   WHERE c.ruc ~ '^(10|15|17|20)\d{9}$'
     AND NOT EXISTS (SELECT 1 FROM proveedor_ti o
                      WHERE o.ruc = c.ruc AND o.id_proveedor <> c.id_proveedor AND o.estado_registro = true)
     AND (SELECT COUNT(*) FROM candidatos d WHERE d.ruc = c.ruc) = 1
)
UPDATE proveedor_ti p
   SET ruc = v.ruc,
       observaciones = NULLIF(btrim(regexp_replace(p.observaciones, 'RUC:\s*\d{11}', '')), ''),
       fecha_modificacion = now()
  FROM validos v
 WHERE p.id_proveedor = v.id_proveedor;

-- Los que no se pudieron migrar quedan a la vista para corregirlos a mano.
DO $$
DECLARE pendientes text;
BEGIN
  SELECT string_agg(format('%s %s', codigo_proveedor, observaciones), '; ')
    INTO pendientes
    FROM proveedor_ti WHERE ruc IS NULL AND observaciones ~ 'RUC:';
  IF pendientes IS NOT NULL THEN
    RAISE NOTICE 'Proveedores con RUC en observaciones sin migrar (formato no válido o repetido): %', pendientes;
  END IF;
END $$;

-- 2. Formato del RUC en la base -----------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                  WHERE conname = 'ck_proveedor_ti_ruc_formato' AND conrelid = 'proveedor_ti'::regclass) THEN
    ALTER TABLE proveedor_ti
      ADD CONSTRAINT ck_proveedor_ti_ruc_formato CHECK (ruc IS NULL OR ruc ~ '^(10|15|17|20)[0-9]{9}$');
  END IF;
END $$;



-- ####################  PARTE 4 · RUC de los 5 proveedores  ####################
-- ============================================================================
-- ASIGNAR RUC A LOS 5 PROVEEDORES (base de Supabase)
-- ----------------------------------------------------------------------------
-- Antes de cambiar algo, comprueba que en proveedor_ti estén exactamente los 5
-- proveedores esperados (código y nombre), contando activos e inactivos.
-- Si hay uno más, falta alguno, alguno ya tiene otro RUC o algún RUC ya lo usa
-- otro registro, se detiene sin modificar nada.
-- Se puede ejecutar más de una vez: si los RUC ya están puestos, no cambia nada.
-- Requiere db/06_facturacion_electronica_proveedores.sql (columna ruc).
-- Uso: pegar todo en Supabase → SQL Editor → Run.
-- ============================================================================



DO $$
DECLARE
  esperados CONSTANT jsonb := '[
    {"id": 1, "codigo": "PRV-HW",  "nombre": "Distribuidora Andina de Cómputo S.A.C.", "ruc": "20601184738"},
    {"id": 2, "codigo": "PRV-RED", "nombre": "Redes Integradas del Pacífico S.A.C.",   "ruc": "20602245811"},
    {"id": 3, "codigo": "PRV-SW",  "nombre": "Licencias y Nube Corporativa S.A.C.",    "ruc": "20603372965"},
    {"id": 4, "codigo": "PRV-IMP", "nombre": "Servicios de Impresión Lima S.A.C.",     "ruc": "20604418501"},
    {"id": 5, "codigo": "PRV-SEC", "nombre": "Ciberdefensa Perú S.A.C.",               "ruc": "20605563121"}
  ]';
  total_tabla  integer;
  coinciden    integer;
  sobrantes    text;
  conflictos   text;
  duplicados   text;
  actualizados integer;
BEGIN
  BEGIN -- si algo no coincide, esta parte se omite
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                  WHERE table_name = 'proveedor_ti' AND column_name = 'ruc') THEN
    RAISE EXCEPTION 'Falta la columna proveedor_ti.ruc: ejecute antes db/06_facturacion_electronica_proveedores.sql';
  END IF;

  -- 1. Exactamente 5 filas en la tabla (activas o no).
  SELECT COUNT(*) INTO total_tabla FROM proveedor_ti;
  IF total_tabla <> 5 THEN
    SELECT string_agg(format('%s %s (%s)', id_proveedor, codigo_proveedor, nombre), '; ' ORDER BY id_proveedor)
      INTO sobrantes
      FROM proveedor_ti p
     WHERE NOT EXISTS (SELECT 1 FROM jsonb_array_elements(esperados) e
                        WHERE (e->>'id')::int = p.id_proveedor AND e->>'codigo' = p.codigo_proveedor);
    RAISE EXCEPTION 'Se esperaban 5 proveedores y hay %. No esperados: %', total_tabla, COALESCE(sobrantes, 'ninguno (faltan registros)');
  END IF;

  -- 2. Los 5 son justamente los esperados (id, código y nombre) y están activos.
  SELECT COUNT(*) INTO coinciden
    FROM proveedor_ti p
    JOIN jsonb_array_elements(esperados) e
      ON (e->>'id')::int = p.id_proveedor
     AND e->>'codigo' = p.codigo_proveedor
     AND e->>'nombre' = p.nombre
   WHERE p.estado_registro = true;
  IF coinciden <> 5 THEN
    RAISE EXCEPTION 'Solo % de los 5 proveedores coinciden en id, código y nombre (o alguno está inactivo).', coinciden;
  END IF;

  -- 3. Ninguno tiene ya un RUC distinto (no se sobrescribe).
  SELECT string_agg(format('%s tiene %s', p.codigo_proveedor, p.ruc), '; ')
    INTO conflictos
    FROM proveedor_ti p
    JOIN jsonb_array_elements(esperados) e ON (e->>'id')::int = p.id_proveedor
   WHERE p.ruc IS NOT NULL AND p.ruc <> e->>'ruc';
  IF conflictos IS NOT NULL THEN
    RAISE EXCEPTION 'Proveedores con otro RUC ya registrado: %', conflictos;
  END IF;

  -- 4. Ningún RUC nuevo lo usa ya otro proveedor.
  SELECT string_agg(format('%s ya es de %s', p.ruc, p.codigo_proveedor), '; ')
    INTO duplicados
    FROM proveedor_ti p
    JOIN jsonb_array_elements(esperados) e ON e->>'ruc' = p.ruc
   WHERE (e->>'id')::int <> p.id_proveedor;
  IF duplicados IS NOT NULL THEN
    RAISE EXCEPTION 'RUC repetidos: %', duplicados;
  END IF;

  -- 5. Asignar RUC y, si falta, la razón social (= nombre).
  UPDATE proveedor_ti p
     SET ruc = e->>'ruc',
         razon_social = COALESCE(p.razon_social, p.nombre),
         fecha_modificacion = now()
    FROM jsonb_array_elements(esperados) e
   WHERE (e->>'id')::int = p.id_proveedor
     AND (p.ruc IS DISTINCT FROM e->>'ruc' OR p.razon_social IS NULL);
  GET DIAGNOSTICS actualizados = ROW_COUNT;
  RAISE NOTICE 'Proveedores actualizados: % de 5', actualizados;
  EXCEPTION WHEN raise_exception THEN
    RAISE NOTICE 'RUC de proveedores omitido: %', SQLERRM;
  END;
END $$;




-- ####################  PARTE 5 · db/16  ####################
-- ============================================================================
-- 16 · RUTINAS DE INTEGRACIONES API (Equipo 10, API de Solicitantes y bitácora)
-- ----------------------------------------------------------------------------
-- El código de la aplicación ya no lleva consultas de estos módulos: llama a
--   fn_  FUNCTION  para leer (STABLE, no modifica datos)
--   sp_  PROCEDURE para escribir (CALL; devuelve valores en parámetros OUT)
-- Las reglas de permisos, formatos y criptografía siguen en la aplicación: los
-- secretos y tokens llegan aquí solo como huella HMAC y las claves solo como hash.
--
-- Requiere 07 y 14. Idempotente y en una sola transacción.
-- Ejecutar ANTES de publicar el código que lo usa.
-- ============================================================================


DO $$
BEGIN
  IF to_regclass('public.api_importacion_usuario') IS NULL OR to_regclass('public.api_token_acceso') IS NULL THEN
    RAISE EXCEPTION 'Ejecute antes db/07_api_integraciones_seguras.sql y db/14_importacion_clientes_externos.sql';
  END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 0. Nombres en español. Solo se renombra: los datos, índices, relaciones y
--    triggers se conservan. Si ya están en español, no hace nada.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD;
BEGIN
  IF to_regclass('public.api_log_auditoria') IS NOT NULL AND to_regclass('public.api_bitacora') IS NULL THEN
    ALTER TABLE api_log_auditoria RENAME TO api_bitacora;
  END IF;
  FOR r IN SELECT * FROM (VALUES
      ('api_bitacora',             'id_log',          'id_bitacora'),
      ('api_importacion_usuario',  'id_log',          'id_bitacora'),
      ('api_credenciales_externas','api_key_hash',    'huella_secreto'),
      ('api_credenciales_externas','api_key_prefijo', 'prefijo_secreto'),
      ('api_credenciales_externas','client_id',       'identificador_cliente'),
      ('api_credenciales_externas','limite_rpm',      'limite_por_minuto'),
      ('api_token_acceso',         'token_hash',      'huella_token')) AS v(tabla, anterior, nuevo)
  LOOP
    IF EXISTS (SELECT 1 FROM information_schema.columns
                WHERE table_schema = 'public' AND table_name = r.tabla AND column_name = r.anterior) THEN
      EXECUTE format('ALTER TABLE public.%I RENAME COLUMN %I TO %I', r.tabla, r.anterior, r.nuevo);
    END IF;
  END LOOP;
END $$;

-- El trigger de inmutabilidad sigue en la tabla; solo se actualiza su mensaje y su nombre.
CREATE OR REPLACE FUNCTION fn_proteger_bitacora() RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'VIOLACIÓN DE INTEGRIDAD: la bitácora api_bitacora es inmutable. No se permite UPDATE ni DELETE.';
END $$;
DROP TRIGGER IF EXISTS trg_proteger_log_auditoria ON api_bitacora;
DROP TRIGGER IF EXISTS trg_proteger_bitacora ON api_bitacora;
CREATE TRIGGER trg_proteger_bitacora BEFORE UPDATE OR DELETE ON api_bitacora
  FOR EACH STATEMENT EXECUTE FUNCTION fn_proteger_bitacora();
DROP FUNCTION IF EXISTS fn_prevenir_modificacion_log_auditoria();
DROP FUNCTION IF EXISTS fn_bloquear_modificacion_api_log();

-- Permite volver a ejecutar el script aunque cambien los parámetros o columnas.
DROP ROUTINE IF EXISTS fn_configuracion_valor, fn_api_fallos_recientes, fn_api_peticiones_ultimo_minuto,
  fn_api_credencial_por_cliente, fn_api_token_vigente, fn_api_listar_credenciales, fn_api_obtener_credencial,
  fn_api_listar_bitacora, fn_api_resumen_bitacora_24h, fn_api_registro_bitacora, fn_api_detalle_importacion,
  fn_api_contar_solicitantes, fn_api_listar_solicitantes, fn_importacion_usuarios_existentes,
  sp_api_registrar_bitacora, sp_api_emitir_token, sp_api_marcar_acceso, sp_api_crear_credencial,
  sp_api_revocar_credencial, sp_api_rotar_secreto, sp_importacion_bloquear, sp_importar_usuario_externo,
  sp_api_registrar_importacion;

-- ---------------------------------------------------------------------------
-- 1. Seguridad de la API entrante
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_configuracion_valor(p_clave VARCHAR)
RETURNS TABLE (valor JSONB) LANGUAGE sql STABLE AS $$
  SELECT c.valor FROM configuracion_sistema c WHERE c.clave = p_clave;
$$;

CREATE FUNCTION fn_api_fallos_recientes(p_ip VARCHAR, p_cliente VARCHAR, p_minutos INT)
RETURNS TABLE (por_ip BIGINT, por_cliente BIGINT, ultimo TIMESTAMPTZ) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE l.ip_origen = p_ip),
         COUNT(*) FILTER (WHERE p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente),
         MAX(l.fecha_registro)
    FROM api_bitacora l
   WHERE l.direccion = 'ENTRANTE'
     AND l.codigo_estado = 401
     AND l.fecha_registro > now() - make_interval(mins => p_minutos)
     AND (l.ip_origen = p_ip OR (p_cliente IS NOT NULL AND l.grupo_identificado = p_cliente));
$$;

CREATE FUNCTION fn_api_peticiones_ultimo_minuto(p_id_credencial INT)
RETURNS TABLE (total BIGINT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FROM api_bitacora l
   WHERE l.id_credencial = p_id_credencial AND l.direccion = 'ENTRANTE'
     AND l.fecha_registro > now() - interval '1 minute';
$$;

CREATE FUNCTION fn_api_credencial_por_cliente(p_identificador_cliente VARCHAR)
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, huella_secreto VARCHAR, permisos JSONB, estado BOOLEAN,
               fecha_expiracion TIMESTAMPTZ, ips_permitidas TEXT[], limite_por_minuto INT) LANGUAGE sql STABLE AS $$
  SELECT c.id_credencial, c.nombre_grupo, c.huella_secreto, c.permisos, c.estado,
         c.fecha_expiracion, c.ips_permitidas, c.limite_por_minuto
    FROM api_credenciales_externas c WHERE c.identificador_cliente = p_identificador_cliente;
$$;

CREATE FUNCTION fn_api_token_vigente(p_huella_token VARCHAR)
RETURNS TABLE (id_token BIGINT, id_credencial INT, nombre_grupo VARCHAR, permisos JSONB,
               ips_permitidas TEXT[], limite_por_minuto INT) LANGUAGE sql STABLE AS $$
  SELECT t.id_token, c.id_credencial, c.nombre_grupo, c.permisos, c.ips_permitidas, c.limite_por_minuto
    FROM api_token_acceso t
    JOIN api_credenciales_externas c ON c.id_credencial = t.id_credencial
   WHERE t.huella_token = p_huella_token
     AND t.revocado = false
     AND t.fecha_expiracion > now()
     AND c.estado = true
     AND (c.fecha_expiracion IS NULL OR c.fecha_expiracion > now());
$$;

CREATE PROCEDURE sp_api_registrar_bitacora(
  p_direccion VARCHAR, p_id_credencial INT, p_grupo VARCHAR, p_id_usuario INT, p_metodo VARCHAR, p_ruta VARCHAR,
  p_codigo INT, p_ip VARCHAR, p_tiempo_ms INT, p_error TEXT, p_detalle VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_bitacora
    (direccion, id_credencial, grupo_identificado, id_usuario, metodo, ruta, codigo_estado,
     ip_origen, tiempo_respuesta_ms, mensaje_error, detalle)
  VALUES (p_direccion, p_id_credencial, p_grupo, p_id_usuario, p_metodo, p_ruta, p_codigo,
          p_ip, p_tiempo_ms, p_error, p_detalle);
END $$;

CREATE PROCEDURE sp_api_marcar_acceso(p_id_credencial INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas
     SET ultimo_acceso = now(), total_peticiones = total_peticiones + 1
   WHERE id_credencial = p_id_credencial;
END $$;

CREATE PROCEDURE sp_api_emitir_token(p_id_credencial INT, p_huella_token VARCHAR, p_ip VARCHAR, p_minutos INT)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_token_acceso (id_credencial, huella_token, ip_origen, fecha_expiracion)
  VALUES (p_id_credencial, p_huella_token, p_ip, now() + make_interval(mins => p_minutos));
  CALL sp_api_marcar_acceso(p_id_credencial);
END $$;

-- ---------------------------------------------------------------------------
-- 2. Credenciales (Administrador)
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_api_listar_credenciales()
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, contacto VARCHAR, identificador_cliente VARCHAR, permisos JSONB,
               limite_por_minuto INT, estado BOOLEAN, fecha_creacion TIMESTAMPTZ, fecha_expiracion TIMESTAMPTZ,
               fecha_rotacion TIMESTAMPTZ, fecha_revocacion TIMESTAMPTZ, ultimo_acceso TIMESTAMPTZ,
               total_peticiones INT, ips_permitidas TEXT[], vigente BOOLEAN, tokens_activos INT, creado_por TEXT)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_api_obtener_credencial(p_id_credencial INT)
RETURNS TABLE (id_credencial INT, nombre_grupo VARCHAR, estado BOOLEAN, identificador_cliente VARCHAR) LANGUAGE sql STABLE AS $$
  SELECT c.id_credencial, c.nombre_grupo, c.estado, c.identificador_cliente
    FROM api_credenciales_externas c
   WHERE c.id_credencial = p_id_credencial AND c.identificador_cliente IS NOT NULL;
$$;

CREATE PROCEDURE sp_api_crear_credencial(
  p_nombre VARCHAR, p_contacto VARCHAR, p_identificador_cliente VARCHAR, p_prefijo VARCHAR, p_huella_secreto VARCHAR, p_permisos JSONB,
  p_limite_por_minuto INT, p_dias INT, p_ips TEXT[], p_id_usuario INT,
  OUT id_credencial INT, OUT fecha_expiracion TIMESTAMPTZ)
LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO api_credenciales_externas AS c
    (nombre_grupo, contacto, identificador_cliente, prefijo_secreto, huella_secreto, permisos, limite_por_minuto, estado,
     fecha_expiracion, ips_permitidas, id_usuario_creacion)
  VALUES (p_nombre, p_contacto, p_identificador_cliente, p_prefijo, p_huella_secreto, p_permisos, p_limite_por_minuto, true,
          now() + make_interval(days => p_dias), p_ips, p_id_usuario)
  RETURNING c.id_credencial, c.fecha_expiracion
       INTO sp_api_crear_credencial.id_credencial, sp_api_crear_credencial.fecha_expiracion;
END $$;

CREATE PROCEDURE sp_api_revocar_credencial(p_id_credencial INT, p_id_usuario INT)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas
     SET estado = false, fecha_revocacion = now(), id_usuario_revocacion = p_id_usuario
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $$;

CREATE PROCEDURE sp_api_rotar_secreto(p_id_credencial INT, p_huella_secreto VARCHAR)
LANGUAGE plpgsql AS $$
BEGIN
  UPDATE api_credenciales_externas SET huella_secreto = p_huella_secreto, fecha_rotacion = now()
   WHERE id_credencial = p_id_credencial;
  UPDATE api_token_acceso SET revocado = true
   WHERE id_credencial = p_id_credencial AND revocado = false;
END $$;

-- ---------------------------------------------------------------------------
-- 3. Bitácora
-- ---------------------------------------------------------------------------

CREATE FUNCTION fn_api_listar_bitacora(p_direccion VARCHAR, p_resultado VARCHAR)
RETURNS TABLE (id_bitacora BIGINT, direccion VARCHAR, grupo_identificado VARCHAR, metodo VARCHAR, ruta VARCHAR,
               codigo_estado INT, ip_origen VARCHAR, tiempo_respuesta_ms INT, mensaje_error TEXT, detalle VARCHAR,
               fecha_registro TIMESTAMPTZ, usuario TEXT) LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_api_resumen_bitacora_24h()
RETURNS TABLE (exitosas INT, rechazadas INT, bloqueadas INT, extracciones INT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FILTER (WHERE l.codigo_estado < 400)::int,
         COUNT(*) FILTER (WHERE l.codigo_estado IN (401, 403))::int,
         COUNT(*) FILTER (WHERE l.codigo_estado = 429)::int,
         COUNT(*) FILTER (WHERE l.direccion = 'SALIENTE')::int
    FROM api_bitacora l
   WHERE l.fecha_registro > now() - interval '24 hours';
$$;

CREATE FUNCTION fn_api_registro_bitacora(p_id_bitacora BIGINT)
RETURNS TABLE (id_bitacora BIGINT, direccion VARCHAR, grupo_identificado VARCHAR, metodo VARCHAR, ruta VARCHAR,
               codigo_estado INT, ip_origen VARCHAR, tiempo_respuesta_ms INT, mensaje_error TEXT, detalle VARCHAR,
               fecha_registro TIMESTAMPTZ, usuario TEXT, usuario_correo VARCHAR) LANGUAGE sql STABLE AS $$
  SELECT l.id_bitacora, l.direccion, l.grupo_identificado, l.metodo, l.ruta, l.codigo_estado, l.ip_origen,
         l.tiempo_respuesta_ms, l.mensaje_error, l.detalle, l.fecha_registro,
         TRIM(CONCAT(u.nombres, ' ', u.apellido_paterno)), u.correo_electronico
    FROM api_bitacora l
    LEFT JOIN usuario u ON u.id_usuario = l.id_usuario
   WHERE l.id_bitacora = p_id_bitacora;
$$;

CREATE FUNCTION fn_api_detalle_importacion(p_id_bitacora BIGINT)
RETURNS TABLE (fila INT, id_externo VARCHAR, dni VARCHAR, nombres VARCHAR, apellidos VARCHAR, correo_personal VARCHAR,
               telefono VARCHAR, resultado VARCHAR, motivo VARCHAR, id_usuario INT, correo_corporativo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT i.fila, COALESCE(i.id_externo, ''), COALESCE(i.dni, ''), i.nombres, i.apellidos,
         COALESCE(i.correo_personal, ''), COALESCE(i.telefono, ''),
         i.resultado, i.motivo, i.id_usuario, i.correo_corporativo
    FROM api_importacion_usuario i
   WHERE i.id_bitacora = p_id_bitacora
   ORDER BY CASE i.resultado WHEN 'INSERTADO' THEN 1 WHEN 'YA_EXISTE' THEN 2 WHEN 'DUPLICADO_LOTE' THEN 3 ELSE 4 END,
            i.fila;
$$;

-- ---------------------------------------------------------------------------
-- 4. API de Solicitantes (lo que se entrega a otros equipos)
-- ---------------------------------------------------------------------------

-- El filtro va una sola vez, en esta función; el conteo se apoya en ella.
CREATE FUNCTION fn_api_listar_solicitantes(p_correo VARCHAR, p_limite INT, p_desde INT)
RETURNS TABLE (id_usuario INT, dni VARCHAR, nombres VARCHAR, apellido_paterno VARCHAR, apellido_materno VARCHAR,
               correo_electronico VARCHAR, celular VARCHAR, departamento VARCHAR, fecha_creacion TIMESTAMP)
LANGUAGE sql STABLE AS $$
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
$$;

CREATE FUNCTION fn_api_contar_solicitantes(p_correo VARCHAR)
RETURNS TABLE (total BIGINT) LANGUAGE sql STABLE AS $$
  SELECT COUNT(*) FROM fn_api_listar_solicitantes(p_correo, NULL, 0);
$$;

-- ---------------------------------------------------------------------------
-- 5. Importación de los clientes del Equipo 10
-- ---------------------------------------------------------------------------

-- Se libera solo al terminar la transacción de la importación.
CREATE PROCEDURE sp_importacion_bloquear()
LANGUAGE plpgsql AS $$
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('importacion_usuarios_externos'));
END $$;

CREATE FUNCTION fn_importacion_usuarios_existentes()
RETURNS TABLE (id_usuario INT, dni VARCHAR, correo_electronico VARCHAR, correo_personal VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT u.id_usuario, u.dni, u.correo_electronico, u.correo_personal FROM usuario u;
$$;

CREATE PROCEDURE sp_importar_usuario_externo(
  p_dni VARCHAR, p_nombres VARCHAR, p_paterno VARCHAR, p_materno VARCHAR, p_celular VARCHAR, p_correo_personal VARCHAR,
  p_correo VARCHAR, p_huella_clave VARCHAR, p_id_usuario_creacion INT, p_grupo VARCHAR, p_id_perfil INT,
  OUT id_usuario INT)
LANGUAGE plpgsql AS $$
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
END $$;

-- Registra la importación en la bitácora y una línea por cada fila recibida.
CREATE PROCEDURE sp_api_registrar_importacion(
  p_grupo VARCHAR, p_id_usuario INT, p_ip VARCHAR, p_tiempo_ms INT, p_detalle VARCHAR, p_filas JSONB,
  OUT id_bitacora BIGINT)
LANGUAGE plpgsql AS $$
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
END $$;

-- ---------------------------------------------------------------------------
-- 6. Solo la aplicación puede ejecutarlas. Supabase publica las funciones de
--    "public" en su API REST para anon y authenticated: aquí se les quita.
-- ---------------------------------------------------------------------------
DO $$
DECLARE r RECORD; rol TEXT;
BEGIN
  FOR r IN SELECT p.oid::regprocedure::text AS firma
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND (p.proname ~ '^(fn|sp)_(api|importacion|importar)_' OR p.proname = 'fn_configuracion_valor')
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
SELECT parte, CASE WHEN ok THEN 'OK' ELSE 'REVISAR' END AS resultado, detalle
  FROM (
    SELECT 1 AS n, 'Procedimientos de tickets' AS parte, COUNT(*) = 4 AS ok, COUNT(*) || ' de 4' AS detalle
      FROM pg_proc WHERE pronamespace = 'public'::regnamespace AND prokind = 'p'
       AND proname IN ('sp_crear_ticket', 'sp_resolver_aprobacion_ticket', 'sp_cambiar_estado_ticket', 'sp_evaluar_csat_ticket')
    UNION ALL
    SELECT 2, 'Importación de clientes', to_regclass('public.api_importacion_usuario') IS NOT NULL, 'tabla api_importacion_usuario'
    UNION ALL
    SELECT 3, 'Regla de formato del RUC', COUNT(*) = 1, 'ck_proveedor_ti_ruc_formato'
      FROM pg_constraint WHERE conname = 'ck_proveedor_ti_ruc_formato'
    UNION ALL
    SELECT 4, 'RUC de proveedores', COUNT(*) FILTER (WHERE ruc IS NULL) = 0,
           COUNT(ruc) || ' de ' || COUNT(*) || ' proveedores activos con RUC'
      FROM proveedor_ti WHERE estado_registro = true
    UNION ALL
    SELECT 5, 'Nombres en español (Integraciones)',
           to_regclass('public.api_bitacora') IS NOT NULL AND to_regclass('public.api_log_auditoria') IS NULL, 'tabla api_bitacora'
    UNION ALL
    SELECT 6, 'Rutinas de Integraciones',
           COUNT(*) FILTER (WHERE prokind = 'f') = 14 AND COUNT(*) FILTER (WHERE prokind = 'p') = 9,
           COUNT(*) FILTER (WHERE prokind = 'f') || ' funciones y ' || COUNT(*) FILTER (WHERE prokind = 'p') || ' procedimientos'
      FROM pg_proc WHERE pronamespace = 'public'::regnamespace
       AND (proname ~ '^(fn|sp)_(api|importacion|importar)_' OR proname = 'fn_configuracion_valor')
  ) x
 ORDER BY n;
