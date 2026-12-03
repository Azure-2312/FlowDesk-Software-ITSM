import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { PlantillaServicio, ServicioCatalogo, ServicioFlujoPaso } from "@/types";
import { validarTexto, validarNumeroPositivo, validarSlaTiempos } from "@/shared/lib/validaciones";

export interface ContextoAuditoriaServicio {
  idUsuario: number;
  nombres: string;
  ip: string;
}

export async function obtenerServicio(idServicio: number) {
  const servicio = await llamarFuncionFila<ServicioCatalogo>("fn_servicio_detalle", [idServicio]);

  if (!servicio) {
    throw new ErrorDominio("Servicio no encontrado", 404);
  }

  const pasos = await llamarFuncion<ServicioFlujoPaso>("fn_servicio_pasos", [idServicio]);
  const audiencia = await llamarFuncion<{ id_perfil: number }>("fn_servicio_perfiles", [idServicio]);

  return {
    ...servicio,
    pasos,
    perfiles_habilitados: audiencia.map((p) => p.id_perfil),
  };
}

export interface PasoFlujoEntrada {
  codigo_paso?: string;
  nombre_paso?: string;
  rol_ejecutor?: string;
  es_compuerta_aprobacion?: unknown;
  pausa_sla?: unknown;
}

export async function actualizarFlujo(idServicio: number, pasos: PasoFlujoEntrada[]) {
  if (!Array.isArray(pasos) || pasos.length === 0) {
    throw new ErrorDominio("El workflow debe contener al menos un paso operativo.");
  }

  for (let i = 0; i < pasos.length; i++) {
    const p = pasos[i];
    if (!p.nombre_paso || !p.rol_ejecutor) {
      throw new ErrorDominio(`El paso #${i + 1} debe tener nombre y rol ejecutor definidos.`);
    }
  }

  // Reemplaza todos los pasos en una sola operación
  await llamarProcedimiento("sp_servicio_guardar_flujo", [
    idServicio,
    JSON.stringify(
      pasos.map((p, i) => ({
        orden: i + 1,
        codigo_paso: p.codigo_paso?.trim() || `STEP-0${i + 1}`,
        nombre_paso: p.nombre_paso!.trim(),
        rol_ejecutor: p.rol_ejecutor!.trim(),
        es_compuerta_aprobacion: Boolean(p.es_compuerta_aprobacion),
        pausa_sla: Boolean(p.pausa_sla),
      }))
    ),
  ]);

  return llamarFuncion<ServicioFlujoPaso>("fn_servicio_pasos", [idServicio]);
}

/**
 * Valida la plantilla que llena el formulario del ticket al elegir el servicio
 * y deja solo las claves conocidas (ver PlantillaServicio en @/types).
 */
function normalizarPlantilla(entrada: any): PlantillaServicio {
  if (!entrada || typeof entrada !== "object" || Array.isArray(entrada)) {
    throw new ErrorDominio("La plantilla del servicio no es válida.");
  }
  const p: PlantillaServicio = {};
  const texto = (v: unknown, max: number, nombre: string) => {
    if (v === undefined || v === null || String(v).trim() === "") return undefined;
    const s = String(v);
    if (s.length > max) throw new ErrorDominio(`${nombre} de la plantilla admite hasta ${max} caracteres.`);
    return s;
  };
  const nivel = (v: unknown, nombre: string) => {
    if (v === undefined || v === null || v === "") return undefined;
    const n = Number(v);
    if (![1, 2, 3].includes(n)) throw new ErrorDominio(`${nombre} de la plantilla debe ser 1, 2 o 3.`);
    return n;
  };
  p.descripcion = texto(entrada.descripcion, 3000, "La descripción");
  p.justificacion = texto(entrada.justificacion, 1000, "La justificación");
  p.id_impacto = nivel(entrada.id_impacto, "El impacto");
  p.id_urgencia = nivel(entrada.id_urgencia, "La urgencia");
  if (entrada.id_ci !== undefined && entrada.id_ci !== null && entrada.id_ci !== "") {
    const idCi = Number(entrada.id_ci);
    if (!Number.isInteger(idCi) || idCi < 1) throw new ErrorDominio("El CI de la plantilla no es válido.");
    p.id_ci = idCi;
  }
  if (entrada.tipos_activo !== undefined && entrada.tipos_activo !== null) {
    if (!Array.isArray(entrada.tipos_activo) || entrada.tipos_activo.some((t: unknown) => !/^[A-Z0-9_]{2,30}$/.test(String(t)))) {
      throw new ErrorDominio("Los tipos de activo de la plantilla no son válidos.");
    }
    if (entrada.tipos_activo.length) p.tipos_activo = [...new Set<string>(entrada.tipos_activo.map(String))];
  }
  return Object.fromEntries(Object.entries(p).filter(([, v]) => v !== undefined)) as PlantillaServicio;
}

