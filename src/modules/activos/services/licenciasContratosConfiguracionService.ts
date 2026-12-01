import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { calcularDiffConfig } from "@/shared/lib/configuracionModulo";

const MODULO = "activos_y_cmdb";
const PANTALLA = "1.5.3";

export const VALORES_FABRICA_153: Record<string, any> = {
  tipos_licencia_metricas: {
    tipos_licencia: [
      { id: "perpetua_dev", codigo: "PERP_DEV", nombre: "Perpetua por dispositivo", metrica: "dispositivo", vence: false, requiere_clave: true, reasignable: true, requiere_contrato: false, activo: true },
      { id: "perpetua_usr", codigo: "PERP_USR", nombre: "Perpetua por usuario", metrica: "usuario_nominal", vence: false, requiere_clave: true, reasignable: true, requiere_contrato: false, activo: true },
      { id: "susc_anual_usr", codigo: "SUSC_ANUAL_USR", nombre: "Suscripción anual por usuario", metrica: "usuario_nominal", vence: true, requiere_clave: false, reasignable: true, requiere_contrato: true, activo: true },
      { id: "susc_mens_usr", codigo: "SUSC_MENS_USR", nombre: "Suscripción mensual por usuario", metrica: "usuario_nominal", vence: true, requiere_clave: false, reasignable: true, requiere_contrato: true, activo: true },
      { id: "concurrente", codigo: "CONCURRENTE", nombre: "Concurrente por puesto", metrica: "usuario_concurrente", vence: true, requiere_clave: true, reasignable: false, requiere_contrato: true, activo: true },
      { id: "por_nucleo", codigo: "POR_NUCLEO", nombre: "Por núcleo de procesador (Core)", metrica: "nucleo_procesador", vence: true, requiere_clave: true, reasignable: true, requiere_contrato: true, activo: true },
      { id: "por_servidor", codigo: "POR_SERVIDOR", nombre: "Por servidor / instancia", metrica: "servidor_instancia", vence: false, requiere_clave: true, reasignable: true, requiere_contrato: false, activo: true },
      { id: "sitio_corp", codigo: "SITIO_CORP", nombre: "Corporativa o de sitio (Enterprise)", metrica: "sitio_corporativa", vence: true, requiere_clave: true, reasignable: false, requiere_contrato: true, activo: true },
      { id: "codigo_abierto", codigo: "OPEN_SOURCE", nombre: "Código abierto / Libre", metrica: "sin_limite", vence: false, requiere_clave: false, reasignable: true, requiere_contrato: false, activo: true },
      { id: "oem", codigo: "OEM", nombre: "Licencia OEM ligada a hardware", metrica: "dispositivo", vence: false, requiere_clave: true, reasignable: false, requiere_contrato: false, activo: true }
    ],
    catalogo_software: [
      { id: 1, producto: "Microsoft Windows 11 Enterprise", editor: "Microsoft Corporation", categoria: "Sistema Operativo", condicion: "autorizado" },
      { id: 2, producto: "Microsoft 365 E5", editor: "Microsoft Corporation", categoria: "Ofimática y Productividad", condicion: "autorizado" },
      { id: 3, producto: "Adobe Creative Cloud", editor: "Adobe Systems", categoria: "Diseño y Audiovisual", condicion: "restringido" },
      { id: 4, producto: "Oracle Database Enterprise Edition", editor: "Oracle Corporation", categoria: "Base de Datos", condicion: "restringido" },
      { id: 5, producto: "uTorrent / BitTorrent Client", editor: "BitTorrent Inc.", categoria: "P2P y Descargas", condicion: "prohibido" }
    ]
  },
  tipos_contrato_proveedores: {
    tipos_contrato: [
      { id: "mantenimiento", nombre: "Mantenimiento preventivo y correctivo", recurrente: true, renovacion_automatica: true, exige_sla: true, preaviso_dias: 60, activo: true },
      { id: "soporte", nombre: "Soporte técnico y actualización de software", recurrente: true, renovacion_automatica: true, exige_sla: true, preaviso_dias: 60, activo: true },
      { id: "arrendamiento", nombre: "Arrendamiento operativo (Leasing)", recurrente: true, renovacion_automatica: false, exige_sla: false, preaviso_dias: 90, activo: true },
      { id: "licenciamiento", nombre: "Licenciamiento por volumen (Enterprise Agreement)", recurrente: true, renovacion_automatica: false, exige_sla: false, preaviso_dias: 90, activo: true },
      { id: "servicios_gestionados", nombre: "Servicios gestionados y outsourcing TI", recurrente: true, renovacion_automatica: true, exige_sla: true, preaviso_dias: 90, activo: true },
      { id: "telecomunicaciones", nombre: "Telecomunicaciones y enlaces dedicados", recurrente: true, renovacion_automatica: true, exige_sla: true, preaviso_dias: 60, activo: true },
      { id: "garantia_extendida", nombre: "Póliza de garantía extendida", recurrente: false, renovacion_automatica: false, exige_sla: true, preaviso_dias: 30, activo: true },
      { id: "sla_proveedor", nombre: "Acuerdo de nivel de servicio (SLA proveedor)", recurrente: false, renovacion_automatica: true, exige_sla: true, preaviso_dias: 30, activo: true },
      { id: "otro", nombre: "Otro contrato de servicios TI", recurrente: false, renovacion_automatica: false, exige_sla: false, preaviso_dias: 30, activo: true }
    ],
    categorias_proveedor: ["Fabricante", "Distribuidor Autorizado", "Servicios TI", "Telecomunicaciones", "Consultoría"],
    estados_proveedor: [
      { id: "activo", nombre: "Activo", permite_nuevos_contratos: true },
      { id: "evaluacion", nombre: "En evaluación", permite_nuevos_contratos: true },
      { id: "suspendido", nombre: "Suspendido temporalmente", permite_nuevos_contratos: false },
      { id: "bloqueado", nombre: "Bloqueado por incumplimiento", permite_nuevos_contratos: false }
    ]
  },
  formulario_licencia_contrato: {
    campos_licencia: [
      { id: "codigo_licencia", etiqueta: "Código de licencia", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "nombre_producto", etiqueta: "Nombre del producto", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "fabricante", etiqueta: "Fabricante / Editor", seccion: "identificacion", obligatorio: true, bloqueado: false },
      { id: "tipo_licencia_id", etiqueta: "Tipo de licencia", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "metrica_id", etiqueta: "Métrica de licenciamiento", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "cantidad_adquirida", etiqueta: "Cantidad adquirida", seccion: "derechos", obligatorio: true, bloqueado: true },
      { id: "clave_serial", etiqueta: "Clave de activación (Sensible)", seccion: "derechos", obligatorio: false, bloqueado: false },
      { id: "fecha_adquisicion", etiqueta: "Fecha de adquisición", seccion: "vigencia", obligatorio: false, bloqueado: false },
      { id: "fecha_vencimiento", etiqueta: "Fecha de vencimiento", seccion: "vigencia", obligatorio: false, bloqueado: false },
      { id: "contrato_id", etiqueta: "Contrato asociado (Módulo 8)", seccion: "finanzas", obligatorio: false, bloqueado: false },
      { id: "responsable_id", etiqueta: "Responsable de la licencia", seccion: "responsabilidad", obligatorio: true, bloqueado: false }
    ],
    campos_contrato: [
      { id: "numero_contrato", etiqueta: "Número de contrato", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "titulo", etiqueta: "Título del contrato", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "tipo_contrato_id", etiqueta: "Tipo de contrato", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "proveedor_id", etiqueta: "Proveedor adjudicado", seccion: "identificacion", obligatorio: true, bloqueado: true },
      { id: "fecha_inicio", etiqueta: "Fecha de inicio", seccion: "vigencia", obligatorio: true, bloqueado: true },
      { id: "fecha_fin", etiqueta: "Fecha de fin de vigencia", seccion: "vigencia", obligatorio: true, bloqueado: true },
      { id: "monto_total", etiqueta: "Monto económico", seccion: "economico", obligatorio: false, bloqueado: false },
      { id: "moneda", etiqueta: "Moneda de facturación", seccion: "economico", obligatorio: true, bloqueado: false },
      { id: "responsable_id", etiqueta: "Responsable del contrato", seccion: "responsabilidad", obligatorio: true, bloqueado: false }
    ]
  },
  cumplimiento_sobreuso: {
    umbral_riesgo_porcentaje: 90,
    accion_sobreasignacion: "bloquear",
    alertas_sobreuso_activas: true,
    reclamacion_automatica_activo_baja: true,
    reclamacion_automatica_usuario_desactivado: true,
    alerta_software_no_autorizado: true,
    dias_inactividad_reporte_licencias_libres: 60
  },
  alertas_vencimiento_garantia: {
    alertas: [
      {
        id: "licencia_vencimiento",
        entidad: "Licencia de software",
        fecha_base: "Fecha de vencimiento",
        anticipaciones_dias: [90, 60, 30, 15, 7, 0],
        destinatarios: ["Responsable de la licencia", "Gestor de Activos y Configuración"],
        activo: true
      },
      {
        id: "licencia_soporte",
        entidad: "Soporte de licencia",
        fecha_base: "Fin de soporte técnico",
        anticipaciones_dias: [60, 30, 7],
        destinatarios: ["Responsable de la licencia", "Gestor de Activos y Configuración"],
        activo: true
      },
      {
        id: "contrato_fin",
        entidad: "Contrato con proveedor",
        fecha_base: "Fecha de fin y límite de no renovación",
        anticipaciones_dias: [120, 90, 60, 30, 15, 0],
        destinatarios: ["Responsable del contrato", "Gestor de Activos y Configuración", "Gestor de Área"],
        activo: true
      },
      {
        id: "garantia_activo",
        entidad: "Garantía de hardware",
        fecha_base: "Fin de garantía de fábrica",
        anticipaciones_dias: [60, 30, 7],
        destinatarios: ["Gestor de Activos y Configuración", "Custodio del activo"],
        activo: true
      },
      {
        id: "eol_eos_modelo",
        entidad: "Fin de vida del modelo (EOL/EOS)",
        fecha_base: "Fecha EOL/EOS homologada",
        anticipaciones_dias: [180, 90],
        destinatarios: ["Gestor de Activos y Configuración"],
        activo: true
      },
      {
        id: "fin_vida_activo",
        entidad: "Fin de vida útil del activo",
        fecha_base: "Fecha de fin de vida calculada",
        anticipaciones_dias: [180, 90, 30],
        destinatarios: ["Gestor de Activos y Configuración"],
        activo: true
      },
      {
        id: "prestamo_activo",
        entidad: "Préstamo temporal de equipo",
        fecha_base: "Fecha prevista de devolución",
        anticipaciones_dias: [3, 1, 0, -1, -7],
        destinatarios: ["Custodio", "Supervisor"],
        activo: true
      },
      {
        id: "revision_cmdb",
        entidad: "Auditoría periódica de CMDB",
        fecha_base: "Fecha programada de campaña",
        anticipaciones_dias: [14, 3],
        destinatarios: ["Responsable de la campaña"],
        activo: true
      }
    ]
  },
  renovacion: {
    estados_renovacion: ["Pendiente", "En gestión", "Renovado", "No renovar", "Vencido sin renovar"],
    anticipacion_crear_solicitud_dias: 60,
    servicio_solicitud_renovacion_id: 110,
    bloquear_nuevas_asignaciones_si_vencida: true,
    aprobacion_por_montos: [
      { desde: 0, hasta: 5000, perfil_aprobador: "Supervisor", orden: 1 },
      { desde: 5001, hasta: 50000, perfil_aprobador: "Aprobador", orden: 2 },
      { desde: 50001, hasta: 999999, perfil_aprobador: "Administrador", orden: 3 }
    ],
    motivos_no_renovacion: [
      { id: "migracion_alternativa", nombre: "Migración a plataforma o solución alternativa", activo: true },
      { id: "desuso_obsolescencia", nombre: "Pérdida de necesidad operativa / Desuso", activo: true },
      { id: "reduccion_presupuesto", nombre: "Optimización o reducción presupuestal", activo: true },
      { id: "cambio_proveedor", nombre: "Reemplazo por proveedor homologado más competitivo", activo: true }
    ]
  }
};

