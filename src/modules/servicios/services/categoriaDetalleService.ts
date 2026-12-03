import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto, validarNumeroPositivo, validarSlaTiempos } from "@/shared/lib/validaciones";
import type { ContextoAuditoriaCategoria } from "@/modules/servicios/services/categoriaService";

interface DatosCategoria {
  nombre: string;
  codigo_corto: string;
  descripcion: string | null;
  id_tipo_ticket: number;
  sla_predeterminado_respuesta: number;
  sla_predeterminado_resolucion: number;
}

/**
 * Valida los datos de una categoría del catálogo y devuelve su código limpio.
 * `actual` se pasa al editar, para no chocar consigo misma al revisar unicidad.
 */
async function validarDatosCategoria(
  datos: DatosCategoria,
  actual?: { idCategoria: number; codigo: string; nombre: string; id_tipo_ticket: number }
): Promise<string> {
  const { nombre, codigo_corto, descripcion, id_tipo_ticket, sla_predeterminado_respuesta, sla_predeterminado_resolucion } = datos;
  const idCategoria = actual?.idCategoria ?? 0; // 0 y no null: "id <> NULL" nunca es verdadero

  // Validar nombre
  const vNom = validarTexto(nombre, 3, 60, "El nombre de la categoría", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  // Validar código corto
  const codigoLimpio = codigo_corto.replace(/[^A-Z0-9]/g, "");
  if (codigoLimpio.length < 2 || codigoLimpio.length > 10) {
    throw new ErrorDominio("El código corto debe contener entre 2 y 10 caracteres alfanuméricos en mayúsculas.");
  }

  // Validar tipo
  if (id_tipo_ticket !== 1 && id_tipo_ticket !== 2) {
    throw new ErrorDominio("Tipo de requerimiento inválido.");
  }

  // Validar SLAs
  const vResp = validarNumeroPositivo(sla_predeterminado_respuesta, "El SLA de primera respuesta", 0.5, 720);
  if (!vResp.valido) throw new ErrorDominio(vResp.mensaje!);

  const vReso = validarNumeroPositivo(sla_predeterminado_resolucion, "El SLA de resolución total", 1, 720);
  if (!vReso.valido) throw new ErrorDominio(vReso.mensaje!);

  const vSla = validarSlaTiempos(sla_predeterminado_respuesta, sla_predeterminado_resolucion);
  if (!vSla.valido) throw new ErrorDominio(vSla.mensaje!);

  // Validar descripción
  if (descripcion && descripcion.length > 200) {
    throw new ErrorDominio("La descripción no puede exceder los 200 caracteres.");
  }

  // Validar unicidad de código
  if (!actual || codigoLimpio !== actual.codigo || id_tipo_ticket !== actual.id_tipo_ticket) {
    const existeCod = await llamarFuncionFila<{ id_categoria: number }>("fn_categoria_por_codigo", [id_tipo_ticket, codigoLimpio, idCategoria]);
    if (existeCod) {
      throw new ErrorDominio(`El código corto "${codigoLimpio}" ya está siendo utilizado por otra categoría.`, 409);
    }
  }

  // Validar unicidad de nombre
  if (!actual || nombre.toLowerCase() !== actual.nombre.toLowerCase() || id_tipo_ticket !== actual.id_tipo_ticket) {
    const existeNom = await llamarFuncionFila<{ id_categoria: number }>("fn_categoria_por_nombre", [id_tipo_ticket, nombre, idCategoria]);
    if (existeNom) {
      throw new ErrorDominio(`Ya existe otra categoría denominada "${nombre}" para este tipo de ticket.`, 409);
    }
  }

  return codigoLimpio;
}

/** Crea una categoría del catálogo con su tipo de ticket (incidente o solicitud) y su SLA. */
export async function crearCategoria(body: any, contexto: ContextoAuditoriaCategoria) {
  const nombre = String(body.nombre ?? "").trim();
  const descripcion = typeof body.descripcion === "string" && body.descripcion.trim() ? body.descripcion.trim() : null;
  const id_tipo_ticket = Number(body.id_tipo_ticket);
  const sla_predeterminado_respuesta = Number(body.sla_predeterminado_respuesta);
  const sla_predeterminado_resolucion = Number(body.sla_predeterminado_resolucion);
  const codigoLimpio = await validarDatosCategoria({
    nombre,
    codigo_corto: String(body.codigo_corto ?? "").trim().toUpperCase(),
    descripcion,
    id_tipo_ticket,
    sla_predeterminado_respuesta,
    sla_predeterminado_resolucion,
  });

  const creada = await llamarProcedimiento<{ id_categoria: number }>(
    "sp_categoria_crear",
    [id_tipo_ticket, nombre, codigoLimpio, descripcion, sla_predeterminado_respuesta, sla_predeterminado_resolucion],
    1
  );
  const nueva = await llamarFuncionFila("fn_categoria_fila", [creada!.id_categoria]);

  await llamarProcedimiento("sp_auditoria_registrar", [
    contexto.idUsuario,
    "CATALOGO_SERVICIOS",
    "CREAR_CATEGORIA",
    `Se creó la categoría [${codigoLimpio}] ${nombre}`,
    JSON.stringify({ categoria: nueva }),
    contexto.ip,
  ]);

  return { ok: true, mensaje: `Categoría "${nombre}" creada correctamente.`, categoria: nueva };
}

export async function actualizarCategoria(
  idCategoria: number,
  body: any,
  contexto: ContextoAuditoriaCategoria
) {
  const actual = await llamarFuncionFila<any>("fn_categoria_fila", [idCategoria]);

  if (!actual) {
    throw new ErrorDominio("Categoría no encontrada.", 404);
  }

  // Caso 1: Cambio exclusivo de estado (activar / desactivar rápido)
  if (body.estado_registro !== undefined && Object.keys(body).length === 1) {
    const nuevoEstado = Boolean(body.estado_registro);
    await llamarProcedimiento("sp_categoria_cambiar_estado", [idCategoria, nuevoEstado]);

    await llamarProcedimiento(
      "sp_auditoria_registrar",
      [
        contexto.idUsuario,
        "CATALOGO_SERVICIOS",
        nuevoEstado ? "ACTIVAR_CATEGORIA" : "DESACTIVAR_CATEGORIA",
        `Categoría [${actual.codigo_corto}] ${actual.nombre} fue ${nuevoEstado ? "activada" : "desactivada"}`,
        JSON.stringify({ id_categoria: idCategoria, estado_anterior: actual.estado_registro, nuevo_estado: nuevoEstado }),
        contexto.ip,
      ]
    );

    return {
      ok: true,
      mensaje: `Categoría ${nuevoEstado ? "activada" : "desactivada"} correctamente.`,
    };
  }

  // Caso 2: Edición completa de datos de la categoría
  const nombre = body.nombre !== undefined ? String(body.nombre).trim() : actual.nombre;
  const codigo_corto = body.codigo_corto !== undefined ? String(body.codigo_corto).trim().toUpperCase() : actual.codigo_corto;
  const descripcion = body.descripcion !== undefined ? (typeof body.descripcion === "string" ? body.descripcion.trim() : null) : actual.descripcion;
  const id_tipo_ticket = body.id_tipo_ticket !== undefined ? Number(body.id_tipo_ticket) : actual.id_tipo_ticket;
  const sla_predeterminado_respuesta = body.sla_predeterminado_respuesta !== undefined ? Number(body.sla_predeterminado_respuesta) : actual.sla_predeterminado_respuesta;
  const sla_predeterminado_resolucion = body.sla_predeterminado_resolucion !== undefined ? Number(body.sla_predeterminado_resolucion) : actual.sla_predeterminado_resolucion;
  const id_padre = body.id_padre !== undefined ? (body.id_padre ? Number(body.id_padre) : null) : actual.id_padre;
  const estado_registro = body.estado_registro !== undefined ? Boolean(body.estado_registro) : actual.estado_registro;

  const codigoLimpio = await validarDatosCategoria(
    { nombre, codigo_corto, descripcion, id_tipo_ticket, sla_predeterminado_respuesta, sla_predeterminado_resolucion },
    { idCategoria, codigo: actual.codigo_corto, nombre: actual.nombre, id_tipo_ticket: actual.id_tipo_ticket }
  );

  // Si cambió el tipo de ticket, verificar si tiene servicios asociados
  if (id_tipo_ticket !== actual.id_tipo_ticket) {
    const asociados = await llamarFuncionFila<{ servicios: number; tickets: number }>("fn_categoria_dependencias", [idCategoria]);
    if (asociados && asociados.servicios > 0) {
      throw new ErrorDominio(
        `No se puede cambiar el tipo de ticket de esta categoría porque ya tiene ${asociados.servicios} servicio(s) asociados en el catálogo. Muévalos primero a otra categoría.`
      );
    }
    // Los tickets ya registrados quedarían con un tipo distinto al de su categoría.
    if (asociados && asociados.tickets > 0) {
      throw new ErrorDominio(
        `No se puede cambiar el tipo de ticket de esta categoría porque ya tiene ${asociados.tickets} ticket(s) registrados.`
      );
    }
  }

  // Actualizar categoría
  await llamarProcedimiento("sp_categoria_actualizar", [
    idCategoria,
    nombre,
    codigoLimpio,
    descripcion,
    id_tipo_ticket,
    sla_predeterminado_respuesta,
    sla_predeterminado_resolucion,
    id_padre,
    estado_registro,
  ]);
  const actualizada = await llamarFuncionFila("fn_categoria_fila", [idCategoria]);

  // Auditoría
  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CATALOGO_SERVICIOS",
      "EDITAR_CATEGORIA",
      `Se actualizó la categoría [${codigoLimpio}] ${nombre}`,
      JSON.stringify({ antes: actual, despues: actualizada }),
      contexto.ip,
    ]
  );

  return {
    ok: true,
    mensaje: `Categoría "${nombre}" actualizada correctamente.`,
    categoria: actualizada,
  };
}

