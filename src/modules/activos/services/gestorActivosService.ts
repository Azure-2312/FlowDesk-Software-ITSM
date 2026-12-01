import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";
import { anularActasPendientes, registrarActaEntrega } from "./actasService";

/**
 * Servicio del portal del Gestor de Activos y Configuración (perfil 9): panel,
 * importación masiva, recepción, asignaciones, mantenimiento, bajas, inventario
 * físico (campañas) y reportes de activos.
 */

/** Días de anticipación con que se alerta el vencimiento de garantías. */
export const DIAS_AVISO_GARANTIA = 30;

export async function obtenerPanelActivos() {
  const [garantias, sobreuso, inexactitudes, campanas, actas, totalActivos] = await Promise.all([
    llamarFuncionFila<{ c: number }>("fn_activo_contar_panel_activos", [DIAS_AVISO_GARANTIA]),
    llamarFuncionFila<{ c: number }>("fn_licencia_software_contar"),
    llamarFuncionFila<{ c: number }>("fn_cmdb_inexactitud_contar"),
    llamarFuncionFila<{ c: number }>("fn_campana_inventario_contar"),
    llamarFuncionFila<{ c: number }>("fn_solicitud_baja_activo_contar_panel_activos"),
    llamarFuncionFila<{ c: number }>("fn_activo_contar"),
  ]);

  const garantiasPorVencer = await llamarFuncion("fn_activo_listar_panel_activos", [DIAS_AVISO_GARANTIA]);

  const campanasActivas = await llamarFuncion("fn_campana_inventario_listar_panel_activos");

  return {
    kpis: {
      total_activos: totalActivos?.c ?? 0,
      garantias_por_vencer: garantias?.c ?? 0,
      sobreuso_licencias: sobreuso?.c ?? 0,
      inexactitudes_abiertas: inexactitudes?.c ?? 0,
      campanas_activas: campanas?.c ?? 0,
      actas_pendientes: actas?.c ?? 0,
    },
    garantiasPorVencer,
    campanasActivas,
  };
}

// ---------------------------------------------------------------------------
// Importación masiva
// ---------------------------------------------------------------------------

export async function listarImportaciones() {
  return llamarFuncion("fn_importacion_activos_listar");
}

export async function validarImportacion(idUsuario: number, body: any) {
  const filas = Array.isArray(body.filas) ? body.filas : [];
  if (filas.length === 0) throw new ErrorDominio("Debes enviar al menos una fila para validar.");
  if (filas.length > 2000) throw new ErrorDominio("El lote supera el máximo de 2000 filas.");

  const validas: any[] = [];
  const invalidas: { fila: number; motivo: string }[] = [];

  for (let i = 0; i < filas.length; i++) {
    const f = filas[i] ?? {};
    const errores: string[] = [];
    const codigo = String(f.codigo_patrimonial ?? "").trim();
    if (!codigo) errores.push("codigo_patrimonial vacío");
    if (!String(f.tipo_activo ?? "").trim()) errores.push("tipo_activo vacío");
    if (!String(f.marca ?? "").trim()) errores.push("marca vacía");
    if (!String(f.modelo ?? "").trim()) errores.push("modelo vacío");
    if (errores.length) {
      invalidas.push({ fila: i + 1, motivo: errores.join(", ") });
      continue;
    }
    validas.push({
      codigo_patrimonial: codigo,
      numero_serie: f.numero_serie ?? null,
      tipo_activo: String(f.tipo_activo).trim().toUpperCase(),
      marca: String(f.marca).trim(),
      modelo: String(f.modelo).trim(),
      id_departamento: f.id_departamento ? Number(f.id_departamento) : null,
      fecha_adquisicion: f.fecha_adquisicion ?? null,
      fecha_fin_garantia: f.fecha_fin_garantia ?? null,
      costo_compra: f.costo_compra !== undefined && f.costo_compra !== "" ? Number(f.costo_compra) : null,
    });
  }

  const fila = await llamarProcedimientoFila<any>("sp_importacion_activos_crear", [
      body.nombre_archivo ?? "lote.csv",
      filas.length,
      validas.length,
      invalidas.length,
      JSON.stringify({ validas, invalidas }),
      idUsuario,
    ], 2);
  return {
    mensaje: `Validación en seco completada: ${validas.length} válidas y ${invalidas.length} con error.`,
    importacion: fila,
    validas: validas.length,
    invalidas,
  };
}

