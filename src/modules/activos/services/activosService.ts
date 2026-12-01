import { ACCIONES, perfilPuedeAccion } from "@/shared/lib/capacidades";
import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { anularActasPendientes, registrarActaEntrega } from "./actasService";

export interface FiltrosActivos {
  tipo?: string | null;
  estado?: string | null;
}

/**
 * Quién tiene qué equipo solo lo ven Gestión de Activos, Técnicos, Supervisores,
 * Auditores y el Administrador; el Gestor de Área (jefe de área) solo ve los
 * activos cuyos custodios son de su área. El resto ve el inventario sin custodio.
 */

export async function listarActivos(idPerfil: number, filtros: FiltrosActivos, idUsuario?: number) {
  const { tipo, estado } = filtros;

  const params = [
    idPerfil === 5 ? idUsuario ?? 0 : null,
    tipo && tipo !== "TODOS" ? tipo.toUpperCase() : null,
    estado && estado !== "TODOS" ? estado.toUpperCase() : null,
  ];

  const rows = await llamarFuncion<any>("fn_activo_listar_activos", params);
  if (!perfilPuedeAccion(idPerfil, ACCIONES.CUSTODIO_VER)) {
    rows.forEach((r) => {
      r.id_usuario_custodio = null;
      r.custodio_nombre = null;
    });
  }
  if (idPerfil === 2) {
    rows.forEach((r) => {
      delete r.costo_compra;
      delete r.valor_residual;
    });
  }
  return rows;
}

export async function crearActivo(sesion: any, body: any) {
  const {
    codigo_patrimonial,
    numero_serie,
    tipo_activo,
    marca,
    modelo,
    id_modelo,
    atributos,
    valor_residual,
    vida_util_meses,
    id_departamento,
    id_usuario_custodio,
    estado_activo,
    fecha_adquisicion,
    fecha_fin_garantia,
    costo_compra,
  } = body;

  if (!codigo_patrimonial || !tipo_activo || !marca || !modelo) {
    throw new ErrorDominio("Código patrimonial, tipo, marca y modelo son obligatorios.");
  }

  let row: { id_activo: number; codigo_patrimonial: string } | null;
  try {
    row = await llamarProcedimientoFila<{ id_activo: number; codigo_patrimonial: string }>("sp_activo_crear_activo_crear", [
      codigo_patrimonial.trim().toUpperCase(),
      numero_serie?.trim() || null,
      tipo_activo.toUpperCase(),
      marca.trim(),
      modelo.trim(),
      id_modelo ? Number(id_modelo) : null,
      JSON.stringify(atributos || {}),
      valor_residual ? Number(valor_residual) : 0,
      vida_util_meses ? Number(vida_util_meses) : null,
      id_departamento ? Number(id_departamento) : null,
      id_usuario_custodio ? Number(id_usuario_custodio) : null,
      estado_activo || "EN_STOCK",
      fecha_adquisicion || null,
      fecha_fin_garantia || null,
      costo_compra ? Number(costo_compra) : null,
      sesion.id_usuario,
    ], 2);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe un activo con ese código patrimonial.");
    }
    throw error;
  }

  if (row?.id_activo) {
    await llamarProcedimiento("sp_activo_historial_crear_activo_crear", [row.id_activo, estado_activo || "EN_STOCK", id_usuario_custodio ? Number(id_usuario_custodio) : null, sesion.id_usuario]);
    // Si nace asignado, el custodio debe aceptar su acta de entrega
    if (id_usuario_custodio) {
      await registrarActaEntrega(row.id_activo, Number(id_usuario_custodio), "ENTREGA", "Entrega en el alta del activo");
    }
  }

  return { mensaje: "Activo de hardware registrado exitosamente.", activo: row };
}

