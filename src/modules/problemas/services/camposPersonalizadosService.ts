import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarCamposPersonalizados(entidad: string) {
  const campos = await llamarFuncion<any>("fn_campo_personalizado_listar_campos_personalizados", [entidad]);

  const limiteRow = await llamarFuncionFila<{ valor: string }>("fn_configuracion_limite_campos_problema");
  const limite = limiteRow ? parseInt(limiteRow.valor, 10) : 30;

  return {
    ok: true,
    campos,
    total: campos.length,
    limite,
  };
}

export async function crearCampoPersonalizado(body: any, idUsuario: number) {
  const {
    entidad = "problema",
    codigo,
    etiqueta,
    descripcion,
    tipo,
    propiedades = {},
    formularios_visibles = ["registro", "edicion"],
    pestana_vista = "detalle",
    seccion = "A. Identificación",
    obligatorio = "no",
    reglas_condicionales = [],
    orden = 1,
  } = body;

  if (!codigo || !etiqueta || !tipo) {
    throw new ErrorDominio("Código, etiqueta y tipo de control son obligatorios");
  }

  let codigoNormalizado = codigo.trim().toLowerCase();
  if (!codigoNormalizado.startsWith("cf_")) {
    codigoNormalizado = `cf_${codigoNormalizado}`;
  }

  const regexCodigo = /^cf_[a-z0-9_]{2,37}$/;
  if (!regexCodigo.test(codigoNormalizado)) {
    throw new ErrorDominio(
      "El código debe comenzar con 'cf_', usar letras minúsculas, números o guiones bajos, y tener entre 5 y 40 caracteres en total."
    );
  }

  const totalRow = await llamarFuncionFila<{ total: number }>("fn_campo_personalizado_contar", [entidad]);
  const limiteRow = await llamarFuncionFila<{ valor: string }>("fn_configuracion_limite_campos_problema");
  const limite = limiteRow ? parseInt(limiteRow.valor, 10) : 30;

  if ((totalRow?.total || 0) >= limite) {
    throw new ErrorDominio(
      `Se ha alcanzado el límite máximo de ${limite} campos personalizados para la entidad ${entidad}.`
    );
  }

  const existente = await llamarFuncionFila<{ id_campo: number }>("fn_campo_personalizado_obtener_campo_personalizado_crear", [entidad, codigoNormalizado]);
  if (existente) {
    throw new ErrorDominio(`Ya existe un campo con el código ${codigoNormalizado} para ${entidad}`);
  }

  const campoCreado = await llamarProcedimientoFila<any>("sp_campo_personalizado_crear_campo_personalizado_crear", [
      entidad,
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
      idUsuario,
    ], 17);

  return { ok: true, campo: campoCreado };
}

export async function actualizarCampoPersonalizado(body: any) {
  // Actualización por lote
  if (Array.isArray(body.campos)) {
    for (const c of body.campos) {
      if (!c.id_campo) continue;
      await llamarProcedimiento("sp_campo_personalizado_editar_en_uso", [
          c.activo !== undefined ? c.activo : null,
          c.obligatorio || null,
          c.propiedades ? JSON.stringify(c.propiedades) : null,
          c.orden !== undefined ? c.orden : null,
          c.descripcion !== undefined ? c.descripcion : null,
          c.id_campo,
        ]);
    }
    return { ok: true, mensaje: "Campos actualizados correctamente" };
  }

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
    throw new ErrorDominio("ID de campo requerido");
  }

  const campoActual = await llamarFuncionFila<any>("fn_campo_personalizado_obtener_campo_personalizado", [id_campo]);
  if (!campoActual) {
    throw new ErrorDominio("Campo no encontrado", 404);
  }

  const actualizado = await llamarProcedimientoFila<any>("sp_campo_personalizado_editar", [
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

  return { ok: true, campo: actualizado };
}

export async function eliminarCampoPersonalizado(id: string) {
  const campo = await llamarFuncionFila<any>("fn_campo_personalizado_obtener_campo_personalizado_eliminar", [id]);

  if (!campo) throw new ErrorDominio("Campo no encontrado", 404);

  if (campo.veces_usado > 0) {
    throw new ErrorDominio(
      `No es posible eliminar el campo '${campo.etiqueta}' (${campo.codigo}) porque está siendo utilizado en ${campo.veces_usado} tickets. Solo puede desactivarlo.`
    );
  }

  await llamarProcedimiento("sp_campo_personalizado_eliminar", [id]);

  return { ok: true, mensaje: "Campo personalizado eliminado exitosamente" };
}
