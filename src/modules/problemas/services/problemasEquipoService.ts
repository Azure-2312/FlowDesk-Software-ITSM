// ============================================================================
// SERVICIO DE EQUIPO DE TRABAJO EN PROBLEMAS (ITIL v4)
// ============================================================================
// Consulta el equipo de soporte técnico asignado a la investigación de problemas,
// sus integrantes, problemas activos de causa raíz e historial de problemas resueltos.
// ============================================================================

import { llamarFuncion, llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";

export interface IntegranteEquipoProblemas {
  id_usuario: number;
  nombre_completo: string;
  correo: string;
  cargo: string | null;
  rol: string;
}

export interface ProblemaEquipoResumen {
  id_problema: number;
  codigo_problema: string;
  titulo: string;
  descripcion: string;
  id_estado: number;
  estado_nombre: string;
  color_estado: string;
  causa_raiz: string | null;
  solucion_temporal: string | null;
  metodo_analisis: string | null;
  tecnico_asignado: string;
  fecha_creacion: string;
}

export interface DatosEquipoProblemas {
  perteneceAEquipo: boolean;
  nombreEquipo: string;
  descripcionEquipo: string;
  integrantes: IntegranteEquipoProblemas[];
  problemasActivos: ProblemaEquipoResumen[];
  historialResueltos: ProblemaEquipoResumen[];
}

function mapearEstadoProblema(idEstado: number): { nombre: string; color: string } {
  switch (idEstado) {
    case 1:
      return { nombre: "Registrado", color: "#64748b" };
    case 2:
      return { nombre: "En Investigación", color: "#d97706" };
    case 3:
      return { nombre: "Causa Raíz Identificada", color: "#2563eb" };
    case 4:
      return { nombre: "Error Conocido (KEDB)", color: "#7c3aed" };
    case 5:
      return { nombre: "Resuelto", color: "#059669" };
    case 6:
      return { nombre: "Cerrado", color: "#10b981" };
    default:
      return { nombre: "En Curso", color: "#3b82f6" };
  }
}

export async function obtenerDatosEquipoProblemas(idUsuario: number): Promise<DatosEquipoProblemas> {
  // 1. Obtener departamento del usuario
  const usuarioInfo = await llamarFuncionFila<{
    id_departamento: number | null;
    depto_nombre: string | null;
  }>("fn_usuario_obtener_datos_equipo_trabajo", [idUsuario]);

  const idDepto = usuarioInfo?.id_departamento;
  const perteneceAEquipo = Boolean(idDepto);
  const nombreEquipo = idDepto ? (usuarioInfo?.depto_nombre || "Equipo de Gestión de Problemas") : "";

  // 2. Obtener integrantes si pertenece a un equipo
  let integrantes: IntegranteEquipoProblemas[] = [];
  if (idDepto) {
    const rows = await llamarFuncion<{
      id_usuario: number;
      nombre_completo: string;
      correo: string;
      cargo: string | null;
    }>("fn_usuario_listar_datos_equipo_trabajo", [idDepto]);

    integrantes = rows.map((r) => ({
      id_usuario: r.id_usuario,
      nombre_completo: r.nombre_completo,
      correo: r.correo,
      cargo: r.cargo,
      rol: r.id_usuario === idUsuario ? "Tú (Investigador)" : "Compañero de Equipo",
    }));
  }

  // 3. Problemas activos en curso (estados 1, 2, 3, 4)
  const activosRows = await llamarFuncion<any>("fn_problema_listar_de_tecnicos", [idUsuario, idDepto || null]);

  const problemasActivos: ProblemaEquipoResumen[] = activosRows.map((r) => {
    const { nombre: estado_nombre, color: color_estado } = mapearEstadoProblema(r.id_estado);
    return {
      id_problema: r.id_problema,
      codigo_problema: r.codigo_problema,
      titulo: r.titulo,
      descripcion: r.descripcion,
      id_estado: r.id_estado,
      estado_nombre,
      color_estado,
      causa_raiz: r.causa_raiz,
      solucion_temporal: r.solucion_temporal,
      metodo_analisis: r.metodo_analisis,
      tecnico_asignado: r.tecnico_asignado || "Sin asignar",
      fecha_creacion: r.fecha_creacion,
    };
  });

  // 4. Historial de problemas resueltos / cerrados (estados 5 y 6)
  const historialRows = await llamarFuncion<any>("fn_problema_listar_del_departamento", [idUsuario, idDepto || null]);

  const historialResueltos: ProblemaEquipoResumen[] = historialRows.map((r) => {
    const { nombre: estado_nombre, color: color_estado } = mapearEstadoProblema(r.id_estado);
    return {
      id_problema: r.id_problema,
      codigo_problema: r.codigo_problema,
      titulo: r.titulo,
      descripcion: r.descripcion,
      id_estado: r.id_estado,
      estado_nombre,
      color_estado,
      causa_raiz: r.causa_raiz,
      solucion_temporal: r.solucion_temporal,
      metodo_analisis: r.metodo_analisis,
      tecnico_asignado: r.tecnico_asignado || "Sin asignar",
      fecha_creacion: r.fecha_creacion,
    };
  });

  return {
    perteneceAEquipo,
    nombreEquipo,
    descripcionEquipo: "Grupo técnico asignado al análisis de causa raíz y prevención de recurrencias.",
    integrantes,
    problemasActivos,
    historialResueltos,
  };
}

export interface EquipoProblemasCompleto {
  id_departamento: number;
  codigo: string;
  nombre: string;
  descripcion: string;
  supervisor_nombre: string;
  total_integrantes: number;
  problemas_activos: number;
  integrantes: {
    id_usuario: number;
    nombre: string;
    correo: string;
    cargo: string;
  }[];
}

export async function obtenerTodosLosEquiposProblemas(): Promise<EquipoProblemasCompleto[]> {
  const deptos = await llamarFuncion<any>("fn_departamento_listar_todos_los_equipos_trabajo");

  const usuarios = await llamarFuncion<any>("fn_usuario_listar_todos_los_equipos_trabajo");

  const problemasActivos = await llamarFuncion<any>("fn_problema_listar_todos_los_equipos_problemas");

  const mapaActivos = new Map<number, number>();
  problemasActivos.forEach((p) => mapaActivos.set(p.id_departamento, p.total));

  return deptos.map((d) => {
    const ints = usuarios.filter((u) => u.id_departamento === d.id_departamento);
    return {
      id_departamento: d.id_departamento,
      codigo: d.codigo || `DEP-${d.id_departamento}`,
      nombre: d.nombre,
      descripcion: d.descripcion || "Equipo de análisis de causa raíz y solución temporal",
      supervisor_nombre: d.supervisor_nombre || "Sin supervisor asignado",
      total_integrantes: ints.length,
      problemas_activos: mapaActivos.get(d.id_departamento) || 0,
      integrantes: ints.map((i) => ({
        id_usuario: i.id_usuario,
        nombre: i.nombre,
        correo: i.correo,
        cargo: i.cargo,
      })),
    };
  });
}

export async function listarProblemasSinAsignar(): Promise<any[]> {
  return llamarFuncion("fn_problema_listar_problemas_sin_asignar");
}

export async function asignarEquipoYTecnicoProblema(idProblema: number, idDepartamento: number, idUsuarioAsignado?: number) {
  return llamarProcedimientoFila("sp_problema_actualizar_equipo_y_tecnico_problema_asignar", [idDepartamento, idUsuarioAsignado || null, idProblema], 4);
}

export async function crearNuevoEquipoProblemas(codigo: string, nombre: string, descripcion: string, idSupervisor?: number) {
  return llamarProcedimientoFila("sp_departamento_crear", [codigo.trim().toUpperCase(), nombre.trim(), descripcion.trim(), idSupervisor || null], 4);
}

export async function obtenerDepartamentosYTecnicos() {
  const departamentos = await llamarFuncion("fn_departamento_listar_catalogos_problemas");
  const tecnicos = await llamarFuncion("fn_usuario_listar_departamentos_y_tecnicos");
  return { departamentos, tecnicos };
}
