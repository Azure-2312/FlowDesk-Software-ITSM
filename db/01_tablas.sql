-- ============================================================================
-- 01 · TABLAS
-- ----------------------------------------------------------------------------
-- Crea las tablas de FlowDesk con sus columnas, valores por defecto, llaves primarias,
-- restricciones UNIQUE y CHECK, secuencias e índices. Las llaves foráneas van en
-- 03_llaves_foraneas.sql, después de cargar los datos.
--
-- Generado desde la base en producción el 03/12/2026. Ejecutar en una base vacía.
-- ============================================================================

SET client_encoding = 'UTF8';
SET client_min_messages = warning;

BEGIN;

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;

-- Secuencias ------------------------------------------------------------------
CREATE SEQUENCE public.acta_entrega_id_acta_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.activo_historial_id_historial_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.activo_id_activo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.adjunto_ticket_id_adjunto_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.api_bitacora_id_bitacora_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;
CREATE SEQUENCE public.api_credenciales_externas_id_credencial_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.api_importacion_usuario_id_detalle_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;
CREATE SEQUENCE public.api_token_acceso_id_token_seq AS bigint START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1;
CREATE SEQUENCE public.aprobacion_monto_id_aprobacion_monto_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.articulo_conocimiento_historial_id_historial_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.articulo_conocimiento_id_articulo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.articulo_conocimiento_valoracion_id_valoracion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.auditoria_sistema_id_auditoria_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.bloqueo_edicion_concurrente_id_bloqueo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cab_reunion_id_reunion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cambio_aprobacion_id_cambio_aprobacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cambio_catalogo_elemento_id_elemento_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cambio_enterado_id_enterado_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cambio_id_cambio_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cambio_modelo_estandar_id_modelo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.campana_inventario_elemento_id_elemento_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.campana_inventario_id_campana_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.campo_personalizado_id_campo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.categoria_ticket_id_categoria_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cmdb_actualizacion_id_actualizacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cmdb_inexactitud_id_inexactitud_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.cmdb_linea_base_id_linea_base_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.comentario_ticket_id_comentario_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.comprobante_proveedor_archivo_id_archivo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.comprobante_proveedor_detalle_id_detalle_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.comprobante_proveedor_evento_id_evento_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.comprobante_proveedor_id_comprobante_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.configuracion_modulo_versiones_id_version_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.contrato_ti_id_contrato_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.departamento_empresa_id_departamento_empresa_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.departamento_ti_id_departamento_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.ecab_decision_id_ecab_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.elemento_configuracion_id_ci_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.error_conocido_id_error_conocido_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.estado_ticket_id_estado_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.impacto_ticket_id_impacto_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.importacion_activos_id_importacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.incidente_mayor_id_incidente_mayor_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.informe_auditoria_id_informe_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.licencia_asignacion_id_asignacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.licencia_software_id_licencia_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.mantenimiento_activo_id_mantenimiento_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.matriz_prioridad_institucional_id_celda_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.modelo_activo_id_modelo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.motivo_espera_ticket_id_motivo_espera_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.opciones_menu_id_opcion_menu_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.perfiles_id_perfil_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.prioridad_ticket_id_prioridad_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_analisis_id_analisis_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_categoria_id_categoria_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_causa_raiz_categoria_id_causa_categoria_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_cierre_aprobacion_id_cierre_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_codigo_cierre_id_codigo_cierre_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_estado_id_estado_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_id_problema_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_metodo_analisis_id_metodo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_objetivo_tiempo_id_objetivo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.problema_origen_id_origen_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.proveedor_ti_id_proveedor_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.recepcion_activo_id_recepcion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.registro_acceso_id_registro_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.renovacion_contrato_id_renovacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.servicio_catalogo_id_servicio_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.servicio_flujo_paso_id_paso_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.software_autorizado_id_software_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.solicitud_baja_activo_id_solicitud_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tecnico_ausencias_id_ausencia_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tecnico_detalle_id_tecnico_detalle_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tecnico_recordatorios_id_recordatorio_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.ticket_aprobacion_id_ticket_aprobacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.ticket_id_ticket_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tipo_activo_catalogo_id_tipo_activo_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tipo_ci_id_tipo_ci_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.tipo_ticket_id_tipo_ticket_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.ubicacion_id_ubicacion_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.urgencia_ticket_id_urgencia_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;
CREATE SEQUENCE public.usuario_id_usuario_seq AS integer START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 CACHE 1;

-- acta_entrega ---------------------------------------------------------------
CREATE TABLE public.acta_entrega (
  id_acta integer DEFAULT nextval('acta_entrega_id_acta_seq'::regclass) NOT NULL,
  id_activo integer NOT NULL,
  id_usuario integer NOT NULL,
  tipo text DEFAULT 'ENTREGA'::text NOT NULL,
  estado text DEFAULT 'PENDIENTE'::text NOT NULL,
  observaciones text,
  creado_en timestamp with time zone DEFAULT now() NOT NULL,
  aceptado_en timestamp with time zone,
  CONSTRAINT acta_entrega_pkey PRIMARY KEY (id_acta)
);
CREATE INDEX idx_acta_entrega_activo ON public.acta_entrega USING btree (id_activo);
CREATE INDEX idx_acta_entrega_estado ON public.acta_entrega USING btree (estado);
CREATE INDEX idx_acta_entrega_usuario ON public.acta_entrega USING btree (id_usuario);

-- activo ---------------------------------------------------------------------
CREATE TABLE public.activo (
  id_activo integer DEFAULT nextval('activo_id_activo_seq'::regclass) NOT NULL,
  codigo_patrimonial character varying(50) NOT NULL,
  numero_serie character varying(100),
  tipo_activo character varying(50) NOT NULL,
  marca character varying(100) NOT NULL,
  modelo character varying(100) NOT NULL,
  id_departamento integer,
  id_usuario_custodio integer,
  estado_activo character varying(30) DEFAULT 'EN_OPERACION'::character varying NOT NULL,
  fecha_adquisicion date,
  fecha_fin_garantia date,
  costo_compra numeric(12,2),
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  motivo_inactivacion text,
  fecha_inactivacion timestamp with time zone,
  usuario_inactivacion integer,
  id_modelo integer,
  atributos jsonb DEFAULT '{}'::jsonb NOT NULL,
  valor_residual numeric(12,2) DEFAULT 0 NOT NULL,
  vida_util_meses smallint,
  CONSTRAINT activo_pkey PRIMARY KEY (id_activo),
  CONSTRAINT activo_codigo_patrimonial_key UNIQUE (codigo_patrimonial)
);

-- activo_historial -----------------------------------------------------------
CREATE TABLE public.activo_historial (
  id_historial integer DEFAULT nextval('activo_historial_id_historial_seq'::regclass) NOT NULL,
  id_activo integer NOT NULL,
  estado_anterior character varying(30),
  estado_nuevo character varying(30) NOT NULL,
  custodio_anterior integer,
  custodio_nuevo integer,
  motivo text,
  id_usuario integer NOT NULL,
  fecha timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT activo_historial_pkey PRIMARY KEY (id_historial)
);

-- adjunto_ticket -------------------------------------------------------------
CREATE TABLE public.adjunto_ticket (
  id_adjunto integer DEFAULT nextval('adjunto_ticket_id_adjunto_seq'::regclass) NOT NULL,
  id_ticket integer NOT NULL,
  nombre_archivo character varying(255) NOT NULL,
  tipo_mime character varying(100) NOT NULL,
  tamano_bytes integer NOT NULL,
  datos_base64 text NOT NULL,
  id_usuario_subio integer NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT adjunto_ticket_pkey PRIMARY KEY (id_adjunto)
);
CREATE INDEX idx_adjunto_ticket ON public.adjunto_ticket USING btree (id_ticket);

-- api_bitacora ---------------------------------------------------------------
CREATE TABLE public.api_bitacora (
  id_bitacora bigint DEFAULT nextval('api_bitacora_id_bitacora_seq'::regclass) NOT NULL,
  id_credencial integer,
  grupo_identificado character varying(100),
  metodo character varying(10) NOT NULL,
  ruta character varying(255) NOT NULL,
  codigo_estado integer NOT NULL,
  ip_origen character varying(50),
  tiempo_respuesta_ms integer,
  mensaje_error text,
  fecha_registro timestamp with time zone DEFAULT now(),
  direccion character varying(10) DEFAULT 'ENTRANTE'::character varying NOT NULL,
  id_usuario integer,
  detalle character varying(255),
  CONSTRAINT api_bitacora_pkey PRIMARY KEY (id_bitacora)
);
CREATE INDEX ix_api_log_credencial_fecha ON public.api_bitacora USING btree (id_credencial, fecha_registro);
CREATE INDEX ix_api_log_fecha ON public.api_bitacora USING btree (fecha_registro DESC);
CREATE INDEX ix_api_log_ip_fecha ON public.api_bitacora USING btree (ip_origen, fecha_registro);

-- api_credenciales_externas --------------------------------------------------
CREATE TABLE public.api_credenciales_externas (
  id_credencial integer DEFAULT nextval('api_credenciales_externas_id_credencial_seq'::regclass) NOT NULL,
  nombre_grupo character varying(100) NOT NULL,
  contacto character varying(100),
  prefijo_secreto character varying(20) NOT NULL,
  huella_secreto character varying(128) NOT NULL,
  permisos jsonb DEFAULT '["solicitantes:leer"]'::jsonb,
  limite_por_minuto integer DEFAULT 60,
  estado boolean DEFAULT true,
  fecha_creacion timestamp with time zone DEFAULT now(),
  ultimo_acceso timestamp with time zone,
  total_peticiones integer DEFAULT 0,
  identificador_cliente character varying(40),
  fecha_expiracion timestamp with time zone,
  ips_permitidas text[],
  id_usuario_creacion integer,
  fecha_rotacion timestamp with time zone,
  fecha_revocacion timestamp with time zone,
  id_usuario_revocacion integer,
  CONSTRAINT api_credenciales_externas_pkey PRIMARY KEY (id_credencial),
  CONSTRAINT api_credenciales_externas_api_key_hash_key UNIQUE (huella_secreto)
);
CREATE UNIQUE INDEX ux_api_credenciales_client_id ON public.api_credenciales_externas USING btree (identificador_cliente) WHERE (identificador_cliente IS NOT NULL);

-- api_importacion_usuario ----------------------------------------------------
CREATE TABLE public.api_importacion_usuario (
  id_detalle bigint DEFAULT nextval('api_importacion_usuario_id_detalle_seq'::regclass) NOT NULL,
  id_bitacora bigint NOT NULL,
  fila integer NOT NULL,
  id_externo character varying(40),
  dni character varying(15),
  nombres character varying(120),
  apellidos character varying(120),
  correo_personal character varying(150),
  telefono character varying(30),
  resultado character varying(20) NOT NULL,
  motivo character varying(255),
  id_usuario integer,
  correo_corporativo character varying(60),
  fecha_registro timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT api_importacion_usuario_pkey PRIMARY KEY (id_detalle),
  CONSTRAINT api_importacion_usuario_resultado_check CHECK (((resultado)::text = ANY ((ARRAY['INSERTADO'::character varying, 'YA_EXISTE'::character varying, 'DUPLICADO_LOTE'::character varying, 'INVALIDO'::character varying])::text[])))
);
CREATE INDEX ix_api_importacion_usuario_log ON public.api_importacion_usuario USING btree (id_bitacora, fila);
ALTER TABLE public.api_importacion_usuario ENABLE ROW LEVEL SECURITY;

-- api_token_acceso -----------------------------------------------------------
CREATE TABLE public.api_token_acceso (
  id_token bigint DEFAULT nextval('api_token_acceso_id_token_seq'::regclass) NOT NULL,
  id_credencial integer NOT NULL,
  huella_token character varying(64) NOT NULL,
  ip_origen character varying(50),
  fecha_emision timestamp with time zone DEFAULT now() NOT NULL,
  fecha_expiracion timestamp with time zone NOT NULL,
  revocado boolean DEFAULT false NOT NULL,
  CONSTRAINT api_token_acceso_pkey PRIMARY KEY (id_token),
  CONSTRAINT api_token_acceso_token_hash_key UNIQUE (huella_token)
);
CREATE INDEX ix_api_token_credencial ON public.api_token_acceso USING btree (id_credencial, fecha_expiracion);

