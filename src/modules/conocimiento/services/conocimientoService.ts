import { CAPACIDADES, tieneCapacidad } from "@/shared/lib/capacidades";
import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface ContextoConocimiento {
  idUsuario: number;
  nombres: string;
  idPerfil: number;
  ip: string;
}

/* ------------------------------------------------------------------ */
/* Articulos (vista operativa)                                         */
/* ------------------------------------------------------------------ */

export interface FiltrosArticulos {
  buscar?: string | null;
  idCategoria?: string | null;
  vista?: string | null;
}

/** Revisan y publican artículos quienes gestionan el conocimiento (Supervisor y Administrador). */
function esEditorConocimiento(idPerfil?: number) {
  return tieneCapacidad(Number(idPerfil) || 0, CAPACIDADES.CONOCIMIENTO_GESTIONAR);
}

export async function listarArticulos(filtros: FiltrosArticulos, sesion: { idUsuario: number; idPerfil: number }) {
  // La revisión y los aprobados solo los ve quien edita el conocimiento; los demás ven lo publicado para su audiencia.
  const editor = esEditorConocimiento(sesion.idPerfil);
  let vista = "publicados";
  if (filtros.vista === "mis_articulos") vista = "mis_articulos";
  else if (editor && (filtros.vista === "revisiones" || filtros.vista === "pendientes")) vista = "revisiones";
  else if (editor && (filtros.vista === "publicacion" || filtros.vista === "aprobados")) vista = "aprobados";

  return llamarFuncion("fn_articulo_listar", [
    vista,
    sesion.idUsuario,
    sesion.idPerfil || 0,
    filtros.idCategoria ? parseInt(filtros.idCategoria, 10) : null,
    filtros.buscar ? `%${filtros.buscar}%` : null,
  ]);
}

export async function crearArticuloOperativo(body: any, contexto: ContextoConocimiento) {
  const { titulo, contenido_markdown, id_categoria, id_problema_origen, audiencia_perfiles } = body;

  if (!titulo || !contenido_markdown) {
    throw new ErrorDominio("Título y contenido son obligatorios.");
  }

  const audiencia =
    Array.isArray(audiencia_perfiles) && audiencia_perfiles.length > 0
      ? audiencia_perfiles.map(Number)
      : [2, 3, 4, 5, 6, 7, 8, 9];

  const esTecnico = contexto.idPerfil === 2;
  const estadoInicial = esTecnico ? "EN_REVISION" : "PUBLICADO";

  const row = await llamarProcedimiento<{ id_articulo: number; codigo_articulo: string; estado_editorial: string }>(
    "sp_articulo_crear",
    [
      titulo,
      contenido_markdown,
      id_categoria || null,
      id_problema_origen || null,
      estadoInicial,
      audiencia,
      contexto.idUsuario,
      !esTecnico,
      esTecnico ? "Envío inicial a revisión editorial" : "Publicación directa",
    ],
    3
  );

  return {
    mensaje: esTecnico ? "Artículo enviado a revisión editorial." : "Artículo publicado exitosamente.",
    articulo: row,
  };
}

/** Abre un artículo: cuenta la lectura y devuelve el voto de quien lo lee. */
export async function obtenerArticulo(idArticulo: number, idUsuario?: number, idPerfil?: number) {
  // Mismo alcance que el listado: borradores solo para su autor, revisión y
  // aprobados para quien edita el conocimiento, publicados para su audiencia.
  const acceso = await llamarFuncionFila<{ estado_editorial: string; id_autor: number | null; en_audiencia: boolean }>(
    "fn_articulo_acceso",
    [idArticulo, Number(idPerfil) || 0]
  );
  if (!acceso) throw new ErrorDominio("Artículo no encontrado", 404);
  const perfil = Number(idPerfil) || 0;
  const permitido =
    perfil === 1 ||
    (idUsuario != null && acceso.id_autor === idUsuario) ||
    (acceso.estado_editorial === "PUBLICADO" && acceso.en_audiencia) ||
    (["EN_REVISION", "APROBADO", "PUBLICADO"].includes(acceso.estado_editorial) && esEditorConocimiento(perfil));
  if (!permitido) throw new ErrorDominio("Artículo no encontrado", 404);

  await llamarProcedimiento("sp_articulo_sumar_visita", [idArticulo]);

  const row = await llamarFuncionFila("fn_articulo_detalle", [idArticulo, idUsuario ?? null]);

  if (!row) throw new ErrorDominio("Artículo no encontrado", 404);
  return row;
}

