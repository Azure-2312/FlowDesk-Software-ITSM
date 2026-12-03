-- ============================================================================
-- 36 · DATOS PARA LAS TABLAS VACÍAS, DERIVADOS DE LO QUE YA EXISTE
-- ----------------------------------------------------------------------------
-- Cada registro sale de datos que ya están en la base:
--   - tecnico_ausencias: 26 vacaciones pasadas de dos semanas, solo en semanas en
--     que el técnico no tuvo ningún ticket asignado, comentario ni resolución. El
--     reemplazo es un técnico del mismo departamento que sí trabajó esas semanas,
--     y nunca hay dos ausentes a la vez en un departamento. Las registra el
--     supervisor del departamento dos semanas antes.
--   - software_autorizado: el software de las 6 licencias (requiere licencia),
--     aprobado una semana antes de su primera asignación, y el software libre
--     que corre en la CMDB (Ubuntu Server 24.04 y PostgreSQL 16).
--   - renovacion_contrato: la renovación del contrato que está POR_VENCER, por
--     su mismo monto.
--   - campana_inventario y campana_inventario_elemento: la verificación del
--     centro de datos (servidores y equipos de red en operación, cerrada) y el
--     inventario anual de equipos de usuario (abierto; ya verificados los de
--     Finanzas, Recursos Humanos y Contabilidad).
--   - cmdb_linea_base: la línea base inicial de cada CI al crearse la CMDB y la
--     previa a la RFC con ventana posterior a esa carga, con la foto real del CI
--     y sus relaciones.
--   - informe_auditoria: el informe de cambios de octubre (las dos RFC fallidas)
--     y el de activos y licencias de noviembre, con cifras calculadas aquí.
--   - auditoria_sistema: el ROLLBACK de las RFC en estado Fallido, con el texto
--     que registra la aplicación (RFC <código>: <motivo>).
--   - tecnico_recordatorios: el seguimiento de cada ticket abierto asignado a
--     un técnico (Asignado, En proceso o En espera).
--
-- Gestor de Activos que aprueba, solicita y verifica: usuarios 58, 59 y 60.
-- Auditora: usuaria 64.
-- Idempotente (cada bloque inserta solo lo que falta), en una transacción.
-- ============================================================================
BEGIN;

