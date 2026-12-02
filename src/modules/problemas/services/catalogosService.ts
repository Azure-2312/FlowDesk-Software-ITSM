import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarCatalogosProblemas(catalogo?: string | null) {
  if (catalogo === "categorias" || !catalogo) {
    const categorias = await llamarFuncion<any>("fn_problema_categoria_listar");
    if (catalogo === "categorias") return { ok: true, categorias };
  }

  if (catalogo === "origenes" || !catalogo) {
    const origenes = await llamarFuncion<any>("fn_problema_origen_listar");
    if (catalogo === "origenes") return { ok: true, origenes };
  }

  if (catalogo === "causas_raiz" || !catalogo) {
    const causas_raiz = await llamarFuncion<any>("fn_problema_causa_raiz_categoria_listar_catalogos_problemas");
    if (catalogo === "causas_raiz") return { ok: true, causas_raiz };
  }

  if (catalogo === "codigos_cierre" || !catalogo) {
    const codigos_cierre = await llamarFuncion<any>("fn_problema_codigo_cierre_listar_catalogos_problemas");
    if (catalogo === "codigos_cierre") return { ok: true, codigos_cierre };
  }

  if (catalogo === "metodos_analisis" || !catalogo) {
    const metodos_analisis = await llamarFuncion<any>("fn_problema_metodo_analisis_listar_catalogos_problemas");
    if (catalogo === "metodos_analisis") return { ok: true, metodos_analisis };
  }

  const [
    categorias,
    origenes,
    causas_raiz,
    codigos_cierre,
    metodos_analisis,
    departamentos,
    servicios,
  ] = await Promise.all([
    llamarFuncion<any>("fn_problema_categoria_listar"),
    llamarFuncion<any>("fn_problema_origen_listar"),
    llamarFuncion<any>("fn_problema_causa_raiz_categoria_activas"),
    llamarFuncion<any>("fn_problema_codigo_cierre_activos"),
    llamarFuncion<any>("fn_problema_metodo_analisis_activos"),
    llamarFuncion<any>("fn_departamento_listar_catalogos_problemas"),
    llamarFuncion<any>("fn_servicio_catalogo_listar_catalogos_problemas"),
  ]);

  return {
    ok: true,
    catalogos: {
      categorias,
      origenes,
      causas_raiz,
      codigos_cierre,
      metodos_analisis,
    },
    referencias: {
      departamentos,
      servicios,
    },
  };
}

export async function fusionarValorCatalogo(body: any) {
  const { catalogo, id_origen, id_destino } = body;

  if (!id_origen || !id_destino || id_origen === id_destino) {
    throw new ErrorDominio("Debe seleccionar un valor de origen y uno de destino distintos.");
  }

  if (catalogo === "categorias") {
    await llamarProcedimiento("sp_problema_actualizar_valor_catalogo_fusionar", [id_destino, id_origen]);
    await llamarProcedimiento("sp_problema_categoria_desactivar", [id_origen]);
    return { ok: true, mensaje: "Categorías fusionadas exitosamente." };
  }

  throw new ErrorDominio("Fusión no soportada para este catálogo.");
}

