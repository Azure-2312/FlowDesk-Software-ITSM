import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

/**
 * Evidencias asociadas a los informes de auditoría: documentos, enlaces o
 * notas que sustentan los hallazgos registrados por el Auditor.
 */

async function verificarInforme(idInforme: number) {
  const informe = await llamarFuncionFila<{ id_informe: number }>("fn_informe_existe", [idInforme]);
  if (!informe) throw new ErrorDominio("El informe de auditoría no existe.", 404);
}

export async function listarEvidencias(idInforme: number) {
  const id = Number(idInforme);
  if (!id) throw new ErrorDominio("Debes indicar el informe de auditoría.");
  await verificarInforme(id);

  return llamarFuncion("fn_evidencia_listar", [id]);
}

export async function agregarEvidencia(
  idInforme: number,
  descripcion: string,
  contenido: string | null,
  creadoPor: number
) {
  const id = Number(idInforme);
  if (!id) throw new ErrorDominio("Debes indicar el informe de auditoría.");
  await verificarInforme(id);

  const vDescripcion = validarTexto(descripcion, 5, 500, "La descripción de la evidencia", true);
  if (!vDescripcion.valido) throw new ErrorDominio(vDescripcion.mensaje!);

  const vContenido = validarTexto(contenido, 0, 8000, "El contenido de la evidencia", false);
  if (!vContenido.valido) throw new ErrorDominio(vContenido.mensaje!);

  const creada = await llamarProcedimiento<{ id_evidencia: number }>(
    "sp_evidencia_crear",
    [id, String(descripcion).trim(), contenido ? String(contenido).trim() : null, creadoPor],
    1
  );
  const fila = await llamarFuncionFila("fn_evidencia_fila", [creada!.id_evidencia]);

  return { mensaje: "Evidencia registrada.", evidencia: fila };
}
