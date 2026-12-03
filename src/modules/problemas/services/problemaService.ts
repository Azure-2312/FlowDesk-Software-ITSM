import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { ACCIONES, perfilPuedeAccion } from "@/shared/lib/capacidades";

export interface SesionProblema {
  idUsuario: number;
  idPerfil?: number;
}

export interface FiltrosProblemas {
  estado?: string | null;
  soloKedb?: boolean;
  vista?: string | null;
}

export async function listarProblemas(filtros: FiltrosProblemas, sesion: SesionProblema) {
  // "mios" filtra lo asignado al usuario; el alcance del perfil se aplica
  // siempre (también con vista=todos), igual que en el detalle.
  return llamarFuncion("fn_problema_listar_problemas", [
    filtros.estado ? parseInt(filtros.estado, 10) : null,
    Boolean(filtros.soloKedb),
    filtros.vista === "mios",
    sesion.idUsuario,
    sesion.idPerfil ?? null,
  ]);
}

export interface DatosProblema {
  titulo?: string;
  descripcion?: string;
  id_impacto?: unknown;
  id_urgencia?: unknown;
  id_prioridad?: unknown;
  metodo_analisis?: string;
  id_ci_afectado?: unknown;
  id_departamento?: unknown;
  id_ticket_origen?: unknown;
  causa_raiz?: string;
  solucion_temporal?: string;
  es_error_conocido?: boolean;
  id_categoria?: unknown;
  origen?: string;
}

export async function crearProblema(body: DatosProblema, sesion: SesionProblema) {
  const {
    titulo,
    descripcion,
    id_impacto,
    id_urgencia,
    id_prioridad,
    metodo_analisis,
    id_ci_afectado,
    id_departamento,
    id_ticket_origen,
    causa_raiz,
    solucion_temporal,
    es_error_conocido,
  } = body;

  let idDepartamentoFinal: number;
  if (sesion.idPerfil === 1 || sesion.idPerfil === 10) {
    if (id_departamento) {
      const depValido = await llamarFuncionFila<{ id_departamento: number }>("fn_departamento_obtener_problema_crear", [id_departamento]);
      if (!depValido) throw new ErrorDominio("El departamento de TI especificado no existe o está inactivo.", 404);
      idDepartamentoFinal = Number(depValido.id_departamento);
    } else if (id_ticket_origen) {
      const depTicket = await llamarFuncionFila<{ id_departamento: number }>("fn_ticket_obtener_problema_crear", [id_ticket_origen]);
      idDepartamentoFinal = depTicket?.id_departamento ? Number(depTicket.id_departamento) : 1;
    } else {
      const primerDep = await llamarFuncionFila<{ id_departamento: number }>("fn_departamento_primero");
      idDepartamentoFinal = primerDep ? Number(primerDep.id_departamento) : 1;
    }
  } else if (sesion.idPerfil === 2) {
    const grupoTecnico = await llamarFuncionFila<{ id_departamento: number }>("fn_tecnico_departamento", [sesion.idUsuario]);
    if (!grupoTecnico) throw new ErrorDominio("El técnico no tiene un grupo resolutor activo.", 403);
    idDepartamentoFinal = Number(grupoTecnico.id_departamento);
    if (id_departamento && Number(id_departamento) !== idDepartamentoFinal) {
      throw new ErrorDominio("Solo puedes registrar problemas para tu grupo resolutor.", 403);
    }
  } else {
    const gruposSupervisor = await llamarFuncion<{ id_departamento: number }>("fn_departamento_listar_problema_crear", [sesion.idUsuario]);
    if (id_departamento) {
      idDepartamentoFinal = Number(id_departamento);
      if (!gruposSupervisor.some((d) => Number(d.id_departamento) === idDepartamentoFinal)) {
        throw new ErrorDominio("Solo puedes registrar problemas para grupos que supervisas.", 403);
      }
    } else if (gruposSupervisor[0]) {
      idDepartamentoFinal = Number(gruposSupervisor[0].id_departamento);
    } else {
      throw new ErrorDominio("No tienes un grupo de TI asignado para registrar el problema.", 403);
    }
  }

  if (!titulo || !descripcion) {
    throw new ErrorDominio("Título y descripción son obligatorios para el Problema.");
  }

  if (id_ticket_origen) {
    const ticketDelGrupo = await llamarFuncionFila<{ existe: boolean }>("fn_problema_existe_problema_crear", [id_ticket_origen, idDepartamentoFinal]);
    if (!ticketDelGrupo?.existe) {
      throw new ErrorDominio("El incidente de origen debe pertenecer al mismo grupo resolutor del problema.");
    }
  }

  const year = new Date().getFullYear();
  const countRow = await llamarFuncionFila<{ c: string }>("fn_problema_contar_problema_crear", [year]);
  const correlativo = String(parseInt(countRow?.c || "0", 10) + 1).padStart(4, "0");
  const codigo_problema = `PRB-${year}-${correlativo}`;

  const esError = Boolean(es_error_conocido || causa_raiz || solucion_temporal);
  const estadoFinal = esError ? 4 : 1; // 4 = Error Conocido (KEDB), 1 = Registrado

  const row = await llamarProcedimientoFila<{ id_problema: number; codigo_problema: string }>("sp_problema_crear_problema_crear", [
      codigo_problema,
      titulo,
      descripcion,
      Number(id_impacto) || 2,
      Number(id_urgencia) || 2,
      Number(id_prioridad) || 2,
      estadoFinal,
      metodo_analisis || "metodo_5_porques",
      id_ci_afectado || null,
      sesion.idUsuario,
      idDepartamentoFinal,
      causa_raiz?.trim() || null,
      solucion_temporal?.trim() || null,
      esError,
      sesion.idUsuario,
    ], 2);

  const idProblema = row?.id_problema;

  // Categoría y origen (catálogos de Problemas → Configuración)
  const idCategoria = Number(body.id_categoria);
  const origen = typeof body.origen === "string" && /^[a-z0-9_]{2,60}$/.test(body.origen) ? body.origen : null;
  if (idProblema && ((Number.isInteger(idCategoria) && idCategoria > 0) || origen)) {
    await llamarProcedimiento("sp_problema_clasificar", [
      idProblema,
      Number.isInteger(idCategoria) && idCategoria > 0 ? idCategoria : null,
      origen,
    ]);
  }

  // Si viene originado de un ticket, asociarlo
  if (idProblema && id_ticket_origen) {
    await llamarProcedimiento("sp_problema_incidente_crear", [idProblema, id_ticket_origen]);
    await llamarProcedimiento("sp_ticket_incidente_actualizar", [idProblema, id_ticket_origen]);
  }

  return {
    mensaje: "Problema ITIL registrado exitosamente.",
    id_problema: idProblema,
    codigo_problema: row?.codigo_problema,
  };
}