export async function aplicarImportacion(idUsuario: number, idImportacion: number) {
  const imp = await llamarFuncionFila<{ estado: string; detalle: any }>("fn_importacion_activos_obtener", [idImportacion]);
  if (!imp) throw new ErrorDominio("La importación no existe.", 404);
  if (imp.estado !== "VALIDADO") throw new ErrorDominio("Solo se aplican importaciones validadas.", 409);

  const validas: any[] = Array.isArray(imp.detalle?.validas) ? imp.detalle.validas : [];
  const insertados: number[] = [];
  for (const v of validas) {
    const fila = await llamarProcedimientoFila<{ id_activo: number }>("sp_activo_crear_importacion_aplicar", [v.codigo_patrimonial, v.numero_serie, v.tipo_activo, v.marca, v.modelo, v.id_departamento,
       v.fecha_adquisicion, v.fecha_fin_garantia, v.costo_compra, idUsuario], 1);
    if (fila) insertados.push(fila.id_activo);
  }

  await llamarProcedimiento("sp_importacion_activos_cambiar_estado_importacion_aplicar", [JSON.stringify(insertados), idImportacion]);
  return { mensaje: `Importación aplicada: ${insertados.length} activos creados.`, insertados: insertados.length };
}

export async function revertirImportacion(idUsuario: number, idImportacion: number) {
  const imp = await llamarFuncionFila<{ estado: string; detalle: any }>("fn_importacion_activos_obtener", [idImportacion]);
  if (!imp) throw new ErrorDominio("La importación no existe.", 404);
  if (imp.estado !== "APLICADO") throw new ErrorDominio("Solo se revierten importaciones aplicadas.", 409);

  const insertados: number[] = Array.isArray(imp.detalle?.insertados) ? imp.detalle.insertados : [];
  if (insertados.length > 0) {
    await llamarProcedimiento("sp_activo_desactivar", [idUsuario, insertados]);
  }
  await llamarProcedimiento("sp_importacion_activos_cambiar_estado_revertir_importacion", [idImportacion]);
  return { mensaje: `Importación revertida: ${insertados.length} activos desactivados.` };
}

// ---------------------------------------------------------------------------
// Recepción de adquisiciones
// ---------------------------------------------------------------------------

export async function listarRecepciones() {
  const [recepciones, proveedores] = await Promise.all([
    llamarFuncion("fn_recepcion_activo_listar"),
    llamarFuncion("fn_proveedor_listar_contratos"),
  ]);
  return { recepciones, proveedores };
}

export async function crearRecepcion(idUsuario: number, body: any) {
  const items = Array.isArray(body.items) ? body.items : [];
  if (items.length === 0) throw new ErrorDominio("Debes registrar al menos un equipo recibido.");

  const codigo = `REC-${Date.now()}`;
  let total = 0;
  for (const it of items) {
    if (!it.tipo_activo || !it.marca || !it.modelo) continue;
    await llamarProcedimiento("sp_activo_crear_recepcion_crear", [
        String(it.codigo_patrimonial ?? `REC-${Date.now()}-${total + 1}`),
        it.numero_serie ?? null,
        String(it.tipo_activo).toUpperCase(),
        it.marca,
        it.modelo,
        it.id_departamento ? Number(it.id_departamento) : null,
        it.fecha_fin_garantia ?? null,
        it.costo_compra ? Number(it.costo_compra) : null,
        idUsuario,
      ]);
    total++;
  }
  if (total === 0) throw new ErrorDominio("Ningún ítem tenía tipo, marca y modelo completos.");

  const fila = await llamarProcedimientoFila<any>("sp_recepcion_activo_crear", [
      codigo,
      body.id_proveedor ? Number(body.id_proveedor) : null,
      body.documento ?? null,
      body.id_solicitud_origen ? Number(body.id_solicitud_origen) : null,
      total,
      idUsuario,
      JSON.stringify({ items }),
    ], 4);
  return { mensaje: `Recepción registrada con ${total} activos en stock.`, recepcion: fila };
}

