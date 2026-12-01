import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila, transaccion } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function obtenerRelacionesProblemas() {
  const [
    reglasUmbral,
    configIncidentes,
    configKedb,
    configRfc,
    configConocimiento,
    configCmdb,
    versiones,
    servicios,
    categorias,
    elementosConfig,
  ] = await Promise.all([
    llamarFuncion<any>("fn_problema_regla_umbral_listar_relaciones_problemas"),
    llamarFuncionFila<any>("fn_problema_config_incidentes_vinculados_listar"),
    llamarFuncionFila<any>("fn_problema_config_kedb_listar"),
    llamarFuncionFila<any>("fn_problema_config_rfc_listar"),
    llamarFuncionFila<any>("fn_problema_config_conocimiento_listar"),
    llamarFuncionFila<any>("fn_problema_config_cmdb_listar"),
    llamarFuncion<any>("fn_problema_relaciones_version_listar"),
    llamarFuncion<any>("fn_servicio_catalogo_listar_relaciones_problemas").catch(() => []),
    llamarFuncion<any>("fn_categoria_ticket_listar").catch(() => []),
    llamarFuncion<any>("fn_activo_listar_relaciones_problemas").catch(() => []),
  ]);

  const versionPublicada = versiones.find((v) => v.estado === "publicado") || {
    numero_version: 1,
    fecha_publicacion: new Date().toISOString(),
    autor_nombre: "Sistema Base",
  };

  return {
    ok: true,
    datos: {
      reglasUmbral,
      configIncidentes: configIncidentes || {},
      configKedb: configKedb || {},
      configRfc: configRfc || {},
      configConocimiento: configConocimiento || {},
      configCmdb: configCmdb || {},
      versionPublicada,
      versiones,
      catalogosAuxiliares: {
        servicios,
        categorias,
        clasesCI: elementosConfig.map((c: any) => c.clase),
      },
    },
  };
}