/**
 * Voto "¿Te resultó útil?": uno por usuario y artículo, guardado con su autor
 * en articulo_conocimiento_valoracion. Si el usuario ya votó, se cambia su voto.
 * Los contadores del artículo se recalculan de los votos registrados, así que
 * nunca se desfasan ni se inflan con clics repetidos.
 */
export async function calificarArticulo(
  idArticulo: number,
  votoUtilidad: string,
  contexto: { idUsuario: number; ip: string }
) {
  if (votoUtilidad !== "POSITIVO" && votoUtilidad !== "NEGATIVO") {
    throw new ErrorDominio("El voto debe ser POSITIVO o NEGATIVO.");
  }
  const esPositivo = votoUtilidad === "POSITIVO";

  const voto = await llamarProcedimiento<{ resultado: string; utilidad_positiva: number; utilidad_negativa: number }>(
    "sp_articulo_valorar",
    [idArticulo, contexto.idUsuario, esPositivo, contexto.ip],
    3
  );
  if (!voto || voto.resultado === "NO_DISPONIBLE") {
    throw new ErrorDominio("Solo se pueden valorar artículos publicados.", 404);
  }

  const mensajes: Record<string, string> = {
    NUEVA: "¡Gracias! Tu valoración fue registrada.",
    CAMBIADA: "Actualizamos tu valoración.",
    IGUAL: "Ya habías registrado esta valoración.",
  };
  return {
    mensaje: mensajes[voto.resultado],
    mi_voto: votoUtilidad,
    utilidad_positiva: Number(voto.utilidad_positiva),
    utilidad_negativa: Number(voto.utilidad_negativa),
  };
}

/* ------------------------------------------------------------------ */
/* Categorias (administracion)                                         */
/* ------------------------------------------------------------------ */

export async function listarCategoriasConocimiento() {
  return llamarFuncion("fn_categoria_conocimiento_listar");
}

export async function crearCategoriaConocimiento(body: any, contexto: ContextoConocimiento) {
  const { nombre, descripcion, codigo_corto } = body;

  if (!nombre || !nombre.trim()) {
    throw new ErrorDominio("El nombre de la categoría es obligatorio.");
  }

  const codigo = codigo_corto?.trim().toUpperCase() || nombre.trim().slice(0, 4).toUpperCase();

  const creada = await llamarProcedimiento<{ id_categoria: number }>(
    "sp_categoria_conocimiento_crear",
    [nombre.trim(), descripcion?.trim() || null, codigo],
    1
  );
  const nueva = await llamarFuncionFila("fn_categoria_fila", [creada!.id_categoria]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CONOCIMIENTO",
      "CREAR_CATEGORIA_CONOCIMIENTO",
      `El usuario ${contexto.nombres} creó la categoría de ayuda [${codigo}] ${nombre.trim()} para la Base de Conocimiento KCS.`,
      JSON.stringify({ id_categoria: (nueva as any)?.id_categoria, nombre: nombre.trim(), codigo_corto: codigo }),
      contexto.ip,
    ]
  );

  return nueva;
}

export async function actualizarCategoriaConocimiento(body: any, contexto: ContextoConocimiento) {
  const { id_categoria, nombre, descripcion, codigo_corto, estado_registro } = body;

  if (!id_categoria) {
    throw new ErrorDominio("ID de categoría requerido.");
  }

  await llamarProcedimiento("sp_categoria_conocimiento_actualizar", [
    Number(id_categoria),
    nombre?.trim() || null,
    descripcion?.trim() || null,
    codigo_corto?.trim() ? codigo_corto.trim().toUpperCase() : null,
    estado_registro !== undefined ? Boolean(estado_registro) : null,
  ]);
  const actualizada = await llamarFuncionFila("fn_categoria_fila", [Number(id_categoria)]);

  if (!actualizada) {
    throw new ErrorDominio("Categoría no encontrada para actualizar.", 404);
  }

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CONOCIMIENTO",
      "ACTUALIZAR_CATEGORIA_KCS",
      `El usuario ${contexto.nombres} actualizó la categoría de conocimiento #${id_categoria} (${(actualizada as any)?.nombre}).`,
      JSON.stringify({ id_categoria, nombre, codigo_corto, estado_registro }),
      contexto.ip,
    ]
  );

  return actualizada;
}

