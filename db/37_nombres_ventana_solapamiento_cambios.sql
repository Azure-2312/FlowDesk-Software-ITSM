-- ============================================================================
-- 37 · NOMBRES CORRECTOS EN LA COMPROBACIÓN DE SOLAPAMIENTO DE CAMBIOS
-- ----------------------------------------------------------------------------
-- fn_cambio_obtener_cambio_crear busca si el CI afectado ya tiene un cambio
-- activo (estados 3, 4 y 5) cuya ventana se cruza con la del RFC nuevo.
--
-- Sus parámetros tenían los nombres al revés: p_ventana_inicio recibía el FIN
-- de la ventana nueva y p_ventana_fin su INICIO, porque la aplicación los
-- pasaba invertidos. Ambos errores se anulaban y la comprobación era correcta,
-- pero los nombres no decían lo que contenían.
--
-- Ahora cada parámetro recibe lo que dice su nombre y la condición se escribe
-- con ellos. La comprobación es exactamente la misma de antes:
--     ventana existente.inicio < ventana nueva.fin
--     AND ventana existente.fin > ventana nueva.inicio
-- No cambia la lógica, ni las tablas, ni los datos.
--
-- PostgreSQL no permite renombrar parámetros con CREATE OR REPLACE: la función
-- se borra y se vuelve a crear, y se le quitan otra vez los permisos a anon y
-- authenticated, como en 23.
--
-- Va junto con el código que llama a la función con el orden
-- (id_ci_afectado, ventana_inicio, ventana_fin): ejecutar justo después de
-- publicarlo. Requiere 23. Idempotente, en una transacción.
-- ============================================================================
BEGIN;

DROP FUNCTION IF EXISTS fn_cambio_obtener_cambio_crear(INT, TIMESTAMPTZ, TIMESTAMPTZ);

CREATE FUNCTION fn_cambio_obtener_cambio_crear(p_id_ci_afectado INT, p_ventana_inicio TIMESTAMPTZ, p_ventana_fin TIMESTAMPTZ)
RETURNS TABLE (id_cambio INT, codigo_cambio VARCHAR, titulo VARCHAR)
LANGUAGE sql STABLE AS $$
  SELECT c.id_cambio, c.codigo_cambio, c.titulo
  FROM cambio c
  WHERE c.estado_registro = true
    AND c.id_ci_afectado = p_id_ci_afectado
    AND c.id_estado IN (3, 4, 5)
    AND c.ventana_inicio < p_ventana_fin
    AND c.ventana_fin > p_ventana_inicio
  LIMIT 1;
$$;

-- Solo la aplicación puede ejecutarla.
DO $$
DECLARE rol TEXT;
BEGIN
  REVOKE EXECUTE ON FUNCTION fn_cambio_obtener_cambio_crear(INT, TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC;
  FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION fn_cambio_obtener_cambio_crear(INT, TIMESTAMPTZ, TIMESTAMPTZ) FROM %I', rol);
    END IF;
  END LOOP;
END $$;

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace
                          AND p.proname = 'fn_cambio_obtener_cambio_crear'
                          AND p.proargnames = ARRAY['p_id_ci_afectado', 'p_ventana_inicio', 'p_ventana_fin', 'id_cambio', 'codigo_cambio', 'titulo']
                          AND p.prosrc LIKE '%c.ventana_inicio < p_ventana_fin%'
                          AND p.prosrc LIKE '%c.ventana_fin > p_ventana_inicio%')
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
