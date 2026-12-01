import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

export interface MetadatosInforme {
  fecha_emision: string;
  supervisor_nombre: string;
  supervisor_correo: string;
  organizacion: string;
  version_sistema: string;
}

export interface TecnicoRendimiento {
  id_usuario: number;
  nombre: string;
  correo: string;
  departamento: string;
  nivel: string;
  asignados: number;
  resueltos: number;
  cancelados: number;
  en_atencion: number;
  horas_promedio: number | null;
  cumplimiento_sla_pct: number;
  csat_promedio: number | null;
}

export interface EquipoModulo {
  modulo: string;
  departamento: string;
  codigo_depto: string;
  supervisor: string;
  total_especialistas: number;
  casos_activos: number;
}

export interface AuditoriaResumen {
  id_informe: number;
  codigo_informe: string;
  titulo: string;
  periodo: string;
  hallazgos: string;
  recomendaciones: string;
  estado: string;
  fecha: string;
}

export interface SlaOlaMetricas {
  total_tickets_sla: number;
  cumplimiento_resolucion_pct: number;
  cumplimiento_respuesta_pct: number;
  tickets_en_riesgo: number;
  tickets_vencidos: number;
  ola_promedio_horas: number | null;
  cumplimiento_ola_pct: number | null;
}

export interface ResumenTickets {
  total: number;
  abiertos: number;
  resueltos: number;
  cancelados: number;
  p1_criticos: number;
  p2_altos: number;
  p3_medios: number;
  p4_bajos: number;
  incidentes: number;
  solicitudes: number;
}

export interface ActividadTecnica {
  id_auditoria: number;
  tecnico: string;
  modulo: string;
  accion: string;
  descripcion: string;
  fecha: string;
}

export interface GestorAreaItem {
  id_departamento_empresa: number;
  codigo: string;
  nombre_area: string;
  gestor_nombre: string;
  gestor_correo: string;
  estado: string;
}

export interface DatosInformeSupervision {
  metadatos: MetadatosInforme;
  resumenTickets: ResumenTickets;
  slaOla: SlaOlaMetricas;
  tecnicos: TecnicoRendimiento[];
  equiposModulos: EquipoModulo[];
  gestoresArea: GestorAreaItem[];
  actividadesRecientes: ActividadTecnica[];
  auditorias: AuditoriaResumen[];
}