-- 1. Ausencias de técnicos ----------------------------------------------------------
INSERT INTO tecnico_ausencias (id_usuario_tecnico, id_usuario_reemplazo, fecha_desde, fecha_hasta, motivo, registrado_por, fecha_registro, estado_registro)
SELECT v.tecnico, v.reemplazo, v.desde::timestamptz, v.hasta::timestamptz, 'Vacaciones', v.registra, v.registro::timestamptz, true
  FROM (VALUES
  (42, 78, '2026-06-22 08:00-05', '2026-07-03 18:00-05', 1, '2026-06-08 10:00-05'),
  (47, 75, '2026-07-06 08:00-05', '2026-07-17 18:00-05', 1, '2026-06-22 10:00-05'),
  (49, 84, '2026-07-20 08:00-05', '2026-07-31 18:00-05', 1, '2026-07-06 10:00-05'),
  (75, 42, '2026-06-08 08:00-05', '2026-06-19 18:00-05', 1, '2026-05-25 10:00-05'),
  (76, 42, '2026-09-21 08:00-05', '2026-10-02 18:00-05', 1, '2026-09-07 10:00-05'),
  (77, 82, '2026-08-03 08:00-05', '2026-08-14 18:00-05', 1, '2026-07-20 10:00-05'),
  (78, 77, '2026-10-05 08:00-05', '2026-10-16 18:00-05', 1, '2026-09-21 10:00-05'),
  (79, 78, '2026-09-07 08:00-05', '2026-09-18 18:00-05', 1, '2026-08-24 10:00-05'),
  (80, 76, '2026-08-17 08:00-05', '2026-08-28 18:00-05', 1, '2026-08-03 10:00-05'),
  (82, 42, '2026-10-19 08:00-05', '2026-10-30 18:00-05', 1, '2026-10-05 10:00-05'),
  (84, 76, '2026-11-02 08:00-05', '2026-11-13 18:00-05', 1, '2026-10-19 10:00-05'),
  (43, 90, '2026-07-06 08:00-05', '2026-07-17 18:00-05', 1, '2026-06-22 10:00-05'),
  (89, 93, '2026-06-08 08:00-05', '2026-06-19 18:00-05', 1, '2026-05-25 10:00-05'),
  (93, 91, '2026-08-03 08:00-05', '2026-08-14 18:00-05', 1, '2026-07-20 10:00-05'),
  (44, 96, '2026-07-06 08:00-05', '2026-07-17 18:00-05', 1, '2026-06-22 10:00-05'),
  (50, 96, '2026-06-15 08:00-05', '2026-06-26 18:00-05', 1, '2026-06-01 10:00-05'),
  (94, 50, '2026-08-10 08:00-05', '2026-08-21 18:00-05', 1, '2026-07-27 10:00-05'),
  (95, 44, '2026-06-01 08:00-05', '2026-06-12 18:00-05', 1, '2026-05-18 10:00-05'),
  (45, 101, '2026-06-08 08:00-05', '2026-06-19 18:00-05', 1, '2026-05-25 10:00-05'),
  (100, 102, '2026-07-06 08:00-05', '2026-07-17 18:00-05', 1, '2026-06-22 10:00-05'),
  (101, 48, '2026-06-22 08:00-05', '2026-07-03 18:00-05', 1, '2026-06-08 10:00-05'),
  (102, 99, '2026-08-24 08:00-05', '2026-09-04 18:00-05', 1, '2026-08-10 10:00-05'),
  (46, 105, '2026-08-31 08:00-05', '2026-09-11 18:00-05', 1, '2026-08-17 10:00-05'),
  (104, 105, '2026-10-05 08:00-05', '2026-10-16 18:00-05', 1, '2026-09-21 10:00-05'),
  (105, 104, '2026-08-03 08:00-05', '2026-08-14 18:00-05', 1, '2026-07-20 10:00-05'),
  (106, 105, '2026-06-22 08:00-05', '2026-07-03 18:00-05', 1, '2026-06-08 10:00-05')
  ) AS v(tecnico, reemplazo, desde, hasta, registra, registro)
 WHERE NOT EXISTS (SELECT 1 FROM tecnico_ausencias a
                    WHERE a.id_usuario_tecnico = v.tecnico AND a.fecha_desde = v.desde::timestamptz);

-- 2. Software autorizado -------------------------------------------------------------
INSERT INTO software_autorizado (nombre, fabricante, version, categoria, licencia_requerida, estado, id_usuario_aprueba, fecha_aprobacion, usuario_creacion, fecha_creacion)
SELECT l.nombre_software, l.fabricante, NULL,
       CASE WHEN l.nombre_software ILIKE 'Windows Server%' THEN 'Sistema operativo de servidor'
            WHEN l.nombre_software ILIKE 'Windows%'        THEN 'Sistema operativo'
            WHEN l.nombre_software ILIKE 'SQL Server%'     THEN 'Base de datos'
            WHEN l.nombre_software ILIKE 'ESET%'           THEN 'Seguridad'
            ELSE 'Ofimática' END,
       true, 'AUTORIZADO', 58, p.fecha, 58, p.fecha
  FROM licencia_software l
  CROSS JOIN LATERAL (SELECT (min(a.fecha_asignacion) - 7) + time '10:00' AS fecha
                        FROM licencia_asignacion a WHERE a.id_licencia = l.id_licencia) p
 WHERE l.estado_registro = true
   AND NOT EXISTS (SELECT 1 FROM software_autorizado s WHERE lower(s.nombre) = lower(l.nombre_software));

