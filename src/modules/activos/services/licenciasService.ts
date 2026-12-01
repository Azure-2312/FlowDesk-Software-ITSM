import { llamarFuncion, llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarLicencias() {
  return llamarFuncion("fn_licencia_software_listar_licencias");
}

export async function crearLicencia(sesion: any, body: any) {
  const {
    nombre_software,
    fabricante,
    clave_licencia,
    tipo_licencia,
    cantidad_adquirida,
    cantidad_en_uso,
    fecha_vencimiento,
    costo_anual,
  } = body;

  if (!nombre_software || !fabricante || !tipo_licencia || !cantidad_adquirida) {
    throw new ErrorDominio("Nombre, fabricante, tipo y cantidad adquirida son requeridos.");
  }

  const row = await llamarProcedimientoFila("sp_licencia_software_crear", [
    nombre_software.trim(),
    fabricante.trim(),
    clave_licencia?.trim() || null,
    tipo_licencia.toUpperCase(),
    Number(cantidad_adquirida),
    Number(cantidad_en_uso) || 0,
    fecha_vencimiento || null,
    costo_anual ? Number(costo_anual) : null,
    sesion.id_usuario,
  ], 2);

  return { mensaje: "Licencia de software registrada exitosamente.", licencia: row };
}

export async function actualizarLicencia(body: any) {
  const { id_licencia } = body;

  if (!id_licencia) {
    throw new ErrorDominio("ID de licencia requerido");
  }

  const actual = await llamarFuncionFila<any>("fn_licencia_software_obtener_licencia_actualizar", [id_licencia]);
  if (!actual) {
    throw new ErrorDominio("Licencia no encontrada", 404);
  }

  const nombre_software = body.nombre_software !== undefined ? body.nombre_software.trim() : actual.nombre_software;
  const fabricante = body.fabricante !== undefined ? body.fabricante.trim() : actual.fabricante;
  const clave_licencia = body.clave_licencia !== undefined ? (body.clave_licencia.trim() || null) : actual.clave_licencia;
  const tipo_licencia = body.tipo_licencia !== undefined ? body.tipo_licencia.toUpperCase() : actual.tipo_licencia;
  const cantidad_adquirida = body.cantidad_adquirida !== undefined ? Number(body.cantidad_adquirida) : actual.cantidad_adquirida;
  const cantidad_en_uso = body.cantidad_en_uso !== undefined ? Number(body.cantidad_en_uso) : actual.cantidad_en_uso;
  const fecha_vencimiento = body.fecha_vencimiento !== undefined ? (body.fecha_vencimiento || null) : actual.fecha_vencimiento;
  const costo_anual = body.costo_anual !== undefined ? (body.costo_anual ? Number(body.costo_anual) : null) : actual.costo_anual;
  const estado_registro = body.estado_registro !== undefined ? Boolean(body.estado_registro) : actual.estado_registro;

  const row = await llamarProcedimientoFila("sp_licencia_software_actualizar_licencia_actualizar", [
      nombre_software,
      fabricante,
      clave_licencia,
      tipo_licencia,
      cantidad_adquirida,
      cantidad_en_uso,
      fecha_vencimiento,
      costo_anual,
      estado_registro,
      id_licencia,
    ], 12);

  return { mensaje: "Licencia actualizada exitosamente.", licencia: row };
}
