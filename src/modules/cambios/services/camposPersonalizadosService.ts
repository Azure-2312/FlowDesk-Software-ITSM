import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarCamposPersonalizadosCambio() {
  const campos = await llamarFuncion<any>("fn_campo_personalizado_listar_campos_personalizados_cambio");

  const limiteRow = await llamarFuncionFila<{ valor: string }>("fn_configuracion_limite_campos");
  const limite = limiteRow ? parseInt(limiteRow.valor, 10) : 30;

  return {
    ok: true,
    campos,
    total: campos.length,
    limite,
  };
}

export async function crearCampoPersonalizadoCambio(sesion: any, body: any) {
  const {
    codigo,
    etiqueta,
    descripcion,
    tipo,
    propiedades = {},
    formularios_visibles = ["solicitud", "edicion"],
    pestana_vista = "solicitud",
    seccion = "Sección A — Identificación",
    obligatorio = "no",
    reglas_condicionales = [],
    orden = 1,
  } = body;

  if (!codigo || !etiqueta || !tipo) {
    throw new ErrorDominio("Código, etiqueta y tipo de dato son obligatorios");
  }

  // Normalizar código con prefijo cf_
  let codigoNormalizado = codigo.trim().toLowerCase().replace(/[^a-z0-9_]/g, "_");
  if (!codigoNormalizado.startsWith("cf_")) {
    codigoNormalizado = `cf_${codigoNormalizado}`;
  }

  // Validar unicidad
  const existe = await llamarFuncionFila<{ id_campo: number }>("fn_campo_personalizado_obtener_campo_personalizado_cambio", [codigoNormalizado]);

  if (existe) {
    throw new ErrorDominio(`Ya existe un campo personalizado con el código '${codigoNormalizado}'`);
  }

  const nuevoCampo = await llamarProcedimientoFila<any>("sp_campo_personalizado_crear_campo_personalizado_cambio", [
      codigoNormalizado,
      etiqueta.trim(),
      descripcion || null,
      tipo,
      JSON.stringify(propiedades),
      JSON.stringify(formularios_visibles),
      pestana_vista,
      seccion,
      obligatorio,
      JSON.stringify(reglas_condicionales),
      orden,
      sesion.id_usuario,
    ], 17);

  return {
    ok: true,
    mensaje: "Campo personalizado creado exitosamente",
    campo: nuevoCampo,
  };
}

export async function actualizarCampoPersonalizadoCambio(sesion: any, body: any) {
  const {
    id_campo,
    etiqueta,
    descripcion,
    activo,
    propiedades,
    formularios_visibles,
    pestana_vista,
    seccion,
    obligatorio,
    reglas_condicionales,
    orden,
  } = body;

  if (!id_campo) {
    throw new ErrorDominio("id_campo es obligatorio");
  }

  const campoActualizado = await llamarProcedimientoFila<any>("sp_campo_personalizado_actualizar_campo_personalizado", [
      etiqueta ? etiqueta.trim() : null,
      descripcion !== undefined ? descripcion : null,
      activo !== undefined ? activo : null,
      propiedades ? JSON.stringify(propiedades) : null,
      formularios_visibles ? JSON.stringify(formularios_visibles) : null,
      pestana_vista || null,
      seccion || null,
      obligatorio || null,
      reglas_condicionales ? JSON.stringify(reglas_condicionales) : null,
      orden !== undefined ? orden : null,
      id_campo,
    ], 17);

  return {
    ok: true,
    mensaje: "Campo personalizado actualizado",
    campo: campoActualizado,
  };
}

export async function eliminarCampoPersonalizadoCambio(idCampo: string) {
  if (!idCampo) {
    throw new ErrorDominio("id_campo es requerido");
  }

  const campo = await llamarFuncionFila<{ id_campo: number; veces_usado: number }>("fn_campo_personalizado_usos_en_cambios", [idCampo]);

  if (!campo) {
    throw new ErrorDominio("Campo no encontrado", 404);
  }

  if (campo.veces_usado > 0) {
    // Si está en uso, solo se desactiva
    await llamarProcedimiento("sp_campo_personalizado_desactivar", [idCampo]);
    return {
      ok: true,
      mensaje: "El campo tiene datos en RFCs existentes; se ha desactivado en lugar de eliminarse para proteger la integridad.",
      desactivado: true,
    };
  }

  await llamarProcedimiento("sp_campo_personalizado_eliminar", [idCampo]);

  return {
    ok: true,
    mensaje: "Campo personalizado eliminado exitosamente.",
    eliminado: true,
  };
}