INSERT INTO software_autorizado (nombre, fabricante, version, categoria, licencia_requerida, estado, id_usuario_aprueba, fecha_aprobacion, usuario_creacion, fecha_creacion)
SELECT v.nombre, v.fabricante, v.version, v.categoria, false, 'AUTORIZADO', 58, c.fecha, 58, c.fecha
  FROM (VALUES ('Ubuntu Server', 'Canonical', '24.04', 'Sistema operativo de servidor', 'Ubuntu Server 24.04'),
               ('PostgreSQL', 'PostgreSQL Global Development Group', '16', 'Base de datos', 'PostgreSQL 16')
       ) AS v(nombre, fabricante, version, categoria, en_cmdb)
  CROSS JOIN LATERAL (SELECT min(ci.fecha_creacion) AS fecha FROM elemento_configuracion ci
                       WHERE ci.version_software = v.en_cmdb AND ci.estado_registro = true) c
 WHERE c.fecha IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM software_autorizado s WHERE lower(s.nombre) = lower(v.nombre));

-- 3. Renovación del contrato por vencer ---------------------------------------------
INSERT INTO renovacion_contrato (id_contrato, fecha_solicitud, monto_propuesto, estado, id_usuario_solicita, comentario)
SELECT c.id_contrato, '2026-12-01 09:30-05', c.monto, 'SOLICITADA', 58,
       format('El contrato %s vence el %s. Cubre %s: %s licencias adquiridas y %s en uso. Se propone renovar por el mismo monto.',
              c.codigo, to_char(c.fecha_fin, 'DD/MM/YYYY'), l.nombre_software, l.cantidad_adquirida, l.cantidad_en_uso)
  FROM contrato_ti c
  JOIN licencia_software l ON l.fecha_vencimiento = c.fecha_fin AND l.costo_anual = c.monto
 WHERE c.estado = 'POR_VENCER' AND c.estado_registro = true
   AND NOT EXISTS (SELECT 1 FROM renovacion_contrato r WHERE r.id_contrato = c.id_contrato AND r.estado_registro = true);

-- 4. Campañas de inventario ----------------------------------------------------------
INSERT INTO campana_inventario (codigo, nombre, descripcion, alcance, fecha_inicio, fecha_fin, estado, id_responsable, usuario_creacion, fecha_creacion)
VALUES
  ('CAMP-2026-001', 'Verificación de infraestructura del centro de datos',
   'Verificación física de servidores y equipos de red en operación tras la carga de la CMDB.',
   'Servidores y equipos de red en operación', '2026-11-30', '2026-12-01', 'CERRADA', 58, 58, '2026-11-28 09:00-05'),
  ('CAMP-2026-002', 'Inventario anual de equipos de usuario 2026',
   'Verificación de laptops, estaciones de trabajo e impresoras con su custodio, por área.',
   'Laptops, estaciones de trabajo e impresoras en uso', '2026-12-02', '2026-12-18', 'ABIERTA', 58, 58, '2026-12-01 16:00-05')
ON CONFLICT (codigo) DO NOTHING;

-- Centro de datos: todo verificado el 30/11 y el 01/12
INSERT INTO campana_inventario_elemento (id_campana, id_activo, estado_verificacion, id_usuario_verifica, fecha_verificacion)
SELECT c.id_campana, a.id_activo, 'VERIFICADO',
       CASE WHEN a.tipo_activo = 'SERVIDOR' THEN 59 ELSE 60 END,
       CASE WHEN a.tipo_activo = 'SERVIDOR' THEN timestamptz '2026-11-30 10:00-05' ELSE timestamptz '2026-12-01 10:00-05' END
         + (row_number() OVER (PARTITION BY a.tipo_activo ORDER BY a.codigo_patrimonial) * interval '15 minutes')
  FROM campana_inventario c
  JOIN activo a ON a.tipo_activo IN ('SERVIDOR', 'SWITCH') AND a.estado_activo = 'EN_OPERACION' AND a.estado_registro = true
 WHERE c.codigo = 'CAMP-2026-001'
   AND NOT EXISTS (SELECT 1 FROM campana_inventario_elemento e WHERE e.id_campana = c.id_campana AND e.id_activo = a.id_activo);