// ---------------------------------------------------------------------------
// Asignación, custodia y actas
// ---------------------------------------------------------------------------

export async function listarAsignaciones() {
  const [activos, usuarios, departamentos] = await Promise.all([
    llamarFuncion("fn_activo_listar_asignaciones"),
    llamarFuncion("fn_usuario_listar_asignaciones"),
    llamarFuncion("fn_departamento_listar_asignaciones"),
  ]);
  return { activos, usuarios, departamentos };
}

export async function registrarMovimientoActivo(idUsuario: number, body: any) {
  const idActivo = Number(body.id_activo);
  const accion = String(body.accion || "ASIGNAR").toUpperCase();
  if (!idActivo) throw new ErrorDominio("Debes indicar el activo.");
  if (!["ASIGNAR", "TRANSFERIR", "DEVOLVER"].includes(accion)) {
    throw new ErrorDominio("Acción no válida. Usa ASIGNAR, TRANSFERIR o DEVOLVER.");
  }

  const activo = await llamarFuncionFila<any>("fn_activo_obtener_movimiento_activo_registrar", [idActivo]);
  if (!activo) throw new ErrorDominio("El activo no existe.", 404);

  if (accion === "DEVOLVER") {
    await llamarProcedimiento("sp_activo_actualizar_movimiento_activo_registrar", [idUsuario, idActivo]);
    await llamarProcedimiento("sp_activo_historial_crear_movimiento_activo_registrar", [idActivo, activo.estado_activo, activo.id_usuario_custodio, body.motivo ?? "Devolución de custodia", idUsuario]);
    await anularActasPendientes(idActivo, "el activo volvió al stock");
    return { mensaje: "Activo devuelto a stock." };
  }

  const idCustodio = Number(body.id_usuario_custodio);
  if (!idCustodio) throw new ErrorDominio("Debes indicar el custodio.");
  const vMotivo = validarTexto(body.motivo, 5, 2000, "El motivo del acta", true);
  if (!vMotivo.valido) throw new ErrorDominio(vMotivo.mensaje!);

  await llamarProcedimiento("sp_activo_asignar_custodio", [idCustodio, body.id_departamento ? Number(body.id_departamento) : null, idUsuario, idActivo]);
  await llamarProcedimiento("sp_activo_historial_crear_asignacion", [idActivo, activo.estado_activo, activo.id_usuario_custodio, idCustodio, String(body.motivo).trim(), idUsuario]);
  await registrarActaEntrega(idActivo, idCustodio, accion === "TRANSFERIR" ? "TRANSFERENCIA" : "ENTREGA", String(body.motivo).trim());
  return {
    mensaje:
      (accion === "TRANSFERIR" ? "Custodia transferida." : "Activo asignado.") +
      " El acta de entrega queda pendiente hasta registrar la firma del custodio.",
  };
}

// ---------------------------------------------------------------------------
// Mantenimiento y garantías
// ---------------------------------------------------------------------------

export async function listarMantenimiento() {
  const [mantenimientos, activos, garantias] = await Promise.all([
    llamarFuncion("fn_mantenimiento_activo_listar"),
    llamarFuncion("fn_activo_listar_mantenimiento"),
    llamarFuncion("fn_activo_garantias_por_vencer", [DIAS_AVISO_GARANTIA]),
  ]);
  return { mantenimientos, activos, garantias };
}

