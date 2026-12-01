import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/**
 * Gestión de la CMDB para el Gestor de Activos y Configuración: actualizaciones
 * desde cambios, calidad/auditoría, líneas base e inexactitudes reportadas.
 */

export async function listarActualizaciones() {
  const actualizaciones = await llamarFuncion("fn_cmdb_actualizacion_listar_actualizaciones");
  const pendientes = actualizaciones.filter((a: any) => a.estado === "PENDIENTE").length;
  return { actualizaciones, pendientes };
}

export async function generarDesdeCambios(idUsuario: number) {
  const cambios = await llamarFuncion<{ id_cambio: number; id_ci_afectado: number }>("fn_cambio_listar_desde_cambios_generar");
  let creadas = 0;
  for (const c of cambios) {
    await llamarProcedimiento("sp_cmdb_actualizacion_crear_desde_cambios_generar", [c.id_cambio, c.id_ci_afectado, idUsuario]);
    creadas++;
  }
  return { mensaje: creadas > 0 ? `Se generaron ${creadas} actualizaciones desde cambios cerrados.` : "No hay cambios cerrados pendientes de reflejar en la CMDB.", creadas };
}

export async function resolverActualizacion(idUsuario: number, body: any) {
  const idActualizacion = Number(body.id_actualizacion);
  if (!idActualizacion) throw new ErrorDominio("Falta el identificador de la actualización.");
  const decision = String(body.decision || "").toUpperCase();
  if (!["APLICAR", "DESCARTAR"].includes(decision)) throw new ErrorDominio("La decisión debe ser APLICAR o DESCARTAR.");

  const estado = decision === "APLICAR" ? "APLICADO" : "DESCARTADO";
  const fila = await llamarProcedimientoFila<any>("sp_cmdb_actualizacion_actualizar", [estado, idUsuario, idActualizacion], 2);
  if (!fila) throw new ErrorDominio("La actualización no existe o ya fue procesada.", 409);
  return { mensaje: `Actualización ${estado.toLowerCase()}.`, actualizacion: fila };
}

export async function listarAuditoriaCmdb() {
  const resumen = await llamarFuncionFila<any>("fn_elemento_configuracion_obtener_auditoria_cmdb");

  const sinRelaciones = await llamarFuncion("fn_elemento_configuracion_listar_auditoria_cmdb");

  const inexactitudesAbiertas = await llamarFuncion("fn_cmdb_inexactitud_listar_auditoria_cmdb");

  const total = resumen?.total_ci ?? 0;
  const completos = total - ((resumen?.sin_ip ?? 0) + (resumen?.sin_version ?? 0));
  return {
    resumen: {
      total_ci: total,
      sin_ip: resumen?.sin_ip ?? 0,
      sin_version: resumen?.sin_version ?? 0,
      sin_departamento: resumen?.sin_departamento ?? 0,
      sin_activo: resumen?.sin_activo ?? 0,
      criticos: resumen?.criticos ?? 0,
      exactitud: total > 0 ? Math.round((Math.max(completos, 0) / total) * 100) : null,
    },
    sinRelaciones,
    inexactitudesAbiertas,
  };
}

export async function listarLineasBase() {
  return llamarFuncion("fn_cmdb_linea_base_listar_lineas_base");
}

export async function crearLineaBase(idUsuario: number, body: any) {
  const vNombre = validarTexto(body.nombre, 3, 200, "El nombre de la línea base", true);
  if (!vNombre.valido) throw new ErrorDominio(vNombre.mensaje!);

  const idCi = body.id_ci ? Number(body.id_ci) : null;
  let instantanea: any[];
  if (idCi) {
    instantanea = await llamarFuncion("fn_elemento_configuracion_linea_base_uno", [idCi]);
    if (instantanea.length === 0) throw new ErrorDominio("El CI no existe.", 404);
  } else {
    instantanea = await llamarFuncion("fn_elemento_configuracion_linea_base_todos");
  }

  const fila = await llamarProcedimientoFila<any>("sp_cmdb_linea_base_crear", [String(body.nombre).trim(), body.descripcion ?? null, idCi, JSON.stringify(instantanea), instantanea.length, idUsuario], 4);
  return { mensaje: `Línea base creada con ${instantanea.length} elementos.`, linea_base: fila };
}

export async function listarInexactitudes() {
  const [inexactitudes, cis, usuarios] = await Promise.all([
    llamarFuncion("fn_cmdb_inexactitud_listar_inexactitudes"),
    llamarFuncion("fn_elemento_configuracion_listar_inexactitudes"),
    llamarFuncion("fn_usuario_listar_campanas"),
  ]);
  return { inexactitudes, cis, usuarios };
}

export async function crearInexactitud(idUsuario: number, body: any) {
  const idCi = Number(body.id_ci);
  if (!idCi) throw new ErrorDominio("Debes indicar el CI con inexactitud.");
  const vDesc = validarTexto(body.descripcion, 5, 2000, "La descripción de la inexactitud", true);
  if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);
  const ci = await llamarFuncionFila<{ id_ci: number }>("fn_elemento_configuracion_obtener_inexactitud_crear", [idCi]);
  if (!ci) throw new ErrorDominio("El CI no existe.", 404);

  const fila = await llamarProcedimientoFila<any>("sp_cmdb_inexactitud_crear", [idCi, String(body.descripcion).trim(), idUsuario, body.id_usuario_asigna ? Number(body.id_usuario_asigna) : null], 3);
  return { mensaje: "Inexactitud reportada.", inexactitud: fila };
}

export async function resolverInexactitud(idUsuario: number, body: any) {
  const idInexactitud = Number(body.id_inexactitud);
  if (!idInexactitud) throw new ErrorDominio("Falta el identificador de la inexactitud.");
  const estado = String(body.estado || "RESUELTA").toUpperCase();
  if (!["EN_PROCESO", "RESUELTA", "DESCARTADA"].includes(estado)) {
    throw new ErrorDominio("Estado de inexactitud no válido.");
  }
  const fila = await llamarProcedimientoFila<any>("sp_cmdb_inexactitud_actualizar", [estado, idUsuario, idInexactitud], 2);
  if (!fila) throw new ErrorDominio("La inexactitud no existe.", 404);
  return { mensaje: "Inexactitud actualizada.", inexactitud: fila };
}
