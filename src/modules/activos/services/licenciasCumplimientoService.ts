import { llamarFuncion, llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/**
 * Cumplimiento y sobreuso de licencias (SAM) y catálogo de software autorizado
 * para el Gestor de Activos y Configuración.
 */

export async function listarCumplimiento() {
  const licencias = await llamarFuncion("fn_licencia_software_listar_cumplimiento");

  const resumen = await llamarFuncionFila<any>("fn_licencia_software_obtener_cumplimiento");

  return { licencias, resumen };
}

export async function listarSoftware() {
  return llamarFuncion("fn_software_autorizado_listar");
}

export async function crearSoftware(idUsuario: number, body: any) {
  const vNombre = validarTexto(body.nombre, 3, 200, "El nombre del software", true);
  if (!vNombre.valido) throw new ErrorDominio(vNombre.mensaje!);

  const existe = await llamarFuncionFila<{ existe: boolean }>("fn_activo_existe_software_crear", [String(body.nombre).trim(), body.version ?? null]);
  if (existe?.existe) throw new ErrorDominio("Ese software y versión ya están en el catálogo.", 409);

  const fila = await llamarProcedimientoFila<any>("sp_software_autorizado_crear", [
      String(body.nombre).trim(), body.fabricante ?? null, body.version ?? null, body.categoria ?? null,
      Boolean(body.licencia_requerida), idUsuario,
    ], 3);
  return { mensaje: "Software agregado al catálogo autorizado.", software: fila };
}

export async function cambiarEstadoSoftware(idSoftware: number, estado: string) {
  const normalizado = String(estado || "").toUpperCase();
  if (!["AUTORIZADO", "RESTRINGIDO", "PROHIBIDO", "OBSOLETO"].includes(normalizado)) {
    throw new ErrorDominio("Estado de software no válido.");
  }
  const fila = await llamarProcedimientoFila<any>("sp_software_autorizado_cambiar_estado", [normalizado, idSoftware], 2);
  if (!fila) throw new ErrorDominio("El software no existe.", 404);
  return { mensaje: "Estado del software actualizado.", software: fila };
}