-- aprobacion_monto -----------------------------------------------------------
CREATE TABLE public.aprobacion_monto (
  id_aprobacion_monto integer DEFAULT nextval('aprobacion_monto_id_aprobacion_monto_seq'::regclass) NOT NULL,
  tipo character varying(20) NOT NULL,
  id_referencia integer NOT NULL,
  monto numeric(12,2),
  decision character varying(20) NOT NULL,
  comentario text,
  id_aprobador integer NOT NULL,
  fecha_decision timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT aprobacion_monto_pkey PRIMARY KEY (id_aprobacion_monto),
  CONSTRAINT aprobacion_monto_decision_check CHECK (((decision)::text = ANY ((ARRAY['APROBADO'::character varying, 'RECHAZADO'::character varying])::text[]))),
  CONSTRAINT aprobacion_monto_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['BAJA'::character varying, 'RENOVACION'::character varying])::text[])))
);
CREATE INDEX idx_aprobacion_monto_ref ON public.aprobacion_monto USING btree (tipo, id_referencia);

-- articulo_conocimiento ------------------------------------------------------
CREATE TABLE public.articulo_conocimiento (
  id_articulo integer DEFAULT nextval('articulo_conocimiento_id_articulo_seq'::regclass) NOT NULL,
  codigo_articulo character varying(30) NOT NULL,
  titulo character varying(255) NOT NULL,
  contenido_markdown text NOT NULL,
  id_categoria integer,
  id_problema_origen integer,
  estado_editorial character varying(20) DEFAULT 'PUBLICADO'::character varying NOT NULL,
  id_autor integer NOT NULL,
  id_revisor integer,
  visitas integer DEFAULT 0 NOT NULL,
  utilidad_positiva integer DEFAULT 0 NOT NULL,
  utilidad_negativa integer DEFAULT 0 NOT NULL,
  fecha_publicacion timestamp with time zone DEFAULT now(),
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  audiencia_perfiles smallint[] DEFAULT ARRAY[(2)::smallint, (3)::smallint, (4)::smallint, (5)::smallint, (6)::smallint, (7)::smallint, (8)::smallint, (9)::smallint] NOT NULL,
  fecha_revision date,
  motivo_retiro text,
  version integer DEFAULT 1 NOT NULL,
  veces_utilizado_en_tickets integer DEFAULT 0,
  tipo_plantilla character varying(50) DEFAULT 'SOLUCION'::character varying,
  clasificacion_seguridad character varying(50) DEFAULT 'INTERNO'::character varying,
  CONSTRAINT articulo_conocimiento_pkey PRIMARY KEY (id_articulo),
  CONSTRAINT articulo_conocimiento_codigo_articulo_key UNIQUE (codigo_articulo),
  CONSTRAINT articulo_conocimiento_estado_editorial_check CHECK (((estado_editorial)::text = ANY ((ARRAY['BORRADOR'::character varying, 'EN_REVISION'::character varying, 'APROBADO'::character varying, 'PUBLICADO'::character varying, 'ARCHIVADO'::character varying])::text[])))
);

-- articulo_conocimiento_historial --------------------------------------------
CREATE TABLE public.articulo_conocimiento_historial (
  id_historial integer DEFAULT nextval('articulo_conocimiento_historial_id_historial_seq'::regclass) NOT NULL,
  id_articulo integer NOT NULL,
  estado_anterior character varying(20),
  estado_nuevo character varying(20) NOT NULL,
  comentario text,
  id_usuario integer NOT NULL,
  fecha timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT articulo_conocimiento_historial_pkey PRIMARY KEY (id_historial)
);

-- articulo_conocimiento_valoracion -------------------------------------------
CREATE TABLE public.articulo_conocimiento_valoracion (
  id_valoracion integer DEFAULT nextval('articulo_conocimiento_valoracion_id_valoracion_seq'::regclass) NOT NULL,
  id_articulo integer NOT NULL,
  id_usuario integer,
  es_positivo boolean NOT NULL,
  motivo_negativo text,
  comentario text,
  ip character varying(45),
  fecha timestamp with time zone DEFAULT now(),
  CONSTRAINT articulo_conocimiento_valoracion_pkey PRIMARY KEY (id_valoracion)
);

-- auditoria_sistema ----------------------------------------------------------
CREATE TABLE public.auditoria_sistema (
  id_auditoria integer DEFAULT nextval('auditoria_sistema_id_auditoria_seq'::regclass) NOT NULL,
  id_usuario integer,
  modulo character varying(60) NOT NULL,
  accion character varying(30) NOT NULL,
  descripcion text NOT NULL,
  detalles jsonb,
  direccion_ip character varying(45),
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT auditoria_sistema_pkey PRIMARY KEY (id_auditoria)
);

-- bloqueo_edicion_concurrente ------------------------------------------------
CREATE TABLE public.bloqueo_edicion_concurrente (
  id_bloqueo integer DEFAULT nextval('bloqueo_edicion_concurrente_id_bloqueo_seq'::regclass) NOT NULL,
  recurso character varying(120) NOT NULL,
  id_usuario integer NOT NULL,
  fecha_bloqueo timestamp with time zone DEFAULT now(),
  fecha_expiracion timestamp with time zone NOT NULL,
  CONSTRAINT bloqueo_edicion_concurrente_pkey PRIMARY KEY (id_bloqueo),
  CONSTRAINT bloqueo_edicion_concurrente_recurso_key UNIQUE (recurso)
);

-- cab_reunion ----------------------------------------------------------------
CREATE TABLE public.cab_reunion (
  id_reunion integer DEFAULT nextval('cab_reunion_id_reunion_seq'::regclass) NOT NULL,
  titulo character varying(200) NOT NULL,
  fecha_reunion timestamp with time zone NOT NULL,
  tipo character varying(20) DEFAULT 'ORDINARIA'::character varying NOT NULL,
  estado character varying(20) DEFAULT 'PROGRAMADA'::character varying NOT NULL,
  agenda jsonb DEFAULT '[]'::jsonb NOT NULL,
  acta text,
  id_convocante integer NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT cab_reunion_pkey PRIMARY KEY (id_reunion),
  CONSTRAINT cab_reunion_estado_check CHECK (((estado)::text = ANY ((ARRAY['PROGRAMADA'::character varying, 'REALIZADA'::character varying, 'CANCELADA'::character varying])::text[]))),
  CONSTRAINT cab_reunion_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['ORDINARIA'::character varying, 'EXTRAORDINARIA'::character varying, 'EMERGENCIA'::character varying])::text[])))
);
CREATE INDEX idx_cab_reunion_fecha ON public.cab_reunion USING btree (fecha_reunion) WHERE (estado_registro = true);

-- cambio ---------------------------------------------------------------------
CREATE TABLE public.cambio (
  id_cambio integer DEFAULT nextval('cambio_id_cambio_seq'::regclass) NOT NULL,
  codigo_cambio character varying(30) NOT NULL,
  titulo character varying(255) NOT NULL,
  descripcion text NOT NULL,
  tipo_cambio character varying(20) NOT NULL,
  id_impacto integer,
  id_urgencia integer,
  id_prioridad integer,
  id_estado integer DEFAULT 1 NOT NULL,
  justificacion text NOT NULL,
  plan_implementacion text NOT NULL,
  plan_reversion text NOT NULL,
  plan_pruebas text,
  ventana_inicio timestamp with time zone NOT NULL,
  ventana_fin timestamp with time zone NOT NULL,
  id_ci_afectado integer,
  id_problema_origen integer,
  id_incidente_origen integer,
  id_usuario_solicitante integer NOT NULL,
  id_usuario_responsable integer,
  resultado_pir text,
  incidentes_inducidos integer DEFAULT 0,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  campos_adicionales jsonb DEFAULT '{}'::jsonb NOT NULL,
  id_solicitud_origen integer,
  CONSTRAINT cambio_pkey PRIMARY KEY (id_cambio),
  CONSTRAINT cambio_codigo_cambio_key UNIQUE (codigo_cambio),
  CONSTRAINT cambio_tipo_cambio_check CHECK (((tipo_cambio)::text = ANY ((ARRAY['ESTANDAR'::character varying, 'NORMAL'::character varying, 'EMERGENCIA'::character varying])::text[])))
);
CREATE INDEX idx_cambio_incidente_origen ON public.cambio USING btree (id_incidente_origen) WHERE (id_incidente_origen IS NOT NULL);
CREATE INDEX idx_cambio_solicitud_origen ON public.cambio USING btree (id_solicitud_origen) WHERE (id_solicitud_origen IS NOT NULL);

-- cambio_aprobacion ----------------------------------------------------------
CREATE TABLE public.cambio_aprobacion (
  id_cambio_aprobacion integer DEFAULT nextval('cambio_aprobacion_id_cambio_aprobacion_seq'::regclass) NOT NULL,
  id_cambio integer NOT NULL,
  id_usuario_aprobador integer NOT NULL,
  decision character varying(20) NOT NULL,
  comentario text NOT NULL,
  fecha_decision timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT cambio_aprobacion_pkey PRIMARY KEY (id_cambio_aprobacion),
  CONSTRAINT cambio_aprobacion_decision_check CHECK (((decision)::text = ANY ((ARRAY['APROBADO'::character varying, 'RECHAZADO'::character varying, 'OBSERVADO'::character varying])::text[])))
);

-- cambio_catalogo_elemento ---------------------------------------------------
CREATE TABLE public.cambio_catalogo_elemento (
  id_elemento integer DEFAULT nextval('cambio_catalogo_elemento_id_elemento_seq'::regclass) NOT NULL,
  catalogo character varying(60) NOT NULL,
  id_padre integer,
  codigo character varying(60) NOT NULL,
  nombre character varying(150) NOT NULL,
  descripcion text,
  color character varying(30) DEFAULT '#475569'::character varying,
  orden integer DEFAULT 0,
  activo boolean DEFAULT true,
  es_sistema boolean DEFAULT false,
  atributos jsonb DEFAULT '{}'::jsonb,
  cantidad_usos integer DEFAULT 0,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now(),
  CONSTRAINT cambio_catalogo_elemento_pkey PRIMARY KEY (id_elemento),
  CONSTRAINT uq_cambio_catalogo_codigo UNIQUE (catalogo, codigo)
);
CREATE INDEX idx_cambio_cat_item ON public.cambio_catalogo_elemento USING btree (catalogo, activo, orden);

-- cambio_enterado ------------------------------------------------------------
CREATE TABLE public.cambio_enterado (
  id_enterado integer DEFAULT nextval('cambio_enterado_id_enterado_seq'::regclass) NOT NULL,
  id_cambio integer NOT NULL,
  id_usuario integer NOT NULL,
  fecha_enterado timestamp with time zone DEFAULT now() NOT NULL,
  observacion text,
  CONSTRAINT cambio_enterado_pkey PRIMARY KEY (id_enterado),
  CONSTRAINT uq_cambio_enterado_usuario UNIQUE (id_cambio, id_usuario)
);