export async function actualizarServicio(
  idServicio: number,
  body: any,
  contexto: ContextoAuditoriaServicio
) {
  const actual = await llamarFuncionFila<any>("fn_servicio_fila", [idServicio]);

  if (!actual) {
    throw new ErrorDominio("Servicio no encontrado", 404);
  }

  let perfilesHabilitados: number[] | undefined;
  if (body.perfiles_habilitados !== undefined) {
    if (
      !Array.isArray(body.perfiles_habilitados) ||
      body.perfiles_habilitados.some(
        (id: unknown) => !Number.isInteger(Number(id)) || Number(id) < 2 || Number(id) > 9
      )
    ) {
      throw new ErrorDominio("La audiencia del servicio contiene perfiles inválidos.");
    }
    const ids: number[] = body.perfiles_habilitados.map((id: unknown) => Number(id));
    perfilesHabilitados = [...new Set<number>(ids)];
  }

  // Gestion de estado activo/inactivo con justificacion obligatoria
  let nuevoEstado = actual.estado_registro;
  let motivoInactivacion = actual.motivo_inactivacion;
  let fechaInactivacion = actual.fecha_inactivacion;
  let usuarioInactivacion = actual.usuario_inactivacion;

  if (body.estado_registro !== undefined) {
    nuevoEstado = Boolean(body.estado_registro);
    if (!nuevoEstado) {
      // Deshabilitando servicio: motivo obligatorio
      if (
        !body.motivo_inactivacion ||
        typeof body.motivo_inactivacion !== "string" ||
        body.motivo_inactivacion.trim().length < 5
      ) {
        throw new ErrorDominio(
          "Debe ingresar una justificación detallada (mínimo 5 caracteres) para deshabilitar el servicio."
        );
      }
      motivoInactivacion = body.motivo_inactivacion.trim();
      fechaInactivacion = new Date();
      usuarioInactivacion = contexto.idUsuario;
    } else {
      // Reactivando servicio
      motivoInactivacion = null;
      fechaInactivacion = null;
      usuarioInactivacion = null;
    }
  }

  const nombre = body.nombre !== undefined ? body.nombre.trim() : actual.nombre;
  const descripcion_comercial =
    body.descripcion_comercial !== undefined
      ? body.descripcion_comercial.trim()
      : actual.descripcion_comercial;
  const entregable = body.entregable !== undefined ? body.entregable.trim() : actual.entregable;
  const requiere_aprobacion =
    body.requiere_aprobacion !== undefined ? body.requiere_aprobacion : actual.requiere_aprobacion;
  const sla_horas_resolucion =
    body.sla_horas_resolucion !== undefined ? body.sla_horas_resolucion : actual.sla_horas_resolucion;
  const sla_horas_respuesta =
    body.sla_horas_respuesta !== undefined ? body.sla_horas_respuesta : actual.sla_horas_respuesta;
  const costo_referencial =
    body.costo_referencial !== undefined ? body.costo_referencial : actual.costo_referencial;
  const id_categoria = body.id_categoria !== undefined ? body.id_categoria : actual.id_categoria;
  const id_tipo_ticket =
    body.id_tipo_ticket !== undefined ? body.id_tipo_ticket : actual.id_tipo_ticket;

  const vNom = validarTexto(nombre, 3, 100, "El nombre del servicio", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  const vDesc = validarTexto(descripcion_comercial, 10, 1000, "La descripción del servicio", true);
  if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);

  const vEnt = validarTexto(entregable, 3, 300, "El entregable del servicio", true);
  if (!vEnt.valido) throw new ErrorDominio(vEnt.mensaje!);

  if (sla_horas_respuesta !== undefined && sla_horas_respuesta !== null && sla_horas_respuesta !== "") {
    const vResp = validarNumeroPositivo(sla_horas_respuesta, "El SLA de respuesta (horas)", 0.5, 720);
    if (!vResp.valido) throw new ErrorDominio(vResp.mensaje!);
  }

  if (sla_horas_resolucion !== undefined && sla_horas_resolucion !== null && sla_horas_resolucion !== "") {
    const vReso = validarNumeroPositivo(sla_horas_resolucion, "El SLA de resolución (horas)", 1, 1440);
    if (!vReso.valido) throw new ErrorDominio(vReso.mensaje!);
  }

  if (costo_referencial !== undefined && costo_referencial !== null && costo_referencial !== "") {
    const vCost = validarNumeroPositivo(costo_referencial, "El costo referencial", 0, 999999);
    if (!vCost.valido) throw new ErrorDominio(vCost.mensaje!);
  }

  const vSla = validarSlaTiempos(sla_horas_respuesta, sla_horas_resolucion);
  if (!vSla.valido) throw new ErrorDominio(vSla.mensaje!);

  const categoria = await llamarFuncionFila<{
    id_tipo_ticket: number;
    codigo_corto: string;
    sla_predeterminado_respuesta: number;
    sla_predeterminado_resolucion: number;
  }>("fn_categoria_activa", [id_categoria]);
  if (!categoria || Number(categoria.id_tipo_ticket) !== Number(id_tipo_ticket)) {
    throw new ErrorDominio("La categoría seleccionada no pertenece al tipo ITIL elegido.");
  }

  const schema = body.esquema_formulario !== undefined ? body.esquema_formulario : actual.esquema_formulario || [];
  if (
    !Array.isArray(schema) ||
    schema.length > 30 ||
    schema.some(
      (f: any) =>
        !f ||
        !/^[a-z][a-z0-9_]{1,49}$/.test(String(f.clave || "")) ||
        !String(f.etiqueta || "").trim() ||
        !["texto", "area", "numero", "fecha", "correo", "lista", "casilla"].includes(f.tipo) ||
        (f.tipo === "lista" && (!Array.isArray(f.opciones) || !f.opciones.length))
    )
  ) {
    throw new ErrorDominio("El formulario contiene campos inválidos.");
  }
  if (new Set(schema.map((f: any) => f.clave)).size !== schema.length) {
    throw new ErrorDominio("Las claves del formulario deben ser únicas.");
  }

  const escalamiento = body.reglas_escalamiento !== undefined ? body.reglas_escalamiento : actual.reglas_escalamiento || [];
  if (
    !Array.isArray(escalamiento) ||
    escalamiento.length > 10 ||
    escalamiento.some(
      (r: any) =>
        !Number.isInteger(Number(r.despues_horas)) ||
        Number(r.despues_horas) < 1 ||
        !Number.isInteger(Number(r.id_departamento))
    )
  ) {
    throw new ErrorDominio("Las reglas de escalamiento no son válidas.");
  }

  const resolver =
    body.id_departamento_resolutor !== undefined
      ? body.id_departamento_resolutor
        ? Number(body.id_departamento_resolutor)
        : null
      : actual.id_departamento_resolutor;
  if (resolver) {
    const existe = await llamarFuncionFila<{ existe: boolean }>("fn_departamento_ti_activo", [resolver]);
    if (!existe?.existe) throw new ErrorDominio("El grupo resolutor debe ser un departamento de TI activo.");
  }

  let codigoServicio = actual.codigo_servicio;
  if (Number(id_categoria) !== Number(actual.id_categoria) || Number(id_tipo_ticket) !== Number(actual.id_tipo_ticket)) {
    const correlativo = await llamarFuncionFila<{ siguiente: number }>("fn_servicio_siguiente_numero", [id_tipo_ticket, id_categoria, idServicio]);
    codigoServicio = `SRV-${Number(id_tipo_ticket) === 1 ? "INC" : "SOL"}-${categoria.codigo_corto}-${String(correlativo?.siguiente || 1).padStart(3, "0")}`;
  }

  // Los datos y la audiencia (si se envió) se guardan en una sola operación.
  await llamarProcedimiento("sp_servicio_actualizar", [
    idServicio,
    nombre,
    descripcion_comercial,
    entregable,
    requiere_aprobacion,
    sla_horas_resolucion,
    sla_horas_respuesta,
    costo_referencial,
    id_categoria,
    id_tipo_ticket,
    codigoServicio,
    nuevoEstado,
    motivoInactivacion,
    fechaInactivacion,
    usuarioInactivacion,
    JSON.stringify(schema),
    resolver,
    JSON.stringify(escalamiento),
    perfilesHabilitados ?? null,
  ]);
  if (body.plantilla !== undefined) {
    await llamarProcedimiento("sp_servicio_guardar_plantilla", [idServicio, JSON.stringify(normalizarPlantilla(body.plantilla))]);
  }
  const actualizado = await llamarFuncionFila<ServicioCatalogo>("fn_servicio_fila", [idServicio]);

  const cambiosDetalle: Record<string, { anterior: any; nuevo: any }> = {};
  if (actual.sla_horas_resolucion !== sla_horas_resolucion) {
    cambiosDetalle["sla_horas_resolucion"] = { anterior: actual.sla_horas_resolucion, nuevo: sla_horas_resolucion };
  }
  if (actual.sla_horas_respuesta !== sla_horas_respuesta) {
    cambiosDetalle["sla_horas_respuesta"] = { anterior: actual.sla_horas_respuesta, nuevo: sla_horas_respuesta };
  }
  if (actual.nombre !== nombre) {
    cambiosDetalle["nombre"] = { anterior: actual.nombre, nuevo: nombre };
  }
  if (actual.requiere_aprobacion !== requiere_aprobacion) {
    cambiosDetalle["requiere_aprobacion"] = { anterior: actual.requiere_aprobacion, nuevo: requiere_aprobacion };
  }
  if (actual.estado_registro !== nuevoEstado) {
    cambiosDetalle["estado_registro"] = { anterior: actual.estado_registro, nuevo: nuevoEstado };
  }

  let descripcionAudit = `El usuario ${contexto.nombres} modificó la configuración del servicio [${codigoServicio}] ${nombre}.`;
  if (cambiosDetalle["sla_horas_resolucion"] || cambiosDetalle["sla_horas_respuesta"]) {
    descripcionAudit = `El usuario ${contexto.nombres} cambió la configuración de SLAs del servicio [${codigoServicio}] ${nombre} (Resolución: ${actual.sla_horas_resolucion}h a ${sla_horas_resolucion}h, Respuesta: ${actual.sla_horas_respuesta}h a ${sla_horas_respuesta}h).`;
  } else if (cambiosDetalle["estado_registro"]) {
    descripcionAudit = `El usuario ${contexto.nombres} cambió el estado del servicio [${codigoServicio}] a ${nuevoEstado ? "Activo" : "Inactivo"}${motivoInactivacion ? ` (Motivo: ${motivoInactivacion})` : ""}.`;
  }

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "SERVICIOS",
      cambiosDetalle["sla_horas_resolucion"] || cambiosDetalle["sla_horas_respuesta"]
        ? "ACTUALIZAR_SLA_SERVICIO"
        : "ACTUALIZAR_SERVICIO",
      descripcionAudit,
      JSON.stringify({ id_servicio: idServicio, codigo_servicio: codigoServicio, cambios: cambiosDetalle }),
      contexto.ip,
    ]
  );

  return { ...actualizado, perfiles_habilitados: perfilesHabilitados };
}