export async function actualizarActivo(sesion: any, body: any) {
  const { id_activo } = body;

  if (!id_activo) {
    throw new ErrorDominio("ID de activo requerido");
  }

  const actual = await llamarFuncionFila<any>("fn_activo_obtener_activo_actualizar", [id_activo]);
  if (!actual) {
    throw new ErrorDominio("Activo no encontrado", 404);
  }

  let estadoActivo = body.estado_activo !== undefined ? body.estado_activo : actual.estado_activo;
  let motivoInactivacion = actual.motivo_inactivacion;
  let fechaInactivacion = actual.fecha_inactivacion;
  let usuarioInactivacion = actual.usuario_inactivacion;

  // La baja no se aplica directo: se solicita y la aprueba quien corresponde
  // según el monto (ver supervisionBajasService).
  if (estadoActivo === "BAJA" && actual.estado_activo !== "BAJA") {
    throw new ErrorDominio(
      "La baja se registra como solicitud (Dar de baja) y queda pendiente de aprobación.",
      409
    );
  }

  if (estadoActivo !== actual.estado_activo) {
    const transicion = await llamarFuncionFila<{ requiere_motivo: boolean }>("fn_transicion_activo_obtener", [actual.estado_activo, estadoActivo]);
    if (!transicion) {
      throw new ErrorDominio(
        `Transición de estado de '${actual.estado_activo}' a '${estadoActivo}' no permitida según la política de ciclo de vida del activo.`
      );
    }
    const motivoTexto = (body.motivo || body.motivo_inactivacion || "").trim();
    if (transicion.requiere_motivo && motivoTexto.length < 5) {
      throw new ErrorDominio(
        `La transición a '${estadoActivo}' requiere una justificación o motivo de al menos 5 caracteres.`
      );
    }
  }

  if (estadoActivo === "BAJA") {
    if (!body.motivo_inactivacion && !body.motivo) {
      throw new ErrorDominio("Debe ingresar una justificación detallada para dar de baja el activo.");
    }
    motivoInactivacion = (body.motivo_inactivacion || body.motivo).trim();
    fechaInactivacion = new Date();
    usuarioInactivacion = sesion.id_usuario;
  } else if (actual.estado_activo === "BAJA" && estadoActivo !== "BAJA") {
    motivoInactivacion = null;
    fechaInactivacion = null;
    usuarioInactivacion = null;
  }

  const codigo_patrimonial = body.codigo_patrimonial !== undefined ? body.codigo_patrimonial.trim().toUpperCase() : actual.codigo_patrimonial;
  const numero_serie = body.numero_serie !== undefined ? (body.numero_serie.trim() || null) : actual.numero_serie;
  const tipo_activo = body.tipo_activo !== undefined ? body.tipo_activo.toUpperCase() : actual.tipo_activo;
  const marca = body.marca !== undefined ? body.marca.trim() : actual.marca;
  const modelo = body.modelo !== undefined ? body.modelo.trim() : actual.modelo;
  const id_modelo = body.id_modelo !== undefined ? (body.id_modelo ? Number(body.id_modelo) : null) : actual.id_modelo;
  const atributos = body.atributos !== undefined ? body.atributos : actual.atributos;
  const valor_residual = body.valor_residual !== undefined ? Number(body.valor_residual) : actual.valor_residual;
  const vida_util_meses = body.vida_util_meses !== undefined ? (body.vida_util_meses ? Number(body.vida_util_meses) : null) : actual.vida_util_meses;
  const id_departamento = body.id_departamento !== undefined ? (body.id_departamento ? Number(body.id_departamento) : null) : actual.id_departamento;
  const id_usuario_custodio = body.id_usuario_custodio !== undefined ? (body.id_usuario_custodio ? Number(body.id_usuario_custodio) : null) : actual.id_usuario_custodio;
  const fecha_adquisicion = body.fecha_adquisicion !== undefined ? (body.fecha_adquisicion || null) : actual.fecha_adquisicion;
  const fecha_fin_garantia = body.fecha_fin_garantia !== undefined ? (body.fecha_fin_garantia || null) : actual.fecha_fin_garantia;
  const costo_compra = body.costo_compra !== undefined ? (body.costo_compra ? Number(body.costo_compra) : null) : actual.costo_compra;

  let actualizado;
  try {
    actualizado = await llamarProcedimientoFila("sp_activo_actualizar_activo_actualizar", [
        codigo_patrimonial,
        numero_serie,
        tipo_activo,
        marca,
        modelo,
        id_modelo,
        JSON.stringify(atributos || {}),
        valor_residual,
        vida_util_meses,
        id_departamento,
        id_usuario_custodio,
        estadoActivo,
        fecha_adquisicion,
        fecha_fin_garantia,
        costo_compra,
        motivoInactivacion,
        fechaInactivacion,
        usuarioInactivacion,
        sesion.id_usuario,
        id_activo,
      ], 24);
  } catch (error: any) {
    if (error?.code === "23505") {
      throw new ErrorDominio("Ya existe un activo con ese código patrimonial.");
    }
    throw error;
  }

  if (estadoActivo !== actual.estado_activo || (body.id_usuario_custodio !== undefined && id_usuario_custodio !== actual.id_usuario_custodio)) {
    const motivoHist = (body.motivo || body.motivo_inactivacion || (estadoActivo !== actual.estado_activo ? `Cambio de estado a ${estadoActivo}` : "Reasignación de custodio"));
    await llamarProcedimiento("sp_activo_historial_crear_activo_actualizar", [
        id_activo,
        actual.estado_activo,
        estadoActivo,
        actual.id_usuario_custodio,
        id_usuario_custodio ?? actual.id_usuario_custodio,
        motivoHist,
        sesion.id_usuario,
      ]);
  }

  // Cambio de custodio: acta de entrega pendiente para el nuevo custodio
  if (body.id_usuario_custodio !== undefined && id_usuario_custodio !== actual.id_usuario_custodio) {
    if (id_usuario_custodio) {
      await registrarActaEntrega(
        id_activo,
        id_usuario_custodio,
        actual.id_usuario_custodio ? "TRANSFERENCIA" : "ENTREGA",
        body.motivo || null
      );
    } else {
      await anularActasPendientes(id_activo, "el activo quedó sin custodio");
    }
  }

  return { mensaje: "Activo actualizado exitosamente.", activo: actualizado };
}