-- cambio_modelo_estandar -----------------------------------------------------
CREATE TABLE public.cambio_modelo_estandar (
  id_modelo integer DEFAULT nextval('cambio_modelo_estandar_id_modelo_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(150) NOT NULL,
  descripcion text,
  categoria_id integer,
  estado character varying(30) DEFAULT 'BORRADOR'::character varying,
  version_modelo integer DEFAULT 1,
  propietario_id integer,
  vigencia_desde date,
  vigencia_hasta date,
  servicios_aplicables jsonb DEFAULT '[]'::jsonb,
  clases_ci_aplicables jsonb DEFAULT '[]'::jsonb,
  entornos_permitidos jsonb DEFAULT '["produccion", "preproduccion", "pruebas", "desarrollo"]'::jsonb,
  riesgo_fijo character varying(20) DEFAULT 'bajo'::character varying,
  autorizacion_automatica boolean DEFAULT true,
  etapa_minima_id character varying(50),
  lista_elegibilidad jsonb DEFAULT '[]'::jsonb,
  contenido_prellenado jsonb DEFAULT '{}'::jsonb,
  campos_bloqueados jsonb DEFAULT '[]'::jsonb,
  ventanas_permitidas jsonb DEFAULT '[]'::jsonb,
  anticipacion_horas integer DEFAULT 24,
  limite_frecuencia_ci integer DEFAULT 5,
  paquete_tareas jsonb DEFAULT '[]'::jsonb,
  lista_verificacion jsonb DEFAULT '[]'::jsonb,
  control_calidad_activo boolean DEFAULT true,
  umbral_tasa_fallo_pct numeric DEFAULT 10.0,
  umbral_fallos_consecutivos integer DEFAULT 2,
  dias_observacion_calidad integer DEFAULT 90,
  revision_periodica_meses integer DEFAULT 6,
  fecha_ultima_revision timestamp with time zone,
  veces_usado integer DEFAULT 0,
  veces_exitoso integer DEFAULT 0,
  veces_fallido integer DEFAULT 0,
  incidentes_asociados integer DEFAULT 0,
  ultimo_uso timestamp with time zone,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now(),
  CONSTRAINT cambio_modelo_estandar_pkey PRIMARY KEY (id_modelo),
  CONSTRAINT cambio_modelo_estandar_codigo_key UNIQUE (codigo)
);

-- campana_inventario ---------------------------------------------------------
CREATE TABLE public.campana_inventario (
  id_campana integer DEFAULT nextval('campana_inventario_id_campana_seq'::regclass) NOT NULL,
  codigo character varying(40) NOT NULL,
  nombre character varying(200) NOT NULL,
  descripcion text,
  alcance character varying(200),
  fecha_inicio date,
  fecha_fin date,
  estado character varying(20) DEFAULT 'ABIERTA'::character varying NOT NULL,
  id_responsable integer,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT campana_inventario_pkey PRIMARY KEY (id_campana),
  CONSTRAINT campana_inventario_codigo_key UNIQUE (codigo)
);

-- campana_inventario_elemento ------------------------------------------------
CREATE TABLE public.campana_inventario_elemento (
  id_elemento integer DEFAULT nextval('campana_inventario_elemento_id_elemento_seq'::regclass) NOT NULL,
  id_campana integer NOT NULL,
  id_activo integer NOT NULL,
  estado_verificacion character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
  id_usuario_verifica integer,
  fecha_verificacion timestamp with time zone,
  observacion text,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT campana_inventario_elemento_pkey PRIMARY KEY (id_elemento)
);
CREATE INDEX idx_campana_item_campana ON public.campana_inventario_elemento USING btree (id_campana);

-- campo_personalizado --------------------------------------------------------
CREATE TABLE public.campo_personalizado (
  id_campo integer DEFAULT nextval('campo_personalizado_id_campo_seq'::regclass) NOT NULL,
  entidad character varying(50) DEFAULT 'problema'::character varying NOT NULL,
  codigo character varying(60) NOT NULL,
  etiqueta character varying(80) NOT NULL,
  descripcion text,
  tipo character varying(40) NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  propiedades jsonb DEFAULT '{}'::jsonb NOT NULL,
  formularios_visibles jsonb DEFAULT '["registro", "edicion"]'::jsonb NOT NULL,
  pestana_vista character varying(50) DEFAULT 'detalle'::character varying,
  seccion character varying(50) DEFAULT 'A. Identificación'::character varying,
  obligatorio character varying(20) DEFAULT 'no'::character varying,
  reglas_condicionales jsonb DEFAULT '[]'::jsonb,
  orden integer DEFAULT 1,
  veces_usado integer DEFAULT 0,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT campo_personalizado_pkey PRIMARY KEY (id_campo),
  CONSTRAINT uq_campo_entidad_codigo UNIQUE (entidad, codigo)
);

-- categoria_ticket -----------------------------------------------------------
CREATE TABLE public.categoria_ticket (
  id_categoria integer DEFAULT nextval('categoria_ticket_id_categoria_seq'::regclass) NOT NULL,
  id_tipo_ticket integer,
  nombre character varying(60) NOT NULL,
  descripcion character varying(200),
  estado_registro boolean DEFAULT true NOT NULL,
  id_padre integer,
  codigo_corto character varying(10),
  sla_predeterminado_respuesta integer DEFAULT 4 NOT NULL,
  sla_predeterminado_resolucion integer DEFAULT 24 NOT NULL,
  CONSTRAINT categoria_ticket_pkey PRIMARY KEY (id_categoria)
);
CREATE UNIQUE INDEX uq_categoria_id_tipo ON public.categoria_ticket USING btree (id_categoria, id_tipo_ticket);
CREATE UNIQUE INDEX uq_categoria_tipo_codigo ON public.categoria_ticket USING btree (id_tipo_ticket, codigo_corto);

-- ci_relacion ----------------------------------------------------------------
CREATE TABLE public.ci_relacion (
  id_ci_padre integer NOT NULL,
  id_ci_hijo integer NOT NULL,
  tipo_relacion character varying(50) NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT ci_relacion_pkey PRIMARY KEY (id_ci_padre, id_ci_hijo)
);

-- cmdb_actualizacion ---------------------------------------------------------
CREATE TABLE public.cmdb_actualizacion (
  id_actualizacion integer DEFAULT nextval('cmdb_actualizacion_id_actualizacion_seq'::regclass) NOT NULL,
  id_cambio integer,
  id_ci integer,
  tipo_operacion character varying(30) NOT NULL,
  detalle text,
  estado character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
  id_usuario_aplica integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_aplicacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT cmdb_actualizacion_pkey PRIMARY KEY (id_actualizacion)
);

-- cmdb_inexactitud -----------------------------------------------------------
CREATE TABLE public.cmdb_inexactitud (
  id_inexactitud integer DEFAULT nextval('cmdb_inexactitud_id_inexactitud_seq'::regclass) NOT NULL,
  id_ci integer,
  descripcion text NOT NULL,
  id_usuario_reporta integer,
  estado character varying(20) DEFAULT 'REPORTADA'::character varying NOT NULL,
  id_usuario_asigna integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_resolucion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT cmdb_inexactitud_pkey PRIMARY KEY (id_inexactitud)
);
CREATE INDEX idx_cmdb_inexactitud_ci ON public.cmdb_inexactitud USING btree (id_ci);

-- cmdb_linea_base ------------------------------------------------------------
CREATE TABLE public.cmdb_linea_base (
  id_linea_base integer DEFAULT nextval('cmdb_linea_base_id_linea_base_seq'::regclass) NOT NULL,
  nombre character varying(200) NOT NULL,
  descripcion text,
  id_ci integer,
  instantanea jsonb,
  total_elementos integer DEFAULT 0 NOT NULL,
  id_usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT cmdb_linea_base_pkey PRIMARY KEY (id_linea_base)
);

-- comentario_ticket ----------------------------------------------------------
CREATE TABLE public.comentario_ticket (
  id_comentario integer DEFAULT nextval('comentario_ticket_id_comentario_seq'::regclass) NOT NULL,
  id_ticket integer NOT NULL,
  id_usuario integer NOT NULL,
  comentario text NOT NULL,
  es_interno boolean DEFAULT false NOT NULL,
  id_estado_cambiado integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT comentario_ticket_pkey PRIMARY KEY (id_comentario)
);
CREATE INDEX idx_comentario_ticket ON public.comentario_ticket USING btree (id_ticket);

-- comprobante_proveedor ------------------------------------------------------
CREATE TABLE public.comprobante_proveedor (
  id_comprobante integer DEFAULT nextval('comprobante_proveedor_id_comprobante_seq'::regclass) NOT NULL,
  codigo character varying(20) NOT NULL,
  id_proveedor integer NOT NULL,
  id_recepcion integer,
  id_contrato integer,
  id_departamento_empresa integer,
  tipo_documento character varying(2) NOT NULL,
  serie character varying(4) NOT NULL,
  correlativo character varying(10),
  fecha_emision date NOT NULL,
  fecha_vencimiento date,
  moneda character varying(3) DEFAULT 'PEN'::character varying NOT NULL,
  forma_pago character varying(10) DEFAULT 'Contado'::character varying NOT NULL,
  subtotal numeric(14,2) DEFAULT 0 NOT NULL,
  igv numeric(14,2) DEFAULT 0 NOT NULL,
  total numeric(14,2) DEFAULT 0 NOT NULL,
  estado character varying(15) DEFAULT 'BORRADOR'::character varying NOT NULL,
  id_documento_api integer,
  estado_sunat character varying(30),
  codigo_respuesta_sunat character varying(20),
  mensaje_sunat text,
  fecha_envio_sunat timestamp with time zone,
  conformidad character varying(12) DEFAULT 'PENDIENTE'::character varying NOT NULL,
  observacion_conformidad text,
  id_usuario_conformidad integer,
  fecha_conformidad timestamp with time zone,
  observaciones text,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT comprobante_proveedor_pkey PRIMARY KEY (id_comprobante),
  CONSTRAINT comprobante_proveedor_codigo_key UNIQUE (codigo),
  CONSTRAINT comprobante_proveedor_conformidad_check CHECK (((conformidad)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'CONFORME'::character varying, 'OBSERVADO'::character varying])::text[]))),
  CONSTRAINT comprobante_proveedor_estado_check CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'REGISTRADO'::character varying, 'ACEPTADO'::character varying, 'RECHAZADO'::character varying, 'ERROR'::character varying, 'ANULADO'::character varying])::text[]))),
  CONSTRAINT comprobante_proveedor_forma_pago_check CHECK (((forma_pago)::text = ANY ((ARRAY['Contado'::character varying, 'Credito'::character varying])::text[]))),
  CONSTRAINT comprobante_proveedor_moneda_check CHECK (((moneda)::text = ANY ((ARRAY['PEN'::character varying, 'USD'::character varying])::text[]))),
  CONSTRAINT comprobante_proveedor_tipo_documento_check CHECK (((tipo_documento)::text = ANY ((ARRAY['01'::character varying, '03'::character varying])::text[])))
);
CREATE INDEX ix_comprobante_proveedor_area ON public.comprobante_proveedor USING btree (id_departamento_empresa);
CREATE INDEX ix_comprobante_proveedor_estado ON public.comprobante_proveedor USING btree (estado, conformidad);
CREATE INDEX ix_comprobante_proveedor_proveedor ON public.comprobante_proveedor USING btree (id_proveedor);
ALTER TABLE public.comprobante_proveedor ENABLE ROW LEVEL SECURITY;

-- comprobante_proveedor_archivo ----------------------------------------------
CREATE TABLE public.comprobante_proveedor_archivo (
  id_archivo integer DEFAULT nextval('comprobante_proveedor_archivo_id_archivo_seq'::regclass) NOT NULL,
  id_comprobante integer NOT NULL,
  tipo character varying(3) NOT NULL,
  nombre character varying(120) NOT NULL,
  tipo_contenido character varying(100) NOT NULL,
  tamano_bytes integer NOT NULL,
  huella_sha256 character(64) NOT NULL,
  contenido bytea NOT NULL,
  origen character varying(100),
  id_usuario integer,
  fecha_almacenamiento timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT comprobante_proveedor_archivo_pkey PRIMARY KEY (id_archivo),
  CONSTRAINT ux_comprobante_archivo_tipo UNIQUE (id_comprobante, tipo),
  CONSTRAINT comprobante_proveedor_archivo_tamano_bytes_check CHECK ((tamano_bytes > 0)),
  CONSTRAINT comprobante_proveedor_archivo_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['xml'::character varying, 'cdr'::character varying, 'pdf'::character varying])::text[])))
);
CREATE INDEX ix_comprobante_archivo_comprobante ON public.comprobante_proveedor_archivo USING btree (id_comprobante);
ALTER TABLE public.comprobante_proveedor_archivo ENABLE ROW LEVEL SECURITY;

-- comprobante_proveedor_detalle ----------------------------------------------
CREATE TABLE public.comprobante_proveedor_detalle (
  id_detalle integer DEFAULT nextval('comprobante_proveedor_detalle_id_detalle_seq'::regclass) NOT NULL,
  id_comprobante integer NOT NULL,
  id_activo integer,
  codigo character varying(50) NOT NULL,
  descripcion character varying(500) NOT NULL,
  unidad character varying(3) DEFAULT 'NIU'::character varying NOT NULL,
  cantidad numeric(12,3) NOT NULL,
  valor_unitario numeric(14,4) NOT NULL,
  porcentaje_igv numeric(5,2) DEFAULT 18 NOT NULL,
  tip_afe_igv character varying(2) DEFAULT '10'::character varying NOT NULL,
  subtotal numeric(14,2) DEFAULT 0 NOT NULL,
  igv numeric(14,2) DEFAULT 0 NOT NULL,
  total numeric(14,2) DEFAULT 0 NOT NULL,
  CONSTRAINT comprobante_proveedor_detalle_pkey PRIMARY KEY (id_detalle),
  CONSTRAINT comprobante_proveedor_detalle_cantidad_check CHECK ((cantidad > (0)::numeric)),
  CONSTRAINT comprobante_proveedor_detalle_valor_unitario_check CHECK ((valor_unitario >= (0)::numeric))
);
CREATE INDEX ix_comprobante_detalle_comprobante ON public.comprobante_proveedor_detalle USING btree (id_comprobante);
ALTER TABLE public.comprobante_proveedor_detalle ENABLE ROW LEVEL SECURITY;

