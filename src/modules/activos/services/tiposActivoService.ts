import { llamarFuncion, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarTiposActivo() {
  return llamarFuncion("fn_tipo_activo_catalogo_listar");
}

export async function crearTipoActivo(sesion: any, body: any) {
  const { codigo, nombre, clase, atributos } = body;

  if (!codigo?.trim() || !nombre?.trim() || !clase) {
    throw new ErrorDominio("Código, nombre y clase ('HARDWARE' o 'SOFTWARE') son requeridos.");
  }

  let row;
  try {
    row = await llamarProcedimientoFila("sp_tipo_activo_catalogo_crear", [
        codigo.trim().toUpperCase(),
        nombre.trim(),
        clase.trim().toUpperCase(),
        JSON.stringify(atributos || []),
        sesion.id_usuario,
      ], 8);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe un tipo de activo con ese código.");
    }
    throw error;
  }

  return { mensaje: "Tipo de activo registrado exitosamente.", tipo: row };
}