export async function obtenerConfiguracionLicenciasContratos(idUsuario: number | undefined, pestana: string) {
  // 1. Versión publicada activa
  const versionPublicada = await llamarFuncionFila("fn_version_publicada", [MODULO, PANTALLA, pestana]);

  // 2. Borrador activo
  const borradorActual = await llamarFuncionFila("fn_version_borrador", [MODULO, PANTALLA, pestana]);

  // 3. Bloqueo concurrente
  const recursoLock = `activos:1.5.3:${pestana}`;
  const bloqueoActual = await llamarFuncionFila("fn_edicion_bloqueo_detalle", [recursoLock]);

  const snapshotBase = versionPublicada?.instantanea || VALORES_FABRICA_153[pestana] || {};
  const snapshotActivo = borradorActual?.instantanea || snapshotBase;
  const diferencias = calcularDiffConfig(snapshotBase, snapshotActivo);

  // Contar activos registrados
  const totalActivos = await llamarFuncionFila("fn_activo_contar_configuracion_ciclos_vida_transiciones");

  // Historial de versiones
  const historialVersiones = await llamarFuncion("fn_version_historial", [MODULO, PANTALLA, pestana]);

  return {
    pestana,
    version_publicada: versionPublicada ? {
      ...versionPublicada,
      instantanea: versionPublicada.instantanea || VALORES_FABRICA_153[pestana]
    } : {
      numero_version: 1,
      instantanea: VALORES_FABRICA_153[pestana]
    },
    borrador: borradorActual ? {
      ...borradorActual,
      instantanea: borradorActual.instantanea
    } : null,
    tiene_borrador: !!borradorActual,
    bloqueo: bloqueoActual ? {
      bloqueado_por_mi: idUsuario === bloqueoActual.id_usuario,
      usuario_nombre: bloqueoActual.nombre_completo || "Otro usuario",
      expira_en: bloqueoActual.fecha_expiracion
    } : null,
    diff_preview: diferencias,
    total_activos: parseInt(totalActivos?.total || "0", 10),
    historial_versiones: historialVersiones || []
  };
}