export async function eliminarCategoria(
  idCategoria: number,
  contexto: ContextoAuditoriaCategoria
) {
  const actual = await llamarFuncionFila<{
    id_categoria: number;
    nombre: string;
    codigo_corto: string;
    id_tipo_ticket: number;
  }>("fn_categoria_fila", [idCategoria]);

  if (!actual) {
    throw new ErrorDominio("Categoría no encontrada.", 404);
  }

  // Contar dependencias en servicios, tickets y artículos
  const dependencias = await llamarFuncionFila<{ servicios: number; tickets: number }>("fn_categoria_dependencias", [idCategoria]);
  const numServicios = dependencias?.servicios || 0;
  const numTickets = dependencias?.tickets || 0;

  if (numServicios > 0 || numTickets > 0) {
    // Tiene referencias: realizar deshabilitación segura (soft-delete)
    await llamarProcedimiento("sp_categoria_cambiar_estado", [idCategoria, false]);

    await llamarProcedimiento(
      "sp_auditoria_registrar",
      [
        contexto.idUsuario,
        "CATALOGO_SERVICIOS",
        "DESHABILITAR_CATEGORIA",
        `La categoría [${actual.codigo_corto}] ${actual.nombre} fue deshabilitada al tener ${numServicios} servicio(s) y ${numTickets} ticket(s) asociados`,
        JSON.stringify({ id_categoria: idCategoria, num_servicios: numServicios, num_tickets: numTickets }),
        contexto.ip,
      ]
    );

    return {
      ok: true,
      deshabilitada: true,
      mensaje: `La categoría tiene ${numServicios} servicio(s) y ${numTickets} ticket(s) vinculados. Por motivos de auditoría y trazabilidad, ha sido deshabilitada del catálogo y de las listas de selección.`,
    };
  }

  // Sin dependencias: eliminación física permanente
  await llamarProcedimiento("sp_categoria_eliminar", [idCategoria]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "CATALOGO_SERVICIOS",
      "ELIMINAR_CATEGORIA_PERMANENTE",
      `Se eliminó permanentemente la categoría [${actual.codigo_corto}] ${actual.nombre}`,
      JSON.stringify({ id_categoria: idCategoria, datos_eliminados: actual }),
      contexto.ip,
    ]
  );

  return {
    ok: true,
    eliminada: true,
    mensaje: `Categoría "${actual.nombre}" eliminada permanentemente del sistema.`,
  };
}
