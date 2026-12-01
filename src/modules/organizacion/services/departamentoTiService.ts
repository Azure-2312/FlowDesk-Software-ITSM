import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { DepartamentoTI } from "@/types";
import { validarCodigo, validarTexto, validarNumeroPositivo } from "@/shared/lib/validaciones";

export async function listarDepartamentosTi(sesion: any) {
  const perfil = sesion.perfilActivo.id_perfil;
  // El Supervisor ve los grupos que supervisa; el Técnico, el suyo.
  const departamentos = await llamarFuncion<DepartamentoTI>("fn_departamento_ti_listar", [
    perfil === 4 ? sesion.id_usuario : null,
    perfil === 2 ? sesion.id_usuario : null,
  ]);

  return { departamentos };
}

export async function crearDepartamentoTi(body: any) {
  const { codigo, nombre, descripcion, id_supervisor, tiempo_ola_horas, tiempo_ola_critico_hrs } = body;

  const vCod = validarCodigo(codigo, 2, 20, "El código del departamento");
  if (!vCod.valido) throw new ErrorDominio(vCod.mensaje!);

  const vNom = validarTexto(nombre, 3, 100, "El nombre del departamento", true);
  if (!vNom.valido) throw new ErrorDominio(vNom.mensaje!);

  if (descripcion) {
    const vDesc = validarTexto(descripcion, 3, 500, "La descripción del departamento", false);
    if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);
  }

  if (tiempo_ola_horas !== undefined && tiempo_ola_horas !== null) {
    const vOla = validarNumeroPositivo(tiempo_ola_horas, "El tiempo OLA (horas)", 1, 720);
    if (!vOla.valido) throw new ErrorDominio(vOla.mensaje!);
  }

  if (tiempo_ola_critico_hrs !== undefined && tiempo_ola_critico_hrs !== null) {
    const vOlaCrit = validarNumeroPositivo(tiempo_ola_critico_hrs, "El tiempo OLA crítico (horas)", 1, 720);
    if (!vOlaCrit.valido) throw new ErrorDominio(vOlaCrit.mensaje!);
  }

  if (id_supervisor) {
    const supervisorValido = await llamarFuncionFila<{ existe: boolean }>("fn_usuario_tiene_perfil", [id_supervisor, 4]);
    if (!supervisorValido?.existe) {
      throw new ErrorDominio("El responsable debe ser un usuario activo con el perfil Supervisor.");
    }
  }

  const codigoFormateado = codigo.trim().toUpperCase();

  const existe = await llamarFuncionFila("fn_departamento_ti_por_codigo", [codigoFormateado, null]);

  if (existe) {
    throw new ErrorDominio(`Ya existe un departamento con el código [${codigoFormateado}]`, 409);
  }

  const creado = await llamarProcedimiento<{ id_departamento: number }>(
    "sp_departamento_ti_crear",
    [
      codigoFormateado,
      nombre.trim(),
      descripcion?.trim() || null,
      id_supervisor || null,
      tiempo_ola_horas ? parseInt(tiempo_ola_horas, 10) : 8,
      tiempo_ola_critico_hrs ? parseInt(tiempo_ola_critico_hrs, 10) : 2,
    ],
    1
  );
  const nuevo = await llamarFuncionFila<DepartamentoTI>("fn_departamento_ti_fila", [creado!.id_departamento]);

  return { httpStatus: 201, payload: { departamento: nuevo } };
}
