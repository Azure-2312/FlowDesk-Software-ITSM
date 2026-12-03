-- ============================================================================
-- 07 · TRIGGERS
-- ----------------------------------------------------------------------------
-- Funciones de trigger y los triggers que las disparan. Van al final para que no
-- actúen sobre la carga de datos de 02. Requiere 01.
--
-- Generado desde la base en producción el 03/12/2026.
-- ============================================================================

SET client_min_messages = warning;

BEGIN;

-- Funciones de trigger

CREATE OR REPLACE FUNCTION public.fn_bloquear_modificacion_archivo_cpe()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  RAISE EXCEPTION 'Los archivos de comprobantes electrónicos no se pueden modificar ni eliminar';
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_bloquear_modificacion_importacion()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  RAISE EXCEPTION 'El detalle de importaciones (api_importacion_usuario) es inmutable: no se permite UPDATE ni DELETE.';
END;
$function$;

CREATE OR REPLACE FUNCTION public.fn_proteger_bitacora()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  RAISE EXCEPTION 'VIOLACIÓN DE INTEGRIDAD: la bitácora api_bitacora es inmutable. No se permite UPDATE ni DELETE.';
END $function$;

CREATE OR REPLACE FUNCTION public.fn_ticket_subtipo()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF NEW.id_tipo_ticket = 1 THEN
        INSERT INTO ticket_incidente (id_ticket) VALUES (NEW.id_ticket)
        ON CONFLICT (id_ticket) DO NOTHING;
        DELETE FROM ticket_solicitud WHERE id_ticket = NEW.id_ticket;
    ELSIF NEW.id_tipo_ticket = 2 THEN
        INSERT INTO ticket_solicitud (id_ticket) VALUES (NEW.id_ticket)
        ON CONFLICT (id_ticket) DO NOTHING;
        DELETE FROM ticket_incidente WHERE id_ticket = NEW.id_ticket;
    END IF;
    RETURN NEW;
END;
$function$;

-- Triggers

CREATE TRIGGER trg_proteger_bitacora BEFORE DELETE OR UPDATE ON api_bitacora FOR EACH STATEMENT EXECUTE FUNCTION fn_proteger_bitacora();

CREATE TRIGGER trg_proteger_importacion_usuario BEFORE DELETE OR UPDATE ON api_importacion_usuario FOR EACH STATEMENT EXECUTE FUNCTION fn_bloquear_modificacion_importacion();

CREATE TRIGGER trg_proteger_archivo_cpe BEFORE DELETE OR UPDATE ON comprobante_proveedor_archivo FOR EACH ROW EXECUTE FUNCTION fn_bloquear_modificacion_archivo_cpe();

CREATE TRIGGER trg_ticket_subtipo AFTER INSERT OR UPDATE OF id_tipo_ticket ON ticket FOR EACH ROW EXECUTE FUNCTION fn_ticket_subtipo();

COMMIT;
