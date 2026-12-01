import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface FiltrosModelosEstandar {
  id: string | null;
  estado: string | null;
  categoriaId: string | null;
  busqueda: string | null;
  soloAprobados: boolean;
}

export async function listarModelosEstandar(filtros: FiltrosModelosEstandar) {
  const { id, estado, categoriaId, busqueda, soloAprobados } = filtros;

  if (id) {
    const modelo = await llamarFuncionFila("fn_cambio_modelo_estandar_obtener_modelos_estandar", [id]);

    if (!modelo) {
      throw new ErrorDominio("Modelo no encontrado", 404);
    }

    const totalUsos = Number(modelo.veces_usado || 0);
    const exitosos = Number(modelo.veces_exitoso || 0);
    const tasaExito = totalUsos > 0 ? Math.round((exitosos / totalUsos) * 100) : 100;

    return {
      modelo: {
        ...modelo,
        tasa_exito_pct: tasaExito,
      },
    };
  }

  const res = await llamarFuncion("fn_cambio_modelo_estandar_listar_modelos_estandar", [
    Boolean(soloAprobados),
    !soloAprobados && estado && estado !== "todos" ? estado.toUpperCase() : null,
    categoriaId ? Number(categoriaId) : null,
    busqueda && busqueda.trim() ? `%${busqueda.trim()}%` : null,
  ]);
  const modelos = (res || []).map((m: any) => {
    const totalUsos = Number(m.veces_usado || 0);
    const exitosos = Number(m.veces_exitoso || 0);
    const tasaExito = totalUsos > 0 ? Math.round((exitosos / totalUsos) * 100) : 100;
    return {
      ...m,
      tasa_exito_pct: tasaExito,
    };
  });

  return { modelos };
}

export async function crearModeloEstandar(userId: number, body: any) {
  const {
    codigo,
    nombre,
    descripcion,
    categoria_id,
    propietario_id,
    vigencia_desde,
    vigencia_hasta,
    servicios_aplicables,
    clases_ci_aplicables,
    entornos_permitidos,
    riesgo_fijo,
    autorizacion_automatica,
    etapa_minima_id,
    lista_elegibilidad,
    contenido_prellenado,
    campos_bloqueados,
    ventanas_permitidas,
    anticipacion_horas,
    limite_frecuencia_ci,
    paquete_tareas,
    lista_verificacion,
    control_calidad_activo,
    umbral_tasa_fallo_pct,
    umbral_fallos_consecutivos,
    dias_observacion_calidad,
    revision_periodica_meses,
  } = body;

  if (!codigo || !nombre) {
    throw new ErrorDominio("El código y el nombre son obligatorios");
  }

  const codigoLimpio = codigo.trim().toLowerCase().replace(/[^a-z0-9_-]/g, "_");
  const codExistente = await llamarFuncionFila("fn_cambio_modelo_estandar_obtener_modelo_estandar_crear", [codigoLimpio]);
  if (codExistente) {
    throw new ErrorDominio(`Ya existe un modelo con el código '${codigoLimpio}'`);
  }

  const ins = await llamarProcedimientoFila("sp_cambio_modelo_estandar_crear_modelo_estandar_crear", [
    codigoLimpio,
    nombre.trim(),
    descripcion || "",
    categoria_id ? Number(categoria_id) : null,
    propietario_id ? Number(propietario_id) : userId,
    vigencia_desde || null,
    vigencia_hasta || null,
    JSON.stringify(servicios_aplicables || []),
    JSON.stringify(clases_ci_aplicables || []),
    JSON.stringify(entornos_permitidos || ["produccion", "preproduccion", "pruebas", "desarrollo"]),
    (riesgo_fijo || "bajo").toLowerCase(),
    autorizacion_automatica !== false,
    etapa_minima_id || null,
    JSON.stringify(lista_elegibilidad || []),
    JSON.stringify(contenido_prellenado || {}),
    JSON.stringify(campos_bloqueados || []),
    JSON.stringify(ventanas_permitidas || []),
    anticipacion_horas ? Number(anticipacion_horas) : 24,
    limite_frecuencia_ci ? Number(limite_frecuencia_ci) : 5,
    JSON.stringify(paquete_tareas || []),
    JSON.stringify(lista_verificacion || []),
    control_calidad_activo !== false,
    umbral_tasa_fallo_pct ? Number(umbral_tasa_fallo_pct) : 10.0,
    umbral_fallos_consecutivos ? Number(umbral_fallos_consecutivos) : 2,
    dias_observacion_calidad ? Number(dias_observacion_calidad) : 90,
    revision_periodica_meses ? Number(revision_periodica_meses) : 6,
    userId,
    userId,
  ], 4);

  return {
    ok: true,
    mensaje: "Modelo de cambio estándar creado exitosamente en estado Borrador",
    modelo: ins,
  };
}

