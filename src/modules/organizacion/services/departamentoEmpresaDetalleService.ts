import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function actualizarDepartamentoEmpresa(id: number, body: any) {
  const actual = await llamarFuncionFila<any>("fn_departamento_empresa_fila", [id]);
  if (!actual) throw new ErrorDominio("Departamento no encontrado.", 404);

  const activo = body.estado_registro === undefined ? actual.estado_registro : Boolean(body.estado_registro);
  if (!activo) {
    const asignados = await llamarFuncionFila<{ total: number }>("fn_departamento_empresa_usuarios", [id]);
    if ((asignados?.total || 0) > 0) {
      throw new ErrorDominio("No se puede inactivar: aún hay usuarios activos asignados. Reasígnalos primero.", 409);
    }
  }

  try {
    await llamarProcedimiento("sp_departamento_empresa_actualizar", [
      id,
      String(body.codigo ?? actual.codigo).trim().toUpperCase(),
      String(body.nombre ?? actual.nombre).trim(),
      String(body.descripcion ?? actual.descripcion ?? "").trim() || null,
      activo,
    ]);
    const row = await llamarFuncionFila("fn_departamento_empresa_fila", [id]);
    return { departamento: row };
  } catch (e: any) {
    if (e.code === "23505") throw new ErrorDominio("El código o nombre ya existe.", 409);
    throw e;
  }
}
