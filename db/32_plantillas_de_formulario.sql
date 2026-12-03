-- ============================================================================
-- 32 · PLANTILLAS QUE LLENAN EL FORMULARIO
-- ----------------------------------------------------------------------------
-- Al elegir una plantilla, el formulario se completa con lo que la plantilla
-- sabe. Antes solo se llenaban título y categoría porque el servicio no tenía
-- dónde guardar el resto.
--
-- 1. servicio_catalogo.plantilla (jsonb): descripción guía, impacto, urgencia,
--    justificación, CI por defecto y tipos de activo afectado. Se edita en
--    Servicios → Configuración → Formulario del servicio.
--    · Se redefinen las tres funciones que devuelven la fila completa del
--      servicio (fn_servicio_fila, fn_ticket_catalogo_servicios y
--      fn_ticket_servicio_activo) y fn_servicio_detalle, para incluir la columna.
--    · sp_servicio_guardar_plantilla guarda la plantilla.
--    · fn_ticket_activos_usuario: los equipos que un usuario puede indicar como
--      "Activo afectado" (los suyos y los compartidos, como las impresoras).
-- 2. Plantillas de los servicios activos, redactadas con los datos reales
--    (CI de la CMDB, tipos de activo del inventario e impacto/urgencia de los
--    tickets existentes). Solo se escriben donde la plantilla está vacía.
-- 3. Modelos de cambio estándar: criterios de éxito, duración, interrupción,
--    CI por defecto, clases de CI y servicio afectado.
-- 4. Problemas: fn_problema_listar_problemas devuelve categoría y origen (para
--    que el error conocido los copie), sp_problema_clasificar los guarda, y se
--    clasifican los 6 problemas existentes según sus incidentes.
--
-- Idempotente, en una transacción.
-- ============================================================================
BEGIN;

-- 1. Columna y rutinas ---------------------------------------------------------------
ALTER TABLE servicio_catalogo ADD COLUMN IF NOT EXISTS plantilla JSONB NOT NULL DEFAULT '{}'::jsonb;

COMMENT ON COLUMN servicio_catalogo.plantilla IS
  'Valores que el formulario llena al elegir el servicio: descripcion, id_impacto, id_urgencia, justificacion, id_ci, tipos_activo[]';

CREATE OR REPLACE FUNCTION fn_servicio_fila(p_id_servicio integer)
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio;$function$;

CREATE OR REPLACE FUNCTION fn_ticket_catalogo_servicios()
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s LEFT JOIN categoria_ticket c ON c.id_categoria = s.id_categoria WHERE s.estado_registro = true AND (s.id_categoria IS NULL OR c.estado_registro = true) ORDER BY s.codigo_servicio;$function$;

CREATE OR REPLACE FUNCTION fn_ticket_servicio_activo(p_id_servicio integer)
 RETURNS SETOF servicio_catalogo
 LANGUAGE sql
 STABLE
AS $function$SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, s.id_categoria, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion, s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.estado_registro, s.motivo_inactivacion, s.fecha_inactivacion, s.usuario_inactivacion, s.esquema_formulario, s.id_departamento_resolutor, s.reglas_escalamiento, s.es_critico, s.responsable_servicio_id, s.plantilla FROM servicio_catalogo s WHERE s.id_servicio = p_id_servicio AND s.estado_registro = true;$function$;

