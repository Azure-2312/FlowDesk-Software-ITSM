import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarColaboradores(idUsuario: number) {
  const area = await llamarFuncionFila<{ id_departamento_empresa: number; nombre: string }>("fn_area_de_usuario", [idUsuario]);
  if (!area) {
    throw new ErrorDominio("Tu usuario no tiene un departamento empresarial activo asignado.", 409);
  }

  const colaboradores = await llamarFuncion("fn_area_colaboradores", [area.id_departamento_empresa, idUsuario]);

  return { departamento: area.nombre, colaboradores };
}
