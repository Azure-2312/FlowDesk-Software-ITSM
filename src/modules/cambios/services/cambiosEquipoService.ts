// ============================================================================
// SERVICIO DE EQUIPO DE TRABAJO EN CAMBIOS (ITIL v4)
// ============================================================================
// Consulta el equipo de soporte al que pertenece el usuario, su cambio RFC
// activo en curso y el historial de cambios resueltos individualmente o en equipo.
// ============================================================================

import { llamarFuncion, llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";

export interface IntegranteEquipo {
  id_usuario: number;
  nombre_completo: string;
  correo: string;
  cargo: string | null;
  rol: string;
}

export interface CambioEquipoResumen {
  id_cambio: number;
  codigo_cambio: string;
  titulo: string;
  descripcion: string | null;
  tipo_cambio: string;
  id_estado: number;
  nombre_estado: string;
  color_estado: string;
  ventana_inicio: string | null;
  ventana_fin: string | null;
  codigo_ci: string | null;
  nombre_ci: string | null;
  solicitante: string;
  responsable: string;
  plan_implementacion: string | null;
  plan_reversion: string | null;
}

export interface DatosEquipoTrabajo {
  nombreEquipo: string;
  descripcionEquipo: string;
  integrantes: IntegranteEquipo[];
  cambioActivo: CambioEquipoResumen | null;
  historial: CambioEquipoResumen[];
}

function mapearEstado(idEstado: number): { nombre: string; color: string } {
  switch (idEstado) {
    case 1:
      return { nombre: "Borrador", color: "#64748b" };
    case 2:
      return { nombre: "En Aprobación", color: "#d97706" };
    case 3:
      return { nombre: "Aprobado", color: "#2563eb" };
    case 4:
      return { nombre: "En Implementación", color: "#7c3aed" };
    case 5:
      return { nombre: "Implementado", color: "#059669" };
    case 6:
      return { nombre: "Cerrado", color: "#10b981" };
    case 7:
      return { nombre: "Cancelado / Rechazado", color: "#dc2626" };
    default:
      return { nombre: "En Proceso", color: "#3b82f6" };
  }
}

export async function obtenerDatosEquipoTrabajo(idUsuario: number): Promise<DatosEquipoTrabajo> {
  // 1. Obtener departamento y datos del usuario
  const usuarioInfo = await llamarFuncionFila<{
    id_departamento: number | null;
    depto_nombre: string | null;
  }>("fn_usuario_obtener_datos_equipo_trabajo", [idUsuario]);

  const idDepto = usuarioInfo?.id_departamento;
  const nombreEquipo = usuarioInfo?.depto_nombre || "Equipo Técnico de Soporte";

  // 2. Obtener integrantes del equipo
  let integrantes: IntegranteEquipo[] = [];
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
      rol: r.id_usuario === idUsuario ? "Tú (Especialista)" : "Compañero de Equipo",
    }));
  }

  // 3. Consultar cambio RFC activo (solo puede tener 1 cambio en curso: estados 2, 3 o 4)
  const activoRow = await llamarFuncionFila<any>("fn_cambio_obtener_datos_equipo_trabajo", [idUsuario, idDepto || null]);

  let cambioActivo: CambioEquipoResumen | null = null;
  if (activoRow) {
    const { nombre: nombre_estado, color: color_estado } = mapearEstado(activoRow.id_estado);
    cambioActivo = {
      id_cambio: activoRow.id_cambio,
      codigo_cambio: activoRow.codigo_cambio,
      titulo: activoRow.titulo,
      descripcion: activoRow.descripcion,
      tipo_cambio: activoRow.tipo_cambio,
      id_estado: activoRow.id_estado,
      nombre_estado,
      color_estado,
      ventana_inicio: activoRow.ventana_inicio,
      ventana_fin: activoRow.ventana_fin,
      codigo_ci: activoRow.codigo_ci,
      nombre_ci: activoRow.nombre_ci,
      solicitante: activoRow.solicitante || "Sistema",
      responsable: activoRow.responsable || "Sin asignar",
      plan_implementacion: activoRow.plan_implementacion,
      plan_reversion: activoRow.plan_reversion,
    };
  }

  // 4. Consultar historial de cambios anteriores resueltos (estados 5, 6, 7)
  const historialRows = await llamarFuncion<any>("fn_cambio_listar_datos_equipo_trabajo", [idUsuario, idDepto || null]);

  const historial: CambioEquipoResumen[] = historialRows.map((r) => {
    const { nombre: nombre_estado, color: color_estado } = mapearEstado(r.id_estado);
    return {
      id_cambio: r.id_cambio,
      codigo_cambio: r.codigo_cambio,
      titulo: r.titulo,
      descripcion: r.descripcion,
      tipo_cambio: r.tipo_cambio,
      id_estado: r.id_estado,
      nombre_estado,
      color_estado,
      ventana_inicio: r.ventana_inicio,
      ventana_fin: r.ventana_fin,
      codigo_ci: r.codigo_ci,
      nombre_ci: r.nombre_ci,
      solicitante: r.solicitante || "Sistema",
      responsable: r.responsable || "Sin asignar",
      plan_implementacion: r.plan_implementacion,
      plan_reversion: r.plan_reversion,
    };
  });

  return {
    nombreEquipo,
    descripcionEquipo: `Área técnica de soporte asignada para intervenciones de infraestructura y servicios.`,
    integrantes,
    cambioActivo,
    historial,
  };
}

