import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { CAPACIDADES, sesionTieneCapacidad } from "@/shared/lib/capacidades";
import { DepartamentoTI } from "@/types";

export interface ContextoAuditoriaDepartamentoTi {
  idUsuario: number;
  nombres: string;
  ip: string;
}

export async function obtenerDepartamentoTi(idDepartamento: number, sesion: any) {
  const departamento = await llamarFuncionFila<DepartamentoTI>("fn_departamento_ti_detalle", [idDepartamento]);

  if (!departamento) {
    throw new ErrorDominio("Departamento no encontrado", 404);
  }

  if (!sesionTieneCapacidad(sesion, CAPACIDADES.ORGANIZACION_VER)) {
    throw new ErrorDominio("No autorizado para consultar equipos de TI.", 403);
  }

  const perfil = sesion.perfilActivo.id_perfil;
  if (perfil === 4 && Number(departamento.id_supervisor) !== sesion.id_usuario) {
    throw new ErrorDominio("Solo puedes consultar los grupos que supervisas.", 403);
  }

  const tecnicos = await llamarFuncion<any>("fn_departamento_ti_tecnicos", [idDepartamento]);

  return { departamento, tecnicos };
}

export async function actualizarDepartamentoTi(
  idDepartamento: number,
  body: any,
  contexto: ContextoAuditoriaDepartamentoTi
) {
  const actual = await llamarFuncionFila<DepartamentoTI>("fn_departamento_ti_fila", [idDepartamento]);

  if (!actual) {
    throw new ErrorDominio("Departamento no encontrado", 404);
  }

  const codigo = body.codigo !== undefined ? body.codigo.trim().toUpperCase() : actual.codigo;
  const nombre = body.nombre !== undefined ? body.nombre.trim() : actual.nombre;
  const descripcion = body.descripcion !== undefined ? body.descripcion?.trim() || null : actual.descripcion;
  const id_supervisor = body.id_supervisor !== undefined ? (body.id_supervisor ? parseInt(body.id_supervisor, 10) : null) : actual.id_supervisor;
  const tiempo_ola_horas = body.tiempo_ola_horas !== undefined ? parseInt(body.tiempo_ola_horas, 10) : (actual.tiempo_ola_horas || 8);
  const tiempo_ola_critico_hrs = body.tiempo_ola_critico_hrs !== undefined ? parseInt(body.tiempo_ola_critico_hrs, 10) : (actual.tiempo_ola_critico_hrs || 2);
  const estado_registro = body.estado_registro !== undefined ? Boolean(body.estado_registro) : actual.estado_registro;

  if (id_supervisor) {
    const supervisorValido = await llamarFuncionFila<{ existe: boolean }>("fn_usuario_tiene_perfil", [id_supervisor, 4]);
    if (!supervisorValido?.existe) {
      throw new ErrorDominio("El responsable debe ser un usuario activo con el perfil Supervisor.");
    }
  }

  // Verificar si el código ya está en uso por otro departamento
  if (codigo !== actual.codigo) {
    const repetido = await llamarFuncionFila("fn_departamento_ti_por_codigo", [codigo, idDepartamento]);
    if (repetido) {
      throw new ErrorDominio(`El código [${codigo}] ya está siendo utilizado por otro departamento`, 409);
    }
  }

  await llamarProcedimiento("sp_departamento_ti_actualizar", [
    idDepartamento,
    codigo,
    nombre,
    descripcion,
    id_supervisor,
    tiempo_ola_horas,
    tiempo_ola_critico_hrs,
    estado_registro,
  ]);
  const actualizado = await llamarFuncionFila<DepartamentoTI>("fn_departamento_ti_fila", [idDepartamento]);

  await llamarProcedimiento(
    "sp_auditoria_registrar",
    [
      contexto.idUsuario,
      "ORGANIZACION",
      "ACTUALIZAR_DEPARTAMENTO_TI",
      `El usuario ${contexto.nombres} actualizó el departamento de TI [${codigo}] ${nombre}${id_supervisor !== actual.id_supervisor ? ` (Supervisor asignado ID: ${id_supervisor})` : ""}.`,
      JSON.stringify({ id_departamento: idDepartamento, codigo, nombre, id_supervisor, tiempo_ola_horas, estado_registro }),
      contexto.ip,
    ]
  );

  return { departamento: actualizado };
}
