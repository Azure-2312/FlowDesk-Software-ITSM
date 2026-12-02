import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

// Límite de campos por entidad: cambios tiene su propio parámetro; el resto usa el de problemas.
async function limiteCampos(entidad: string): Promise<number> {
  const funcion = entidad === "cambio" ? "fn_configuracion_limite_campos" : "fn_configuracion_limite_campos_problema";
  const limiteRow = await llamarFuncionFila<{ valor: string }>(funcion);
  return limiteRow ? parseInt(limiteRow.valor, 10) : 30;
}

// Si se indica la entidad, el campo debe pertenecer a ella (cada módulo solo toca los suyos).
async function exigirCampoDeEntidad(idCampo: number | string, entidad?: string) {
  if (!entidad) return;
  const campo = await llamarFuncionFila<{ entidad: string }>("fn_campo_personalizado_obtener_campo_personalizado", [idCampo]);
  if (!campo) throw new ErrorDominio("Campo no encontrado", 404);
  if (campo.entidad !== entidad) throw new ErrorDominio("El campo no pertenece a este formulario", 403);
}

export async function listarCamposPersonalizados(entidad: string) {
  const campos = await llamarFuncion<any>("fn_campo_personalizado_listar_campos_personalizados", [entidad]);
  const limite = await limiteCampos(entidad);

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
  const limite = await limiteCampos(entidad);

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

export async function actualizarCampoPersonalizado(body: any, entidad?: string) {
  // Actualización por lote
  if (Array.isArray(body.campos)) {
    for (const c of body.campos) {
      if (!c.id_campo) continue;
      await exigirCampoDeEntidad(c.id_campo, entidad);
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
  if (entidad && campoActual.entidad !== entidad) {
    throw new ErrorDominio("El campo no pertenece a este formulario", 403);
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

export async function eliminarCampoPersonalizado(id: string, entidad?: string) {
  await exigirCampoDeEntidad(id, entidad);
  const campo = await llamarFuncionFila<any>("fn_campo_personalizado_obtener_campo_personalizado_eliminar", [id]);

  if (!campo) throw new ErrorDominio("Campo no encontrado", 404);

  if (campo.veces_usado > 0) {
    throw new ErrorDominio(
      `No es posible eliminar el campo '${campo.etiqueta}' (${campo.codigo}) porque está siendo utilizado en ${campo.veces_usado} registros. Solo puede desactivarlo.`
    );
  }

  await llamarProcedimiento("sp_campo_personalizado_eliminar", [id]);

  return { ok: true, mensaje: "Campo personalizado eliminado exitosamente" };
}
