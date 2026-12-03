-- ============================================================================
-- 34 · QUIÉN PUEDE REGISTRAR TICKETS A NOMBRE DE OTRA PERSONA
-- ----------------------------------------------------------------------------
-- El campo "en_nombre_de_otro" del formulario del solicitante se muestra (y el
-- servidor lo acepta) si el nivel de prioridad del usuario es igual o mejor que
-- su prioridad_minima: 1 VIP, 2 Ejecutiva, 3 Preferente, 4 Operativa, 5 Estándar.
--
-- Regla: de Operativa a VIP (niveles 1 a 4) sí; Estándar (5) no.
-- Incidentes ya estaba en 4; solicitudes estaba en 3 y pasa a 4.
-- El personal de soporte puede hacerlo siempre, sin importar este ajuste.
--
-- Solo toca ese campo dentro de configuracion_sistema.valor. Idempotente.
-- ============================================================================
BEGIN;

UPDATE configuracion_sistema s
   SET valor = (
         SELECT jsonb_object_agg(
                  k,
                  CASE WHEN k IN ('incidente', 'solicitud') AND jsonb_typeof(v) = 'array' THEN
                         (SELECT jsonb_agg(CASE WHEN c->>'id' = 'en_nombre_de_otro'
                                                THEN c || '{"prioridad_minima": 4}'::jsonb
                                                ELSE c END
                                           ORDER BY i)
                            FROM jsonb_array_elements(v) WITH ORDINALITY AS e(c, i))
                       ELSE v END)
           FROM jsonb_each(s.valor) AS t(k, v))
 WHERE s.clave = 'formularios_solicitante_config'
   AND EXISTS (SELECT 1
                 FROM jsonb_array_elements(s.valor->'solicitud') c
                WHERE c->>'id' = 'en_nombre_de_otro'
                  AND (c->>'prioridad_minima')::int <> 4
               UNION ALL
               SELECT 1
                 FROM jsonb_array_elements(s.valor->'incidente') c
                WHERE c->>'id' = 'en_nombre_de_otro'
                  AND (c->>'prioridad_minima')::int <> 4);

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN (SELECT count(1)
                    FROM configuracion_sistema s,
                         LATERAL (VALUES ('incidente'), ('solicitud')) AS x(k),
                         jsonb_array_elements(s.valor->x.k) c
                   WHERE s.clave = 'formularios_solicitante_config'
                     AND c->>'id' = 'en_nombre_de_otro'
                     AND (c->>'prioridad_minima')::int = 4) = 2
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
