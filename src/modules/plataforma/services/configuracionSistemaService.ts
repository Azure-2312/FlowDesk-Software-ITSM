import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface ContextoAuditoriaConfiguracion {
  idUsuario: number;
  nombres: string;
  ip: string;
}

export async function obtenerConfiguraciones(clave: string | null, categoria: string | null) {
  if (clave) {
    const row = await llamarFuncionFila("fn_configuracion_listar", [clave, null]);

    if (!row) {
      throw new ErrorDominio("Configuracion no encontrada", 404);
    }
    return { configuracion: row };
  }

  const configs = await llamarFuncion("fn_configuracion_listar", [null, categoria || null]);
  return { configuraciones: configs };
}

export async function guardarConfiguracion(body: any, contexto: ContextoAuditoriaConfiguracion) {
  const { clave, valor, descripcion } = body;

  if (!clave || valor === undefined) {
    throw new ErrorDominio("Clave y valor son requeridos");
  }

  // Guarda el valor y deja el anterior y el nuevo en la auditoría, en una sola operación.
  await llamarProcedimiento("sp_configuracion_editar", [
    clave,
    body.categoria || null,
    descripcion || null,
    JSON.stringify(valor),
    contexto.idUsuario,
    `El usuario ${contexto.nombres} actualizó la configuración de "${clave}"`,
    contexto.ip,
  ]);
  const row = await llamarFuncionFila("fn_configuracion_listar", [clave, null]);

  return {
    mensaje: "Configuración actualizada y registrada en auditoría exitosamente.",
    configuracion: row,
  };
}
