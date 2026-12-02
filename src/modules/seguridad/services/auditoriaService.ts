import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/**
 * Servicio del portal del Auditor (perfil 6). Lectura transversal de la
 * operación y de la bitácora de auditoría del sistema; los informes son
 * documentos de auditoría (no modifican la operación).
 */

export async function obtenerPanelAuditoria() {
  const indicadores = await llamarFuncionFila<{
    eventos_auditoria: number;
    accesos_fallidos: number;
    cambios_sin_aprobacion: number;
    bajas_mes: number;
    informes_abiertos: number;
    cmdb_inconsistencias: number;
  }>("fn_auditoria_indicadores");

  // Hallazgos: lista corta de los incumplimientos más relevantes.
  const hallazgos: { tipo: string; severidad: "ALTA" | "MEDIA" | "BAJA"; detalle: string; referencia: string }[] = [];

  const cambiosIrregulares = await llamarFuncion<{ codigo_cambio: string; titulo: string; id_estado: number }>("fn_auditoria_cambios_irregulares", [5]);
  for (const c of cambiosIrregulares) {
    hallazgos.push({
      tipo: "Cambio sin autorización",
      severidad: "ALTA",
      detalle: `${c.codigo_cambio} · ${c.titulo}`,
      referencia: `estado ${c.id_estado}`,
    });
  }

  const autoaprobaciones = await llamarFuncion<{ codigo_ticket: string; titulo: string }>("fn_auditoria_autoaprobaciones", [5]);
  for (const t of autoaprobaciones) {
    hallazgos.push({
      tipo: "Autoaprobación (SoD)",
      severidad: "ALTA",
      detalle: `${t.codigo_ticket} · ${t.titulo}`,
      referencia: "aprobador = solicitante",
    });
  }

  const bajasSinMotivo = await llamarFuncion<{ codigo_patrimonial: string }>("fn_auditoria_bajas_sin_motivo", [5]);
  for (const a of bajasSinMotivo) {
    hallazgos.push({
      tipo: "Baja sin sustento",
      severidad: "MEDIA",
      detalle: `Activo ${a.codigo_patrimonial}`,
      referencia: "falta motivo de baja",
    });
  }

  return {
    kpis: {
      eventos_auditoria: indicadores?.eventos_auditoria ?? 0,
      accesos_fallidos: indicadores?.accesos_fallidos ?? 0,
      cambios_sin_aprobacion: indicadores?.cambios_sin_aprobacion ?? 0,
      cmdb_inconsistencias: indicadores?.cmdb_inconsistencias ?? 0,
      bajas_mes: indicadores?.bajas_mes ?? 0,
      informes_abiertos: indicadores?.informes_abiertos ?? 0,
    },
    hallazgos,
  };
}