DROP FUNCTION IF EXISTS fn_servicio_detalle(integer);
CREATE FUNCTION fn_servicio_detalle(p_id_servicio integer)
 RETURNS TABLE(id_servicio integer, codigo_servicio character varying, id_tipo_ticket integer, tipo_nombre character varying, tipo_codigo character varying, id_categoria integer, categoria_nombre character varying, nombre character varying, descripcion_comercial text, entregable text, requiere_aprobacion boolean, sla_horas_resolucion integer, sla_horas_respuesta integer, costo_referencial numeric, icono character varying, esquema_formulario jsonb, id_departamento_resolutor integer, reglas_escalamiento jsonb, estado_registro boolean, motivo_inactivacion text, fecha_inactivacion timestamp with time zone, usuario_inactivacion integer, usuario_inactivacion_nombre text, plantilla jsonb)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT s.id_servicio, s.codigo_servicio, s.id_tipo_ticket, tt.nombre AS tipo_nombre, tt.codigo AS tipo_codigo,
         s.id_categoria, cat.nombre AS categoria_nombre, s.nombre, s.descripcion_comercial, s.entregable, s.requiere_aprobacion,
         s.sla_horas_resolucion, s.sla_horas_respuesta, s.costo_referencial, s.icono, s.esquema_formulario,
         s.id_departamento_resolutor, s.reglas_escalamiento, s.estado_registro, s.motivo_inactivacion,
         s.fecha_inactivacion, s.usuario_inactivacion,
         CONCAT(u_inact.nombres, ' ', u_inact.apellido_paterno) AS usuario_inactivacion_nombre,
         s.plantilla
    FROM servicio_catalogo s
    INNER JOIN tipo_ticket tt ON tt.id_tipo_ticket = s.id_tipo_ticket
    INNER JOIN categoria_ticket cat ON cat.id_categoria = s.id_categoria
    LEFT JOIN usuario u_inact ON u_inact.id_usuario = s.usuario_inactivacion
   WHERE s.id_servicio = p_id_servicio;
$function$;

CREATE OR REPLACE PROCEDURE sp_servicio_guardar_plantilla(p_id_servicio integer, p_plantilla jsonb)
 LANGUAGE sql
AS $procedure$
  UPDATE servicio_catalogo SET plantilla = COALESCE(p_plantilla, '{}'::jsonb) WHERE id_servicio = p_id_servicio;
$procedure$;

-- Equipos que el usuario puede marcar como afectados: los que tiene en custodia
-- y los compartidos (sin custodio) que están en operación.
CREATE OR REPLACE FUNCTION fn_ticket_activos_usuario(p_id_usuario integer)
 RETURNS TABLE(id_activo integer, codigo_patrimonial character varying, tipo_activo character varying,
               marca character varying, modelo character varying, ubicacion text, es_propio boolean, id_ci integer)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT a.id_activo, a.codigo_patrimonial, a.tipo_activo, a.marca, a.modelo,
         a.atributos->>'ubicacion' AS ubicacion,
         a.id_usuario_custodio IS NOT NULL AS es_propio,
         (SELECT e.id_ci FROM elemento_configuracion e
           WHERE e.id_activo = a.id_activo AND e.estado_registro ORDER BY e.id_ci LIMIT 1) AS id_ci
    FROM activo a
   WHERE a.estado_registro
     AND a.estado_activo IN ('EN_OPERACION', 'MANTENIMIENTO')
     AND (a.id_usuario_custodio = p_id_usuario OR a.id_usuario_custodio IS NULL)
   ORDER BY (a.id_usuario_custodio IS NULL), a.tipo_activo, a.codigo_patrimonial;
$function$;

