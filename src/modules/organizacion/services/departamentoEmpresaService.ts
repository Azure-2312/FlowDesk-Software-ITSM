import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarCodigo, validarTexto } from "@/shared/lib/validaciones";

export async function listarDepartamentosEmpresa() {
  const departamentos = await llamarFuncion("fn_departamento_empresa_listar");
  return { departamentos };
}

export async function crearDepartamentoEmpresa(body: any) {
  const vCod = validarCodigo(body.codigo, 2, 20, "El código del departamento empresarial");
  if (!vCod.valido) throw new ErrorDominio(vCod.mensaje!);

  const vNom = validarTexto(body.nombre, 2, 100, "El nombre del departamento empresarial", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  const nombre = String(body.nombre).trim();
  const codigo = String(body.codigo).trim().toUpperCase();

  try {
    const creado = await llamarProcedimiento<{ id_departamento_empresa: number }>(
      "sp_departamento_empresa_crear",
      [codigo, nombre, String(body.descripcion || "").trim() || null],
      1
    );
    const departamento = await llamarFuncionFila("fn_departamento_empresa_fila", [creado!.id_departamento_empresa]);
    return { httpStatus: 201, payload: { departamento } };
  } catch (e: any) {
    if (e.code === "23505") throw new ErrorDominio("Ya existe un departamento con ese código o nombre.", 409);
    throw e;
  }
}