export async function actualizarModeloEstandar(userId: number, body: any) {
  const {
    id_modelo,
    transicion_estado,
    nombre,
    descripcion,
    categoria_id,
    propietario_id,
    vigencia_desde,
    vigencia_hasta,
    servicios_aplicables,
    clases_ci_aplicables,
    entornos_permitidos,
    riesgo_fijo,
    autorizacion_automatica,
    etapa_minima_id,
    lista_elegibilidad,
    contenido_prellenado,
    campos_bloqueados,
    ventanas_permitidas,
    anticipacion_horas,
    limite_frecuencia_ci,
    paquete_tareas,
    lista_verificacion,
    control_calidad_activo,
    umbral_tasa_fallo_pct,
    umbral_fallos_consecutivos,
    dias_observacion_calidad,
    revision_periodica_meses,
  } = body;

  if (!id_modelo) {
    throw new ErrorDominio("ID del modelo es obligatorio");
  }

  const modeloActual = await llamarFuncionFila("fn_cambio_modelo_estandar_obtener_cambio_crear", [id_modelo]);
  if (!modeloActual) {
    throw new ErrorDominio("Modelo no encontrado", 404);
  }

  // Manejo de transiciones formales de ciclo de vida del modelo
  if (transicion_estado) {
    let nuevoEstado = modeloActual.estado;

    if (transicion_estado === "enviar_revision") {
      if (modeloActual.estado !== "BORRADOR" && modeloActual.estado !== "SUSPENDIDO") {
        throw new ErrorDominio(`No se puede enviar a revisión desde el estado ${modeloActual.estado}`);
      }
      nuevoEstado = "EN_REVISION";
    } else if (transicion_estado === "aprobar") {
      if (modeloActual.estado !== "EN_REVISION" && modeloActual.estado !== "BORRADOR") {
        throw new ErrorDominio(`Solo modelos en borrador o en revisión pueden ser aprobados`);
      }

      // Validación ITIL: no aprobar sin rollback ni elegibilidad
      const elegibilidad = Array.isArray(modeloActual.lista_elegibilidad) ? modeloActual.lista_elegibilidad : [];
      if (elegibilidad.length === 0) {
        throw new ErrorDominio("El modelo estándar debe tener al menos una condición de elegibilidad antes de aprobarse.");
      }

      const prellenado = modeloActual.contenido_prellenado || {};
      if (!prellenado.plan_reversion || !prellenado.plan_reversion.trim()) {
        throw new ErrorDominio("El modelo estándar debe definir un Plan de Rollback obligatorio antes de ser aprobado.");
      }

      if (modeloActual.riesgo_fijo && modeloActual.riesgo_fijo.toLowerCase() !== "bajo") {
        throw new ErrorDominio("Un modelo estándar solo puede aprobarse con riesgo fijo Bajo conforme a la directriz ITIL 4.");
      }

      nuevoEstado = "APROBADO";
    } else if (transicion_estado === "suspender") {
      nuevoEstado = "SUSPENDIDO";
    } else if (transicion_estado === "retirar") {
      nuevoEstado = "RETIRADO";
    }

    await llamarProcedimiento("sp_cambio_modelo_estandar_actualizar_modelo_estandar", [nuevoEstado, userId, id_modelo]);

    return {
      ok: true,
      mensaje: `Estado del modelo actualizado a '${nuevoEstado}'`,
      estado: nuevoEstado,
    };
  }

  // Edición regular de campos del modelo
  const nuevaVersion = modeloActual.estado === "APROBADO" ? Number(modeloActual.version_modelo || 1) + 1 : modeloActual.version_modelo;
  const nuevoEstado = modeloActual.estado === "APROBADO" ? "BORRADOR" : modeloActual.estado;

  await llamarProcedimiento("sp_cambio_modelo_estandar_editar", [
    nombre,
    descripcion,
    categoria_id ? Number(categoria_id) : null,
    propietario_id ? Number(propietario_id) : null,
    vigencia_desde || null,
    vigencia_hasta || null,
    servicios_aplicables ? JSON.stringify(servicios_aplicables) : null,
    clases_ci_aplicables ? JSON.stringify(clases_ci_aplicables) : null,
    entornos_permitidos ? JSON.stringify(entornos_permitidos) : null,
    riesgo_fijo,
    autorizacion_automatica,
    etapa_minima_id || null,
    lista_elegibilidad ? JSON.stringify(lista_elegibilidad) : null,
    contenido_prellenado ? JSON.stringify(contenido_prellenado) : null,
    campos_bloqueados ? JSON.stringify(campos_bloqueados) : null,
    ventanas_permitidas ? JSON.stringify(ventanas_permitidas) : null,
    anticipacion_horas ? Number(anticipacion_horas) : null,
    limite_frecuencia_ci ? Number(limite_frecuencia_ci) : null,
    paquete_tareas ? JSON.stringify(paquete_tareas) : null,
    lista_verificacion ? JSON.stringify(lista_verificacion) : null,
    control_calidad_activo,
    umbral_tasa_fallo_pct ? Number(umbral_tasa_fallo_pct) : null,
    umbral_fallos_consecutivos ? Number(umbral_fallos_consecutivos) : null,
    dias_observacion_calidad ? Number(dias_observacion_calidad) : null,
    revision_periodica_meses ? Number(revision_periodica_meses) : null,
    nuevaVersion,
    nuevoEstado,
    userId,
    id_modelo,
  ]);

  return {
    ok: true,
    mensaje: modeloActual.estado === "APROBADO"
      ? "Modelo modificado. Se creó una nueva versión v" + nuevaVersion + " en estado Borrador que requerirá aprobación."
      : "Modelo actualizado exitosamente.",
  };
}

export async function eliminarModeloEstandar(id: string) {
  if (!id) {
    throw new ErrorDominio("ID del modelo es obligatorio");
  }

  const modelo = await llamarFuncionFila("fn_cambio_modelo_estandar_obtener_modelo_estandar_eliminar", [id]);
  if (!modelo) {
    throw new ErrorDominio("Modelo no encontrado", 404);
  }

  if (Number(modelo.veces_usado || 0) > 0) {
    throw new ErrorDominio(`El modelo '${modelo.codigo}' ha sido utilizado en ${modelo.veces_usado} RFCs y no puede eliminarse. Debe marcarse como RETIRADO para mantener la trazabilidad e integridad histórica.`);
  }

  await llamarProcedimiento("sp_cambio_modelo_estandar_eliminar", [id]);

  return { ok: true, mensaje: "Modelo eliminado exitosamente" };
}
