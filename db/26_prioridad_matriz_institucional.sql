-- ============================================================================
-- 26 · PRIORIDAD DE TICKETS SEGÚN LA MATRIZ INSTITUCIONAL
-- ----------------------------------------------------------------------------
-- sp_crear_ticket calculaba la prioridad con la matriz ITIL fija y no con la
-- que el administrador configura en Servicios → Configuración SLA → Matriz
-- (tabla matriz_prioridad_institucional). Ahora fn_calcular_prioridad_itil
-- usa primero la celda configurada y solo si no existe aplica la matriz fija.
--
-- Además borra 2 rutinas que el código dejó de llamar al quitar ese cálculo
-- duplicado: fn_ticket_prioridad_por_codigo y fn_ticket_servicio_primer_paso
-- (sp_crear_ticket ya resuelve el SLA y el primer paso del flujo).
--
-- No toca tablas ni datos. Requiere 25. Idempotente, en una transacción.
-- Se puede ejecutar antes o después de publicar el código.
-- ============================================================================
BEGIN;

CREATE OR REPLACE FUNCTION fn_calcular_prioridad_itil(p_impacto INT, p_urgencia INT)
RETURNS VARCHAR(10)
LANGUAGE plpgsql STABLE AS $$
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
$$;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT p.oid::regprocedure AS firma
             FROM pg_proc p
            WHERE p.pronamespace = 'public'::regnamespace
              AND p.proname = ANY (ARRAY['fn_ticket_prioridad_por_codigo', 'fn_ticket_servicio_primer_paso'])
  LOOP
    EXECUTE format('DROP FUNCTION IF EXISTS %s', r.firma);
  END LOOP;
END $$;

COMMIT;

-- Comprobación: debe decir OK (la función usa la matriz y las 2 rutinas ya no existen).
SELECT CASE WHEN position('fn_ticket_prioridad_por_matriz' IN pg_get_functiondef('fn_calcular_prioridad_itil(int,int)'::regprocedure)) > 0
             AND NOT EXISTS (SELECT 1 FROM pg_proc p
                              WHERE p.pronamespace = 'public'::regnamespace
                                AND p.proname IN ('fn_ticket_prioridad_por_codigo', 'fn_ticket_servicio_primer_paso'))
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
