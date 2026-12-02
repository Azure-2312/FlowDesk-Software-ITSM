import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import {
  resolverAprobacionNegocio as resolverAprobacionNegocioDominio,
} from "@/modules/cambios/services/aprobacionNegocioService";

/**
 * Servicio del portal del Gestor de Área (perfil 5).
 * Alcance: el departamento empresarial (`usuario.id_departamento_empresa`) del
 * usuario; los tickets se relacionan por `ticket.id_departamento_empresa`.
 */

async function areaDeUsuario(idUsuario: number) {
  const area = await llamarFuncionFila<{ id_departamento_empresa: number; nombre: string }>("fn_area_de_usuario", [idUsuario]);
  if (!area || !area.id_departamento_empresa) {
    throw new ErrorDominio("Tu usuario no tiene un departamento empresarial activo asignado.", 409);
  }
  return area;
}

export async function obtenerPanelArea(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);

  const kpis = await llamarFuncionFila<any>("fn_area_indicadores", [area.id_departamento_empresa]);

  const cambiosProximos = await llamarFuncion("fn_area_cambios", [area.id_departamento_empresa, 1]);

  return {
    departamento: area.nombre,
    kpis: {
      abiertos: kpis?.abiertos ?? 0,
      cerrados: kpis?.cerrados ?? 0,
      aprobaciones_pendientes: kpis?.aprobaciones_pendientes ?? 0,
      vencidos: kpis?.vencidos ?? 0,
      csat_promedio:
        kpis?.csat_promedio !== null && kpis?.csat_promedio !== undefined ? Number(kpis.csat_promedio) : null,
    },
    cambiosProximos,
  };
}

export async function listarAprobacionesNegocio(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);
  return llamarFuncion("fn_area_aprobaciones_negocio", [area.id_departamento_empresa, idUsuario]);
}

export async function resolverAprobacionNegocio(
  idUsuario: number,
  idCambio: number,
  decision: string,
  comentario?: string
) {
  // El alcance (el área empresarial del gestor) es del rol; la lógica de cambio
  // (registro de la decisión y transición de estado) vive en el módulo `cambios`.
  const area = await areaDeUsuario(idUsuario);
  return resolverAprobacionNegocioDominio(
    idUsuario,
    idCambio,
    area.id_departamento_empresa,
    decision,
    comentario
  );
}

export async function listarHistorialDecisiones(idUsuario: number) {
  return llamarFuncion("fn_area_historial_decisiones", [idUsuario]);
}

export async function listarCambiosImpacto(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);
  return llamarFuncion("fn_area_cambios", [area.id_departamento_empresa, 7]);
}

export async function listarActivosArea(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);
  return llamarFuncion("fn_area_activos", [area.id_departamento_empresa]);
}

export async function listarContratosArea(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);
  return llamarFuncion("fn_area_licencias", [area.id_departamento_empresa]);
}

export async function obtenerReportesArea(idUsuario: number) {
  const area = await areaDeUsuario(idUsuario);

  const porServicio = await llamarFuncion<any>("fn_area_tickets_por_servicio", [area.id_departamento_empresa]);

  const resumen = await llamarFuncionFila<any>("fn_area_resumen", [area.id_departamento_empresa]);

  const costo = await llamarFuncionFila<any>("fn_area_costo_licencias", [area.id_departamento_empresa]);

  const total = resumen?.total ?? 0;
  const slaCumplidos = resumen?.sla_cumplidos ?? 0;

  return {
    departamento: area.nombre,
    resumen: {
      total,
      sla_cumplidos: slaCumplidos,
      sla_porcentaje: total > 0 ? Math.round((slaCumplidos / total) * 100) : null,
      evaluados: resumen?.evaluados ?? 0,
      csat_promedio:
        resumen?.csat_promedio !== null && resumen?.csat_promedio !== undefined
          ? Number(resumen.csat_promedio)
          : null,
      costo_referencial: Number(costo?.costo_referencial ?? 0),
    },
    porServicio,
  };
}