-- comprobante_proveedor_evento -----------------------------------------------
CREATE TABLE public.comprobante_proveedor_evento (
  id_evento integer DEFAULT nextval('comprobante_proveedor_evento_id_evento_seq'::regclass) NOT NULL,
  id_comprobante integer NOT NULL,
  accion character varying(40) NOT NULL,
  estado_anterior character varying(15),
  estado_nuevo character varying(15),
  detalle jsonb,
  id_usuario integer,
  id_perfil integer,
  fecha timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT comprobante_proveedor_evento_pkey PRIMARY KEY (id_evento)
);
CREATE INDEX ix_comprobante_evento_comprobante ON public.comprobante_proveedor_evento USING btree (id_comprobante, fecha);
ALTER TABLE public.comprobante_proveedor_evento ENABLE ROW LEVEL SECURITY;

-- configuracion_modulo_versiones ---------------------------------------------
CREATE TABLE public.configuracion_modulo_versiones (
  id_version integer DEFAULT nextval('configuracion_modulo_versiones_id_version_seq'::regclass) NOT NULL,
  modulo character varying(50) NOT NULL,
  pantalla character varying(50) NOT NULL,
  pestana character varying(50) NOT NULL,
  numero_version integer DEFAULT 1 NOT NULL,
  es_publicada boolean DEFAULT false NOT NULL,
  es_borrador boolean DEFAULT true NOT NULL,
  instantanea jsonb NOT NULL,
  diferencias jsonb,
  motivo text,
  impacto_resumen text,
  id_usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT configuracion_modulo_versiones_pkey PRIMARY KEY (id_version)
);
CREATE INDEX idx_config_mod_versiones_lookup ON public.configuracion_modulo_versiones USING btree (modulo, pantalla, pestana, es_publicada, es_borrador);

-- configuracion_rfc ----------------------------------------------------------
CREATE TABLE public.configuracion_rfc (
  id_configuracion smallint DEFAULT 1 NOT NULL,
  perfiles_solicitantes smallint[] DEFAULT ARRAY[(2)::smallint, (8)::smallint] NOT NULL,
  exige_ci boolean DEFAULT false NOT NULL,
  exige_plan_pruebas boolean DEFAULT false NOT NULL,
  permite_emergencia boolean DEFAULT true NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now() NOT NULL,
  tipos_rfc text[] DEFAULT ARRAY['ESTANDAR'::text, 'NORMAL'::text, 'EMERGENCIA'::text] NOT NULL,
  campos_personalizados jsonb DEFAULT '[]'::jsonb NOT NULL,
  exige_reversion boolean DEFAULT true NOT NULL,
  duracion_maxima_horas smallint DEFAULT 24 NOT NULL,
  CONSTRAINT configuracion_rfc_pkey PRIMARY KEY (id_configuracion),
  CONSTRAINT configuracion_rfc_id_configuracion_check CHECK ((id_configuracion = 1))
);

-- configuracion_sistema ------------------------------------------------------
CREATE TABLE public.configuracion_sistema (
  clave character varying(100) NOT NULL,
  categoria character varying(50) NOT NULL,
  descripcion character varying(255),
  valor jsonb NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now(),
  CONSTRAINT configuracion_sistema_pkey PRIMARY KEY (clave)
);

-- contrato_ti ----------------------------------------------------------------
CREATE TABLE public.contrato_ti (
  id_contrato integer DEFAULT nextval('contrato_ti_id_contrato_seq'::regclass) NOT NULL,
  codigo character varying(40) NOT NULL,
  nombre character varying(200) NOT NULL,
  id_proveedor integer,
  tipo character varying(40),
  descripcion text,
  fecha_inicio date,
  fecha_fin date,
  monto numeric(14,2),
  moneda character varying(10) DEFAULT 'PEN'::character varying,
  cobertura text,
  renovacion_automatica boolean DEFAULT false NOT NULL,
  dias_aviso integer DEFAULT 30 NOT NULL,
  estado character varying(20) DEFAULT 'VIGENTE'::character varying NOT NULL,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT contrato_ti_pkey PRIMARY KEY (id_contrato),
  CONSTRAINT contrato_ti_codigo_key UNIQUE (codigo)
);

-- departamento_empresa -------------------------------------------------------
CREATE TABLE public.departamento_empresa (
  id_departamento_empresa integer DEFAULT nextval('departamento_empresa_id_departamento_empresa_seq'::regclass) NOT NULL,
  codigo character varying(30) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  estado_registro boolean DEFAULT true NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT departamento_empresa_pkey PRIMARY KEY (id_departamento_empresa),
  CONSTRAINT departamento_empresa_codigo_key UNIQUE (codigo),
  CONSTRAINT departamento_empresa_nombre_key UNIQUE (nombre)
);

-- departamento_ti ------------------------------------------------------------
CREATE TABLE public.departamento_ti (
  id_departamento integer DEFAULT nextval('departamento_ti_id_departamento_seq'::regclass) NOT NULL,
  codigo character varying(20) NOT NULL,
  nombre character varying(80) NOT NULL,
  descripcion text,
  id_supervisor integer,
  estado_registro boolean DEFAULT true NOT NULL,
  tiempo_ola_horas integer DEFAULT 8 NOT NULL,
  tiempo_ola_critico_hrs integer DEFAULT 2 NOT NULL,
  CONSTRAINT departamento_ti_pkey PRIMARY KEY (id_departamento),
  CONSTRAINT departamento_ti_codigo_key UNIQUE (codigo)
);

-- ecab_decision --------------------------------------------------------------
CREATE TABLE public.ecab_decision (
  id_ecab integer DEFAULT nextval('ecab_decision_id_ecab_seq'::regclass) NOT NULL,
  id_cambio integer NOT NULL,
  decision character varying(20) NOT NULL,
  condiciones text,
  plazo_horas integer,
  revision_retroactiva boolean DEFAULT true NOT NULL,
  id_aprobador integer NOT NULL,
  fecha_decision timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT ecab_decision_pkey PRIMARY KEY (id_ecab),
  CONSTRAINT ecab_decision_decision_check CHECK (((decision)::text = ANY ((ARRAY['APROBADO'::character varying, 'RECHAZADO'::character varying])::text[])))
);

-- elemento_configuracion -----------------------------------------------------
CREATE TABLE public.elemento_configuracion (
  id_ci integer DEFAULT nextval('elemento_configuracion_id_ci_seq'::regclass) NOT NULL,
  id_activo integer,
  codigo_ci character varying(50) NOT NULL,
  nombre character varying(150) NOT NULL,
  tipo_ci character varying(50) NOT NULL,
  ambiente character varying(20) NOT NULL,
  ip_principal character varying(45),
  version_software character varying(50),
  criticidad character varying(20) NOT NULL,
  id_departamento_soporte integer,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  motivo_inactivacion text,
  fecha_inactivacion timestamp with time zone,
  usuario_inactivacion integer,
  CONSTRAINT elemento_configuracion_pkey PRIMARY KEY (id_ci),
  CONSTRAINT elemento_configuracion_codigo_ci_key UNIQUE (codigo_ci),
  CONSTRAINT elemento_configuracion_ambiente_check CHECK (((ambiente)::text = ANY ((ARRAY['PRODUCCION'::character varying, 'QA'::character varying, 'DESARROLLO'::character varying])::text[]))),
  CONSTRAINT elemento_configuracion_criticidad_check CHECK (((criticidad)::text = ANY ((ARRAY['CRITICA'::character varying, 'ALTA'::character varying, 'MEDIA'::character varying, 'BAJA'::character varying])::text[])))
);

-- error_conocido -------------------------------------------------------------
CREATE TABLE public.error_conocido (
  id_error_conocido integer DEFAULT nextval('error_conocido_id_error_conocido_seq'::regclass) NOT NULL,
  id_problema integer NOT NULL,
  codigo_kedb character varying(30) NOT NULL,
  titulo character varying(255) NOT NULL,
  sintomas text NOT NULL,
  solucion_temporal text NOT NULL,
  solucion_definitiva text,
  fecha_publicacion timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT error_conocido_pkey PRIMARY KEY (id_error_conocido),
  CONSTRAINT error_conocido_codigo_kedb_key UNIQUE (codigo_kedb)
);

-- estado_ticket --------------------------------------------------------------
CREATE TABLE public.estado_ticket (
  id_estado integer DEFAULT nextval('estado_ticket_id_estado_seq'::regclass) NOT NULL,
  codigo character varying(20) NOT NULL,
  nombre character varying(30) NOT NULL,
  orden smallint NOT NULL,
  es_terminal boolean DEFAULT false NOT NULL,
  pausa_sla boolean DEFAULT false NOT NULL,
  color character varying(20) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT estado_ticket_pkey PRIMARY KEY (id_estado),
  CONSTRAINT estado_ticket_codigo_key UNIQUE (codigo)
);

-- impacto_ticket -------------------------------------------------------------
CREATE TABLE public.impacto_ticket (
  id_impacto integer DEFAULT nextval('impacto_ticket_id_impacto_seq'::regclass) NOT NULL,
  nivel smallint NOT NULL,
  nombre character varying(30) NOT NULL,
  descripcion character varying(200) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT impacto_ticket_pkey PRIMARY KEY (id_impacto),
  CONSTRAINT impacto_ticket_nivel_key UNIQUE (nivel)
);

-- importacion_activos --------------------------------------------------------
CREATE TABLE public.importacion_activos (
  id_importacion integer DEFAULT nextval('importacion_activos_id_importacion_seq'::regclass) NOT NULL,
  nombre_archivo character varying(300),
  total_filas integer DEFAULT 0 NOT NULL,
  filas_validas integer DEFAULT 0 NOT NULL,
  filas_invalidas integer DEFAULT 0 NOT NULL,
  estado character varying(20) DEFAULT 'VALIDADO'::character varying NOT NULL,
  detalle jsonb,
  id_usuario integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_aplicacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT importacion_activos_pkey PRIMARY KEY (id_importacion)
);

-- incidente_mayor ------------------------------------------------------------
CREATE TABLE public.incidente_mayor (
  id_incidente_mayor integer DEFAULT nextval('incidente_mayor_id_incidente_mayor_seq'::regclass) NOT NULL,
  codigo character varying(30) NOT NULL,
  titulo character varying(200) NOT NULL,
  descripcion text,
  severidad character varying(10) DEFAULT 'P1'::character varying NOT NULL,
  id_ticket integer,
  id_departamento integer,
  estado character varying(20) DEFAULT 'ABIERTO'::character varying NOT NULL,
  sala_virtual text,
  comunicados jsonb DEFAULT '[]'::jsonb NOT NULL,
  id_usuario_declara integer NOT NULL,
  id_usuario_cierra integer,
  fecha_declaracion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_cierre timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  id_problema integer,
  involucrados jsonb DEFAULT '[]'::jsonb,
  CONSTRAINT incidente_mayor_pkey PRIMARY KEY (id_incidente_mayor),
  CONSTRAINT incidente_mayor_codigo_key UNIQUE (codigo),
  CONSTRAINT incidente_mayor_estado_check CHECK (((estado)::text = ANY ((ARRAY['ABIERTO'::character varying, 'MITIGADO'::character varying, 'CERRADO'::character varying])::text[]))),
  CONSTRAINT incidente_mayor_severidad_check CHECK (((severidad)::text = ANY ((ARRAY['P1'::character varying, 'P2'::character varying])::text[])))
);
CREATE INDEX idx_incidente_mayor_problema ON public.incidente_mayor USING btree (id_problema);

-- informe_auditoria ----------------------------------------------------------
CREATE TABLE public.informe_auditoria (
  id_informe integer DEFAULT nextval('informe_auditoria_id_informe_seq'::regclass) NOT NULL,
  codigo_informe character varying(30) NOT NULL,
  titulo character varying(200) NOT NULL,
  periodo character varying(60) NOT NULL,
  hallazgos text NOT NULL,
  recomendaciones text,
  estado character varying(20) DEFAULT 'BORRADOR'::character varying NOT NULL,
  id_auditor integer NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_cierre timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT informe_auditoria_pkey PRIMARY KEY (id_informe),
  CONSTRAINT informe_auditoria_codigo_informe_key UNIQUE (codigo_informe),
  CONSTRAINT informe_auditoria_estado_check CHECK (((estado)::text = ANY ((ARRAY['BORRADOR'::character varying, 'EMITIDO'::character varying, 'CERRADO'::character varying])::text[])))
);
CREATE INDEX idx_informe_auditoria_auditor ON public.informe_auditoria USING btree (id_auditor) WHERE (estado_registro = true);

