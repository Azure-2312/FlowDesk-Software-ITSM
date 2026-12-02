import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { calcularDiffConfig } from "@/shared/lib/configuracionModulo";

export const VALORES_FABRICA_1332: Record<string, any> = {
  matriz_autoridad: {
    reglas: [
      {
        id: "regla_1",
        orden: 1,
        nombre: "Estándar: Preautorizado con modelo aprobado y riesgo bajo",
        activa: true,
        condiciones: {
          tipo_cambio: "estandar",
          nivel_riesgo: ["bajo"],
          modelo_aprobado: true
        },
        sin_aprobacion: true,
        etapas: []
      },
      {
        id: "regla_2",
        orden: 2,
        nombre: "Estándar con riesgo no bajo: Reclasificación a Normal",
        activa: true,
        condiciones: {
          tipo_cambio: "estandar",
          nivel_riesgo: ["medio", "alto", "critico"]
        },
        accion_especial: "reclasificar_a_normal",
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "tecnica", nombre: "Evaluación Técnica", modo: "secuencial" },
          { etapa_id: "gestor_cambios", nombre: "Aprobación Gestor de Cambios", modo: "secuencial" }
        ]
      },
      {
        id: "regla_3",
        orden: 3,
        nombre: "Emergencia: Comité de Emergencia (ECAB) y revisión retroactiva",
        activa: true,
        condiciones: {
          tipo_cambio: "emergencia"
        },
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "ecab", nombre: "Comité de Emergencia (ECAB)", modo: "secuencial" },
          { etapa_id: "cab_retroactivo", nombre: "Revisión Retroactiva por CAB", modo: "secuencial" }
        ]
      },
      {
        id: "regla_4",
        orden: 4,
        nombre: "Normal - Riesgo Bajo",
        activa: true,
        condiciones: {
          tipo_cambio: "normal",
          nivel_riesgo: ["bajo"]
        },
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "tecnica", nombre: "Evaluación Técnica (Supervisor)", modo: "secuencial" },
          { etapa_id: "gestor_cambios", nombre: "Gestor de Cambios", modo: "secuencial" }
        ]
      },
      {
        id: "regla_5",
        orden: 5,
        nombre: "Normal - Riesgo Medio",
        activa: true,
        condiciones: {
          tipo_cambio: "normal",
          nivel_riesgo: ["medio"]
        },
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "tecnica", nombre: "Evaluación Técnica (Supervisor)", modo: "secuencial" },
          { etapa_id: "negocio", nombre: "Aprobación de Negocio (Gestor de Área)", modo: "secuencial" },
          { etapa_id: "gestor_cambios", nombre: "Gestor de Cambios", modo: "secuencial" }
        ]
      },
      {
        id: "regla_6",
        orden: 6,
        nombre: "Normal - Riesgo Alto",
        activa: true,
        condiciones: {
          tipo_cambio: "normal",
          nivel_riesgo: ["alto"]
        },
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "tecnica", nombre: "Evaluación Técnica (Supervisor)", modo: "secuencial" },
          { etapa_id: "negocio", nombre: "Aprobación de Negocio (Gestor de Área)", modo: "secuencial" },
          { etapa_id: "cab", nombre: "Comité de Cambios (CAB)", modo: "secuencial" }
        ]
      },
      {
        id: "regla_7",
        orden: 7,
        nombre: "Normal - Riesgo Crítico",
        activa: true,
        condiciones: {
          tipo_cambio: "normal",
          nivel_riesgo: ["critico"]
        },
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "tecnica", nombre: "Evaluación Técnica (Supervisor)", modo: "secuencial" },
          { etapa_id: "negocio", nombre: "Aprobación de Negocio (Gestor de Área)", modo: "secuencial" },
          { etapa_id: "cab", nombre: "Comité de Cambios (CAB)", modo: "secuencial" },
          { etapa_id: "direccion", nombre: "Dirección Institucional", modo: "secuencial" }
        ]
      },
      {
        id: "regla_8",
        orden: 8,
        nombre: "Regla Comodín por defecto",
        activa: true,
        condiciones: {},
        sin_aprobacion: false,
        etapas: [
          { etapa_id: "cab", nombre: "Comité de Cambios (CAB)", modo: "secuencial" }
        ]
      }
    ]
  }
};

