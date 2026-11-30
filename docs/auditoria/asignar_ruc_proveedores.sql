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

BEGIN;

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
END $$;

COMMIT;

-- Comprobación: deben salir las 5 filas con su RUC.
SELECT id_proveedor, codigo_proveedor, razon_social, ruc, (ruc IS NOT NULL) AS habilitado_sunat
  FROM proveedor_ti
 ORDER BY id_proveedor;