export async function crearMantenimiento(idUsuario: number, body: any) {
  const idActivo = Number(body.id_activo);
  if (!idActivo) throw new ErrorDominio("Debes indicar el activo.");
  const tipo = String(body.tipo || "PREVENTIVO").toUpperCase();
  if (!["PREVENTIVO", "CORRECTIVO"].includes(tipo)) throw new ErrorDominio("Tipo de mantenimiento no válido.");
  const vDesc = validarTexto(body.descripcion, 5, 2000, "La descripción del mantenimiento", true);
  if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);

  const activo = await llamarFuncionFila<{ id_activo: number }>("fn_activo_obtener_mantenimiento_crear", [idActivo]);
  if (!activo) throw new ErrorDominio("El activo no existe.", 404);

  const fila = await llamarProcedimientoFila<any>("sp_mantenimiento_activo_crear", [
      idActivo, tipo, String(body.descripcion).trim(), body.proveedor ?? null,
      body.fecha_programada ?? null, body.costo ? Number(body.costo) : null,
      body.id_usuario_responsable ? Number(body.id_usuario_responsable) : idUsuario,
    ], 2);
  return { mensaje: "Mantenimiento programado.", mantenimiento: fila };
}

export async function actualizarMantenimiento(idUsuario: number, body: any) {
  const idMantenimiento = Number(body.id_mantenimiento);
  if (!idMantenimiento) throw new ErrorDominio("Falta el identificador del mantenimiento.");
  const estado = body.estado ? String(body.estado).toUpperCase() : null;
  if (estado && !["PROGRAMADO", "EN_PROCESO", "COMPLETADO", "CANCELADO"].includes(estado)) {
    throw new ErrorDominio("Estado de mantenimiento no válido.");
  }

  const fila = await llamarProcedimientoFila<any>("sp_mantenimiento_activo_actualizar", [estado, body.fecha_ejecucion ?? null, body.costo !== undefined && body.costo !== "" ? Number(body.costo) : null, idMantenimiento], 2);
  if (!fila) throw new ErrorDominio("El mantenimiento no existe.", 404);
  return { mensaje: "Mantenimiento actualizado.", mantenimiento: fila };
}

// ---------------------------------------------------------------------------
// Bajas y disposición
// ---------------------------------------------------------------------------

export async function listarBajas() {
  return llamarFuncion("fn_solicitud_baja_activo_listar_bajas");
}

export async function registrarDisposicion(idUsuario: number, body: any) {
  const idSolicitud = Number(body.id_solicitud);
  if (!idSolicitud) throw new ErrorDominio("Falta el identificador de la solicitud.");
  const destino = String(body.destino_final || "").toUpperCase();
  if (!["REVENTA", "DONACION", "RECICLAJE", "DESTRUCCION"].includes(destino)) {
    throw new ErrorDominio("El destino final debe ser REVENTA, DONACION, RECICLAJE o DESTRUCCION.");
  }
  // Solo se elige el destino de una lista; el acta queda con un texto estándar
  const ETIQUETA: Record<string, string> = { REVENTA: "reventa", DONACION: "donación", RECICLAJE: "reciclaje", DESTRUCCION: "destrucción" };
  const acta = String(body.acta ?? "").trim() || `Destino final: ${ETIQUETA[destino]}. Registrado por el Gestor de Activos.`;

  const fila = await llamarProcedimientoFila<any>("sp_solicitud_baja_activo_actualizar_disposicion_registrar", [destino, Boolean(body.borrado_seguro), acta, idSolicitud], 3);
  if (!fila) throw new ErrorDominio("La baja debe estar aprobada y sin destino final registrado.", 409);
  return { mensaje: `Destino final registrado: ${ETIQUETA[destino]}.`, solicitud: fila };
}

// ---------------------------------------------------------------------------
// Inventario físico (campañas)
// ---------------------------------------------------------------------------