export async function crearValorCatalogo(body: any) {
  const { catalogo, item } = body;

  if (catalogo === "categorias") {
    const { id_padre, codigo, nombre, descripcion, color, id_departamento_defecto, id_servicio_defecto } = item;
    if (!codigo || !nombre) throw new ErrorDominio("Código y Nombre son obligatorios.");

    const res = await llamarProcedimientoFila<any>("sp_problema_categoria_crear", [id_padre || null, codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#2563eb", id_departamento_defecto || null, id_servicio_defecto || null], 14);

    return { ok: true, mensaje: "Categoría agregada exitosamente.", item: res };
  }

  if (catalogo === "origenes") {
    const { codigo, nombre, descripcion, color, requiere_incidentes, es_proactivo } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_origen_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#475569", Boolean(requiere_incidentes), Boolean(es_proactivo)], 10);

    return { ok: true, mensaje: "Origen agregado exitosamente.", item: res };
  }

  if (catalogo === "causas_raiz") {
    const { codigo, nombre, descripcion, color, sugiere_rfc, descripcion_ejemplo } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_causa_raiz_categoria_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#d97706", Boolean(sugiere_rfc), descripcion_ejemplo || null], 10);

    return { ok: true, mensaje: "Categoría de causa raíz agregada.", item: res };
  }

  if (catalogo === "codigos_cierre") {
    const { codigo, nombre, descripcion, color, requiere_solucion_permanente, requiere_rfc_cerrada, requiere_error_conocido, cuenta_como_exito, requiere_aprobacion_supervisor } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_codigo_cierre_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#059669", Boolean(requiere_solucion_permanente), Boolean(requiere_rfc_cerrada), Boolean(requiere_error_conocido), Boolean(cuenta_como_exito), Boolean(requiere_aprobacion_supervisor)], 13);

    return { ok: true, mensaje: "Código de cierre agregado.", item: res };
  }

  if (catalogo === "metodos_analisis") {
    const { codigo, nombre, descripcion, color, plantilla_ayuda } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_metodo_analisis_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#6366f1", plantilla_ayuda || null], 9);

    return { ok: true, mensaje: "Método de análisis agregado.", item: res };
  }

  throw new ErrorDominio("Catálogo no reconocido.");
}

export async function actualizarValorCatalogo(body: any) {
  const { catalogo, item } = body;

  if (catalogo === "categorias") {
    await llamarProcedimiento("sp_problema_categoria_actualizar", [item.nombre, item.descripcion, item.color, item.id_departamento_defecto || null, item.id_servicio_defecto || null, item.activo, item.orden || 1, item.id_categoria]);
    return { ok: true, mensaje: "Categoría actualizada." };
  }

  if (catalogo === "origenes") {
    await llamarProcedimiento("sp_problema_origen_actualizar", [item.nombre, item.descripcion, item.color, item.requiere_incidentes, item.es_proactivo, item.activo, item.orden || 1, item.id_origen]);
    return { ok: true, mensaje: "Origen actualizado." };
  }

  if (catalogo === "causas_raiz") {
    await llamarProcedimiento("sp_problema_causa_raiz_categoria_actualizar", [item.nombre, item.descripcion, item.color, item.sugiere_rfc, item.descripcion_ejemplo, item.activo, item.orden || 1, item.id_causa_categoria]);
    return { ok: true, mensaje: "Causa raíz actualizada." };
  }

  if (catalogo === "codigos_cierre") {
    await llamarProcedimiento("sp_problema_codigo_cierre_actualizar", [item.nombre, item.descripcion, item.color, item.requiere_solucion_permanente, item.requiere_rfc_cerrada, item.requiere_error_conocido, item.cuenta_como_exito, item.requiere_aprobacion_supervisor, item.activo, item.orden || 1, item.id_codigo_cierre]);
    return { ok: true, mensaje: "Código de cierre actualizado." };
  }

  if (catalogo === "metodos_analisis") {
    await llamarProcedimiento("sp_problema_metodo_analisis_actualizar", [item.nombre, item.descripcion, item.color, item.plantilla_ayuda, item.activo, item.orden || 1, item.id_metodo]);
    return { ok: true, mensaje: "Método de análisis actualizado." };
  }

  throw new ErrorDominio("Catálogo no reconocido.");
}

// Origen, método de análisis y categoría de causa raíz se guardan en cada
// problema (llave foránea): uno en uso no puede borrarse, solo desactivarse.
async function exigirSinUso(catalogo: "origenes" | "metodos_analisis" | "causas_raiz", id: string, nombre: string) {
  const uso = await llamarFuncionFila<{ en_uso: boolean }>("fn_problema_catalogo_en_uso", [catalogo, Number(id)]);
  if (uso?.en_uso) throw new ErrorDominio(`El ${nombre} está en uso por problemas registrados. Desactívelo en su lugar.`);
}

export async function eliminarValorCatalogo(catalogo: string, id: string) {
  if (catalogo === "categorias") {
    const item = await llamarFuncionFila<any>("fn_problema_categoria_obtener", [id]);
    if (item?.es_sistema) throw new ErrorDominio("Los elementos protegidos del sistema no pueden eliminarse. Desactívelo en su lugar.");
    const subs = await llamarFuncionFila<any>("fn_problema_categoria_contar", [id]);
    if (Number(subs?.count) > 0) throw new ErrorDominio("No puede eliminar una categoría que contiene subcategorías.");
    const usos = await llamarFuncionFila<any>("fn_problema_contar_valor_catalogo_eliminar", [id]);
    if (Number(usos?.count) > 0) throw new ErrorDominio("La categoría está en uso por tickets existentes. Debe desactivarla o fusionarla.");

    await llamarProcedimiento("sp_problema_categoria_eliminar", [id]);
    return { ok: true, mensaje: "Categoría eliminada." };
  }

  if (catalogo === "origenes") {
    const item = await llamarFuncionFila<any>("fn_problema_origen_obtener", [id]);
    if (item?.es_sistema) throw new ErrorDominio("El origen es protegido del sistema y no puede eliminarse.");
    await exigirSinUso("origenes", id, "origen");
    await llamarProcedimiento("sp_problema_origen_eliminar", [id]);
    return { ok: true, mensaje: "Origen eliminado." };
  }

  if (catalogo === "causas_raiz") {
    const item = await llamarFuncionFila<any>("fn_problema_causa_raiz_categoria_obtener", [id]);
    if (item?.es_sistema) throw new ErrorDominio("Causa protegida del sistema.");
    await exigirSinUso("causas_raiz", id, "categoría de causa raíz");
    await llamarProcedimiento("sp_problema_causa_raiz_categoria_eliminar", [id]);
    return { ok: true, mensaje: "Causa raíz eliminada." };
  }

  if (catalogo === "codigos_cierre") {
    const item = await llamarFuncionFila<any>("fn_problema_codigo_cierre_obtener", [id]);
    if (item?.es_sistema) throw new ErrorDominio("Código protegido del sistema.");
    await llamarProcedimiento("sp_problema_codigo_cierre_eliminar", [id]);
    return { ok: true, mensaje: "Código de cierre eliminado." };
  }

  if (catalogo === "metodos_analisis") {
    await exigirSinUso("metodos_analisis", id, "método de análisis");
    await llamarProcedimiento("sp_problema_metodo_analisis_eliminar", [id]);
    return { ok: true, mensaje: "Método de análisis eliminado." };
  }

  throw new ErrorDominio("Catálogo no reconocido.");
}
