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

  if (catalogo === "motivos_espera" || !catalogo) {
    const motivos_espera = await llamarFuncion<any>("fn_problema_motivo_espera_listar");
    if (catalogo === "motivos_espera") return { ok: true, motivos_espera };
  }

  if (catalogo === "motivos_cancelacion" || !catalogo) {
    const motivos_cancelacion = await llamarFuncion<any>("fn_problema_motivo_cancelacion_listar");
    if (catalogo === "motivos_cancelacion") return { ok: true, motivos_cancelacion };
  }

  const [
    categorias,
    origenes,
    causas_raiz,
    codigos_cierre,
    metodos_analisis,
    motivos_espera,
    motivos_cancelacion,
    departamentos,
    servicios,
  ] = await Promise.all([
    llamarFuncion<any>("fn_problema_categoria_listar"),
    llamarFuncion<any>("fn_problema_origen_listar"),
    llamarFuncion<any>("fn_problema_causa_raiz_categoria_activas"),
    llamarFuncion<any>("fn_problema_codigo_cierre_activos"),
    llamarFuncion<any>("fn_problema_metodo_analisis_activos"),
    llamarFuncion<any>("fn_problema_motivo_espera_listar"),
    llamarFuncion<any>("fn_problema_motivo_cancelacion_listar"),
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
      motivos_espera,
      motivos_cancelacion,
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

  if (catalogo === "motivos_espera") {
    const { codigo, nombre, descripcion, color, pausa_reloj_resolucion, requiere_fecha_reanudacion } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_motivo_espera_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#f97316", Boolean(pausa_reloj_resolucion), Boolean(requiere_fecha_reanudacion)], 10);

    return { ok: true, mensaje: "Motivo de espera agregado.", item: res };
  }

  if (catalogo === "motivos_cancelacion") {
    const { codigo, nombre, descripcion, color, requiere_aprobacion } = item;
    const res = await llamarProcedimientoFila<any>("sp_problema_motivo_cancelacion_crear", [codigo.trim().toLowerCase(), nombre.trim(), descripcion || null, color || "#dc2626", Boolean(requiere_aprobacion)], 9);

    return { ok: true, mensaje: "Motivo de cancelación agregado.", item: res };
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

  if (catalogo === "motivos_espera") {
    await llamarProcedimiento("sp_problema_motivo_espera_actualizar", [item.nombre, item.descripcion, item.color, item.pausa_reloj_resolucion, item.requiere_fecha_reanudacion, item.activo, item.orden || 1, item.id_motivo_espera]);
    return { ok: true, mensaje: "Motivo de espera actualizado." };
  }

  if (catalogo === "motivos_cancelacion") {
    await llamarProcedimiento("sp_problema_motivo_cancelacion_actualizar", [item.nombre, item.descripcion, item.color, item.requiere_aprobacion, item.activo, item.orden || 1, item.id_motivo_cancelacion]);
    return { ok: true, mensaje: "Motivo de cancelación actualizado." };
  }

  throw new ErrorDominio("Catálogo no reconocido.");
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
    await llamarProcedimiento("sp_problema_origen_eliminar", [id]);
    return { ok: true, mensaje: "Origen eliminado." };
  }

  if (catalogo === "causas_raiz") {
    const item = await llamarFuncionFila<any>("fn_problema_causa_raiz_categoria_obtener", [id]);
    if (item?.es_sistema) throw new ErrorDominio("Causa protegida del sistema.");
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
    await llamarProcedimiento("sp_problema_metodo_analisis_eliminar", [id]);
    return { ok: true, mensaje: "Método de análisis eliminado." };
  }

  if (catalogo === "motivos_espera") {
    await llamarProcedimiento("sp_problema_motivo_espera_eliminar", [id]);
    return { ok: true, mensaje: "Motivo de espera eliminado." };
  }

  if (catalogo === "motivos_cancelacion") {
    await llamarProcedimiento("sp_problema_motivo_cancelacion_eliminar", [id]);
    return { ok: true, mensaje: "Motivo de cancelación eliminado." };
  }

  throw new ErrorDominio("Catálogo no reconocido.");
}