export async function obtenerProblema(idProblema: number, sesion: SesionProblema) {
  const row = await llamarFuncionFila("fn_problema_obtener_problema", [
    idProblema,
  ]);
  if (!row) throw new ErrorDominio("Problema no encontrado", 404);

  if (sesion.idPerfil === 2) {
    const propio = await llamarFuncionFila<{ existe: boolean }>("fn_problema_existe_problema", [idProblema, sesion.idUsuario]);
    if (!propio?.existe) throw new ErrorDominio("Problema no encontrado.", 404);
  } else if (sesion.idPerfil === 4) {
    const propio = await llamarFuncionFila<{ existe: boolean }>("fn_problema_es_del_supervisor", [idProblema, sesion.idUsuario]);
    if (!propio?.existe) throw new ErrorDominio("Problema no encontrado.", 404);
  }

  const kedb = await llamarFuncion("fn_error_conocido_listar_problema", [idProblema]);
  const causa = await llamarFuncionFila<{ id_causa_categoria: number | null; nombre: string | null }>("fn_problema_causa_categoria", [idProblema]);

  return {
    ...row,
    id_causa_categoria: causa?.id_causa_categoria ?? null,
    causa_categoria_nombre: causa?.nombre ?? null,
    errores_conocidos: kedb,
  };
}

export interface ActualizacionProblema {
  id_estado?: unknown;
  causa_raiz?: unknown;
  id_causa_categoria?: unknown;
  metodo_analisis?: unknown;
  solucion_temporal?: unknown;
  es_error_conocido?: unknown;
  solucion_definitiva?: unknown;
  publicar_en_kedb?: unknown;
  id_ci_afectado?: unknown;
  id_ticket_asociar?: unknown;
}