export async function guardarBorradorRelaciones(datos: any) {
  await transaccion(async (client) => {
    if (datos.configIncidentes) {
      await llamarProcedimiento("sp_problema_config_incidentes_vinculados_actualizar", [
          JSON.stringify(datos.configIncidentes.tipos_vinculo || []),
          JSON.stringify(datos.configIncidentes.estados_incidente_permitidos || []),
          datos.configIncidentes.max_incidentes_por_problema || 500,
          datos.configIncidentes.permitir_vinculo_multiple_abierto ?? false,
          datos.configIncidentes.heredar_servicio ?? true,
          datos.configIncidentes.heredar_ci ?? true,
          datos.configIncidentes.heredar_categoria ?? true,
          JSON.stringify(datos.configIncidentes.perfiles_desvincular || [1, 10]),
          datos.configIncidentes.motivo_desvincular_obligatorio ?? true,
          datos.configIncidentes.mostrar_aviso_incidente ?? true,
          datos.configIncidentes.mostrar_solucion_temporal_incidente ?? true,
          datos.configIncidentes.audiencia_solucion_temporal_mesa ?? true,
          datos.configIncidentes.audiencia_solucion_temporal_tecnicos ?? true,
          datos.configIncidentes.audiencia_solucion_temporal_solicitante ?? false,
          datos.configIncidentes.sugerir_problema_registro_incidente ?? true,
          datos.configIncidentes.accion_error_conocido || "agregar_nota_workaround",
          datos.configIncidentes.politica_cierre || "C_resolucion_asistida",
          datos.configIncidentes.codigo_resolucion_masiva || "Solventado por resolución de problema",
          datos.configIncidentes.plantilla_nota_masiva || "",
          datos.configIncidentes.notificar_solicitantes_masiva ?? true,
          datos.configIncidentes.exigir_sin_incidentes_abiertos ?? true,
        ], 0, client);
    }

    if (datos.configKedb) {
      await llamarProcedimiento("sp_problema_config_kedb_actualizar_borrador_relaciones", [
          datos.configKedb.req_solucion_temporal ?? true,
          datos.configKedb.req_sintomas ?? true,
          datos.configKedb.req_servicio_ci ?? true,
          datos.configKedb.req_causa_raiz ?? false,
          datos.configKedb.req_instrucciones_paso_paso ?? true,
          datos.configKedb.req_aprobacion_gestor ?? true,
          datos.configKedb.perfil_aprobador || 10,
          JSON.stringify(datos.configKedb.estados_ciclo || []),
          JSON.stringify(datos.configKedb.publicacion_directa_perfiles || [1, 10]),
          datos.configKedb.revision_periodica_meses || 6,
          datos.configKedb.recordatorio_dias_antes || 15,
          datos.configKedb.pasar_a_revision_si_vence ?? true,
          datos.configKedb.retiro_automatico_solucion_permanente ?? true,
          datos.configKedb.audiencia_mesa_servicio ?? true,
          datos.configKedb.audiencia_tecnicos_todos ?? true,
          datos.configKedb.audiencia_tecnicos_grupo ?? true,
          datos.configKedb.audiencia_autoservicio_portal ?? false,
          datos.configKedb.sugerir_ke_en_incidente ?? true,
          datos.configKedb.peso_servicio ?? 4,
          datos.configKedb.peso_categoria ?? 3,
          datos.configKedb.peso_ci ?? 5,
          datos.configKedb.peso_clase_ci ?? 2,
          datos.configKedb.peso_palabras_titulo ?? 4,
          datos.configKedb.peso_palabras_descripcion ?? 3,
          datos.configKedb.umbral_minimo_coincidencia ?? 60,
          datos.configKedb.maximo_sugerencias ?? 5,
          JSON.stringify(datos.configKedb.campos_ke || []),
        ], 0, client);
    }

    if (datos.configRfc) {
      await llamarProcedimiento("sp_problema_config_rfc_actualizar_borrador_relaciones", [
          datos.configRfc.exigir_rfc_para_pendiente_cambio ?? true,
          datos.configRfc.permitir_varias_rfc ?? true,
          datos.configRfc.maximo_rfc || 5,
          datos.configRfc.tipo_cambio_sugerido || "Normal",
          datos.configRfc.regla_p1_riesgo_recurrencia ?? true,
          JSON.stringify(datos.configRfc.mapeo_campos || []),
          datos.configRfc.exigir_todas_rfc_implementadas_exito ?? true,
          datos.configRfc.accion_rfc_fallida || "volver_causa_raiz",
          datos.configRfc.crear_tarea_rfc_fallida ?? true,
          datos.configRfc.plantilla_tarea_rfc_fallida || "",
          JSON.stringify(datos.configRfc.notificar_roles_rfc_fallida || []),
          datos.configRfc.pasar_automatico_a_resuelto ?? true,
          datos.configRfc.verificacion_post_cambio_dias || 7,
          datos.configRfc.sincronizacion_tiempo_real ?? true,
        ], 0, client);
    }

    if (datos.configConocimiento) {
      await llamarProcedimiento("sp_problema_config_conocimiento_actualizar", [
          datos.configConocimiento.generar_al_publicar_ke ?? true,
          datos.configConocimiento.generar_al_resolver ?? true,
          datos.configConocimiento.generar_al_cerrar ?? false,
          datos.configConocimiento.solo_manual ?? false,
          JSON.stringify(datos.configConocimiento.tipo_articulo_por_evento || {}),
          JSON.stringify(datos.configConocimiento.plantilla_mapeo || {}),
          datos.configConocimiento.audiencia_defecto || "segun_error_conocido",
          datos.configConocimiento.id_categoria_defecto || 1,
          datos.configConocimiento.responsable_revision || "responsable_categoria",
          datos.configConocimiento.articulo_obligatorio_para_cerrar ?? false,
          JSON.stringify(datos.configConocimiento.excepciones_codigos_cierre || []),
          datos.configConocimiento.estado_inicial_borrador || "Borrador",
        ], 0, client);
    }

    if (datos.configCmdb) {
      await llamarProcedimiento("sp_problema_config_cmdb_actualizar_borrador_relaciones", [
          datos.configCmdb.herencia_ci_desde_incidentes ?? true,
          datos.configCmdb.validar_relacion_ci_servicio || "avisar",
          JSON.stringify(datos.configCmdb.clases_ci_permitidas || []),
          datos.configCmdb.maximo_ci_por_problema || 100,
          datos.configCmdb.mostrar_marca_problema_abierto ?? true,
          datos.configCmdb.mostrar_marca_ke_vigente ?? true,
          datos.configCmdb.sugerir_impacto_alto_si_criticidad_mayor || "CRITICO",
          datos.configCmdb.servicio_critico_activa_problema_mayor ?? true,
          datos.configCmdb.accion_baja_ci_con_problemas || "avisar_responsable",
        ], 0, client);
    }
  });

  return { ok: true, mensaje: "Borrador guardado exitosamente" };
}