-- Equipos de usuario: Finanzas verificado el 02/12; Recursos Humanos y Contabilidad el 03/12
INSERT INTO campana_inventario_elemento (id_campana, id_activo, estado_verificacion, id_usuario_verifica, fecha_verificacion, observacion)
SELECT c.id_campana, a.id_activo,
       CASE WHEN de.nombre IN ('Finanzas', 'Recursos Humanos', 'Contabilidad') AND a.estado_activo = 'EN_OPERACION' THEN 'VERIFICADO' ELSE 'PENDIENTE' END,
       CASE WHEN de.nombre IN ('Finanzas', 'Recursos Humanos', 'Contabilidad') AND a.estado_activo = 'EN_OPERACION'
            THEN CASE de.nombre WHEN 'Recursos Humanos' THEN 60 ELSE 59 END END,
       CASE WHEN a.estado_activo <> 'EN_OPERACION' THEN NULL
            WHEN de.nombre = 'Finanzas' THEN timestamptz '2026-12-02 09:00-05'
            WHEN de.nombre IN ('Recursos Humanos', 'Contabilidad') THEN timestamptz '2026-12-03 09:00-05'
            END + (row_number() OVER (PARTITION BY de.nombre ORDER BY a.codigo_patrimonial) * interval '10 minutes'),
       CASE WHEN a.estado_activo = 'MANTENIMIENTO' THEN 'En mantenimiento; se verifica a su retorno.' END
  FROM campana_inventario c
  JOIN activo a ON a.tipo_activo IN ('LAPTOP', 'DESKTOP', 'IMPRESORA') AND a.estado_activo IN ('EN_OPERACION', 'MANTENIMIENTO') AND a.estado_registro = true
  LEFT JOIN usuario u ON u.id_usuario = a.id_usuario_custodio
  LEFT JOIN departamento_empresa de ON de.id_departamento_empresa = u.id_departamento_empresa
 WHERE c.codigo = 'CAMP-2026-002'
   AND NOT EXISTS (SELECT 1 FROM campana_inventario_elemento e WHERE e.id_campana = c.id_campana AND e.id_activo = a.id_activo);

-- 5. Líneas base de la CMDB ----------------------------------------------------------
INSERT INTO cmdb_linea_base (nombre, descripcion, id_ci, instantanea, total_elementos, id_usuario_creacion, fecha_creacion)
SELECT 'Línea base inicial de ' || ci.codigo_ci,
       'Configuración del CI y sus relaciones al cargarse la CMDB.',
       ci.id_ci,
       jsonb_build_object('ci', to_jsonb(ci) - 'motivo_inactivacion' - 'fecha_inactivacion' - 'usuario_inactivacion',
                          'relaciones', COALESCE(r.lista, '[]'::jsonb)),
       1 + COALESCE(r.total, 0), ci.usuario_creacion, ci.fecha_creacion + interval '1 hour'
  FROM elemento_configuracion ci
  LEFT JOIN LATERAL (SELECT count(*)::int AS total,
                            jsonb_agg(jsonb_build_object('id_ci_padre', x.id_ci_padre, 'id_ci_hijo', x.id_ci_hijo, 'tipo_relacion', x.tipo_relacion)
                                      ORDER BY x.id_ci_padre, x.id_ci_hijo) AS lista
                       FROM ci_relacion x WHERE x.id_ci_padre = ci.id_ci OR x.id_ci_hijo = ci.id_ci) r ON true
 WHERE ci.estado_registro = true
   AND NOT EXISTS (SELECT 1 FROM cmdb_linea_base b WHERE b.id_ci = ci.id_ci AND b.nombre = 'Línea base inicial de ' || ci.codigo_ci);