export async function eliminarCategoriaConocimiento(idCategoria: number, contexto: ContextoConocimiento) {
  if (!idCategoria) throw new ErrorDominio("ID de categoría requerido.");

  // Validar si tiene artículos asociados
  const artCount = await llamarFuncionFila<{ total: number }>("fn_categoria_articulos_activos", [idCategoria]);
  if (artCount && artCount.total > 0) {
    throw new ErrorDominio(
      `No se puede eliminar la categoría porque contiene ${artCount.total} artículo(s) de conocimiento activo(s). Puede desactivarla en su lugar.`
    );
  }

  // Validar si tiene tickets asociados
  const dependencias = await llamarFuncionFila<{ tickets: number }>("fn_categoria_dependencias", [idCategoria]);
  if (dependencias && dependencias.tickets > 0) {
    throw new ErrorDominio(
      `No se puede eliminar la categoría porque está asociada a ${dependencias.tickets} ticket(s) en el sistema. Puede desactivarla en su lugar.`
    );
  }

  const eliminada = await llamarFuncionFila("fn_categoria_fila", [idCategoria]);

  if (!eliminada) throw new ErrorDominio("Categoría no encontrada o ya eliminada.", 404);
  await llamarProcedimiento("sp_categoria_eliminar", [idCategoria]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CONOCIMIENTO",
      "ELIMINAR_CATEGORIA_KCS",
      `El usuario ${contexto.nombres} eliminó definitivamente la categoría de conocimiento #${idCategoria} (${(eliminada as any)?.nombre}).`,
      JSON.stringify(eliminada),
      contexto.ip,
    ]
  );

  return eliminada;
}

/* ------------------------------------------------------------------ */
/* Articulos (administracion editorial)                                */
/* ------------------------------------------------------------------ */

export async function listarArticulosAdmin() {
  return llamarFuncion("fn_articulo_listar_todos");
}

export async function obtenerArticuloAdmin(id: number) {
  const articulo = await llamarFuncionFila("fn_articulo_completo", [id]);

  if (!articulo) throw new ErrorDominio("Artículo no encontrado", 404);

  const [historial, versiones, feedbacks, vinculosTickets] = await Promise.all([
    llamarFuncion("fn_articulo_historial", [id]),
    llamarFuncion("fn_articulo_versiones", [id]),
    llamarFuncion("fn_articulo_valoraciones", [id]),
    llamarFuncion("fn_articulo_tickets_vinculados", [id]),
  ]);

  return { articulo, historial, versiones, feedbacks, vinculosTickets };
}

export async function actualizarArticuloAdmin(id: number, body: any, contexto: ContextoConocimiento) {
  const { titulo, contenido_markdown, id_categoria, tipo_plantilla, clasificacion_seguridad, estado_editorial } = body;
  if (!titulo || !contenido_markdown) {
    throw new ErrorDominio("Título y contenido son obligatorios.");
  }

  const anterior = await llamarFuncionFila<any>("fn_articulo_fila", [id]);
  if (!anterior) throw new ErrorDominio("Artículo no encontrado.", 404);

  // Guarda la versión anterior, el contenido y el historial en una sola operación.
  await llamarProcedimiento("sp_articulo_actualizar", [
    id,
    titulo.trim(),
    contenido_markdown.trim(),
    id_categoria || anterior.id_categoria,
    tipo_plantilla || null,
    clasificacion_seguridad || null,
    estado_editorial || null,
    contexto.idUsuario,
  ]);

  return llamarFuncionFila<any>("fn_articulo_fila", [id]);
}