-- licencia_asignacion --------------------------------------------------------
CREATE TABLE public.licencia_asignacion (
  id_asignacion integer DEFAULT nextval('licencia_asignacion_id_asignacion_seq'::regclass) NOT NULL,
  id_licencia integer NOT NULL,
  id_usuario integer,
  id_activo integer,
  fecha_asignacion date DEFAULT CURRENT_DATE NOT NULL,
  fecha_devolucion date,
  motivo_devolucion text,
  id_usuario_registro integer NOT NULL,
  CONSTRAINT licencia_asignacion_pkey PRIMARY KEY (id_asignacion),
  CONSTRAINT licencia_asignacion_check CHECK (((id_usuario IS NOT NULL) OR (id_activo IS NOT NULL))),
  CONSTRAINT licencia_asignacion_check1 CHECK (((fecha_devolucion IS NULL) OR (fecha_devolucion >= fecha_asignacion)))
);
CREATE UNIQUE INDEX uq_licencia_asignacion_activo_activa ON public.licencia_asignacion USING btree (id_licencia, id_activo) WHERE ((fecha_devolucion IS NULL) AND (id_activo IS NOT NULL));
CREATE UNIQUE INDEX uq_licencia_asignacion_usuario_activa ON public.licencia_asignacion USING btree (id_licencia, id_usuario) WHERE ((fecha_devolucion IS NULL) AND (id_usuario IS NOT NULL));

-- licencia_software ----------------------------------------------------------
CREATE TABLE public.licencia_software (
  id_licencia integer DEFAULT nextval('licencia_software_id_licencia_seq'::regclass) NOT NULL,
  nombre_software character varying(150) NOT NULL,
  fabricante character varying(100) NOT NULL,
  clave_licencia character varying(255),
  tipo_licencia character varying(50) NOT NULL,
  cantidad_adquirida integer NOT NULL,
  cantidad_en_uso integer DEFAULT 0 NOT NULL,
  fecha_vencimiento date,
  costo_anual numeric(12,2),
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT licencia_software_pkey PRIMARY KEY (id_licencia)
);

-- mantenimiento_activo -------------------------------------------------------
CREATE TABLE public.mantenimiento_activo (
  id_mantenimiento integer DEFAULT nextval('mantenimiento_activo_id_mantenimiento_seq'::regclass) NOT NULL,
  id_activo integer NOT NULL,
  tipo character varying(20) DEFAULT 'PREVENTIVO'::character varying NOT NULL,
  descripcion text,
  proveedor character varying(200),
  fecha_programada date,
  fecha_ejecucion date,
  costo numeric(12,2),
  estado character varying(20) DEFAULT 'PROGRAMADO'::character varying NOT NULL,
  id_usuario_responsable integer,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT mantenimiento_activo_pkey PRIMARY KEY (id_mantenimiento)
);
CREATE INDEX idx_mantenimiento_activo ON public.mantenimiento_activo USING btree (id_activo);

-- matriz_prioridad_institucional ---------------------------------------------
CREATE TABLE public.matriz_prioridad_institucional (
  id_celda integer DEFAULT nextval('matriz_prioridad_institucional_id_celda_seq'::regclass) NOT NULL,
  entidad character varying(50) DEFAULT 'compartida'::character varying NOT NULL,
  nivel_impacto integer NOT NULL,
  nivel_urgencia integer NOT NULL,
  id_prioridad integer NOT NULL,
  fecha_modificacion timestamp with time zone DEFAULT now(),
  CONSTRAINT matriz_prioridad_institucional_pkey PRIMARY KEY (id_celda),
  CONSTRAINT uq_matriz_entidad_celda UNIQUE (entidad, nivel_impacto, nivel_urgencia),
  CONSTRAINT matriz_prioridad_institucional_nivel_impacto_check CHECK (((nivel_impacto >= 1) AND (nivel_impacto <= 3))),
  CONSTRAINT matriz_prioridad_institucional_nivel_urgencia_check CHECK (((nivel_urgencia >= 1) AND (nivel_urgencia <= 3)))
);

-- modelo_activo --------------------------------------------------------------
CREATE TABLE public.modelo_activo (
  id_modelo integer DEFAULT nextval('modelo_activo_id_modelo_seq'::regclass) NOT NULL,
  id_tipo_activo integer NOT NULL,
  fabricante character varying(120) NOT NULL,
  nombre_modelo character varying(160) NOT NULL,
  atributos jsonb DEFAULT '[]'::jsonb NOT NULL,
  vida_util_meses smallint,
  metodo_depreciacion character varying(20) DEFAULT 'LINEAL'::character varying NOT NULL,
  valor_residual_pct numeric(5,2) DEFAULT 0 NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT modelo_activo_pkey PRIMARY KEY (id_modelo),
  CONSTRAINT modelo_activo_id_tipo_activo_fabricante_nombre_modelo_key UNIQUE (id_tipo_activo, fabricante, nombre_modelo),
  CONSTRAINT modelo_activo_metodo_depreciacion_check CHECK (((metodo_depreciacion)::text = ANY ((ARRAY['LINEAL'::character varying, 'NINGUNA'::character varying])::text[]))),
  CONSTRAINT modelo_activo_valor_residual_pct_check CHECK (((valor_residual_pct >= (0)::numeric) AND (valor_residual_pct <= (100)::numeric))),
  CONSTRAINT modelo_activo_vida_util_meses_check CHECK ((vida_util_meses > 0))
);

-- motivo_espera_ticket -------------------------------------------------------
CREATE TABLE public.motivo_espera_ticket (
  id_motivo_espera integer DEFAULT nextval('motivo_espera_ticket_id_motivo_espera_seq'::regclass) NOT NULL,
  nombre character varying(80) NOT NULL,
  descripcion character varying(200) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT motivo_espera_ticket_pkey PRIMARY KEY (id_motivo_espera)
);

-- opciones_menu --------------------------------------------------------------
CREATE TABLE public.opciones_menu (
  id_opcion_menu integer DEFAULT nextval('opciones_menu_id_opcion_menu_seq'::regclass) NOT NULL,
  nombre character varying(120) NOT NULL,
  url_menu character varying(255) NOT NULL,
  descripcion character varying(255),
  id_padre integer,
  nivel smallint DEFAULT 1 NOT NULL,
  orden smallint DEFAULT 1 NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  permiso_requerido character varying(100),
  modulo_requerido character varying(50),
  condicion_nivel jsonb,
  contador_clave character varying(50),
  bloqueado boolean DEFAULT false,
  abierto_por_defecto boolean DEFAULT false,
  CONSTRAINT opciones_menu_pkey PRIMARY KEY (id_opcion_menu),
  CONSTRAINT opciones_menu_nivel_check CHECK (((nivel >= 1) AND (nivel <= 5)))
);
CREATE INDEX idx_opciones_menu_padre ON public.opciones_menu USING btree (id_padre);

-- opciones_menu_perfiles -----------------------------------------------------
CREATE TABLE public.opciones_menu_perfiles (
  id_opcion_menu integer NOT NULL,
  id_perfil integer NOT NULL,
  orden smallint DEFAULT 1 NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT opciones_menu_perfiles_pkey PRIMARY KEY (id_opcion_menu, id_perfil)
);
ALTER TABLE public.opciones_menu_perfiles ENABLE ROW LEVEL SECURITY;

-- opciones_menu_vistas_perfiles ----------------------------------------------
CREATE TABLE public.opciones_menu_vistas_perfiles (
  id_opcion_menu integer NOT NULL,
  id_perfil integer NOT NULL,
  vista character varying(100) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  creado_en timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
  CONSTRAINT opciones_menu_vistas_perfiles_pkey PRIMARY KEY (id_opcion_menu, id_perfil, vista)
);
CREATE INDEX idx_omvp_perfil_opcion ON public.opciones_menu_vistas_perfiles USING btree (id_perfil, id_opcion_menu, estado_registro);

-- perfiles -------------------------------------------------------------------
CREATE TABLE public.perfiles (
  id_perfil integer DEFAULT nextval('perfiles_id_perfil_seq'::regclass) NOT NULL,
  nombre character varying(50) NOT NULL,
  descripcion character varying(500),
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT perfiles_pkey PRIMARY KEY (id_perfil)
);

-- prioridad_ticket -----------------------------------------------------------
CREATE TABLE public.prioridad_ticket (
  id_prioridad integer DEFAULT nextval('prioridad_ticket_id_prioridad_seq'::regclass) NOT NULL,
  codigo character varying(10) NOT NULL,
  nombre character varying(30) NOT NULL,
  nivel smallint NOT NULL,
  tiempo_resolucion_horas integer NOT NULL,
  tiempo_primera_respuesta_hrs integer NOT NULL,
  color character varying(20) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT prioridad_ticket_pkey PRIMARY KEY (id_prioridad),
  CONSTRAINT prioridad_ticket_codigo_key UNIQUE (codigo),
  CONSTRAINT prioridad_ticket_nivel_key UNIQUE (nivel)
);

-- problema -------------------------------------------------------------------
CREATE TABLE public.problema (
  id_problema integer DEFAULT nextval('problema_id_problema_seq'::regclass) NOT NULL,
  codigo_problema character varying(30) NOT NULL,
  titulo character varying(255) NOT NULL,
  descripcion text NOT NULL,
  id_impacto integer,
  id_urgencia integer,
  id_prioridad integer,
  id_estado integer DEFAULT 1 NOT NULL,
  causa_raiz text,
  metodo_analisis character varying(60) DEFAULT 'metodo_5_porques'::character varying,
  solucion_temporal text,
  es_error_conocido boolean DEFAULT false NOT NULL,
  id_ci_afectado integer,
  id_usuario_asignado integer,
  id_departamento integer,
  solucion_definitiva text,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  id_categoria integer,
  origen character varying(50),
  id_causa_categoria integer,
  CONSTRAINT problema_pkey PRIMARY KEY (id_problema),
  CONSTRAINT problema_codigo_problema_key UNIQUE (codigo_problema)
);

-- problema_analisis ----------------------------------------------------------
CREATE TABLE public.problema_analisis (
  id_analisis integer DEFAULT nextval('problema_analisis_id_analisis_seq'::regclass) NOT NULL,
  id_problema integer NOT NULL,
  metodo character varying(60) DEFAULT 'metodo_5_porques'::character varying NOT NULL,
  cinco_porques jsonb,
  ishikawa jsonb,
  linea_tiempo jsonb,
  conclusion text,
  id_usuario integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT problema_analisis_pkey PRIMARY KEY (id_analisis)
);
CREATE INDEX idx_problema_analisis_problema ON public.problema_analisis USING btree (id_problema);

-- problema_categoria ---------------------------------------------------------
CREATE TABLE public.problema_categoria (
  id_categoria integer DEFAULT nextval('problema_categoria_id_categoria_seq'::regclass) NOT NULL,
  id_padre integer,
  codigo character varying(60) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  color character varying(20) DEFAULT '#2563eb'::character varying,
  orden integer DEFAULT 1 NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  id_departamento_defecto integer,
  id_usuario_defecto integer,
  id_servicio_defecto integer,
  id_plantilla_defecto integer,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT problema_categoria_pkey PRIMARY KEY (id_categoria),
  CONSTRAINT problema_categoria_codigo_key UNIQUE (codigo)
);