INSERT INTO cmdb_linea_base (nombre, descripcion, id_ci, instantanea, total_elementos, id_usuario_creacion, fecha_creacion)
SELECT 'Línea base previa a ' || c.codigo_cambio,
       'Configuración del CI antes de la ventana de la RFC: ' || c.titulo,
       ci.id_ci,
       jsonb_build_object('ci', to_jsonb(ci) - 'motivo_inactivacion' - 'fecha_inactivacion' - 'usuario_inactivacion',
                          'relaciones', COALESCE(r.lista, '[]'::jsonb), 'rfc', c.codigo_cambio),
       1 + COALESCE(r.total, 0), c.id_usuario_responsable, c.ventana_inicio - interval '2 hours'
  FROM cambio c
  JOIN elemento_configuracion ci ON ci.id_ci = c.id_ci_afectado
  LEFT JOIN LATERAL (SELECT count(*)::int AS total,
                            jsonb_agg(jsonb_build_object('id_ci_padre', x.id_ci_padre, 'id_ci_hijo', x.id_ci_hijo, 'tipo_relacion', x.tipo_relacion)
                                      ORDER BY x.id_ci_padre, x.id_ci_hijo) AS lista
                       FROM ci_relacion x WHERE x.id_ci_padre = ci.id_ci OR x.id_ci_hijo = ci.id_ci) r ON true
 WHERE c.estado_registro = true AND c.id_usuario_responsable IS NOT NULL
   AND c.ventana_inicio > ci.fecha_creacion AND c.ventana_inicio - interval '2 hours' < now()
   AND NOT EXISTS (SELECT 1 FROM cmdb_linea_base b WHERE b.nombre = 'Línea base previa a ' || c.codigo_cambio);

-- 6. Informes de auditoría -----------------------------------------------------------
INSERT INTO informe_auditoria (codigo_informe, titulo, periodo, hallazgos, recomendaciones, estado, id_auditor, fecha_creacion, fecha_cierre)
SELECT 'INF-AUD-2026-10', 'Revisión de la gestión de cambios', 'Octubre 2026',
       (SELECT format('Se revisaron %s RFC con ventana en octubre. %s terminaron en estado Fallido con reversión: %s. En conjunto indujeron %s incidentes.',
                      count(*), count(*) FILTER (WHERE id_estado = 7),
                      string_agg(CASE WHEN id_estado = 7 THEN codigo_cambio || ' (' || incidentes_inducidos || ' incidentes)' END, ', ' ORDER BY codigo_cambio),
                      sum(incidentes_inducidos) FILTER (WHERE id_estado = 7))
          FROM cambio WHERE estado_registro = true AND ventana_inicio >= '2026-10-01' AND ventana_inicio < '2026-11-01'),
       'Probar la compatibilidad con el doble factor y con la impresión en un grupo piloto antes del despliegue general, y mantener el plan de reversión probado en cada RFC.',
       'CERRADO', 64, '2026-11-03 10:00-05', '2026-11-20 17:00-05'
 WHERE NOT EXISTS (SELECT 1 FROM informe_auditoria WHERE codigo_informe = 'INF-AUD-2026-10');