export interface ResultadoConfig {
  httpStatus: number;
  payload: any;
}

export async function procesarAccionLicenciasContratos(idUsuario: number, body: any): Promise<ResultadoConfig> {
  const { pestana, instantanea, motivo, version_id_origen } = body;
  const accion = body.accion || "guardar_borrador";

  if (!pestana) {
    throw new ErrorDominio("La pestaña es obligatoria");
  }

  const recursoLock = `activos:1.5.3:${pestana}`;

  if (accion === "adquirir_bloqueo" || accion === "solicitar_control") {
    await llamarProcedimiento("sp_edicion_liberar_vencida", [recursoLock]);
    const existente = await llamarFuncionFila("fn_edicion_bloqueo", [recursoLock]);

    if (accion !== "solicitar_control" && existente && existente.id_usuario !== idUsuario && new Date(existente.fecha_expiracion) > new Date()) {
      return {
        httpStatus: 423,
        payload: {
          bloqueado: true,
          mensaje: "La pestaña está siendo editada por otro usuario"
        }
      };
    }

    await llamarProcedimiento("sp_edicion_tomar", [recursoLock, idUsuario]);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo adquirido" } };
  }

  if (accion === "liberar_bloqueo") {
    await llamarProcedimiento("sp_edicion_liberar_propia", [recursoLock, idUsuario]);
    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo liberado" } };
  }

  if (accion === "guardar_borrador") {
    const versionPub = await llamarFuncionFila("fn_version_publicada_contenido", [MODULO, PANTALLA, pestana]);

    const diferencias = calcularDiffConfig(versionPub?.instantanea || VALORES_FABRICA_153[pestana], instantanea);

    await llamarProcedimiento("sp_version_descartar_borrador", [MODULO, PANTALLA, pestana]);

    const nuevoBorrador = await llamarProcedimientoFila("sp_version_registrar", [
      MODULO,
      PANTALLA,
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(instantanea),
      JSON.stringify(diferencias),
      motivo || "Borrador de trabajo",
      null,
      idUsuario,
    ], 3);

    await llamarProcedimiento("sp_edicion_extender", [recursoLock, idUsuario]);

    return {
      httpStatus: 200,
      payload: {
        ok: true,
        mensaje: "Borrador guardado exitosamente",
        borrador: {
          id_version: nuevoBorrador?.id_version,
          instantanea,
          diferencias,
          fecha_creacion: nuevoBorrador?.fecha_creacion
        }
      }
    };
  }

  if (accion === "restaurar_fabrica") {
    const fabrica = VALORES_FABRICA_153[pestana];
    if (!fabrica) {
      throw new ErrorDominio("No existen valores de fábrica para esta pestaña", 404);
    }

    const versionPub = await llamarFuncionFila("fn_version_publicada_numero", [MODULO, PANTALLA, pestana]);

    const diferencias = calcularDiffConfig(versionPub?.instantanea, fabrica);

    await llamarProcedimiento("sp_version_descartar_borrador", [MODULO, PANTALLA, pestana]);

    const borradorRestaurado = await llamarProcedimientoFila("sp_version_registrar", [
      MODULO,
      PANTALLA,
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(fabrica),
      JSON.stringify(diferencias),
      "Restauración de valores de fábrica en borrador",
      null,
      idUsuario,
    ], 3);

    return {
      httpStatus: 200,
      payload: {
        ok: true,
        mensaje: "Valores de fábrica cargados en borrador",
        borrador: {
          id_version: borradorRestaurado?.id_version,
          instantanea: fabrica,
          diferencias,
          fecha_creacion: borradorRestaurado?.fecha_creacion
        }
      }
    };
  }

  if (accion === "restaurar_version") {
    if (!version_id_origen) {
      throw new ErrorDominio("ID de versión requerido");
    }

    const versionOrigen = await llamarFuncionFila("fn_version_contenido", [version_id_origen]);

    if (!versionOrigen?.instantanea) {
      throw new ErrorDominio("Versión no encontrada", 404);
    }

    const versionPub = await llamarFuncionFila("fn_version_publicada_numero", [MODULO, PANTALLA, pestana]);

    const diferencias = calcularDiffConfig(versionPub?.instantanea, versionOrigen.instantanea);

    await llamarProcedimiento("sp_version_descartar_borrador", [MODULO, PANTALLA, pestana]);

    const borradorRestaurado = await llamarProcedimientoFila("sp_version_registrar", [
      MODULO,
      PANTALLA,
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(versionOrigen.instantanea),
      JSON.stringify(diferencias),
      motivo || `Restaurado desde versión previa #${version_id_origen}`,
      null,
      idUsuario,
    ], 3);

    return {
      httpStatus: 200,
      payload: {
        ok: true,
        mensaje: "Versión histórica cargada en borrador",
        borrador: {
          id_version: borradorRestaurado?.id_version,
          instantanea: versionOrigen.instantanea,
          diferencias,
          fecha_creacion: borradorRestaurado?.fecha_creacion
        }
      }
    };
  }

  throw new ErrorDominio("Acción no reconocida");
}

