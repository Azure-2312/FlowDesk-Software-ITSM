import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/** Días de plazo normativo para realizar la PIR tras el cierre del cambio. */
export const PLAZO_PIR_DIAS = 5;

export async function obtenerPanelGestion() {
  const [porEvaluar, autorizaciones, cambiosHoy, pirVencidas, emergenciasAbiertas] = await Promise.all([
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_panel_gestion"),
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_en_cab"),
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_hoy"),
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_sin_pir", [PLAZO_PIR_DIAS]),
    llamarFuncionFila<{ c: number }>("fn_cambio_contar_emergencias"),
  ]);

  const conflictos = await llamarFuncionFila<{ c: number }>("fn_cambio_contar_colisiones");

  const proximos = await llamarFuncion("fn_cambio_listar_panel_gestion");

  return {
    kpis: {
      por_evaluar: porEvaluar?.c ?? 0,
      autorizaciones_pendientes: autorizaciones?.c ?? 0,
      cambios_hoy: cambiosHoy?.c ?? 0,
      conflictos: conflictos?.c ?? 0,
      pir_vencidas: pirVencidas?.c ?? 0,
      emergencias_abiertas: emergenciasAbiertas?.c ?? 0,
    },
    proximos,
  };
}

export async function listarEvaluacion() {
  return llamarFuncion("fn_cambio_listar_evaluacion");
}

export async function listarEvaluadores() {
  return llamarFuncion("fn_usuario_listar_evaluadores");
}