export async function generarInformeSupervision(idUsuarioSupervisor: number): Promise<DatosInformeSupervision> {
  // 1. Metadatos del supervisor
  const supInfo = await llamarFuncionFila<{ nombre: string; correo: string }>("fn_usuario_nombre", [idUsuarioSupervisor]);

  const metadatos: MetadatosInforme = {
    fecha_emision: new Date().toLocaleString("es-PE", { dateStyle: "long", timeStyle: "medium" }),
    supervisor_nombre: supInfo?.nombre || "Supervisor TI Institucional",
    supervisor_correo: supInfo?.correo || "—",
    organizacion: "FlowDesk IT Service Management · ITIL v4",
    version_sistema: "FlowDesk Enterprise v2.5",
  };

  // 2. Resumen global de tickets
  const tGlobal = await llamarFuncionFila<any>("fn_informe_tickets");

  const resumenTickets: ResumenTickets = {
    total: tGlobal?.total || 0,
    abiertos: tGlobal?.abiertos || 0,
    resueltos: tGlobal?.resueltos || 0,
    cancelados: tGlobal?.cancelados || 0,
    p1_criticos: tGlobal?.p1_criticos || 0,
    p2_altos: tGlobal?.p2_altos || 0,
    p3_medios: tGlobal?.p3_medios || 0,
    p4_bajos: tGlobal?.p4_bajos || 0,
    incidentes: tGlobal?.incidentes || 0,
    solicitudes: tGlobal?.solicitudes || 0,
  };

  // 3. Métricas SLA / OLA
  const [slaStats, ola] = await Promise.all([
    llamarFuncionFila<any>("fn_informe_sla"),
    // OLA: horas hasta la primera atención del grupo, frente a su tiempo OLA configurado.
    llamarFuncionFila<any>("fn_informe_ola"),
  ]);

  // Porcentaje sobre los tickets ya evaluados (resueltos / respondidos), no sobre
  // el total: un ticket abierto todavía no cumple ni incumple.
  const porcentaje = (cumplidos: number, evaluados: number) =>
    evaluados > 0 ? Math.min(100, Math.round((cumplidos / evaluados) * 100)) : 0;
  const cumpResPct = porcentaje(slaStats?.cump_resolucion || 0, slaStats?.evaluados_resolucion || 0);
  const cumpRespPct = porcentaje(slaStats?.cump_respuesta || 0, slaStats?.evaluados_respuesta || 0);

  const slaOla: SlaOlaMetricas = {
    total_tickets_sla: slaStats?.total || 0,
    cumplimiento_resolucion_pct: cumpResPct,
    cumplimiento_respuesta_pct: cumpRespPct,
    tickets_en_riesgo: slaStats?.en_riesgo || 0,
    tickets_vencidos: slaStats?.vencidos || 0,
    ola_promedio_horas: ola?.horas_promedio ?? null,
    cumplimiento_ola_pct: ola?.evaluados > 0 ? porcentaje(ola.cumplidos, ola.evaluados) : null,
  };

  // 4. Estadísticas individuales por técnico
  const tecRows = await llamarFuncion<any>("fn_informe_tecnicos");

  const tecnicos: TecnicoRendimiento[] = tecRows.map((r) => {
    const totalRes = r.resueltos || 0;
    const slaPct = totalRes > 0 ? Math.min(100, Math.round(((r.resueltos_en_sla || 0) / totalRes) * 100)) : 100;
    return {
      id_usuario: r.id_usuario,
      nombre: r.nombre,
      correo: r.correo,
      departamento: r.departamento,
      nivel: r.nivel || "N1",
      asignados: r.asignados || 0,
      resueltos: r.resueltos || 0,
      cancelados: r.cancelados || 0,
      en_atencion: r.en_atencion || 0,
      horas_promedio: r.horas_promedio ?? null,
      cumplimiento_sla_pct: slaPct,
      csat_promedio: r.csat_promedio ?? null,
    };
  });

  // 5. Equipos de trabajo por módulo
  const deptosTI = await llamarFuncion<any>("fn_informe_equipos");

  const equiposModulos: EquipoModulo[] = [];
  for (const d of deptosTI) {
    equiposModulos.push({
      modulo: "Mesa de Incidentes",
      departamento: d.nombre,
      codigo_depto: d.codigo || `DEP-${d.id_departamento}`,
      supervisor: d.supervisor || "Supervisor TI",
      total_especialistas: d.total_especialistas || 0,
      casos_activos: d.incidentes_activos,
    });
    equiposModulos.push({
      modulo: "Mesa de Solicitudes",
      departamento: d.nombre,
      codigo_depto: d.codigo || `DEP-${d.id_departamento}`,
      supervisor: d.supervisor || "Supervisor TI",
      total_especialistas: d.total_especialistas || 0,
      casos_activos: d.solicitudes_activas,
    });
    equiposModulos.push({
      modulo: "Gestión de Cambios",
      departamento: d.nombre,
      codigo_depto: d.codigo || `DEP-${d.id_departamento}`,
      supervisor: d.supervisor || "Supervisor TI",
      total_especialistas: d.total_especialistas || 0,
      casos_activos: d.cambios_activos,
    });
    equiposModulos.push({
      modulo: "Gestión de Problemas",
      departamento: d.nombre,
      codigo_depto: d.codigo || `DEP-${d.id_departamento}`,
      supervisor: d.supervisor || "Supervisor TI",
      total_especialistas: d.total_especialistas || 0,
      casos_activos: d.problemas_activos,
    });
  }

  // 6. Relación institucional de gestores de área
  const gestoresRows = await llamarFuncion<any>("fn_informe_gestores_area");

  const gestoresArea: GestorAreaItem[] = gestoresRows.map((g) => ({
    id_departamento_empresa: g.id_departamento_empresa,
    codigo: g.codigo || `EMP-${g.id_departamento_empresa}`,
    nombre_area: g.nombre_area,
    gestor_nombre: g.gestor_nombre,
    gestor_correo: g.gestor_correo,
    estado: g.estado,
  }));

  // 7. Relación de actividades recientes de técnicos
  const actRows = await llamarFuncion<any>("fn_auditoria_actividad_reciente");

  const actividadesRecientes: ActividadTecnica[] = actRows.map((a) => ({
    id_auditoria: a.id_auditoria,
    tecnico: a.tecnico || "Técnico Especialista",
    modulo: a.modulo || "Operaciones",
    accion: a.accion || "Actualización",
    descripcion: a.descripcion || "Acción operativa ejecutada",
    fecha: new Date(a.fecha).toLocaleString("es-PE", { dateStyle: "short", timeStyle: "short" }),
  }));

  // 8. Resultados de auditorías
  const audRows = await llamarFuncion<any>("fn_informe_auditorias");

  const auditorias: AuditoriaResumen[] = audRows.map((a) => ({
    id_informe: a.id_informe,
    codigo_informe: a.codigo_informe || `AUD-${a.id_informe}`,
    titulo: a.titulo,
    periodo: a.periodo || "Q4 2026",
    hallazgos: a.hallazgos || "Sin no conformidades críticas registradas.",
    recomendaciones: a.recomendaciones || "Mantener adherencia a las políticas de escalamiento OLA.",
    estado: a.estado || "CONFORME",
    fecha: new Date(a.fecha).toLocaleDateString("es-PE"),
  }));

  return {
    metadatos,
    resumenTickets,
    slaOla,
    tecnicos,
    equiposModulos,
    gestoresArea,
    actividadesRecientes,
    auditorias,
  };
}