export interface EquipoTICompleto {
  id_departamento: number;
  codigo: string;
  nombre: string;
  descripcion: string;
  supervisor_nombre: string;
  total_integrantes: number;
  cambios_activos: number;
  integrantes: {
    id_usuario: number;
    nombre: string;
    correo: string;
    cargo: string;
  }[];
}

export async function obtenerTodosLosEquiposTrabajo(): Promise<EquipoTICompleto[]> {
  const deptos = await llamarFuncion<any>("fn_departamento_listar_todos_los_equipos_trabajo");

  const usuarios = await llamarFuncion<any>("fn_usuario_listar_todos_los_equipos_trabajo");

  const cambiosActivos = await llamarFuncion<any>("fn_cambio_listar_todos_los_equipos_trabajo");

  const mapaActivos = new Map<number, number>();
  cambiosActivos.forEach((c) => mapaActivos.set(c.id_departamento, c.total));

  return deptos.map((d) => {
    const ints = usuarios.filter((u) => u.id_departamento === d.id_departamento);
    return {
      id_departamento: d.id_departamento,
      codigo: d.codigo || `DEP-${d.id_departamento}`,
      nombre: d.nombre,
      descripcion: d.descripcion || "Equipo técnico de operaciones TI",
      supervisor_nombre: d.supervisor_nombre || "Sin supervisor asignado",
      total_integrantes: ints.length,
      cambios_activos: mapaActivos.get(d.id_departamento) || 0,
      integrantes: ints.map((i) => ({
        id_usuario: i.id_usuario,
        nombre: i.nombre,
        correo: i.correo,
        cargo: i.cargo,
      })),
    };
  });
}

export async function listarCambiosSinAsignar(): Promise<any[]> {
  return llamarFuncion("fn_cambio_listar_cambios_sin_asignar");
}

export async function asignarResponsableCambio(idCambio: number, idUsuarioResponsable: number) {
  return llamarProcedimientoFila("sp_cambio_actualizar_responsable_cambio_asignar", [idUsuarioResponsable, idCambio], 3);
}

export async function crearNuevoEquipoTrabajo(codigo: string, nombre: string, descripcion: string, idSupervisor?: number) {
  return llamarProcedimientoFila("sp_departamento_crear", [codigo.trim().toUpperCase(), nombre.trim(), descripcion.trim(), idSupervisor || null], 4);
}

export async function obtenerTecnicosDisponibles() {
  return llamarFuncion("fn_usuario_listar_tecnicos_disponibles");
}
