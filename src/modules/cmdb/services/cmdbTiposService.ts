import { llamarFuncion, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarTiposCi() {
  return llamarFuncion("fn_tipo_ci_listar");
}

export async function crearTipoCi(sesion: any, body: any, ip: string) {
  const { codigo, nombre, descripcion, categoria, icono, atributos_requeridos, reglas_impacto } = body;

  if (!codigo || !nombre || !categoria) {
    throw new ErrorDominio("Código, nombre y categoría son requeridos.");
  }

  let row;
  try {
    row = await llamarProcedimientoFila("sp_tipo_ci_crear", [
        codigo.trim().toUpperCase(),
        nombre.trim(),
        descripcion?.trim() || null,
        categoria.trim().toUpperCase(),
        icono || "server",
        JSON.stringify(atributos_requeridos || []),
        JSON.stringify(reglas_impacto || []),
      ], 10);
  } catch (error: any) {
    if (error.code === "23505") {
      throw new ErrorDominio("Ya existe un tipo de CI con ese código.");
    }
    throw error;
  }

  // Registrar en auditoría
  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      sesion.id_usuario,
      "CMDB",
      "CREAR_TIPO_CI",
      `El usuario ${sesion.nombres} modeló la nueva clase de CI "${nombre}"`,
      JSON.stringify(row),
      ip,
    ]
  );

  return { mensaje: "Tipo de CI modelado exitosamente.", tipo: row };
}
