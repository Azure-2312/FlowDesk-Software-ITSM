-- ============================================================================
-- 30 · CONSULTAS SIN ASTERISCO
-- ----------------------------------------------------------------------------
-- Las rutinas piden por su nombre solo las columnas que devuelven o usan, en
-- vez de SELECT * o alias.*:
--   - 29 funciones que devuelven filas de una tabla (RETURNS SETOF tabla).
--     Su lista de columnas se arma con el catálogo de esta base (pg_attribute),
--     en el orden de la tabla, para que coincida siempre con su tipo de fila.
--   - fn_ticket_obtener, fn_departamento_empresa_listar y fn_ausencia_listar:
--     las columnas de su RETURNS TABLE.
--   - sp_cambiar_estado_ticket: lee del ticket solo las 12 columnas que usa
--     (antes cargaba la fila entera en un %ROWTYPE).
-- COUNT(*) se deja: no lee columnas, cuenta filas.
--
-- Idempotente, en una transacción. Ninguna rutina cambia lo que devuelve.
-- ============================================================================
BEGIN;

-- 1. Funciones que devuelven filas de una tabla ----------------------------------
DO $$
DECLARE
  r RECORD;
  v_columnas TEXT;
BEGIN
  FOR r IN SELECT x.firma, x.tabla, x.alias, x.cuerpo FROM (VALUES
    ($c$fn_activo_obtener_activo_actualizar(p_id_activo INT)$c$,
     'activo', '',
     $c$SELECT {columnas} FROM activo WHERE id_activo = p_id_activo;$c$),
    ($c$fn_ausencia_fila(p_id_ausencia INT)$c$,
     'tecnico_ausencias', 'a',
     $c$SELECT {columnas} FROM tecnico_ausencias a WHERE a.id_ausencia = p_id_ausencia AND COALESCE(a.estado_registro, true) = true;$c$),
    ($c$fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear(p_id_elemento INT)$c$,
     'cambio_catalogo_elemento', '',
     $c$SELECT {columnas} FROM cambio_catalogo_elemento WHERE id_elemento = p_id_elemento;$c$),
    ($c$fn_cambio_modelo_estandar_obtener_cambio_crear(p_id_modelo INT)$c$,
     'cambio_modelo_estandar', '',
     $c$SELECT {columnas} FROM cambio_modelo_estandar WHERE id_modelo = p_id_modelo;$c$),
    ($c$fn_campo_personalizado_obtener_campo_personalizado(p_id_campo INT)$c$,
     'campo_personalizado', '',
     $c$SELECT {columnas} FROM campo_personalizado WHERE id_campo = p_id_campo;$c$),
    ($c$fn_categoria_fila(p_id_categoria INT)$c$,
     'categoria_ticket', 'c',
     $c$SELECT {columnas} FROM categoria_ticket c WHERE c.id_categoria = p_id_categoria;$c$),
    ($c$fn_departamento_empresa_fila(p_id INT)$c$,
     'departamento_empresa', 'd',
     $c$SELECT {columnas} FROM departamento_empresa d WHERE d.id_departamento_empresa = p_id;$c$),
    ($c$fn_departamento_ti_fila(p_id_departamento INT)$c$,
     'departamento_ti', 'd',
     $c$SELECT {columnas} FROM departamento_ti d WHERE d.id_departamento = p_id_departamento;$c$),
    ($c$fn_elemento_configuracion_obtener_ci_actualizar(p_id_ci INT)$c$,
     'elemento_configuracion', '',
     $c$SELECT {columnas} FROM elemento_configuracion WHERE id_ci = p_id_ci;$c$),
    ($c$fn_matriz_celdas(p_entidad VARCHAR)$c$,
     'matriz_prioridad_institucional', 'm',
     $c$SELECT {columnas} FROM matriz_prioridad_institucional m WHERE m.entidad = p_entidad ORDER BY m.nivel_impacto DESC, m.nivel_urgencia DESC;$c$),
    ($c$fn_problema_categoria_obtener(p_id_categoria INT)$c$,
     'problema_categoria', '',
     $c$SELECT {columnas} FROM problema_categoria WHERE id_categoria = p_id_categoria;$c$),
    ($c$fn_problema_causa_raiz_categoria_obtener(p_id_causa_categoria INT)$c$,
     'problema_causa_raiz_categoria', '',
     $c$SELECT {columnas} FROM problema_causa_raiz_categoria WHERE id_causa_categoria = p_id_causa_categoria;$c$),
    ($c$fn_problema_codigo_cierre_obtener(p_id_codigo_cierre INT)$c$,
     'problema_codigo_cierre', '',
     $c$SELECT {columnas} FROM problema_codigo_cierre WHERE id_codigo_cierre = p_id_codigo_cierre;$c$),
    ($c$fn_problema_origen_obtener(p_id_origen INT)$c$,
     'problema_origen', '',
     $c$SELECT {columnas} FROM problema_origen WHERE id_origen = p_id_origen;$c$),
    ($c$fn_recordatorio_listar(p_id_usuario INT)$c$,
     'tecnico_recordatorios', 'r',
     $c$SELECT {columnas} FROM tecnico_recordatorios r WHERE r.id_usuario = p_id_usuario ORDER BY r.fecha_hora ASC;$c$),
    ($c$fn_servicio_fila(p_id_servicio INT)$c$,
     'servicio_catalogo', 's',
     $c$SELECT {columnas} FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio;$c$),
    ($c$fn_tecnico_fila(p_id_usuario INT)$c$,
     'tecnico_detalle', 'td',
     $c$SELECT {columnas} FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true;$c$),
    ($c$fn_ticket_catalogo_categorias()$c$,
     'categoria_ticket', 'x',
     $c$SELECT {columnas} FROM categoria_ticket x WHERE x.estado_registro = true ORDER BY x.id_categoria;$c$),
    ($c$fn_ticket_catalogo_departamentos(p_id_supervisor INT)$c$,
     'departamento_ti', 'd',
     $c$SELECT {columnas} FROM departamento_ti d WHERE d.estado_registro = true AND d.id_supervisor = p_id_supervisor ORDER BY d.id_departamento;$c$),
    ($c$fn_ticket_catalogo_estados()$c$,
     'estado_ticket', 'x',
     $c$SELECT {columnas} FROM estado_ticket x WHERE x.estado_registro = true ORDER BY x.orden;$c$),
    ($c$fn_ticket_catalogo_impactos()$c$,
     'impacto_ticket', 'x',
     $c$SELECT {columnas} FROM impacto_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$c$),
    ($c$fn_ticket_catalogo_motivos_espera()$c$,
     'motivo_espera_ticket', 'x',
     $c$SELECT {columnas} FROM motivo_espera_ticket x WHERE x.estado_registro = true ORDER BY x.id_motivo_espera;$c$),
    ($c$fn_ticket_catalogo_prioridades()$c$,
     'prioridad_ticket', 'x',
     $c$SELECT {columnas} FROM prioridad_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$c$),
    ($c$fn_ticket_catalogo_servicios()$c$,
     'servicio_catalogo', 's',
     $c$SELECT {columnas} FROM servicio_catalogo s LEFT JOIN categoria_ticket c ON c.id_categoria = s.id_categoria WHERE s.estado_registro = true AND (s.id_categoria IS NULL OR c.estado_registro = true) ORDER BY s.codigo_servicio;$c$),
    ($c$fn_ticket_catalogo_tipos()$c$,
     'tipo_ticket', 'x',
     $c$SELECT {columnas} FROM tipo_ticket x WHERE x.estado_registro = true ORDER BY x.id_tipo_ticket;$c$),
    ($c$fn_ticket_catalogo_urgencias()$c$,
     'urgencia_ticket', 'x',
     $c$SELECT {columnas} FROM urgencia_ticket x WHERE x.estado_registro = true ORDER BY x.nivel;$c$),
    ($c$fn_ticket_comentario(p_id_comentario INT)$c$,
     'comentario_ticket', 'c',
     $c$SELECT {columnas} FROM comentario_ticket c WHERE c.id_comentario = p_id_comentario;$c$),
    ($c$fn_ticket_servicio_activo(p_id_servicio INT)$c$,
     'servicio_catalogo', 's',
     $c$SELECT {columnas} FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;$c$),
    ($c$fn_tipo_activo_catalogo_listar()$c$,
     'tipo_activo_catalogo', '',
     $c$SELECT {columnas} FROM tipo_activo_catalogo WHERE estado_registro = true ORDER BY clase ASC, nombre ASC;$c$)
  ) AS x(firma, tabla, alias, cuerpo)
  LOOP
    SELECT string_agg(CASE WHEN r.alias = '' THEN quote_ident(a.attname) ELSE r.alias || '.' || quote_ident(a.attname) END,
                      ', ' ORDER BY a.attnum)
      INTO v_columnas
      FROM pg_attribute a
     WHERE a.attrelid = ('public.' || r.tabla)::regclass AND a.attnum > 0 AND NOT a.attisdropped;

    EXECUTE format('CREATE OR REPLACE FUNCTION %s RETURNS SETOF %I LANGUAGE sql STABLE AS %L',
                   r.firma, r.tabla, replace(r.cuerpo, '{columnas}', v_columnas));
  END LOOP;