export async function actualizarEstadoEditorial(id: number, body: any, contexto: ContextoConocimiento) {
  const { accion, motivo_retiro, comentario, audiencia_perfiles } = body;

  const estados: Record<string, string> = {
    PUBLICAR: "PUBLICADO",
    ARCHIVAR: "ARCHIVADO",
    DEVOLVER: "EN_REVISION",
    RETIRAR: "RETIRADO",
  };

  if (!estados[accion]) {
    throw new ErrorDominio("Acción editorial inválida.");
  }

  const nuevoEstado = estados[accion];

  const actual = await llamarFuncionFila<{ id_articulo: number; estado_editorial: string }>("fn_articulo_fila", [id]);

  if (!actual) throw new ErrorDominio("Artículo no encontrado.", 404);

  if (nuevoEstado === "RETIRADO" && (!motivo_retiro || String(motivo_retiro).trim().length < 5)) {
    throw new ErrorDominio("Debe indicar un motivo de retiro de al menos 5 caracteres.");
  }

  await llamarProcedimiento("sp_articulo_cambiar_estado", [
    id,
    nuevoEstado,
    contexto.idUsuario,
    motivo_retiro?.trim() || null,
    Array.isArray(audiencia_perfiles) && audiencia_perfiles.length > 0 ? audiencia_perfiles.map(Number) : null,
    comentario?.trim() || (nuevoEstado === "RETIRADO" ? `Retiro: ${motivo_retiro}` : `Acción editorial: ${accion}`),
  ]);
  const actualizado = await llamarFuncionFila("fn_articulo_fila", [id]);

  return {
    mensaje: `Artículo actualizado al estado ${nuevoEstado}.`,
    articulo: actualizado,
  };
}

/* ------------------------------------------------------------------ */
/* Politicas de gobierno KCS                                           */
/* ------------------------------------------------------------------ */

const CLAVE_KCS = "kcs_gobierno_config";

const POLITICAS_KCS_DEFECTO = {
  perfiles_redaccion: [1, 2, 4, 8],
  perfiles_aprobacion: [1, 4],
  requiere_aprobacion_previa: true,
  frecuencia_revision_dias: 90,
  permitir_calificacion_csat: true,
};

export async function obtenerPoliticasKcs() {
  const fila = await llamarFuncionFila<{ valor: any }>("fn_configuracion_valor", [CLAVE_KCS]);

  const politicas = fila?.valor || POLITICAS_KCS_DEFECTO;

  const perfiles = await llamarFuncion("fn_perfil_listar_activos");

  return { politicas, perfiles };
}

export async function guardarPoliticasKcs(body: any, contexto: ContextoConocimiento) {
  const {
    perfiles_redaccion,
    perfiles_aprobacion,
    requiere_aprobacion_previa,
    frecuencia_revision_dias,
    permitir_calificacion_csat,
  } = body;

  const redaccion =
    Array.isArray(perfiles_redaccion) && perfiles_redaccion.length > 0 ? perfiles_redaccion : [1, 2];
  const aprobacion =
    Array.isArray(perfiles_aprobacion) && perfiles_aprobacion.length > 0 ? perfiles_aprobacion : [1];

  const nuevasPoliticas = {
    perfiles_redaccion: redaccion,
    perfiles_aprobacion: aprobacion,
    requiere_aprobacion_previa: Boolean(requiere_aprobacion_previa),
    frecuencia_revision_dias: Number(frecuencia_revision_dias) || 90,
    permitir_calificacion_csat: Boolean(permitir_calificacion_csat),
  };

  await llamarProcedimiento("sp_configuracion_guardar", [
    CLAVE_KCS,
    "CONOCIMIENTO",
    "Políticas de gobierno editorial KCS",
    JSON.stringify(nuevasPoliticas),
    contexto.idUsuario,
  ]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CONOCIMIENTO",
      "ACTUALIZAR_POLITICAS_KCS",
      `El usuario ${contexto.nombres} actualizó las políticas de gobierno editorial KCS (Aprobación previa: ${nuevasPoliticas.requiere_aprobacion_previa}, Revisión cada ${nuevasPoliticas.frecuencia_revision_dias} días).`,
      JSON.stringify(nuevasPoliticas),
      contexto.ip,
    ]
  );

  return { mensaje: "Políticas de gobierno KCS actualizadas y auditadas.", politicas: nuevasPoliticas };
}


/* ------------------------------------------------------------------ */
/* Aprobación y publicación                                            */
/* ------------------------------------------------------------------ */

export async function aprobarArticulo(idArticulo: number) {
  const aprobado = await llamarProcedimiento<{ id_articulo: number | null }>("sp_articulo_aprobar", [idArticulo], 1);
  return aprobado?.id_articulo ? llamarFuncionFila("fn_articulo_resumen", [[aprobado.id_articulo]]) : null;
}

export async function publicarArticulos(ids?: number[]) {
  const hechos = await llamarProcedimiento<{ publicados: number[] }>("sp_articulo_publicar", [ids && ids.length > 0 ? ids : null], 1);
  return llamarFuncion("fn_articulo_resumen", [hechos?.publicados ?? []]);
}
