import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { calcularDiffConfig } from "@/shared/lib/configuracionModulo";

// Valores de fábrica de la configuración de comités (CAB y ECAB), la única pestaña del submódulo 1.3.3.3.
export const PESTANAS_FLUJO_EVALUACION = ["comites"] as const;

export const VALORES_FABRICA_1333: Record<string, any> = {
  comites: {
    cab: {
      nombre: "Comité Asesor de Cambios (CAB)",
      descripcion: "Órgano colegiado multidisciplinario encargado de evaluar la conveniencia técnica, de impacto y continuidad de los cambios significativos.",
      quorum_minimo: 3,
      presencia_presidente_obligatoria: true,
      regla_aprobacion: "mayoria_simple",
      desempate: "voto_calidad_presidente",
      voto_asincrono_permitido: true,
      plazo_voto_asincrono_horas: 48,
      dictamenes_permitidos: ["aprobar", "aprobar_con_condiciones", "rechazar", "aplazar", "solicitar_informacion"],
      abstenciones_cuentan_para_quorum: false,
      exclusion_conflicto_interes: true,
      reunion: {
        frecuencia: "semanal",
        dia_semana: "miercoles",
        hora_inicio: "10:00",
        duracion_minutos: 60,
        ubicacion_enlace: "Sala de Coordinación TI / Teams",
        corte_agenda_horas: 24,
        plantilla_acta: "ACTA DE REUNIÓN CAB\nFecha: {{fecha}}\nAsistentes: {{asistentes}}\nQuórum: {{quorum}}\nRFCs Tratadas: {{rfcs}}\nVotación y Dictamen: {{dictamen}}\nObservaciones y Acuerdos: {{observaciones}}"
      },
      miembros: [] // Se asignan desde la configuración con usuarios reales del sistema
    },
    ecab: {
      nombre: "Comité de Cambios de Emergencia (ECAB)",
      descripcion: "Grupo reducido con autoridad delegada para la deliberación y toma de decisiones inmediata sobre cambios críticos y de emergencia.",
      quorum_minimo: 2,
      presencia_presidente_obligatoria: true,
      regla_aprobacion: "dos_de_tres",
      desempate: "voto_calidad_presidente",
      voto_asincrono_permitido: true,
      plazo_voto_asincrono_horas: 2,
      dictamenes_permitidos: ["aprobar", "aprobar_con_condiciones", "rechazar"],
      abstenciones_cuentan_para_quorum: false,
      exclusion_conflicto_interes: true,
      plazos_decision_horas: { p1: 2, p2: 4, p3: 8, p4: 24 },
      permitir_decision_verbal: true,
      campos_decision_verbal: ["quien_autorizo", "medio_comunicacion", "fecha_hora"],
      revision_retroactiva_cab_obligatoria: true,
      miembros: [] // Se asignan desde la configuración con usuarios reales del sistema
    }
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

function validarPestana(pestana: string) {
  if (!(PESTANAS_FLUJO_EVALUACION as readonly string[]).includes(pestana)) {
    throw new ErrorDominio("Pestaña de configuración no válida.");
  }
}

export async function obtenerConfiguracionFlujoEvaluacion(idUsuario: number | undefined, pestana: string) {
  validarPestana(pestana);
  // Versión publicada activa
  const versionPublicada = await llamarFuncionFila("fn_version_publicada", ["gestion_de_cambios", "1.3.3.3", pestana]);

  // Borrador activo
  const borradorActual = await llamarFuncionFila("fn_version_borrador", ["gestion_de_cambios", "1.3.3.3", pestana]);

  // Bloqueo concurrente
  const recursoLock = `cambios:1.3.3.3:${pestana}`;
  const bloqueoActual = await llamarFuncionFila("fn_edicion_bloqueo_detalle", [recursoLock]);

  const snapshotBase = versionPublicada?.instantanea || VALORES_FABRICA_1333[pestana] || {};
  const snapshotActivo = borradorActual?.instantanea || snapshotBase;
  const diferencias = calcularDiff(snapshotBase, snapshotActivo);

  // Contar RFCs abiertas que podrían ser impactadas
  const rfcsAbiertas = await llamarFuncionFila("fn_cambio_contar_configuracion_flujo_evaluacion");

  // Historial de versiones
  const historialVersiones = await llamarFuncion("fn_version_historial", ["gestion_de_cambios", "1.3.3.3", pestana]);

  // Obtener catálogo de usuarios para selectores de comités y aprobadores
  const usuariosCatalogo = await llamarFuncion("fn_usuario_listar_configuracion_flujo_evaluacion");

  // Obtener departamentos para áreas afectadas
  const departamentosCatalogo = await llamarFuncion("fn_departamento_empresa_listar_configuracion_flujo");

  return {
    pestana,
    version_publicada: versionPublicada ? {
      ...versionPublicada,
      instantanea: versionPublicada.instantanea || VALORES_FABRICA_1333[pestana]
    } : {
      numero_version: 1,
      instantanea: VALORES_FABRICA_1333[pestana]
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
    historial_versiones: historialVersiones || [],
    catalogo_usuarios: usuariosCatalogo || [],
    catalogo_departamentos: departamentosCatalogo || []
  };
}

export async function publicarConfiguracionFlujoEvaluacion(idUsuario: number, body: any) {
  const { pestana, instantanea, motivo, impacto_resumen } = body;

  if (!pestana || !instantanea) {
    throw new ErrorDominio("Pestaña y contenido son obligatorios");
  }
  validarPestana(pestana);

  if (!motivo || motivo.trim().length < 5) {
    throw new ErrorDominio("El motivo de publicación es obligatorio (mínimo 5 caracteres)");
  }

  const userId = idUsuario;
  const recursoLock = `cambios:1.3.3.3:${pestana}`;

  // Validar bloqueo concurrente
  const bloqueoActual = await llamarFuncionFila("fn_edicion_usuario_y_expiracion", [recursoLock]);

  if (bloqueoActual && bloqueoActual.id_usuario !== userId) {
    throw new ErrorDominio("No se puede publicar: la configuración está bloqueada por otro usuario", 423);
  }

  // Obtener versión publicada actual
  const versionActual = await llamarFuncionFila("fn_version_publicada_resumen", ["gestion_de_cambios", "1.3.3.3", pestana]);

  const nuevoNumeroVersion = (versionActual?.numero_version || 0) + 1;
  const diferencias = calcularDiff(versionActual?.instantanea || VALORES_FABRICA_1333[pestana], instantanea);

  // Marcar anteriores como no publicadas
  await llamarProcedimiento("sp_version_retirar_publicada", ["gestion_de_cambios", "1.3.3.3", pestana]);

  // Insertar nueva versión publicada
  const nuevaVersion = await llamarProcedimientoFila("sp_version_registrar", [
    "gestion_de_cambios",
    "1.3.3.3",
    pestana,
    nuevoNumeroVersion,
    true,
    false,
    JSON.stringify(instantanea),
    JSON.stringify(diferencias),
    motivo.trim(),
    impacto_resumen || "Publicación de cambios",
    userId,
  ], 3);

  // Eliminar borrador
  await llamarProcedimiento("sp_version_descartar_borrador", ["gestion_de_cambios", "1.3.3.3", pestana]);

  // Liberar bloqueo concurrente
  await llamarProcedimiento("sp_edicion_liberar", [recursoLock]);

  return {
    ok: true,
    mensaje: `Versión ${nuevoNumeroVersion} publicada exitosamente`,
    version: nuevaVersion,
    diferencias
  };
}