export async function publicarRelaciones(motivo: string | undefined, idUsuario: number) {
  if (!motivo || motivo.trim().length < 10) {
    throw new ErrorDominio("El motivo del cambio debe tener al menos 10 caracteres.");
  }

  const ultima = await llamarFuncionFila<any>("fn_problema_relaciones_version_maximo");
  const nuevaVersionNum = (ultima?.max_v || 0) + 1;

  const instantanea = await transaccion(async (client) => {
    const u = await llamarFuncion("fn_problema_regla_umbral_listar_relaciones_publicar", [], client);
    const inc = await llamarFuncion("fn_problema_config_incidentes_vinculados_listar", [], client);
    const kedb = await llamarFuncion("fn_problema_config_kedb_listar", [], client);
    const rfc = await llamarFuncion("fn_problema_config_rfc_listar", [], client);
    const con = await llamarFuncion("fn_problema_config_conocimiento_listar", [], client);
    const cmdb = await llamarFuncion("fn_problema_config_cmdb_listar", [], client);

    const dataSnapshot = {
      reglasUmbral: u,
      configIncidentes: inc[0],
      configKedb: kedb[0],
      configRfc: rfc[0],
      configConocimiento: con[0],
      configCmdb: cmdb[0],
    };

    const resV = await llamarProcedimientoFila("sp_problema_relaciones_version_crear", [nuevaVersionNum, JSON.stringify(dataSnapshot), motivo.trim(), idUsuario], 9, client);

    return resV;
  });

  return {
    ok: true,
    mensaje: `Configuración publicada exitosamente como v${nuevaVersionNum}`,
    version: instantanea,
  };
}

export async function descartarRelaciones() {
  const ultimaPub = await llamarFuncionFila<any>("fn_problema_relaciones_version_obtener");

  if (!ultimaPub || !ultimaPub.datos) {
    throw new ErrorDominio("No hay una versión previa publicada para restaurar");
  }

  const snap = ultimaPub.datos;
  await transaccion(async (client) => {
    if (snap.configIncidentes) {
      await llamarProcedimiento("sp_problema_config_incidentes_vinculados_restaurar", [JSON.stringify(snap.configIncidentes.tipos_vinculo), snap.configIncidentes.politica_cierre], 0, client);
    }
  });

  return { ok: true, mensaje: "Cambios descartados exitosamente" };
}

export async function restaurarFabricaRelaciones(confirmacion: string | undefined) {
  if (confirmacion !== "RESTAURAR") {
    throw new ErrorDominio("Debe escribir RESTAURAR para confirmar la restauración de fábrica");
  }

  await transaccion(async (client) => {
    await llamarProcedimiento("sp_problema_regla_umbral_eliminar_fabrica_relaciones", [], 0, client);
    await llamarProcedimiento("sp_problema_regla_umbral_crear_fabrica_relaciones_restaurar", [], 0, client);

    await llamarProcedimiento("sp_problema_config_incidentes_vinculados_actualizar_fabrica", [], 0, client);

    await llamarProcedimiento("sp_problema_config_kedb_actualizar_fabrica_relaciones", [], 0, client);

    await llamarProcedimiento("sp_problema_config_rfc_actualizar_fabrica_relaciones", [], 0, client);

    await llamarProcedimiento("sp_problema_config_cmdb_actualizar_fabrica_relaciones", [], 0, client);
  });

  return { ok: true, mensaje: "Valores de fábrica restaurados en borrador." };
}