-- problema_causa_raiz_categoria ----------------------------------------------
CREATE TABLE public.problema_causa_raiz_categoria (
  id_causa_categoria integer DEFAULT nextval('problema_causa_raiz_categoria_id_causa_categoria_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  color character varying(20) DEFAULT '#d97706'::character varying,
  orden integer DEFAULT 1 NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  sugiere_rfc boolean DEFAULT false NOT NULL,
  descripcion_ejemplo text,
  CONSTRAINT problema_causa_raiz_categoria_pkey PRIMARY KEY (id_causa_categoria),
  CONSTRAINT problema_causa_raiz_categoria_codigo_key UNIQUE (codigo)
);

-- problema_cierre_aprobacion -------------------------------------------------
CREATE TABLE public.problema_cierre_aprobacion (
  id_cierre integer DEFAULT nextval('problema_cierre_aprobacion_id_cierre_seq'::regclass) NOT NULL,
  id_problema integer NOT NULL,
  decision character varying(20) NOT NULL,
  riesgo_aceptado text,
  comentario text,
  id_aprobador integer NOT NULL,
  fecha_decision timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT problema_cierre_aprobacion_pkey PRIMARY KEY (id_cierre),
  CONSTRAINT problema_cierre_aprobacion_decision_check CHECK (((decision)::text = ANY ((ARRAY['APROBADO'::character varying, 'RECHAZADO'::character varying])::text[])))
);
CREATE INDEX idx_problema_cierre_problema ON public.problema_cierre_aprobacion USING btree (id_problema);

-- problema_codigo_cierre -----------------------------------------------------
CREATE TABLE public.problema_codigo_cierre (
  id_codigo_cierre integer DEFAULT nextval('problema_codigo_cierre_id_codigo_cierre_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  color character varying(20) DEFAULT '#059669'::character varying,
  orden integer DEFAULT 1 NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  requiere_solucion_permanente boolean DEFAULT false NOT NULL,
  requiere_rfc_cerrada boolean DEFAULT false NOT NULL,
  requiere_error_conocido boolean DEFAULT false NOT NULL,
  cuenta_como_exito boolean DEFAULT true NOT NULL,
  requiere_aprobacion_supervisor boolean DEFAULT false NOT NULL,
  CONSTRAINT problema_codigo_cierre_pkey PRIMARY KEY (id_codigo_cierre),
  CONSTRAINT problema_codigo_cierre_codigo_key UNIQUE (codigo)
);

-- problema_estado ------------------------------------------------------------
CREATE TABLE public.problema_estado (
  id_estado integer DEFAULT nextval('problema_estado_id_estado_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(60) NOT NULL,
  tipo character varying(30) NOT NULL,
  color character varying(20) DEFAULT '#3b82f6'::character varying NOT NULL,
  reloj_diagnostico character varying(20) DEFAULT 'corre'::character varying NOT NULL,
  reloj_resolucion character varying(20) DEFAULT 'corre'::character varying NOT NULL,
  cuenta_como_abierto boolean DEFAULT true NOT NULL,
  permite_edicion character varying(30) DEFAULT 'si'::character varying NOT NULL,
  descripcion text,
  orden integer DEFAULT 1 NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT problema_estado_pkey PRIMARY KEY (id_estado),
  CONSTRAINT problema_estado_codigo_key UNIQUE (codigo),
  CONSTRAINT problema_estado_permite_edicion_check CHECK (((permite_edicion)::text = ANY ((ARRAY['si'::character varying, 'solo_comentarios'::character varying, 'no'::character varying])::text[]))),
  CONSTRAINT problema_estado_reloj_diagnostico_check CHECK (((reloj_diagnostico)::text = ANY ((ARRAY['corre'::character varying, 'pausado'::character varying, 'detenido'::character varying])::text[]))),
  CONSTRAINT problema_estado_reloj_resolucion_check CHECK (((reloj_resolucion)::text = ANY ((ARRAY['corre'::character varying, 'pausado'::character varying, 'detenido'::character varying])::text[]))),
  CONSTRAINT problema_estado_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['inicial'::character varying, 'en_curso'::character varying, 'en_pausa'::character varying, 'resuelto'::character varying, 'final'::character varying])::text[])))
);

-- problema_incidente ---------------------------------------------------------
CREATE TABLE public.problema_incidente (
  id_problema integer NOT NULL,
  id_ticket integer NOT NULL,
  fecha_asociacion timestamp with time zone DEFAULT now(),
  CONSTRAINT problema_incidente_pkey PRIMARY KEY (id_problema, id_ticket)
);