export interface FiltrosServicios {
  idTipo?: string | null;
  idCategoria?: string | null;
  buscar?: string | null;
  estado?: string | null;
}

export async function listarServicios(filtros: FiltrosServicios) {
  const buscar = filtros.buscar?.trim();
  const sinCategoria = filtros.idCategoria === "sin_asignar";
  const [servicios, pasos] = await Promise.all([
    llamarFuncion<ServicioCatalogo>("fn_servicio_listar", [
      filtros.estado === "inactivos" || filtros.estado === "todos" ? filtros.estado : "activos",
      filtros.idTipo ? parseInt(filtros.idTipo, 10) : null,
      filtros.idCategoria && !sinCategoria ? parseInt(filtros.idCategoria, 10) : null,
      sinCategoria,
      buscar ? `%${buscar}%` : null,
    ]),
    llamarFuncion<ServicioFlujoPaso>("fn_servicio_pasos", [null]),
  ]);

  const audiencias = servicios.length
    ? await llamarFuncion<{ id_servicio: number; perfiles_habilitados: number[] }>("fn_servicio_audiencias", [
        servicios.map((s) => s.id_servicio),
      ])
    : [];

  return servicios.map((s) => ({
    ...s,
    perfiles_habilitados:
      audiencias.find((a) => a.id_servicio === s.id_servicio)?.perfiles_habilitados || [],
    pasos: pasos.filter((p) => p.id_servicio === s.id_servicio),
  }));
}