INSERT INTO informe_auditoria (codigo_informe, titulo, periodo, hallazgos, recomendaciones, estado, id_auditor, fecha_creacion)
SELECT 'INF-AUD-2026-11', 'Revisión de activos, licencias y contratos', 'Noviembre 2026',
       format('%s activos registrados: %s en operación, %s en stock, %s en mantenimiento y %s dados de baja. '
              'Licencias: %s. '
              'Contratos por vencer: %s.',
              (SELECT count(*) FROM activo WHERE estado_registro = true),
              (SELECT count(*) FROM activo WHERE estado_registro = true AND estado_activo = 'EN_OPERACION'),
              (SELECT count(*) FROM activo WHERE estado_registro = true AND estado_activo = 'EN_STOCK'),
              (SELECT count(*) FROM activo WHERE estado_registro = true AND estado_activo = 'MANTENIMIENTO'),
              (SELECT count(*) FROM activo WHERE estado_registro = true AND estado_activo = 'BAJA'),
              (SELECT string_agg(nombre_software || ' ' || cantidad_en_uso || '/' || cantidad_adquirida, ', ' ORDER BY id_licencia)
                 FROM licencia_software WHERE estado_registro = true),
              COALESCE((SELECT string_agg(codigo || ' (vence ' || to_char(fecha_fin, 'DD/MM/YYYY') || ')', ', ')
                          FROM contrato_ti WHERE estado = 'POR_VENCER' AND estado_registro = true), 'ninguno')),
       'Tramitar la renovación de los contratos por vencer antes de su fecha de fin y completar el inventario anual de equipos de usuario.',
       'EMITIDO', 64, '2026-12-01 11:00-05'
 WHERE NOT EXISTS (SELECT 1 FROM informe_auditoria WHERE codigo_informe = 'INF-AUD-2026-11');

-- 7. Auditoría del sistema: RFC revertidas -------------------------------------------
INSERT INTO auditoria_sistema (id_usuario, modulo, accion, descripcion, detalles, direccion_ip, fecha_creacion)
SELECT c.id_usuario_responsable, 'cambios', 'ROLLBACK', 'RFC ' || c.codigo_cambio || ': ' || c.resultado_pir, NULL, NULL, c.ventana_fin
  FROM cambio c
 WHERE c.id_estado = 7 AND c.estado_registro = true AND c.resultado_pir IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM auditoria_sistema s WHERE s.modulo = 'cambios' AND s.descripcion LIKE 'RFC ' || c.codigo_cambio || ':%');

-- 8. Recordatorios de técnicos -------------------------------------------------------
INSERT INTO tecnico_recordatorios (id_usuario, titulo, fecha_hora, repeticion, objeto_tipo, objeto_id, completado, fecha_creacion)
SELECT t.id_usuario_asignado,
       CASE WHEN t.id_estado = 4 THEN 'Consultar al proveedor por ' ELSE 'Dar seguimiento a ' END || t.codigo_ticket || ': ' || t.titulo,
       timestamptz '2026-12-04 09:00-05' + ((row_number() OVER (PARTITION BY t.id_usuario_asignado ORDER BY t.fecha_creacion) - 1) * interval '1 hour'),
       'NINGUNA', 'ticket', t.id_ticket::text, false, timestamptz '2026-12-03 18:00-05'
  FROM ticket t
 WHERE t.id_estado IN (2, 3, 4) AND t.id_usuario_asignado IS NOT NULL AND t.estado_registro = true
   AND NOT EXISTS (SELECT 1 FROM tecnico_recordatorios r WHERE r.objeto_tipo = 'ticket' AND r.objeto_id = t.id_ticket::text);

COMMIT;

-- Verificación: se lee después del COMMIT, así que estas cifras ya están guardadas.
SELECT 'tecnico_ausencias' AS tabla, count(*) FROM tecnico_ausencias
UNION ALL SELECT 'software_autorizado', count(*) FROM software_autorizado
UNION ALL SELECT 'renovacion_contrato', count(*) FROM renovacion_contrato
UNION ALL SELECT 'campana_inventario', count(*) FROM campana_inventario
UNION ALL SELECT 'campana_inventario_elemento', count(*) FROM campana_inventario_elemento
UNION ALL SELECT 'cmdb_linea_base', count(*) FROM cmdb_linea_base
UNION ALL SELECT 'informe_auditoria', count(*) FROM informe_auditoria
UNION ALL SELECT 'auditoria_sistema', count(*) FROM auditoria_sistema
UNION ALL SELECT 'tecnico_recordatorios', count(*) FROM tecnico_recordatorios;