export async function actualizarProblema(
  idProblema: number,
  body: ActualizacionProblema,
  sesion: SesionProblema
) {
  // Alcance: el Técnico, problemas de su grupo; el Supervisor, de los grupos que
  // supervisa; el Gestor de Problemas y el Administrador, todos.
  const alcance = await llamarFuncionFila<{ existe: boolean }>("fn_problema_existe_problema_actualizar", [idProblema, sesion.idPerfil ?? null, sesion.idUsuario]);
  if (!alcance?.existe) throw new ErrorDominio("Problema no encontrado.", 404);

  const actual = await llamarFuncionFila<{ id_estado: number; solucion_definitiva: string | null; solucion_temporal: string | null }>("fn_problema_obtener_problema_actualizar", [idProblema]);
  if (Number(actual?.id_estado) === 6 && body.id_estado !== undefined && Number(body.id_estado) !== 6) {
    throw new ErrorDominio("El problema está cerrado y no puede cambiar de estado.", 409);
  }

  const {
    id_estado,
    causa_raiz,
    id_causa_categoria,
    metodo_analisis,
    solucion_temporal,
    es_error_conocido,
    solucion_definitiva,
    publicar_en_kedb,
    id_ci_afectado,
    id_ticket_asociar,
  } = body;

  // Si se envía un ticket para asociar
  if (id_ticket_asociar) {
    const mismoGrupo = await llamarFuncionFila<{ existe: boolean }>("fn_problema_mismo_grupo_que_ticket", [idProblema, id_ticket_asociar]);
    if (!mismoGrupo?.existe) {
      throw new ErrorDominio("El incidente debe pertenecer al grupo resolutor del problema.");
    }
    await llamarProcedimiento("sp_problema_incidente_crear", [idProblema, id_ticket_asociar]);
    await llamarProcedimiento("sp_ticket_incidente_actualizar", [idProblema, id_ticket_asociar]);
  }

  let estadoNuevo: number | null = null;

  if (id_estado !== undefined) {
    const estadoNum = Number(id_estado);
    if (!Number.isInteger(estadoNum) || estadoNum < 1 || estadoNum > 6) {
      throw new ErrorDominio("Estado de problema no válido.");
    }
    // Resolver exige la solución definitiva (enviada ahora o ya registrada)
    if (estadoNum === 5) {
      const solucion = String(body.solucion_definitiva ?? actual?.solucion_definitiva ?? "").trim();
      if (solucion.length < 10) {
        throw new ErrorDominio("Para marcarlo como resuelto registra la solución definitiva (mínimo 10 caracteres).");
      }
    }
    // Causa raíz identificada exige elegir su categoría (catálogo problema_causa_raiz_categoria)
    if (estadoNum === 3 && !(Number(id_causa_categoria) > 0)) {
      throw new ErrorDominio("Elige la categoría de la causa raíz.");
    }
    // Error conocido exige el paso temporal documentado
    if (estadoNum === 4) {
      const wa = String(body.solucion_temporal ?? actual?.solucion_temporal ?? "").trim();
      if (wa.length < 10) throw new ErrorDominio("Para publicarlo como error conocido documenta la solución temporal (mínimo 10 caracteres).");
    }
    // Cerrar: solo el Gestor de Problemas (y el Administrador), y solo desde Resuelto.
    // Un problema mayor (impacto alto o prioridad crítica) además necesita la
    // autorización del Aprobador (riesgo residual aceptado).
    if (estadoNum === 6 && Number(actual?.id_estado) !== 6) {
      if (!perfilPuedeAccion(sesion.idPerfil, ACCIONES.PROBLEMA_CERRAR)) {
        throw new ErrorDominio("Solo el Gestor de Problemas cierra problemas.", 403);
      }
      if (Number(actual?.id_estado) !== 5) {
        throw new ErrorDominio("Solo se cierra un problema que está en estado Resuelto.", 409);
      }
      const mayor = await llamarFuncionFila<{ es_mayor: boolean; autorizado: boolean }>("fn_problema_mayor_y_autorizado", [idProblema]);
      if (mayor?.es_mayor && !mayor.autorizado) {
        throw new ErrorDominio("Es un problema mayor: su cierre requiere la autorización del Aprobador.", 409);
      }
    }
    estadoNuevo = estadoNum;
  }
  const dado = (valor: unknown) => valor !== undefined;
  await llamarProcedimiento("sp_problema_actualizar_problema_actualizar", [
      estadoNuevo, dado(causa_raiz), causa_raiz, dado(metodo_analisis), metodo_analisis, dado(solucion_temporal), solucion_temporal,
      dado(es_error_conocido), es_error_conocido, dado(solucion_definitiva), solucion_definitiva, dado(id_ci_afectado), id_ci_afectado,
      sesion.idUsuario, idProblema,
    ]);
  if (id_causa_categoria !== undefined) {
    await llamarProcedimiento("sp_problema_causa_categoria_asignar", [idProblema, Number(id_causa_categoria) > 0 ? Number(id_causa_categoria) : null, sesion.idUsuario]);
  }

  // Publicación opcional en la Base de Datos de Errores Conocidos (KEDB)
  if (publicar_en_kedb && solucion_temporal) {
    const prob = await llamarFuncionFila<{ titulo: string; descripcion: string }>("fn_problema_titulo", [idProblema]);
    const countKedb = await llamarFuncionFila<{ c: string }>("fn_error_conocido_contar");
    const codKedb = `KEDB-${String(parseInt(countKedb?.c || "0", 10) + 1).padStart(3, "0")}`;

    await llamarProcedimiento("sp_error_conocido_crear", [
        idProblema,
        codKedb,
        prob?.titulo || "Error Conocido",
        prob?.descripcion || "",
        solucion_temporal,
        solucion_definitiva || null,
      ]);

    // Actualizar estado del problema a 4 (Error Conocido) y flag
    await llamarProcedimiento("sp_problema_marcar_error_conocido", [
      idProblema,
    ]);
  }

  return { mensaje: "Problema actualizado exitosamente." };
}
