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

-- Verificación
SELECT 'api_importacion_usuario' AS tabla, COUNT(*) AS filas FROM api_importacion_usuario;