export async function asignarEvaluador(idCambio: number, idEvaluador: number) {
  if (!idEvaluador) throw new ErrorDominio("Debes seleccionar un evaluador.");
  const cambio = await llamarFuncionFila<{ id_estado: number }>("fn_cambio_obtener_evaluador_asignar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  await llamarProcedimiento("sp_cambio_actualizar_evaluador_asignar", [idEvaluador, idCambio]);
  return { mensaje: "Evaluador asignado." };
}

export async function enviarAAutorizacion(idCambio: number) {
  const cambio = await llamarFuncionFila<{ id_estado: number }>("fn_cambio_obtener_evaluador_asignar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (cambio.id_estado !== 1) throw new ErrorDominio("Solo se envían a autorización las RFC registradas.", 409);
  await llamarProcedimiento("sp_cambio_cambiar_estado_enviar_a_autorizacion", [idCambio]);
  return { mensaje: "RFC enviada al circuito de autorización." };
}

export async function listarAutorizaciones() {
  const cambios = await llamarFuncion("fn_cambio_listar_autorizaciones");

  const detalle = await llamarFuncion("fn_cambio_aprobacion_listar_autorizaciones");

  return { cambios, detalle };
}

export async function registrarRecordatorio(idUsuario: number, idCambio: number, tipo: string) {
  const cambio = await llamarFuncionFila<{ codigo_cambio: string }>("fn_cambio_obtener_recordatorio_registrar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);

  const accion = String(tipo || "RECORDATORIO").toUpperCase() === "ESCALAMIENTO" ? "ESCALAMIENTO" : "RECORDATORIO";
  await llamarProcedimiento("sp_auditoria_registrar", [
    idUsuario,
    "cambios",
    accion,
    `${accion} de autorización para la RFC ${cambio.codigo_cambio}`,
    null,
    null,
  ]);
  return { mensaje: accion === "ESCALAMIENTO" ? "Escalamiento registrado." : "Recordatorio registrado." };
}

export async function listarExcepciones() {
  return llamarFuncion("fn_cambio_excepcion_listar");
}

export async function crearExcepcion(idUsuario: number, body: any) {
  const idCambio = Number(body.id_cambio);
  const tipo = String(body.tipo || "").toUpperCase();
  if (!idCambio) throw new ErrorDominio("Debes indicar la RFC.");
  if (!["CONFLICTO", "CONGELAMIENTO", "RECLASIFICACION"].includes(tipo)) {
    throw new ErrorDominio("El tipo de excepción no es válido.");
  }
  const vMotivo = validarTexto(body.motivo, 5, 2000, "El motivo de la excepción", true);
  if (!vMotivo.valido) throw new ErrorDominio(vMotivo.mensaje!);

  const cambio = await llamarFuncionFila<{ id_cambio: number }>("fn_cambio_obtener_excepcion_crear", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);

  if (tipo === "RECLASIFICACION") {
    const nuevoTipo = String(body.nuevo_tipo || "").toUpperCase();
    if (!["ESTANDAR", "NORMAL", "EMERGENCIA"].includes(nuevoTipo)) {
      throw new ErrorDominio("Indica el nuevo tipo de cambio (ESTANDAR, NORMAL o EMERGENCIA).");
    }
    await llamarProcedimiento("sp_cambio_actualizar_excepcion_crear", [nuevoTipo, idCambio]);
  }

  const fila = await llamarProcedimientoFila<any>("sp_cambio_excepcion_crear", [idCambio, tipo, String(body.motivo).trim(), idUsuario], 3);
  return { mensaje: "Excepción registrada.", excepcion: fila };
}

export async function listarProgramacion() {
  return llamarFuncion("fn_cambio_listar_programacion");
}

export async function programarCambio(idCambio: number, body: any) {
  const inicio = body.ventana_inicio;
  const fin = body.ventana_fin;
  if (!inicio || !fin) throw new ErrorDominio("Debes indicar la ventana de inicio y fin.");
  if (new Date(fin).getTime() <= new Date(inicio).getTime()) {
    throw new ErrorDominio("La ventana de fin debe ser posterior al inicio.");
  }
  const cambio = await llamarFuncionFila<{ id_estado: number }>("fn_cambio_obtener_evaluador_asignar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (![3, 4].includes(cambio.id_estado)) throw new ErrorDominio("Solo se programan RFC autorizadas.", 409);

  const idResponsable = body.id_usuario_responsable ? Number(body.id_usuario_responsable) : null;
  await llamarProcedimiento("sp_cambio_actualizar_cambio_programar", [inicio, fin, idResponsable, idCambio]);
  return { mensaje: "RFC programada en el calendario." };
}

export async function listarEjecucion() {
  const enEjecucion = await llamarFuncion("fn_cambio_listar_ejecucion");
  return { enEjecucion };
}

export async function extenderVentana(idUsuario: number, idCambio: number, nuevaFechaFin: string, motivo: string) {
  if (!nuevaFechaFin) throw new ErrorDominio("Debes indicar la nueva fecha de fin de ventana.");
  const vMotivo = validarTexto(motivo, 5, 2000, "El motivo de la extensión", true);
  if (!vMotivo.valido) throw new ErrorDominio(vMotivo.mensaje!);

  const cambio = await llamarFuncionFila<{ codigo_cambio: string; id_estado: number }>("fn_cambio_obtener_extender_ventana", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (cambio.id_estado !== 5) throw new ErrorDominio("Solo se extienden cambios en ejecución.", 409);

  await llamarProcedimiento("sp_cambio_actualizar_extender_ventana", [nuevaFechaFin, idCambio]);
  await llamarProcedimiento("sp_auditoria_registrar", [
    idUsuario,
    "cambios",
    "EXTENSION_VENTANA",
    `Extensión de ventana de la RFC ${cambio.codigo_cambio}: ${String(motivo).trim()}`,
    null,
    null,
  ]);
  return { mensaje: "Ventana extendida." };
}

export async function resolverEjecucion(idUsuario: number, idCambio: number, resultado: string, motivo?: string) {
  const normalizado = String(resultado || "").toUpperCase();
  if (!["EXITOSO", "FALLIDO", "ROLLBACK"].includes(normalizado)) {
    throw new ErrorDominio("El resultado debe ser EXITOSO, FALLIDO o ROLLBACK.");
  }
  const cambio = await llamarFuncionFila<{ codigo_cambio: string; id_estado: number }>("fn_cambio_obtener_extender_ventana", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (cambio.id_estado !== 5) throw new ErrorDominio("Solo se cierran cambios en ejecución.", 409);

  const nuevoEstado = normalizado === "EXITOSO" ? 6 : 7;
  await llamarProcedimiento("sp_cambio_cambiar_estado_ejecucion_resolver", [nuevoEstado, idCambio]);

  if (normalizado !== "EXITOSO") {
    await llamarProcedimiento("sp_auditoria_registrar", [
      idUsuario,
      "cambios",
      normalizado === "ROLLBACK" ? "ROLLBACK" : "CAMBIO_FALLIDO",
      `RFC ${cambio.codigo_cambio}: ${motivo ?? "sin detalle"}`,
      null,
      null,
    ]);
  }
  return { mensaje: "Resultado de implementación registrado." };
}

export async function listarPir() {
  return llamarFuncion("fn_cambio_listar_pir");
}

export async function registrarPir(idCambio: number, resultado: string, incidentesInducidos: number) {
  const vResultado = validarTexto(resultado, 10, 8000, "El resultado de la PIR", true);
  if (!vResultado.valido) throw new ErrorDominio(vResultado.mensaje!);
  const cambio = await llamarFuncionFila<{ id_estado: number }>("fn_cambio_obtener_evaluador_asignar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (![6, 7].includes(cambio.id_estado)) throw new ErrorDominio("La PIR aplica a cambios cerrados (exitosos o fallidos).", 409);

  await llamarProcedimiento("sp_cambio_actualizar_pir_registrar", [String(resultado).trim(), Number(incidentesInducidos) || 0, idCambio]);
  return { mensaje: "PIR registrada." };
}

export async function listarModelos() {
  return llamarFuncion("fn_cambio_modelo_estandar_listar_modelos");
}

export async function proponerModelo(idUsuario: number, body: any) {
  const vCodigo = validarTexto(body.codigo, 3, 30, "El código del modelo", true);
  if (!vCodigo.valido) throw new ErrorDominio(vCodigo.mensaje!);
  const vNombre = validarTexto(body.nombre, 5, 200, "El nombre del modelo", true);
  if (!vNombre.valido) throw new ErrorDominio(vNombre.mensaje!);

  const codigo = String(body.codigo).trim().toUpperCase();
  const existe = await llamarFuncionFila<{ existe: boolean }>("fn_cambio_existe_proponer_modelo", [codigo]);
  if (existe?.existe) throw new ErrorDominio("Ya existe un modelo con ese código.", 409);

  const contenidoPrellenado = {
    titulo: body.titulo?.trim() || String(body.nombre).trim(),
    motivo: body.motivo?.trim() || body.descripcion?.trim() || "Procedimiento operativo estándar",
    justificacion: body.justificacion?.trim() || "Cambio rutinario preaprobado bajo modelo estándar.",
    entorno: body.entorno || "Producción",
    impacto: body.impacto || "Bajo",
    urgencia: body.urgencia || "Baja",
    plan_implementacion: body.plan_implementacion?.trim() || "1. Notificar inicio de ventana.\n2. Ejecutar procedimiento operativo estándar.\n3. Verificar conectividad y logs.",
    plan_reversion: body.plan_reversion?.trim() || "Restaurar estado previo desde backup o reiniciar servicios afectados.",
    plan_pruebas: body.plan_pruebas?.trim() || "Ejecutar pruebas funcionales de salud del servicio (health check).",
    criterios_exito: body.criterios_exito?.trim() || "Servicio operativo y sin alertas críticas.",
    duracion_estimada: body.duracion_estimada?.trim() || "30m",
  };

  const entornosPermitidos = Array.isArray(body.entornos_permitidos) && body.entornos_permitidos.length > 0
    ? body.entornos_permitidos
    : [body.entorno ? String(body.entorno).toLowerCase() : "produccion"];

  const listaElegibilidad = Array.isArray(body.lista_elegibilidad) && body.lista_elegibilidad.length > 0
    ? body.lista_elegibilidad
    : [
        "El servicio cuenta con ventana operativa autorizada.",
        "Existe respaldo reciente previo a la ejecución.",
        "El procedimiento se ejecuta en los tiempos previstos sin afectar SLAs."
      ];

  const estado = body.estado ? String(body.estado).toUpperCase() : "APROBADO";
  const riesgoFijo = (body.riesgo_fijo || "bajo").toLowerCase();
  const anticipacionHoras = Number(body.anticipacion_horas) || 24;

  const fila = await llamarProcedimientoFila<any>("sp_cambio_modelo_estandar_crear_proponer_modelo", [
      codigo,
      String(body.nombre).trim(),
      body.descripcion?.trim() || null,
      estado,
      riesgoFijo,
      JSON.stringify(entornosPermitidos),
      anticipacionHoras,
      JSON.stringify(listaElegibilidad),
      JSON.stringify(contenidoPrellenado),
      JSON.stringify(["plan_implementacion", "plan_reversion"]),
      idUsuario
    ], 4);
  return { mensaje: "Modelo de cambio estándar registrado exitosamente.", modelo: fila };
}

export async function cambiarEstadoModelo(idModelo: number, estado: string) {
  let normalizado = String(estado || "").toUpperCase();
  if (normalizado === "PUBLICADO") normalizado = "APROBADO";
  if (normalizado === "ARCHIVADO") normalizado = "RETIRADO";
  
  if (!["BORRADOR", "EN_REVISION", "APROBADO", "SUSPENDIDO", "RETIRADO"].includes(normalizado)) {
    throw new ErrorDominio("Estado de modelo no válido.");
  }
  const fila = await llamarProcedimientoFila<any>("sp_cambio_modelo_estandar_cambiar_estado", [normalizado, idModelo], 2);
  if (!fila) throw new ErrorDominio("El modelo no existe.", 404);
  return { mensaje: "Estado del modelo actualizado.", modelo: fila };
}

export async function obtenerReportesCambios() {
  const resumen = await llamarFuncionFila<any>("fn_cambio_obtener_reportes_cambios");

  const cumplimientoVentana = await llamarFuncionFila<any>("fn_cambio_reporte_ventanas");

  const porTipo = await llamarFuncion("fn_cambio_listar_reportes_cambios");

  const total = resumen?.total ?? 0;
  const cerrados = (resumen?.exitosos ?? 0) + (resumen?.fallidos ?? 0);
  const conVentana = cumplimientoVentana?.cerrados_con_ventana ?? 0;
  const dentro = cumplimientoVentana?.dentro_de_ventana ?? 0;

  return {
    resumen: {
      total,
      exitosos: resumen?.exitosos ?? 0,
      fallidos: resumen?.fallidos ?? 0,
      emergencias: resumen?.emergencias ?? 0,
      incidentes_inducidos: resumen?.incidentes_inducidos ?? 0,
      horas_ciclo_promedio: resumen?.horas_ciclo_promedio !== null && resumen?.horas_ciclo_promedio !== undefined ? Number(resumen.horas_ciclo_promedio) : null,
      tasa_exito: cerrados > 0 ? Math.round(((resumen?.exitosos ?? 0) / cerrados) * 100) : null,
      cumplimiento_ventana: conVentana > 0 ? Math.round((dentro / conVentana) * 100) : null,
    },
    porTipo,
  };
}