-- problema_metodo_analisis ---------------------------------------------------
CREATE TABLE public.problema_metodo_analisis (
  id_metodo integer DEFAULT nextval('problema_metodo_analisis_id_metodo_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  color character varying(20) DEFAULT '#6366f1'::character varying,
  orden integer DEFAULT 1 NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  plantilla_ayuda text,
  CONSTRAINT problema_metodo_analisis_pkey PRIMARY KEY (id_metodo),
  CONSTRAINT problema_metodo_analisis_codigo_key UNIQUE (codigo)
);

-- problema_objetivo_tiempo ---------------------------------------------------
CREATE TABLE public.problema_objetivo_tiempo (
  id_objetivo integer DEFAULT nextval('problema_objetivo_tiempo_id_objetivo_seq'::regclass) NOT NULL,
  id_prioridad integer NOT NULL,
  primera_respuesta_horas integer DEFAULT 4 NOT NULL,
  diagnostico_horas integer DEFAULT 72 NOT NULL,
  resolucion_total_horas integer DEFAULT 240 NOT NULL,
  descripcion_operativa text,
  umbrales_alerta jsonb DEFAULT '[50, 75, 90]'::jsonb NOT NULL,
  fecha_modificacion timestamp with time zone DEFAULT now(),
  CONSTRAINT problema_objetivo_tiempo_pkey PRIMARY KEY (id_objetivo),
  CONSTRAINT problema_objetivo_tiempo_id_prioridad_key UNIQUE (id_prioridad)
);

-- problema_origen ------------------------------------------------------------
CREATE TABLE public.problema_origen (
  id_origen integer DEFAULT nextval('problema_origen_id_origen_seq'::regclass) NOT NULL,
  codigo character varying(60) NOT NULL,
  nombre character varying(120) NOT NULL,
  descripcion text,
  color character varying(20) DEFAULT '#475569'::character varying,
  orden integer DEFAULT 1 NOT NULL,
  activo boolean DEFAULT true NOT NULL,
  es_sistema boolean DEFAULT false NOT NULL,
  requiere_incidentes boolean DEFAULT false NOT NULL,
  es_proactivo boolean DEFAULT false NOT NULL,
  CONSTRAINT problema_origen_pkey PRIMARY KEY (id_origen),
  CONSTRAINT problema_origen_codigo_key UNIQUE (codigo)
);

-- proveedor_ti ---------------------------------------------------------------
CREATE TABLE public.proveedor_ti (
  id_proveedor integer DEFAULT nextval('proveedor_ti_id_proveedor_seq'::regclass) NOT NULL,
  codigo_proveedor character varying(30) NOT NULL,
  nombre character varying(160) NOT NULL,
  tipo_servicio character varying(100) NOT NULL,
  contacto_nombre character varying(120),
  contacto_correo character varying(160),
  contacto_telefono character varying(40),
  numero_contrato character varying(80),
  fecha_inicio date,
  fecha_vencimiento date,
  servicio_soportado character varying(180),
  compromiso_sla text,
  evaluacion_desempeno smallint,
  estado character varying(16) DEFAULT 'ACTIVO'::character varying NOT NULL,
  observaciones text,
  usuario_creacion integer NOT NULL,
  usuario_modificacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  ruc character varying(11),
  razon_social character varying(255),
  CONSTRAINT proveedor_ti_pkey PRIMARY KEY (id_proveedor),
  CONSTRAINT proveedor_ti_codigo_proveedor_key UNIQUE (codigo_proveedor),
  CONSTRAINT ck_proveedor_ti_ruc_formato CHECK (((ruc IS NULL) OR ((ruc)::text ~ '^(10|15|17|20)[0-9]{9}$'::text))),
  CONSTRAINT proveedor_ti_check CHECK (((fecha_vencimiento IS NULL) OR (fecha_inicio IS NULL) OR (fecha_vencimiento >= fecha_inicio))),
  CONSTRAINT proveedor_ti_estado_check CHECK (((estado)::text = ANY ((ARRAY['ACTIVO'::character varying, 'EN_REVISION'::character varying, 'VENCIDO'::character varying, 'INACTIVO'::character varying])::text[]))),
  CONSTRAINT proveedor_ti_evaluacion_desempeno_check CHECK (((evaluacion_desempeno >= 1) AND (evaluacion_desempeno <= 5)))
);
CREATE INDEX idx_proveedor_ti_vencimiento ON public.proveedor_ti USING btree (fecha_vencimiento) WHERE (estado_registro = true);
CREATE UNIQUE INDEX ux_proveedor_ti_ruc ON public.proveedor_ti USING btree (ruc) WHERE ((ruc IS NOT NULL) AND (estado_registro = true));

-- recepcion_activo -----------------------------------------------------------
CREATE TABLE public.recepcion_activo (
  id_recepcion integer DEFAULT nextval('recepcion_activo_id_recepcion_seq'::regclass) NOT NULL,
  codigo character varying(40) NOT NULL,
  id_proveedor integer,
  documento character varying(120),
  id_solicitud_origen integer,
  fecha_recepcion date,
  total_elementos integer DEFAULT 0 NOT NULL,
  estado character varying(20) DEFAULT 'RECIBIDO'::character varying NOT NULL,
  id_usuario integer,
  detalle jsonb,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT recepcion_activo_pkey PRIMARY KEY (id_recepcion),
  CONSTRAINT recepcion_activo_codigo_key UNIQUE (codigo)
);

-- registro_acceso ------------------------------------------------------------
CREATE TABLE public.registro_acceso (
  id_registro integer DEFAULT nextval('registro_acceso_id_registro_seq'::regclass) NOT NULL,
  id_usuario integer,
  correo_intento character varying(40),
  exitoso boolean NOT NULL,
  ip character varying(45),
  fecha timestamp without time zone DEFAULT now() NOT NULL,
  CONSTRAINT registro_acceso_pkey PRIMARY KEY (id_registro)
);

-- renovacion_contrato --------------------------------------------------------
CREATE TABLE public.renovacion_contrato (
  id_renovacion integer DEFAULT nextval('renovacion_contrato_id_renovacion_seq'::regclass) NOT NULL,
  id_contrato integer NOT NULL,
  fecha_solicitud timestamp with time zone DEFAULT now() NOT NULL,
  monto_propuesto numeric(14,2),
  estado character varying(20) DEFAULT 'SOLICITADA'::character varying NOT NULL,
  id_usuario_solicita integer,
  comentario text,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT renovacion_contrato_pkey PRIMARY KEY (id_renovacion)
);

-- servicio_catalogo ----------------------------------------------------------
CREATE TABLE public.servicio_catalogo (
  id_servicio integer DEFAULT nextval('servicio_catalogo_id_servicio_seq'::regclass) NOT NULL,
  codigo_servicio character varying(30) NOT NULL,
  id_tipo_ticket integer NOT NULL,
  id_categoria integer,
  nombre character varying(100) NOT NULL,
  descripcion_comercial text NOT NULL,
  entregable text NOT NULL,
  requiere_aprobacion boolean DEFAULT false NOT NULL,
  sla_horas_resolucion integer NOT NULL,
  sla_horas_respuesta integer NOT NULL,
  costo_referencial numeric(10,2) DEFAULT 0.00,
  icono character varying(50) DEFAULT 'servicio'::character varying,
  estado_registro boolean DEFAULT true NOT NULL,
  motivo_inactivacion text,
  fecha_inactivacion timestamp with time zone,
  usuario_inactivacion integer,
  esquema_formulario jsonb DEFAULT '[]'::jsonb NOT NULL,
  id_departamento_resolutor integer,
  reglas_escalamiento jsonb DEFAULT '[]'::jsonb NOT NULL,
  es_critico boolean DEFAULT false NOT NULL,
  responsable_servicio_id integer,
  plantilla jsonb DEFAULT '{}'::jsonb NOT NULL,
  CONSTRAINT servicio_catalogo_pkey PRIMARY KEY (id_servicio),
  CONSTRAINT servicio_catalogo_codigo_servicio_key UNIQUE (codigo_servicio)
);
COMMENT ON COLUMN public.servicio_catalogo.plantilla IS 'Valores que el formulario llena al elegir el servicio: descripcion, id_impacto, id_urgencia, justificacion, id_ci, tipos_activo[]';

-- servicio_catalogo_perfiles -------------------------------------------------
CREATE TABLE public.servicio_catalogo_perfiles (
  id_servicio integer NOT NULL,
  id_perfil integer NOT NULL,
  CONSTRAINT servicio_catalogo_perfiles_pkey PRIMARY KEY (id_servicio, id_perfil)
);

-- servicio_flujo_paso --------------------------------------------------------
CREATE TABLE public.servicio_flujo_paso (
  id_paso integer DEFAULT nextval('servicio_flujo_paso_id_paso_seq'::regclass) NOT NULL,
  id_servicio integer NOT NULL,
  orden smallint NOT NULL,
  codigo_paso character varying(30) NOT NULL,
  nombre_paso character varying(60) NOT NULL,
  rol_ejecutor character varying(30) NOT NULL,
  es_compuerta_aprobacion boolean DEFAULT false NOT NULL,
  pausa_sla boolean DEFAULT false NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT servicio_flujo_paso_pkey PRIMARY KEY (id_paso)
);

-- software_autorizado --------------------------------------------------------
CREATE TABLE public.software_autorizado (
  id_software integer DEFAULT nextval('software_autorizado_id_software_seq'::regclass) NOT NULL,
  nombre character varying(200) NOT NULL,
  fabricante character varying(150),
  version character varying(60),
  categoria character varying(80),
  licencia_requerida boolean DEFAULT false NOT NULL,
  estado character varying(20) DEFAULT 'AUTORIZADO'::character varying NOT NULL,
  id_usuario_aprueba integer,
  fecha_aprobacion timestamp with time zone,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT software_autorizado_pkey PRIMARY KEY (id_software)
);

-- solicitud_baja_activo ------------------------------------------------------
CREATE TABLE public.solicitud_baja_activo (
  id_solicitud integer DEFAULT nextval('solicitud_baja_activo_id_solicitud_seq'::regclass) NOT NULL,
  id_activo integer NOT NULL,
  motivo text NOT NULL,
  estado character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
  id_usuario_solicita integer NOT NULL,
  id_usuario_resuelve integer,
  comentario_resolucion text,
  fecha_solicitud timestamp with time zone DEFAULT now() NOT NULL,
  fecha_resolucion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  destino_final character varying(60),
  borrado_seguro boolean,
  acta text,
  fecha_disposicion timestamp with time zone,
  CONSTRAINT solicitud_baja_activo_pkey PRIMARY KEY (id_solicitud)
);

-- tecnico_ausencias ----------------------------------------------------------
CREATE TABLE public.tecnico_ausencias (
  id_ausencia integer DEFAULT nextval('tecnico_ausencias_id_ausencia_seq'::regclass) NOT NULL,
  id_usuario_tecnico integer NOT NULL,
  fecha_desde timestamp with time zone NOT NULL,
  fecha_hasta timestamp with time zone NOT NULL,
  motivo character varying(255) NOT NULL,
  registrado_por integer,
  fecha_registro timestamp with time zone DEFAULT now(),
  estado_registro boolean DEFAULT true NOT NULL,
  id_usuario_reemplazo integer,
  CONSTRAINT tecnico_ausencias_pkey PRIMARY KEY (id_ausencia)
);
CREATE INDEX idx_tecnico_ausencias_tecnico_fechas ON public.tecnico_ausencias USING btree (id_usuario_tecnico, fecha_desde, fecha_hasta) WHERE (estado_registro = true);

-- tecnico_detalle ------------------------------------------------------------
CREATE TABLE public.tecnico_detalle (
  id_tecnico_detalle integer DEFAULT nextval('tecnico_detalle_id_tecnico_detalle_seq'::regclass) NOT NULL,
  id_usuario integer NOT NULL,
  id_departamento integer NOT NULL,
  nivel_soporte smallint DEFAULT 1 NOT NULL,
  capacidad_maxima_tickets integer DEFAULT 8 NOT NULL,
  estado_operativo character varying(20) DEFAULT 'DISPONIBLE'::character varying NOT NULL,
  especialidad_principal character varying(100),
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT tecnico_detalle_pkey PRIMARY KEY (id_tecnico_detalle),
  CONSTRAINT tecnico_detalle_id_usuario_key UNIQUE (id_usuario),
  CONSTRAINT tecnico_detalle_nivel_soporte_check CHECK ((nivel_soporte = ANY (ARRAY[1, 2, 3])))
);

-- tecnico_recordatorios ------------------------------------------------------
CREATE TABLE public.tecnico_recordatorios (
  id_recordatorio integer DEFAULT nextval('tecnico_recordatorios_id_recordatorio_seq'::regclass) NOT NULL,
  id_usuario integer NOT NULL,
  titulo character varying(255) NOT NULL,
  fecha_hora timestamp with time zone NOT NULL,
  repeticion character varying(20) DEFAULT 'NINGUNA'::character varying,
  objeto_tipo character varying(50),
  objeto_id character varying(50),
  completado boolean DEFAULT false,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT tecnico_recordatorios_pkey PRIMARY KEY (id_recordatorio)
);

-- ticket ---------------------------------------------------------------------
CREATE TABLE public.ticket (
  id_ticket integer DEFAULT nextval('ticket_id_ticket_seq'::regclass) NOT NULL,
  codigo_ticket character varying(30) NOT NULL,
  titulo character varying(150) NOT NULL,
  descripcion text NOT NULL,
  id_tipo_ticket integer NOT NULL,
  id_categoria integer NOT NULL,
  id_impacto integer NOT NULL,
  id_urgencia integer NOT NULL,
  id_prioridad integer NOT NULL,
  id_estado integer NOT NULL,
  id_motivo_espera integer,
  id_usuario_solicitante integer NOT NULL,
  id_usuario_asignado integer,
  solucion_aplicada text,
  motivo_cancelacion text,
  fecha_limite_sla timestamp with time zone NOT NULL,
  fecha_primera_respuesta timestamp with time zone,
  fecha_resolucion timestamp with time zone,
  fecha_cierre timestamp with time zone,
  sla_cumplido boolean,
  usuario_creacion integer,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  id_servicio integer,
  id_departamento integer,
  canal_comunicacion character varying(30) DEFAULT 'PORTAL_WEB'::character varying NOT NULL,
  categoria_resolucion character varying(60),
  calificacion_csat smallint,
  comentario_csat text,
  fecha_csat timestamp with time zone,
  tiempo_pausado_minutos integer DEFAULT 0 NOT NULL,
  fecha_ultima_pausa timestamp with time zone,
  campos_adicionales jsonb DEFAULT '{}'::jsonb,
  id_ci integer,
  fecha_reapertura timestamp with time zone,
  motivo_reapertura text,
  conteo_reaperturas integer DEFAULT 0,
  id_departamento_empresa integer,
  fecha_limite_respuesta_sla timestamp with time zone,
  CONSTRAINT ticket_pkey PRIMARY KEY (id_ticket),
  CONSTRAINT ticket_codigo_ticket_key UNIQUE (codigo_ticket),
  CONSTRAINT ticket_calificacion_csat_check CHECK (((calificacion_csat >= 1) AND (calificacion_csat <= 5)))
);
CREATE INDEX idx_ticket_asignado ON public.ticket USING btree (id_usuario_asignado);
CREATE INDEX idx_ticket_codigo ON public.ticket USING btree (codigo_ticket);
CREATE INDEX idx_ticket_departamento ON public.ticket USING btree (id_departamento);
CREATE INDEX idx_ticket_estado ON public.ticket USING btree (id_estado);
CREATE INDEX idx_ticket_prioridad ON public.ticket USING btree (id_prioridad);
CREATE INDEX idx_ticket_servicio ON public.ticket USING btree (id_servicio);
CREATE INDEX idx_ticket_solicitante ON public.ticket USING btree (id_usuario_solicitante);
CREATE INDEX idx_ticket_tipo ON public.ticket USING btree (id_tipo_ticket);

-- ticket_aprobacion ----------------------------------------------------------
CREATE TABLE public.ticket_aprobacion (
  id_ticket_aprobacion integer DEFAULT nextval('ticket_aprobacion_id_ticket_aprobacion_seq'::regclass) NOT NULL,
  id_ticket integer NOT NULL,
  id_usuario_aprobador integer NOT NULL,
  id_paso_flujo integer,
  estado_decision character varying(20) NOT NULL,
  comentario text,
  fecha_decision timestamp with time zone DEFAULT now() NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT ticket_aprobacion_pkey PRIMARY KEY (id_ticket_aprobacion)
);
CREATE INDEX idx_ticket_aprobacion_ticket ON public.ticket_aprobacion USING btree (id_ticket);

-- ticket_incidente -----------------------------------------------------------
CREATE TABLE public.ticket_incidente (
  id_ticket integer NOT NULL,
  id_problema integer,
  es_incidente_mayor boolean DEFAULT false NOT NULL,
  CONSTRAINT ticket_incidente_pkey PRIMARY KEY (id_ticket)
);

-- ticket_solicitud -----------------------------------------------------------
CREATE TABLE public.ticket_solicitud (
  id_ticket integer NOT NULL,
  estado_aprobacion character varying(30) DEFAULT 'NO_APLICA'::character varying NOT NULL,
  id_paso_actual integer,
  CONSTRAINT ticket_solicitud_pkey PRIMARY KEY (id_ticket)
);

-- tipo_activo_catalogo -------------------------------------------------------
CREATE TABLE public.tipo_activo_catalogo (
  id_tipo_activo integer DEFAULT nextval('tipo_activo_catalogo_id_tipo_activo_seq'::regclass) NOT NULL,
  codigo character varying(40) NOT NULL,
  nombre character varying(120) NOT NULL,
  clase character varying(16) NOT NULL,
  atributos jsonb DEFAULT '[]'::jsonb NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT tipo_activo_catalogo_pkey PRIMARY KEY (id_tipo_activo),
  CONSTRAINT tipo_activo_catalogo_codigo_key UNIQUE (codigo),
  CONSTRAINT tipo_activo_catalogo_clase_check CHECK (((clase)::text = ANY ((ARRAY['HARDWARE'::character varying, 'SOFTWARE'::character varying])::text[])))
);

-- tipo_ci --------------------------------------------------------------------
CREATE TABLE public.tipo_ci (
  id_tipo_ci integer DEFAULT nextval('tipo_ci_id_tipo_ci_seq'::regclass) NOT NULL,
  codigo character varying(30) NOT NULL,
  nombre character varying(80) NOT NULL,
  descripcion text,
  categoria character varying(50) NOT NULL,
  icono character varying(50) DEFAULT 'server'::character varying,
  atributos_requeridos jsonb DEFAULT '[]'::jsonb,
  reglas_impacto jsonb DEFAULT '[]'::jsonb,
  estado_registro boolean DEFAULT true,
  fecha_creacion timestamp with time zone DEFAULT now(),
  CONSTRAINT tipo_ci_pkey PRIMARY KEY (id_tipo_ci),
  CONSTRAINT tipo_ci_codigo_key UNIQUE (codigo)
);

-- tipo_ticket ----------------------------------------------------------------
CREATE TABLE public.tipo_ticket (
  id_tipo_ticket integer DEFAULT nextval('tipo_ticket_id_tipo_ticket_seq'::regclass) NOT NULL,
  codigo character varying(20) NOT NULL,
  nombre character varying(50) NOT NULL,
  descripcion character varying(250) NOT NULL,
  prefijo_codigo character varying(5) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT tipo_ticket_pkey PRIMARY KEY (id_tipo_ticket),
  CONSTRAINT tipo_ticket_codigo_key UNIQUE (codigo)
);

-- transicion_activo ----------------------------------------------------------
CREATE TABLE public.transicion_activo (
  estado_origen character varying(30) NOT NULL,
  estado_destino character varying(30) NOT NULL,
  requiere_motivo boolean DEFAULT false NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT transicion_activo_pkey PRIMARY KEY (estado_origen, estado_destino)
);

-- ubicacion ------------------------------------------------------------------
CREATE TABLE public.ubicacion (
  id_ubicacion integer DEFAULT nextval('ubicacion_id_ubicacion_seq'::regclass) NOT NULL,
  codigo character varying(50) NOT NULL,
  nombre character varying(150) NOT NULL,
  id_padre integer,
  tipo_nivel character varying(50) DEFAULT 'SEDE'::character varying NOT NULL,
  direccion text,
  id_responsable integer,
  id_departamento integer,
  capacidad_u integer,
  coordenadas text,
  notas text,
  ruta_completa text,
  activo boolean DEFAULT true NOT NULL,
  fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
  CONSTRAINT ubicacion_pkey PRIMARY KEY (id_ubicacion),
  CONSTRAINT ubicacion_codigo_key UNIQUE (codigo)
);

-- urgencia_ticket ------------------------------------------------------------
CREATE TABLE public.urgencia_ticket (
  id_urgencia integer DEFAULT nextval('urgencia_ticket_id_urgencia_seq'::regclass) NOT NULL,
  nivel smallint NOT NULL,
  nombre character varying(30) NOT NULL,
  descripcion character varying(200) NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT urgencia_ticket_pkey PRIMARY KEY (id_urgencia),
  CONSTRAINT urgencia_ticket_nivel_key UNIQUE (nivel)
);

-- usuario --------------------------------------------------------------------
CREATE TABLE public.usuario (
  id_usuario integer DEFAULT nextval('usuario_id_usuario_seq'::regclass) NOT NULL,
  dni character varying(15) NOT NULL,
  nombres character varying(40) NOT NULL,
  apellido_paterno character varying(40) NOT NULL,
  apellido_materno character varying(40),
  celular character varying(15),
  correo_electronico character varying(40) NOT NULL,
  clave character varying(255) NOT NULL,
  intentos_fallidos smallint DEFAULT 0 NOT NULL,
  bloqueado_hasta timestamp without time zone,
  usuario_creacion integer,
  fecha_creacion timestamp without time zone DEFAULT now() NOT NULL,
  usuario_modificacion integer,
  fecha_modificacion timestamp without time zone,
  estado_registro boolean DEFAULT true NOT NULL,
  cuenta_bloqueada boolean DEFAULT false NOT NULL,
  correo_personal character varying(100),
  id_departamento integer,
  id_departamento_empresa integer,
  nivel_prioridad integer DEFAULT 5,
  debe_cambiar_clave boolean DEFAULT false NOT NULL,
  foto_perfil text,
  creado_por_grupo character varying(100) DEFAULT 'SISTEMA_LOCAL'::character varying,
  CONSTRAINT usuario_pkey PRIMARY KEY (id_usuario),
  CONSTRAINT usuario_correo_electronico_key UNIQUE (correo_electronico),
  CONSTRAINT usuario_dni_key UNIQUE (dni)
);

-- usuario_perfiles -----------------------------------------------------------
CREATE TABLE public.usuario_perfiles (
  id_usuario integer NOT NULL,
  id_perfil integer NOT NULL,
  estado_registro boolean DEFAULT true NOT NULL,
  CONSTRAINT usuario_perfiles_pkey PRIMARY KEY (id_usuario, id_perfil)
);

-- Cada secuencia pertenece a su columna ----------------------------------------
ALTER SEQUENCE public.acta_entrega_id_acta_seq OWNED BY public.acta_entrega.id_acta;
ALTER SEQUENCE public.activo_historial_id_historial_seq OWNED BY public.activo_historial.id_historial;
ALTER SEQUENCE public.activo_id_activo_seq OWNED BY public.activo.id_activo;
ALTER SEQUENCE public.adjunto_ticket_id_adjunto_seq OWNED BY public.adjunto_ticket.id_adjunto;
ALTER SEQUENCE public.api_bitacora_id_bitacora_seq OWNED BY public.api_bitacora.id_bitacora;
ALTER SEQUENCE public.api_credenciales_externas_id_credencial_seq OWNED BY public.api_credenciales_externas.id_credencial;
ALTER SEQUENCE public.api_importacion_usuario_id_detalle_seq OWNED BY public.api_importacion_usuario.id_detalle;
ALTER SEQUENCE public.api_token_acceso_id_token_seq OWNED BY public.api_token_acceso.id_token;
ALTER SEQUENCE public.aprobacion_monto_id_aprobacion_monto_seq OWNED BY public.aprobacion_monto.id_aprobacion_monto;
ALTER SEQUENCE public.articulo_conocimiento_historial_id_historial_seq OWNED BY public.articulo_conocimiento_historial.id_historial;
ALTER SEQUENCE public.articulo_conocimiento_id_articulo_seq OWNED BY public.articulo_conocimiento.id_articulo;
ALTER SEQUENCE public.articulo_conocimiento_valoracion_id_valoracion_seq OWNED BY public.articulo_conocimiento_valoracion.id_valoracion;
ALTER SEQUENCE public.auditoria_sistema_id_auditoria_seq OWNED BY public.auditoria_sistema.id_auditoria;
ALTER SEQUENCE public.bloqueo_edicion_concurrente_id_bloqueo_seq OWNED BY public.bloqueo_edicion_concurrente.id_bloqueo;
ALTER SEQUENCE public.cab_reunion_id_reunion_seq OWNED BY public.cab_reunion.id_reunion;
ALTER SEQUENCE public.cambio_aprobacion_id_cambio_aprobacion_seq OWNED BY public.cambio_aprobacion.id_cambio_aprobacion;
ALTER SEQUENCE public.cambio_catalogo_elemento_id_elemento_seq OWNED BY public.cambio_catalogo_elemento.id_elemento;
ALTER SEQUENCE public.cambio_enterado_id_enterado_seq OWNED BY public.cambio_enterado.id_enterado;
ALTER SEQUENCE public.cambio_id_cambio_seq OWNED BY public.cambio.id_cambio;
ALTER SEQUENCE public.cambio_modelo_estandar_id_modelo_seq OWNED BY public.cambio_modelo_estandar.id_modelo;
ALTER SEQUENCE public.campana_inventario_elemento_id_elemento_seq OWNED BY public.campana_inventario_elemento.id_elemento;
ALTER SEQUENCE public.campana_inventario_id_campana_seq OWNED BY public.campana_inventario.id_campana;
ALTER SEQUENCE public.campo_personalizado_id_campo_seq OWNED BY public.campo_personalizado.id_campo;
ALTER SEQUENCE public.categoria_ticket_id_categoria_seq OWNED BY public.categoria_ticket.id_categoria;
ALTER SEQUENCE public.cmdb_actualizacion_id_actualizacion_seq OWNED BY public.cmdb_actualizacion.id_actualizacion;
ALTER SEQUENCE public.cmdb_inexactitud_id_inexactitud_seq OWNED BY public.cmdb_inexactitud.id_inexactitud;
ALTER SEQUENCE public.cmdb_linea_base_id_linea_base_seq OWNED BY public.cmdb_linea_base.id_linea_base;
ALTER SEQUENCE public.comentario_ticket_id_comentario_seq OWNED BY public.comentario_ticket.id_comentario;
ALTER SEQUENCE public.comprobante_proveedor_archivo_id_archivo_seq OWNED BY public.comprobante_proveedor_archivo.id_archivo;
ALTER SEQUENCE public.comprobante_proveedor_detalle_id_detalle_seq OWNED BY public.comprobante_proveedor_detalle.id_detalle;
ALTER SEQUENCE public.comprobante_proveedor_evento_id_evento_seq OWNED BY public.comprobante_proveedor_evento.id_evento;
ALTER SEQUENCE public.comprobante_proveedor_id_comprobante_seq OWNED BY public.comprobante_proveedor.id_comprobante;
ALTER SEQUENCE public.configuracion_modulo_versiones_id_version_seq OWNED BY public.configuracion_modulo_versiones.id_version;
ALTER SEQUENCE public.contrato_ti_id_contrato_seq OWNED BY public.contrato_ti.id_contrato;
ALTER SEQUENCE public.departamento_empresa_id_departamento_empresa_seq OWNED BY public.departamento_empresa.id_departamento_empresa;
ALTER SEQUENCE public.departamento_ti_id_departamento_seq OWNED BY public.departamento_ti.id_departamento;
ALTER SEQUENCE public.ecab_decision_id_ecab_seq OWNED BY public.ecab_decision.id_ecab;
ALTER SEQUENCE public.elemento_configuracion_id_ci_seq OWNED BY public.elemento_configuracion.id_ci;
ALTER SEQUENCE public.error_conocido_id_error_conocido_seq OWNED BY public.error_conocido.id_error_conocido;
ALTER SEQUENCE public.estado_ticket_id_estado_seq OWNED BY public.estado_ticket.id_estado;
ALTER SEQUENCE public.impacto_ticket_id_impacto_seq OWNED BY public.impacto_ticket.id_impacto;
ALTER SEQUENCE public.importacion_activos_id_importacion_seq OWNED BY public.importacion_activos.id_importacion;
ALTER SEQUENCE public.incidente_mayor_id_incidente_mayor_seq OWNED BY public.incidente_mayor.id_incidente_mayor;
ALTER SEQUENCE public.informe_auditoria_id_informe_seq OWNED BY public.informe_auditoria.id_informe;
ALTER SEQUENCE public.licencia_asignacion_id_asignacion_seq OWNED BY public.licencia_asignacion.id_asignacion;
ALTER SEQUENCE public.licencia_software_id_licencia_seq OWNED BY public.licencia_software.id_licencia;
ALTER SEQUENCE public.mantenimiento_activo_id_mantenimiento_seq OWNED BY public.mantenimiento_activo.id_mantenimiento;
ALTER SEQUENCE public.matriz_prioridad_institucional_id_celda_seq OWNED BY public.matriz_prioridad_institucional.id_celda;
ALTER SEQUENCE public.modelo_activo_id_modelo_seq OWNED BY public.modelo_activo.id_modelo;
ALTER SEQUENCE public.motivo_espera_ticket_id_motivo_espera_seq OWNED BY public.motivo_espera_ticket.id_motivo_espera;
ALTER SEQUENCE public.opciones_menu_id_opcion_menu_seq OWNED BY public.opciones_menu.id_opcion_menu;
ALTER SEQUENCE public.perfiles_id_perfil_seq OWNED BY public.perfiles.id_perfil;
ALTER SEQUENCE public.prioridad_ticket_id_prioridad_seq OWNED BY public.prioridad_ticket.id_prioridad;
ALTER SEQUENCE public.problema_analisis_id_analisis_seq OWNED BY public.problema_analisis.id_analisis;
ALTER SEQUENCE public.problema_categoria_id_categoria_seq OWNED BY public.problema_categoria.id_categoria;
ALTER SEQUENCE public.problema_causa_raiz_categoria_id_causa_categoria_seq OWNED BY public.problema_causa_raiz_categoria.id_causa_categoria;
ALTER SEQUENCE public.problema_cierre_aprobacion_id_cierre_seq OWNED BY public.problema_cierre_aprobacion.id_cierre;
ALTER SEQUENCE public.problema_codigo_cierre_id_codigo_cierre_seq OWNED BY public.problema_codigo_cierre.id_codigo_cierre;
ALTER SEQUENCE public.problema_estado_id_estado_seq OWNED BY public.problema_estado.id_estado;
ALTER SEQUENCE public.problema_id_problema_seq OWNED BY public.problema.id_problema;
ALTER SEQUENCE public.problema_metodo_analisis_id_metodo_seq OWNED BY public.problema_metodo_analisis.id_metodo;
ALTER SEQUENCE public.problema_objetivo_tiempo_id_objetivo_seq OWNED BY public.problema_objetivo_tiempo.id_objetivo;
ALTER SEQUENCE public.problema_origen_id_origen_seq OWNED BY public.problema_origen.id_origen;
ALTER SEQUENCE public.proveedor_ti_id_proveedor_seq OWNED BY public.proveedor_ti.id_proveedor;
ALTER SEQUENCE public.recepcion_activo_id_recepcion_seq OWNED BY public.recepcion_activo.id_recepcion;
ALTER SEQUENCE public.registro_acceso_id_registro_seq OWNED BY public.registro_acceso.id_registro;
ALTER SEQUENCE public.renovacion_contrato_id_renovacion_seq OWNED BY public.renovacion_contrato.id_renovacion;
ALTER SEQUENCE public.servicio_catalogo_id_servicio_seq OWNED BY public.servicio_catalogo.id_servicio;
ALTER SEQUENCE public.servicio_flujo_paso_id_paso_seq OWNED BY public.servicio_flujo_paso.id_paso;
ALTER SEQUENCE public.software_autorizado_id_software_seq OWNED BY public.software_autorizado.id_software;
ALTER SEQUENCE public.solicitud_baja_activo_id_solicitud_seq OWNED BY public.solicitud_baja_activo.id_solicitud;
ALTER SEQUENCE public.tecnico_ausencias_id_ausencia_seq OWNED BY public.tecnico_ausencias.id_ausencia;
ALTER SEQUENCE public.tecnico_detalle_id_tecnico_detalle_seq OWNED BY public.tecnico_detalle.id_tecnico_detalle;
ALTER SEQUENCE public.tecnico_recordatorios_id_recordatorio_seq OWNED BY public.tecnico_recordatorios.id_recordatorio;
ALTER SEQUENCE public.ticket_aprobacion_id_ticket_aprobacion_seq OWNED BY public.ticket_aprobacion.id_ticket_aprobacion;
ALTER SEQUENCE public.ticket_id_ticket_seq OWNED BY public.ticket.id_ticket;
ALTER SEQUENCE public.tipo_activo_catalogo_id_tipo_activo_seq OWNED BY public.tipo_activo_catalogo.id_tipo_activo;
ALTER SEQUENCE public.tipo_ci_id_tipo_ci_seq OWNED BY public.tipo_ci.id_tipo_ci;
ALTER SEQUENCE public.tipo_ticket_id_tipo_ticket_seq OWNED BY public.tipo_ticket.id_tipo_ticket;
ALTER SEQUENCE public.ubicacion_id_ubicacion_seq OWNED BY public.ubicacion.id_ubicacion;
ALTER SEQUENCE public.urgencia_ticket_id_urgencia_seq OWNED BY public.urgencia_ticket.id_urgencia;
ALTER SEQUENCE public.usuario_id_usuario_seq OWNED BY public.usuario.id_usuario;

COMMIT;