-- 2. Plantillas de los servicios -----------------------------------------------------
-- La descripción es una guía: el formulario no deja enviarla sin completarla.
WITH datos(codigo, descripcion, id_impacto, id_urgencia, justificacion, codigo_ci, tipos_activo) AS (VALUES
  -- Incidentes
  ('SRV-INC-DB-001',   E'Base de datos afectada: \nSíntoma (no disponible, bloqueos o lentitud): \nDesde cuándo: \nAplicaciones o usuarios afectados: ', 3, 3, NULL, 'CI-BD-ERP', NULL),
  ('SRV-INC-DB-002',   E'Unidad o volumen afectado: \nMensaje que aparece: \nCarpetas o usuarios afectados: ', 2, 2, NULL, 'CI-VM-FS01', NULL),
  ('SRV-INC-MAIL-001', E'No puedo (enviar / recibir / ambos): \nMensaje de error o rebote recibido: \nDesde cuándo: \n¿Afecta a más personas del área?: ', 2, 2, NULL, 'CI-SVC-CORREO', NULL),
  ('SRV-INC-MAIL-002', E'Dónde no sincroniza (celular o Outlook de escritorio): \nQué no se actualiza (correo, calendario o contactos): \nDesde cuándo: ', 1, 2, NULL, 'CI-SVC-CORREO', NULL),
  ('SRV-INC-TEL-002',  E'Qué falla (audio, video o conexión): \nAuriculares o cámara usados: \nReunión o fecha en que ocurrió: ', 1, 2, NULL, 'CI-SVC-CORREO', ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-HW-001',   E'Qué ocurre (no enciende, se reinicia sola o pantalla negra): \nLuces o sonidos al encender: \nDesde cuándo: \n¿Hubo golpe, líquido o corte de energía?: ', 1, 2, NULL, NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-HW-002',   E'Periférico que falla (monitor, teclado, mouse u otro): \nQué ocurre: \n¿Probó con otro puerto o cable?: ', 1, 2, NULL, NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-PRN-001',  E'Qué ocurre (atasco, documentos en cola o no imprime): \nBandeja afectada: \nMensaje en la pantalla de la impresora: ', 1, 2, NULL, NULL, ARRAY['IMPRESORA']),
  ('SRV-INC-PRN-002',  E'Qué falla (no escanea, no envía al correo o sale en blanco): \nCorreo de destino usado: \nMensaje en la pantalla del equipo: ', 1, 2, NULL, NULL, ARRAY['IMPRESORA']),
  ('SRV-INC-INF-001',  E'Servidor caído o sin respuesta: \nQué muestra el monitoreo: \nHora de la caída: \nServicios afectados: ', 3, 3, NULL, NULL, NULL),
  ('SRV-INC-INF-002',  E'Servidor que alerta: \nRecurso al límite (CPU, memoria o disco) y porcentaje: \nDesde cuándo: \nServicios afectados: ', 2, 2, NULL, NULL, NULL),
  ('SRV-INC-RED-001',  E'Tipo de conexión (cable o Wi-Fi): \nPiso y ubicación: \nQué ocurre (sin conexión, se corta o lenta): \n¿Afecta a más personas del piso?: ', 1, 2, NULL, NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-SEC-001',  E'Remitente del correo: \nAsunto: \n¿Hizo clic en el enlace o ingresó su contraseña? (sí/no): \nFecha y hora de recepción: ', 2, 2, NULL, 'CI-SVC-CORREO', NULL),
  ('SRV-INC-SEC-002',  E'Qué muestra el antivirus (amenaza o archivo detectado): \nQué estaba haciendo cuando apareció: \n¿Abrió algún adjunto o enlace sospechoso?: ', 1, 2, NULL, NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-SW-001',   E'Aplicación (ERP financiero o intranet): \nMódulo u opción donde falla: \nMensaje de error: \nDesde cuándo: \n¿Afecta a más personas del área?: ', 2, 2, NULL, 'CI-APP-ERP', NULL),
  ('SRV-INC-SW-002',   E'Programa que falla: \nQué ocurre (se cierra, no abre o muestra un mensaje): \nDesde cuándo o después de qué actualización: ', 1, 1, NULL, NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-INC-SW-003',   E'Carpeta o unidad (por ejemplo S:): \nMensaje que aparece: \n¿Antes tenía acceso? (sí/no): ', 1, 2, NULL, 'CI-APP-FILES', NULL),
  ('SRV-INC-PEND-001', E'Qué ocurre: \nDesde cuándo: \nEquipo o sistema afectado: ', 1, 2, NULL, NULL, NULL),
  -- Solicitudes
  ('SRV-SOL-ACC-001',  E'Sistema y módulo: \nPerfil o permiso requerido: \nUsuario de referencia con el mismo acceso (si hay): ', NULL, NULL, 'Necesito el acceso para cumplir las funciones de mi puesto.', 'CI-APP-ERP', NULL),
  ('SRV-SOL-ACC-002',  E'Colaborador que cesa: \nFecha y hora de cese: \nResponsable que recibe sus archivos y correo: ', NULL, NULL, 'El colaborador deja la empresa y sus accesos deben desactivarse.', 'CI-APP-AD', NULL),
  ('SRV-SOL-ACC-003',  E'Nombre y empresa del tercero: \nSistemas a los que necesita acceder: \nFecha de inicio y fin del acceso: \nResponsable interno: ', NULL, NULL, 'El tercero presta un servicio contratado y necesita acceso temporal.', 'CI-APP-AD', NULL),
  ('SRV-SOL-ACC-004',  E'Nombre del buzón o lista: \nMiembros: \nPropietario responsable: ', NULL, NULL, 'El área necesita un buzón común para atender sus consultas.', 'CI-SVC-CORREO', NULL),
  ('SRV-SOL-ACC-005',  E'Qué necesita (restablecer contraseña o reconfigurar el doble factor): \nCuenta afectada: \n¿Cambió de celular? (sí/no): ', NULL, NULL, 'No puedo iniciar sesión con mi cuenta corporativa.', 'CI-APP-AD', NULL),
  ('SRV-SOL-ACC-006',  E'Carpeta compartida (ruta o área): \nTipo de acceso (lectura o lectura y escritura): \nHasta cuándo: ', NULL, NULL, 'Necesito trabajar con los archivos del área para mis funciones.', 'CI-APP-FILES', NULL),
  ('SRV-SOL-BKP-001',  E'Archivo o carpeta a restaurar (ruta completa): \nFecha y hora aproximada en que estaba bien: \n¿Restaurar en la misma ubicación o en otra?: ', NULL, NULL, 'La información se borró o dañó y es necesaria para el trabajo del área.', 'CI-APP-BKP', NULL),
  ('SRV-SOL-BKP-002',  E'Equipo o carpeta a respaldar: \nTamaño aproximado: \nFecha límite: ', NULL, NULL, 'Se debe respaldar la información antes de un cambio de equipo, viaje o mantenimiento.', 'CI-APP-BKP', ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-CAP-001',  E'Nombre del nuevo colaborador: \nÁrea y cargo: \nFecha de ingreso: \nHerramientas a cubrir (correo, Teams, ERP, intranet): ', NULL, NULL, 'Nuevo ingreso que necesita conocer las herramientas informáticas de la empresa.', NULL, NULL),
  ('SRV-SOL-CAP-002',  E'Tema en que necesita ayuda: \nModalidad (presencial o remota): \nHorario sugerido: ', NULL, NULL, 'Necesito aprender a usar la herramienta para realizar mis tareas.', NULL, NULL),
  ('SRV-SOL-CLD-001',  E'Nombre o propósito de la máquina virtual: \nSistema operativo: \nCPU, memoria y disco requeridos: \nEntorno (producción o pruebas): \nResponsable técnico: ', NULL, NULL, 'Se requiere un servidor para un nuevo servicio o proyecto.', NULL, NULL),
  ('SRV-SOL-CLD-002',  E'Servidor o máquina virtual: \nRecurso a ampliar (CPU, memoria o disco) y cantidad: \nUso actual: ', NULL, NULL, 'El servidor está al límite de su capacidad y afecta el rendimiento del servicio.', NULL, NULL),
  ('SRV-SOL-HW-001',   E'Colaborador que usará el equipo: \nÁrea y cargo: \nTipo de equipo (laptop o estación de trabajo): \nFecha en que lo necesita: ', NULL, NULL, 'El colaborador inicia funciones o no cuenta con equipo asignado.', NULL, NULL),
  ('SRV-SOL-HW-002',   E'Antigüedad y problemas que presenta el equipo: \nUso principal del equipo: ', NULL, NULL, 'El equipo superó su vida útil o su garantía y ya no rinde para el trabajo.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-HW-003',   E'Motivo del préstamo: \nFecha de entrega y de devolución: \nSoftware que necesita: ', NULL, NULL, 'Se necesita un equipo temporal mientras el propio está en reparación o para una actividad fuera de la oficina.', NULL, NULL),
  ('SRV-SOL-HW-004',   E'Accesorios solicitados (mouse, teclado, adaptador, monitor u otros): \nCantidad: ', NULL, NULL, 'Los accesorios son necesarios para trabajar en el puesto.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-HW-005',   E'Nombre del nuevo colaborador: \nÁrea, cargo y jefe inmediato: \nFecha de ingreso: \nEquipo, accesos y correo requeridos: ', NULL, NULL, 'Ingreso de personal que necesita su puesto de trabajo habilitado.', NULL, NULL),
  ('SRV-SOL-HW-006',   E'Falla presentada: \nFecha de fin de garantía (si la conoce): ', NULL, NULL, 'El equipo está en garantía y la falla debe atenderla el fabricante.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-HW-007',   E'Motivo de la baja (falla irreparable, obsolescencia o siniestro): \nUbicación actual del equipo: ', NULL, NULL, 'El equipo ya no puede usarse y debe retirarse del inventario de forma segura.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-MAIL-001', E'Alias de correo solicitado: \nBuzón donde se recibirá: \nMotivo o proyecto: ', NULL, NULL, 'Se necesita recibir los correos del proyecto o la función en el buzón actual.', 'CI-SVC-CORREO', NULL),
  ('SRV-SOL-PRN-002',  E'Insumo solicitado (tóner, papel u otro): \nCantidad: \nNivel o mensaje que muestra la impresora: ', NULL, NULL, 'La impresora del piso se quedó o está por quedarse sin insumos.', NULL, ARRAY['IMPRESORA']),
  ('SRV-SOL-PRN-003',  E'Equipo donde se instalará (código o nombre): ', NULL, NULL, 'Necesito imprimir desde mi equipo en la impresora del piso.', NULL, ARRAY['IMPRESORA']),
  ('SRV-SOL-RED-001',  E'Piso y ubicación exacta: \nCantidad de puntos o zona sin cobertura Wi-Fi: \nEquipos que se conectarán: ', NULL, NULL, 'Se necesita conexión para una nueva estación o una zona sin cobertura.', NULL, NULL),
  ('SRV-SOL-RED-003',  E'Sitio web a desbloquear (dirección completa): \nPara qué lo necesita: \n¿Por cuánto tiempo?: ', NULL, NULL, 'El sitio es necesario para el trabajo y lo bloquea el filtro web.', 'CI-FW-01', NULL),
  ('SRV-SOL-SEC-001',  E'Sitio o aplicación (nombre de dominio): \nTipo de certificado (simple o comodín): \nVencimiento del certificado actual: ', NULL, NULL, 'El certificado actual vence o el sitio necesita conexión segura.', 'CI-APP-INTRA', NULL),
  ('SRV-SOL-SEC-003',  E'Aplicación bloqueada (nombre y versión): \nMensaje que muestra el antivirus: \nPara qué la usa en su trabajo: ', NULL, NULL, 'La aplicación es necesaria para el trabajo y el antivirus la bloquea.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-SW-001',   E'Programa y versión: \nCantidad de licencias: \nPara qué lo usará: \nCentro de costo: ', NULL, NULL, 'El software es necesario para las funciones del área y no hay licencias libres.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-SW-002',   E'Usuario al que se asigna o cambia la licencia: \nLicencia actual y licencia requerida: \nAplicaciones que necesita: ', NULL, NULL, 'El usuario necesita las aplicaciones de Microsoft 365 para su trabajo.', 'CI-SVC-CORREO', NULL),
  ('SRV-SOL-SW-003',   E'Programa solicitado: \nPara qué lo usará: ', NULL, NULL, 'El programa es necesario para las tareas del puesto.', NULL, ARRAY['LAPTOP','DESKTOP']),
  ('SRV-SOL-PEND-001', E'Qué necesita: \nPara cuándo: ', NULL, NULL, 'Requerimiento del área que no está en el catálogo.', NULL, NULL)
)
UPDATE servicio_catalogo s
   SET plantilla = jsonb_strip_nulls(jsonb_build_object(
         'descripcion',   d.descripcion,
         'id_impacto',    d.id_impacto,
         'id_urgencia',   d.id_urgencia,
         'justificacion', d.justificacion,
         'id_ci',         (SELECT e.id_ci FROM elemento_configuracion e WHERE e.codigo_ci = d.codigo_ci),
         'tipos_activo',  to_jsonb(d.tipos_activo)))
  FROM datos d
 WHERE s.codigo_servicio = d.codigo
   AND s.plantilla = '{}'::jsonb;

-- 3. Modelos de cambio estándar ------------------------------------------------------
WITH datos(codigo, criterios, horas, interrupcion, codigo_ci, clases, servicio) AS (VALUES
  ('STD-PARCHES',  'El 95 % de los equipos queda actualizado sin incidentes.',          3, false, NULL::text,     '[]'::jsonb,                 NULL::text),
  ('STD-REINICIO', 'La aplicación responde con normalidad después del reinicio.',       1, true,  'CI-VM-ERPAPP', '["SERVIDOR_LOGICO"]'::jsonb, 'SRV-INC-SW-001'),
  ('STD-WEB',      'El sitio abre desde un equipo del área solicitante.',               1, false, 'CI-FW-01',     '["NODO_RED"]'::jsonb,        NULL),
  ('STD-CARPETA',  'El grupo del área abre y guarda archivos en la carpeta nueva.',     1, false, 'CI-APP-FILES', '["APLICACION"]'::jsonb,      NULL)
)
UPDATE cambio_modelo_estandar m
   SET contenido_prellenado = COALESCE(m.contenido_prellenado, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object(
         'criterios_exito',       COALESCE(m.contenido_prellenado->>'criterios_exito', d.criterios),
         -- mismo formato que el editor de modelos ("30m", "1h")
         'duracion_estimada',     COALESCE(m.contenido_prellenado->>'duracion_estimada', d.horas || 'h'),
         'entorno',               COALESCE(m.contenido_prellenado->>'entorno', 'Producción'),
         'requiere_interrupcion', COALESCE((m.contenido_prellenado->>'requiere_interrupcion')::boolean, d.interrupcion),
         'id_ci',                 COALESCE((m.contenido_prellenado->>'id_ci')::int,
                                           (SELECT e.id_ci FROM elemento_configuracion e WHERE e.codigo_ci = d.codigo_ci)))),
       clases_ci_aplicables = CASE WHEN COALESCE(m.clases_ci_aplicables, '[]'::jsonb) = '[]'::jsonb
                                   THEN d.clases ELSE m.clases_ci_aplicables END,
       servicios_aplicables = CASE WHEN COALESCE(m.servicios_aplicables, '[]'::jsonb) = '[]'::jsonb
                                   THEN COALESCE((SELECT jsonb_build_array(s.id_servicio) FROM servicio_catalogo s
                                                   WHERE s.codigo_servicio = d.servicio), '[]'::jsonb)
                                   ELSE m.servicios_aplicables END
  FROM datos d
 WHERE m.codigo = d.codigo;

-- 4. Problemas -----------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_problema_listar_problemas(integer, boolean, boolean, integer, integer);
CREATE FUNCTION fn_problema_listar_problemas(p_id_estado integer, p_solo_kedb boolean, p_solo_mios boolean, p_id_usuario integer, p_id_perfil integer)
 RETURNS TABLE(id_problema integer, codigo_problema character varying, titulo character varying, descripcion text, id_impacto integer, impacto_nombre character varying, id_urgencia integer, urgencia_nombre character varying, id_prioridad integer, prioridad_nombre character varying, es_mayor boolean, cierre_autorizado boolean, ultima_devolucion text, id_estado integer, estado_nombre text, causa_raiz text, metodo_analisis character varying, solucion_temporal text, es_error_conocido boolean, id_ci_afectado integer, codigo_ci character varying, ci_nombre character varying, id_usuario_asignado integer, tecnico_asignado_nombre text, id_departamento integer, departamento_nombre character varying, solucion_definitiva text, fecha_creacion timestamp with time zone, incidentes_asociados json, id_categoria integer, origen character varying)
 LANGUAGE sql
 STABLE
AS $function$
  SELECT
       p.id_problema,
       p.codigo_problema,
       p.titulo,
       p.descripcion,
       p.id_impacto,
       it.nombre AS impacto_nombre,
       p.id_urgencia,
       ut.nombre AS urgencia_nombre,
       p.id_prioridad,
       pt.nombre AS prioridad_nombre,
       (COALESCE(it.nivel, 0) = 3 OR COALESCE(pt.nivel, 9) = 1) AS es_mayor,
       EXISTS (SELECT 1 FROM problema_cierre_aprobacion pca
                WHERE pca.id_problema = p.id_problema AND pca.decision = 'APROBADO') AS cierre_autorizado,
       (SELECT pca.comentario FROM problema_cierre_aprobacion pca
         WHERE pca.id_problema = p.id_problema AND pca.decision = 'RECHAZADO'
         ORDER BY pca.fecha_decision DESC LIMIT 1) AS ultima_devolucion,
       p.id_estado,
       (SELECT e.nombre FROM problema_estado e WHERE e.id_estado = p.id_estado)::text AS estado_nombre,
       p.causa_raiz,
       p.metodo_analisis,
       p.solucion_temporal,
       p.es_error_conocido,
       p.id_ci_afectado,
       ci.codigo_ci,
       ci.nombre AS ci_nombre,
       p.id_usuario_asignado,
       CONCAT(u.nombres, ' ', u.apellido_paterno) AS tecnico_asignado_nombre,
       p.id_departamento,
       dep.nombre AS departamento_nombre,
       p.solucion_definitiva,
       p.fecha_creacion,
       COALESCE(
         (SELECT json_agg(json_build_object(
           'id_ticket', t.id_ticket,
           'codigo_ticket', t.codigo_ticket,
           'titulo', t.titulo
         )) FROM problema_incidente pi
         JOIN ticket t ON pi.id_ticket = t.id_ticket
         WHERE pi.id_problema = p.id_problema),
         '[]'::json
       ) AS incidentes_asociados,
       p.id_categoria,
       p.origen
     FROM problema p
     LEFT JOIN impacto_ticket it ON p.id_impacto = it.id_impacto
     LEFT JOIN urgencia_ticket ut ON p.id_urgencia = ut.id_urgencia
     LEFT JOIN prioridad_ticket pt ON p.id_prioridad = pt.id_prioridad
     LEFT JOIN elemento_configuracion ci ON p.id_ci_afectado = ci.id_ci
     LEFT JOIN usuario u ON p.id_usuario_asignado = u.id_usuario
     LEFT JOIN departamento_ti dep ON p.id_departamento = dep.id_departamento
  WHERE p.estado_registro = true
        AND (p_id_estado::int IS NULL OR p.id_estado = p_id_estado)
        AND (NOT p_solo_kedb::boolean OR p.es_error_conocido = true)
        AND (NOT p_solo_mios::boolean OR p.id_usuario_asignado = p_id_usuario::int)
        AND CASE p_id_perfil::int
              WHEN 2 THEN p.id_departamento = (SELECT td.id_departamento FROM tecnico_detalle td WHERE td.id_usuario = p_id_usuario AND td.estado_registro = true)
              WHEN 4 THEN p.id_departamento IN (SELECT d.id_departamento FROM departamento_ti d WHERE d.id_supervisor = p_id_usuario AND d.estado_registro = true)
              ELSE true END
        ORDER BY p.id_problema DESC;
$function$;

CREATE OR REPLACE PROCEDURE sp_problema_clasificar(p_id_problema integer, p_id_categoria integer, p_origen character varying)
 LANGUAGE sql
AS $procedure$
  UPDATE problema SET id_categoria = p_id_categoria, origen = p_origen WHERE id_problema = p_id_problema;
$procedure$;

-- Los 6 problemas existentes: categoría según el CI o el equipo y origen según
-- sus incidentes (el 3 viene del incidente mayor del Host 02; los demás de
-- incidentes repetidos).
WITH datos(id_problema, nombre_categoria, origen) AS (VALUES
  (1, 'Red Local (LAN / WLAN)',                 'incidente_recurrente'),
  (2, 'Periféricos y Dispositivos de Red',      'incidente_recurrente'),
  (3, 'Servidores y Cómputo Central',           'incidente_mayor'),
  (4, 'Aplicaciones de Negocio (ERP / CRM)',    'incidente_recurrente'),
  (5, 'Aplicaciones de Negocio (ERP / CRM)',    'incidente_recurrente'),
  (6, 'Software y Aplicaciones de Negocio',     'incidente_recurrente')
)
UPDATE problema p
   SET id_categoria = COALESCE(p.id_categoria, (SELECT c.id_categoria FROM problema_categoria c WHERE c.nombre = d.nombre_categoria)),
       origen       = COALESCE(p.origen, (SELECT o.codigo FROM problema_origen o WHERE o.codigo = d.origen))
  FROM datos d
 WHERE p.id_problema = d.id_problema;

COMMIT;

-- Comprobación: debe decir OK.
SELECT CASE WHEN (SELECT count(1) FROM servicio_catalogo WHERE estado_registro AND plantilla = '{}'::jsonb) = 0
             AND (SELECT count(1) FROM cambio_modelo_estandar WHERE contenido_prellenado ? 'criterios_exito') = (SELECT count(1) FROM cambio_modelo_estandar)
             AND (SELECT count(1) FROM problema WHERE id_categoria IS NULL OR origen IS NULL) = 0
             AND to_regproc('fn_ticket_activos_usuario') IS NOT NULL
             AND to_regprocedure('sp_servicio_guardar_plantilla(integer, jsonb)') IS NOT NULL
             AND to_regprocedure('sp_problema_clasificar(integer, integer, character varying)') IS NOT NULL
            THEN 'OK' ELSE 'REVISAR' END AS resultado;