export async function publicarConfiguracionLicenciasContratos(idUsuario: number, body: any) {
  const { pestana, instantanea, motivo, diferencias } = body;

  if (!pestana) {
    throw new ErrorDominio("Pestaña requerida");
  }

  if (!motivo || motivo.trim().length < 10) {
    throw new ErrorDominio("El motivo de publicación debe tener al menos 10 caracteres");
  }

  const borrador = await llamarFuncionFila("fn_version_borrador_diferencias", [MODULO, PANTALLA, pestana]);

  if (!borrador && !instantanea) {
    throw new ErrorDominio("No hay un borrador pendiente de publicación");
  }

  const snapshotFinal = instantanea || borrador.instantanea;

  const ultimaPub = await llamarFuncionFila("fn_version_publicada_numero", [MODULO, PANTALLA, pestana]);

  const nuevoNumeroVersion = (ultimaPub?.numero_version || 0) + 1;

  await llamarProcedimiento("sp_version_retirar_publicada", [MODULO, PANTALLA, pestana]);

  await llamarProcedimiento("sp_version_descartar_borrador", [MODULO, PANTALLA, pestana]);

  const nuevaPublicacion = await llamarProcedimientoFila("sp_version_registrar", [
    MODULO,
    PANTALLA,
    pestana,
    nuevoNumeroVersion,
    true,
    false,
    JSON.stringify(snapshotFinal),
    JSON.stringify(diferencias || borrador?.diferencias || { cambios: ["Publicación formal"] }),
    motivo.trim(),
    null,
    idUsuario,
  ], 3);

  const recursoLock = `activos:1.5.3:${pestana}`;
  await llamarProcedimiento("sp_edicion_liberar", [recursoLock]);

  return {
    ok: true,
    mensaje: `Versión v${nuevoNumeroVersion} publicada exitosamente`,
    id_version: nuevaPublicacion?.id_version,
    numero_version: nuevoNumeroVersion,
    fecha_creacion: nuevaPublicacion?.fecha_creacion
  };
}

export async function descartarBorradorLicenciasContratos(pestana: string) {
  if (!pestana) {
    throw new ErrorDominio("Pestaña requerida");
  }

  await llamarProcedimiento("sp_version_descartar_borrador", [MODULO, PANTALLA, pestana]);

  const recursoLock = `activos:1.5.3:${pestana}`;
  await llamarProcedimiento("sp_edicion_liberar", [recursoLock]);

  return { ok: true, mensaje: "Borrador descartado correctamente" };
}
