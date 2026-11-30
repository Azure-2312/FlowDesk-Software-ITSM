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

BEGIN;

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

COMMIT;