export interface ResultadoConfig {
  httpStatus: number;
  payload: any;
}

// Wrapper local para conservar el texto exacto de las diferencias mostradas en la UI.
const calcularDiff = (original: any, modificado: any) =>
  calcularDiffConfig(original, modificado, {
    mensajeInicial: "Configuración inicial creada",
    etiquetaCambio: "clave",
    mensajeEstructura: "Estructura global actualizada",
  });

export async function obtenerConfiguracionTiposRequisitos(idUsuario: number | undefined, pestana: string) {
  const versionPublicada = await llamarFuncionFila("fn_version_publicada", ["gestion_de_cambios", "1.3.3.2", pestana]);

  const borradorActual = await llamarFuncionFila("fn_version_borrador", ["gestion_de_cambios", "1.3.3.2", pestana]);

  const recursoLock = `cambios:1.3.3.2:${pestana}`;
  const bloqueoActual = await llamarFuncionFila("fn_edicion_bloqueo_detalle", [recursoLock]);

  const snapshotBase = versionPublicada?.instantanea || VALORES_FABRICA_1332[pestana] || {};
  const snapshotActivo = borradorActual?.instantanea || snapshotBase;
  const diferencias = calcularDiff(snapshotBase, snapshotActivo);

  const rfcsAbiertas = await llamarFuncionFila("fn_cambio_contar_configuracion_flujo_evaluacion");

  const historialVersiones = await llamarFuncion("fn_version_historial_con_autor", ["gestion_de_cambios", "1.3.3.2", pestana]);

  return {
    pestana,
    version_publicada: versionPublicada ? {
      ...versionPublicada,
      instantanea: versionPublicada.instantanea || VALORES_FABRICA_1332[pestana]
    } : {
      numero_version: 1,
      instantanea: VALORES_FABRICA_1332[pestana]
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
    rfcs_abiertas_impactadas: parseInt(rfcsAbiertas?.total || "0", 10),
    historial_versiones: historialVersiones || []
  };
}

export async function procesarAccionTiposRequisitos(idUsuario: number, body: any): Promise<ResultadoConfig> {
  const { accion, pestana, instantanea, motivo, version_id_origen } = body;

  if (!pestana) {
    throw new ErrorDominio("La pestaña es obligatoria");
  }

  const userId = idUsuario;
  const recursoLock = `cambios:1.3.3.2:${pestana}`;

  if (accion === "adquirir_bloqueo") {
    await llamarProcedimiento("sp_edicion_liberar_vencida", [recursoLock]);
    const existente = await llamarFuncionFila("fn_edicion_bloqueo", [recursoLock]);

    if (existente && existente.id_usuario !== userId && new Date(existente.fecha_expiracion) > new Date()) {
      return {
        httpStatus: 423,
        payload: {
          bloqueado: true,
          mensaje: "La pestaña está siendo editada por otro usuario"
        }
      };
    }

    await llamarProcedimiento("sp_edicion_tomar", [recursoLock, userId]);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo adquirido" } };
  }

  if (accion === "liberar_bloqueo") {
    await llamarProcedimiento("sp_edicion_liberar_propia", [recursoLock, userId]);
    return { httpStatus: 200, payload: { ok: true, mensaje: "Bloqueo liberado" } };
  }

  if (accion === "guardar_borrador") {
    const versionPub = await llamarFuncionFila("fn_version_publicada_contenido", ["gestion_de_cambios", "1.3.3.2", pestana]);

    const diferencias = calcularDiff(versionPub?.instantanea || VALORES_FABRICA_1332[pestana], instantanea);

    const borradorExistente = await llamarFuncionFila("fn_version_borrador_id", ["gestion_de_cambios", "1.3.3.2", pestana]);

    if (borradorExistente) {
      await llamarProcedimiento("sp_version_actualizar_borrador", [JSON.stringify(instantanea), JSON.stringify(diferencias), userId, motivo || "Borrador en edición", borradorExistente.id_version]);
    } else {
      await llamarProcedimientoFila("sp_version_registrar", [
        "gestion_de_cambios",
        "1.3.3.2",
        pestana,
        (versionPub?.numero_version || 1),
        false,
        true,
        JSON.stringify(instantanea),
        JSON.stringify(diferencias),
        motivo || "Borrador de trabajo",
        null,
        userId,
      ], 3);
    }

    await llamarProcedimiento("sp_edicion_extender", [recursoLock, userId]);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Borrador guardado exitosamente", diferencias } };
  }

  if (accion === "restaurar_fabrica") {
    const fabrica = VALORES_FABRICA_1332[pestana];
    if (!fabrica) {
      throw new ErrorDominio("No existen valores de fábrica para esta pestaña");
    }

    const versionPub = await llamarFuncionFila("fn_version_publicada_numero", ["gestion_de_cambios", "1.3.3.2", pestana]);

    const diferencias = calcularDiff(versionPub?.instantanea, fabrica);

    await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.2", pestana]);

    await llamarProcedimientoFila("sp_version_registrar", [
      "gestion_de_cambios",
      "1.3.3.2",
      pestana,
      (versionPub?.numero_version || 1),
      false,
      true,
      JSON.stringify(fabrica),
      JSON.stringify(diferencias),
      "Restauración a valores de fábrica ITIL v4",
      null,
      userId,
    ], 3);

    return { httpStatus: 200, payload: { ok: true, mensaje: "Valores de fábrica cargados en borrador", instantanea: fabrica } };
  }

  if (accion === "restaurar_version") {
    if (!version_id_origen) {
      throw new ErrorDominio("Debe indicar la versión a restaurar");
    }

    const versionOrigen = await llamarFuncionFila("fn_version_contenido_y_numero", [version_id_origen]);

    if (!versionOrigen?.instantanea) {
      throw new ErrorDominio("Versión no encontrada", 404);
    }

    const diferencias = calcularDiff(null, versionOrigen.instantanea);

    await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.2", pestana]);

    await llamarProcedimientoFila("sp_version_registrar", [
      "gestion_de_cambios",
      "1.3.3.2",
      pestana,
      versionOrigen.numero_version,
      false,
      true,
      JSON.stringify(versionOrigen.instantanea),
      JSON.stringify(diferencias),
      `Restaurado desde versión v${versionOrigen.numero_version}`,
      null,
      userId,
    ], 3);

    return { httpStatus: 200, payload: { ok: true, mensaje: `Versión v${versionOrigen.numero_version} cargada en borrador`, instantanea: versionOrigen.instantanea } };
  }

  throw new ErrorDominio("Acción no reconocida");
}

export async function publicarConfiguracionTiposRequisitos(idUsuario: number, body: any) {
  const { pestana, motivo, impacto_resumen } = body;

  if (!pestana) {
    throw new ErrorDominio("Pestaña requerida");
  }

  const userId = idUsuario;

  const borrador = await llamarFuncionFila("fn_version_borrador_contenido", ["gestion_de_cambios", "1.3.3.2", pestana]);

  if (!borrador) {
    throw new ErrorDominio("No hay un borrador pendiente de publicación");
  }

  const versionPubPrevia = await llamarFuncionFila("fn_version_publicada_resumen", ["gestion_de_cambios", "1.3.3.2", pestana]);

  const nuevoNumero = (versionPubPrevia?.numero_version || 0) + 1;
  const diferencias = calcularDiff(versionPubPrevia?.instantanea, borrador.instantanea);

  if (versionPubPrevia) {
    await llamarProcedimiento("sp_version_retirar", [versionPubPrevia.id_version]);
  }

  const nuevaPublicada = await llamarProcedimientoFila("sp_version_registrar", [
    "gestion_de_cambios",
    "1.3.3.2",
    pestana,
    nuevoNumero,
    true,
    false,
    JSON.stringify(borrador.instantanea),
    JSON.stringify(diferencias),
    motivo || `Publicación formal versión v${nuevoNumero}`,
    impacto_resumen || "Publicación de reglas y requisitos de tipos de cambio",
    userId,
  ], 3);

  await llamarProcedimiento("sp_version_eliminar", [borrador.id_version]);

  const recursoLock = `cambios:1.3.3.2:${pestana}`;
  await llamarProcedimiento("sp_edicion_liberar", [recursoLock]);

  return {
    ok: true,
    mensaje: `Versión v${nuevoNumero} publicada exitosamente`,
    id_version: nuevaPublicada?.id_version,
    numero_version: nuevoNumero
  };
}