export async function listarCampanas() {
  const [campanas, activos, usuarios] = await Promise.all([
    llamarFuncion("fn_campana_inventario_listar_campanas"),
    llamarFuncion("fn_activo_listar_campanas"),
    llamarFuncion("fn_usuario_listar_campanas"),
  ]);
  return { campanas, activos, usuarios };
}

export async function crearCampana(idUsuario: number, body: any) {
  const vNombre = validarTexto(body.nombre, 5, 200, "El nombre de la campaña", true);
  if (!vNombre.valido) throw new ErrorDominio(vNombre.mensaje!);
  const idActivos = Array.isArray(body.activos) ? body.activos.map(Number).filter(Boolean) : [];
  if (idActivos.length === 0) throw new ErrorDominio("Selecciona al menos un activo para la campaña.");

  const codigo = `INV-${Date.now()}`;
  const campana = await llamarProcedimientoFila<any>("sp_campana_inventario_crear", [
      codigo, String(body.nombre).trim(), body.descripcion ?? null, body.alcance ?? null,
      body.fecha_inicio ?? null, body.fecha_fin ?? null,
      body.id_responsable ? Number(body.id_responsable) : idUsuario,
    ], 4);
  for (const idActivo of idActivos) {
    await llamarProcedimiento("sp_campana_inventario_elemento_crear", [campana.id_campana, idActivo]);
  }
  return { mensaje: `Campaña creada con ${idActivos.length} activos.`, campana };
}

export async function detalleCampana(idCampana: number) {
  const campana = await llamarFuncionFila<any>("fn_campana_inventario_obtener", [idCampana]);
  if (!campana) throw new ErrorDominio("La campaña no existe.", 404);
  const items = await llamarFuncion("fn_campana_inventario_elemento_listar", [idCampana]);
  return { campana, items };
}

export async function cerrarCampana(idUsuario: number, idCampana: number) {
  const fila = await llamarProcedimientoFila<any>("sp_campana_inventario_cambiar_estado", [idCampana], 3);
  if (!fila) throw new ErrorDominio("La campaña no existe o ya está cerrada.", 409);
  return { mensaje: "Campaña cerrada con acta.", campana: fila };
}

// ---------------------------------------------------------------------------
// Reportes de activos
// ---------------------------------------------------------------------------

export async function obtenerReportesActivos() {
  const resumen = await llamarFuncionFila<any>("fn_activo_obtener_reportes_activos");

  const porTipo = await llamarFuncion("fn_activo_listar_reportes_activos");

  const antiguedad = await llamarFuncion("fn_activo_reporte_antiguedad");

  const garantias = await llamarFuncionFila<any>("fn_activo_reporte_garantias");

  const exactitud = await llamarFuncionFila<any>("fn_elemento_configuracion_obtener_reportes_activos");

  const totalCi = exactitud?.total_ci ?? 0;
  const incompletos = exactitud?.incompletos ?? 0;

  return {
    resumen: {
      total: resumen?.total ?? 0,
      en_operacion: resumen?.en_operacion ?? 0,
      en_stock: resumen?.en_stock ?? 0,
      en_reparacion: resumen?.en_reparacion ?? 0,
      en_baja: resumen?.en_baja ?? 0,
      costo_total: Number(resumen?.costo_total ?? 0),
    },
    porTipo,
    antiguedad,
    garantias: {
      vigentes: garantias?.vigentes ?? 0,
      vencidas: garantias?.vencidas ?? 0,
      sin_dato: garantias?.sin_dato ?? 0,
    },
    exactitud: {
      total_ci: totalCi,
      incompletos,
      sin_relaciones: exactitud?.sin_relaciones ?? 0,
      inexactitudes: exactitud?.inexactitudes ?? 0,
      cumplimiento: totalCi > 0 ? Math.round(((totalCi - incompletos) / totalCi) * 100) : null,
    },
  };
}
