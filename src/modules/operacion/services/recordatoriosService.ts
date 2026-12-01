import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarRecordatorios(idUsuario: number) {
  return llamarFuncion<any>("fn_recordatorio_listar", [idUsuario]);
}

export interface DatosRecordatorio {
  titulo?: string;
  fecha_hora?: string;
  objeto_tipo?: string;
  objeto_id?: string | number;
}

export async function crearRecordatorio(datos: DatosRecordatorio, idUsuario: number) {
  const { titulo, fecha_hora, objeto_tipo, objeto_id } = datos;

  if (!titulo || !titulo.trim()) {
    throw new ErrorDominio("El título es obligatorio");
  }

  const creado = await llamarProcedimiento<{ id_recordatorio: number }>(
    "sp_recordatorio_crear",
    [idUsuario, titulo.trim(), fecha_hora || new Date().toISOString(), objeto_tipo || null, objeto_id ? String(objeto_id) : null],
    1
  );
  return llamarFuncionFila<any>("fn_recordatorio_fila", [creado!.id_recordatorio, idUsuario]);
}

export async function actualizarRecordatorio(
  idRecordatorio: number,
  completado: boolean,
  idUsuario: number
) {
  await llamarProcedimiento("sp_recordatorio_completar", [idRecordatorio, completado, idUsuario]);
  return llamarFuncionFila<any>("fn_recordatorio_fila", [idRecordatorio, idUsuario]);
}
