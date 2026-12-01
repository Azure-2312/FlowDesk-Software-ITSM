import { llamarFuncion, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarModelosActivo() {
  return llamarFuncion("fn_modelo_activo_listar");
}

export async function crearModeloActivo(sesion: any, body: any) {
  const {
    id_tipo_activo,
    fabricante,
    nombre_modelo,
    atributos,
    vida_util_meses,
    metodo_depreciacion,
    valor_residual_pct,
  } = body;

  if (!id_tipo_activo || !fabricante?.trim() || !nombre_modelo?.trim()) {
    throw new ErrorDominio("Tipo de activo, fabricante y nombre de modelo son requeridos.");
  }

  let row;
  try {
    row = await llamarProcedimientoFila("sp_modelo_activo_crear", [
        Number(id_tipo_activo),
        fabricante.trim(),
        nombre_modelo.trim(),
        JSON.stringify(atributos || []),
        vida_util_meses ? Number(vida_util_meses) : 36,
        metodo_depreciacion === "NINGUNA" ? "NINGUNA" : "LINEAL",
        valor_residual_pct ? Number(valor_residual_pct) : 0,
        sesion.id_usuario,
      ], 11);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe un modelo registrado con ese fabricante y nombre.");
    }
    throw error;
  }

  return { mensaje: "Modelo registrado exitosamente.", modelo: row };
}