export async function crearServicio(body: any, contexto: ContextoAuditoriaServicio) {
  const {
    id_tipo_ticket,
    id_categoria,
    nombre,
    descripcion_comercial,
    entregable,
    requiere_aprobacion,
    sla_horas_resolucion,
    sla_horas_respuesta,
    costo_referencial,
    icono,
    perfiles_habilitados,
    esquema_formulario,
    id_departamento_resolutor,
    reglas_escalamiento,
  } = body;

  if (!id_tipo_ticket) {
    throw new ErrorDominio("El tipo de requerimiento es obligatorio");
  }

  const vNom = validarTexto(nombre, 3, 100, "El nombre del servicio", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  const vDesc = validarTexto(descripcion_comercial, 10, 1000, "La descripción del servicio", true);
  if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);

  const vEnt = validarTexto(entregable, 3, 300, "El entregable del servicio", true);
  if (!vEnt.valido) throw new ErrorDominio(vEnt.mensaje!);

  if (sla_horas_respuesta !== undefined && sla_horas_respuesta !== null && sla_horas_respuesta !== "") {
    const vResp = validarNumeroPositivo(sla_horas_respuesta, "El SLA de respuesta (horas)", 0.5, 720);
    if (!vResp.valido) throw new ErrorDominio(vResp.mensaje!);
  }

  if (sla_horas_resolucion !== undefined && sla_horas_resolucion !== null && sla_horas_resolucion !== "") {
    const vReso = validarNumeroPositivo(sla_horas_resolucion, "El SLA de resolución (horas)", 1, 1440);
    if (!vReso.valido) throw new ErrorDominio(vReso.mensaje!);
  }

  if (costo_referencial !== undefined && costo_referencial !== null && costo_referencial !== "") {
    const vCost = validarNumeroPositivo(costo_referencial, "El costo referencial", 0, 999999);
    if (!vCost.valido) throw new ErrorDominio(vCost.mensaje!);
  }

  const categoriaId = id_categoria ? Number(id_categoria) : null;
  let codigoCorto = "GEN";
  let defaultRespuesta = 4;
  let defaultResolucion = 24;

  if (categoriaId) {
    const categoria = await llamarFuncionFila<{
      id_tipo_ticket: number;
      codigo_corto: string;
      sla_predeterminado_respuesta: number;
      sla_predeterminado_resolucion: number;
    }>("fn_categoria_activa", [categoriaId]);
    if (!categoria || Number(categoria.id_tipo_ticket) !== Number(id_tipo_ticket)) {
      throw new ErrorDominio("La categoría seleccionada no pertenece al tipo ITIL elegido.");
    }
    codigoCorto = categoria.codigo_corto;
    defaultRespuesta = categoria.sla_predeterminado_respuesta;
    defaultResolucion = categoria.sla_predeterminado_resolucion;
  }

  const numResp =
    sla_horas_respuesta !== undefined && sla_horas_respuesta !== null && sla_horas_respuesta !== ""
      ? Number(sla_horas_respuesta)
      : defaultRespuesta;
  const numReso =
    sla_horas_resolucion !== undefined && sla_horas_resolucion !== null && sla_horas_resolucion !== ""
      ? Number(sla_horas_resolucion)
      : defaultResolucion;
  const vSla = validarSlaTiempos(numResp, numReso);
  if (!vSla.valido) throw new ErrorDominio(vSla.mensaje!);

  const perfiles = perfiles_habilitados === undefined ? [2, 3, 4, 5, 8] : perfiles_habilitados;
  if (
    !Array.isArray(perfiles) ||
    perfiles.some((id: unknown) => !Number.isInteger(Number(id)) || Number(id) < 2 || Number(id) > 9)
  ) {
    throw new ErrorDominio("La audiencia del servicio contiene perfiles inválidos.");
  }

  const schema = Array.isArray(esquema_formulario) ? esquema_formulario : [];
  if (
    schema.length > 30 ||
    schema.some(
      (f: any) =>
        !f ||
        !/^[a-z][a-z0-9_]{1,49}$/.test(String(f.clave || "")) ||
        !String(f.etiqueta || "").trim() ||
        !["texto", "area", "numero", "fecha", "correo", "lista", "casilla"].includes(f.tipo) ||
        (f.tipo === "lista" && (!Array.isArray(f.opciones) || !f.opciones.length))
    )
  ) {
    throw new ErrorDominio(
      "El formulario contiene campos inválidos. Revisa claves, tipos y opciones de las listas."
    );
  }
  if (new Set(schema.map((f: any) => f.clave)).size !== schema.length) {
    throw new ErrorDominio("Las claves de campo deben ser únicas.");
  }

  const escalamiento = Array.isArray(reglas_escalamiento) ? reglas_escalamiento : [];
  if (
    escalamiento.length > 10 ||
    escalamiento.some(
      (r: any) =>
        !Number.isInteger(Number(r.despues_horas)) ||
        Number(r.despues_horas) < 1 ||
        !Number.isInteger(Number(r.id_departamento))
    )
  ) {
    throw new ErrorDominio("Las reglas de escalamiento no son válidas.");
  }

  const resolver = id_departamento_resolutor ? Number(id_departamento_resolutor) : null;
  if (resolver) {
    const existe = await llamarFuncionFila<{ existe: boolean }>("fn_departamento_ti_activo", [resolver]);
    if (!existe?.existe) throw new ErrorDominio("El grupo resolutor debe ser un departamento de TI activo.");
  }

  try {
    const consecutivo = await llamarFuncionFila<{ siguiente: number }>("fn_servicio_siguiente_numero", [id_tipo_ticket, categoriaId, null]);
    const codigoGenerado = `SRV-${Number(id_tipo_ticket) === 1 ? "INC" : "SOL"}-${codigoCorto}-${String(consecutivo?.siguiente || 1).padStart(3, "0")}`;
    // Crea el servicio, su audiencia y sus pasos (los estándar ITIL 4 si no se envían) en una sola operación.
    const creado = await llamarProcedimiento<{ id_servicio: number }>(
      "sp_servicio_crear",
      [
        codigoGenerado,
        id_tipo_ticket,
        categoriaId,
        nombre.trim(),
        descripcion_comercial.trim(),
        entregable.trim(),
        requiere_aprobacion ?? false,
        sla_horas_resolucion || defaultResolucion,
        sla_horas_respuesta || defaultRespuesta,
        costo_referencial || 0.0,
        icono || "servicio",
        JSON.stringify(schema),
        resolver,
        JSON.stringify(escalamiento),
        perfiles.map(Number),
        Array.isArray(body.pasos) && body.pasos.length > 0
          ? JSON.stringify(
              body.pasos.map((p: any) => ({
                orden: p.orden,
                codigo_paso: p.codigo_paso,
                nombre_paso: p.nombre_paso,
                rol_ejecutor: p.rol_ejecutor,
                es_compuerta_aprobacion: p.es_compuerta_aprobacion ?? false,
                pausa_sla: p.pausa_sla ?? false,
              }))
            )
          : null,
      ],
      1
    );
    const nuevo = await llamarFuncionFila<ServicioCatalogo>("fn_servicio_fila", [creado!.id_servicio]);

    if (nuevo) {
      await llamarProcedimiento(
        "sp_auditoria_registrar",
        [
          contexto.idUsuario,
          "SERVICIOS",
          "CREAR_SERVICIO",
          `El usuario ${contexto.nombres} dio de alta el nuevo servicio [${nuevo.codigo_servicio}] ${nuevo.nombre} con SLA de resolución de ${nuevo.sla_horas_resolucion}h.`,
          JSON.stringify({
            id_servicio: nuevo.id_servicio,
            codigo_servicio: nuevo.codigo_servicio,
            nombre: nuevo.nombre,
            sla_horas_resolucion: nuevo.sla_horas_resolucion,
          }),
          contexto.ip,
        ]
      );
    }

    return nuevo;
  } catch (err: any) {
    if (err?.code === "23505") {
      throw new ErrorDominio("El código de servicio ya existe", 409);
    }
    throw err;
  }
}

export interface AsignacionCategoria {
  id_categoria?: unknown;
  ids_servicios?: unknown;
}

export async function asignarCategoriaServicios(
  body: AsignacionCategoria,
  contexto: ContextoAuditoriaServicio
) {
  const { id_categoria, ids_servicios } = body;

  if (!id_categoria || !Array.isArray(ids_servicios) || ids_servicios.length === 0) {
    throw new ErrorDominio("Debe seleccionar al menos un servicio y especificar la categoría de destino.");
  }

  const idsInt = ids_servicios
    .map((id: any) => Number(id))
    .filter((id: number) => !isNaN(id) && id > 0);
  if (idsInt.length === 0) {
    throw new ErrorDominio("Identificadores de servicio inválidos.");
  }

  // Uno por uno con la misma regla que al editar un servicio: la categoría debe
  // ser del mismo tipo de ticket y el código del servicio se renumera con ella.
  for (const idServicio of idsInt) {
    await actualizarServicio(idServicio, { id_categoria: Number(id_categoria) }, contexto);
  }

  return { ok: true, mensaje: `Se asignaron ${idsInt.length} servicios exitosamente.` };
}