END $$;

-- 2. Rutinas con su lista de columnas escrita ------------------------------------
CREATE OR REPLACE FUNCTION fn_ticket_obtener(p_id_ticket INT, p_solo_activo BOOLEAN)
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
$$;

CREATE OR REPLACE FUNCTION fn_departamento_empresa_listar()
RETURNS TABLE (id_departamento_empresa integer, codigo character varying, nombre character varying, descripcion text,
               estado_registro boolean, fecha_creacion timestamp with time zone, colaboradores integer)
LANGUAGE sql STABLE AS $$
  SELECT d.id_departamento_empresa, d.codigo, d.nombre, d.descripcion, d.estado_registro,
         d.fecha_creacion,
         COUNT(u.id_usuario)::int AS colaboradores
    FROM departamento_empresa d
    LEFT JOIN usuario u ON u.id_departamento_empresa = d.id_departamento_empresa AND u.estado_registro = true
   GROUP BY d.id_departamento_empresa ORDER BY d.nombre;
$$;

CREATE OR REPLACE FUNCTION fn_ausencia_listar(p_id_supervisor INT)
RETURNS TABLE (id_ausencia integer, id_usuario_tecnico integer, fecha_desde timestamp with time zone, fecha_hasta timestamp with time zone,
               motivo character varying, registrado_por integer, fecha_registro timestamp with time zone, estado_registro boolean,
               id_usuario_reemplazo integer, tecnico_nombre text, reemplazo_nombre text)
LANGUAGE sql STABLE AS $$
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
$$;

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
$$ LANGUAGE plpgsql;

COMMIT;

-- Comprobación: debe decir OK. Si no, nombra las rutinas que aún tienen * de columnas.
SELECT COALESCE(string_agg(p.proname, ', ' ORDER BY p.proname), 'OK') AS resultado
  FROM pg_proc p
 WHERE p.pronamespace = 'public'::regnamespace
   AND p.prokind IN ('f', 'p')
   AND regexp_replace(regexp_replace(p.prosrc, '--[^\n]*', '', 'g'), 'count\s*\(\s*\*\s*\)', '', 'gi')
       ~* '(select\s+(distinct\s+)?\*|[a-z0-9_]\.\*|returning\s+\*|exists\s*\(\s*select\s+\*)';
