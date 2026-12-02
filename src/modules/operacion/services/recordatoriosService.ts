import { llamarFuncion } from "@/shared/lib/db";

export async function listarRecordatorios(idUsuario: number) {
  return llamarFuncion<any>("fn_recordatorio_listar", [idUsuario]);
}

export interface DatosRecordatorio {
  titulo?: string;
  fecha_hora?: string;
  objeto_tipo?: string;
  objeto_id?: string | number;
}

