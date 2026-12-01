import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { validarTexto } from "@/shared/lib/validaciones";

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

export async function contarMuestreo() {
  const fila = await llamarFuncionFila<any>("fn_auditoria_universo");
  return {
    tickets: fila?.tickets ?? 0,
    cambios: fila?.cambios ?? 0,
    bajas: fila?.bajas ?? 0,
  };
}

export async function generarMuestreo(tipo: string, tamano: number) {
  const t = String(tipo || "").toLowerCase();
  const n = Math.min(Math.max(Number(tamano) || 10, 1), 100);

  if (t === "tickets") {
    return llamarFuncion("fn_auditoria_muestra_tickets", [n]);
  }
  if (t === "cambios") {
    return llamarFuncion("fn_auditoria_muestra_cambios", [n]);
  }
  if (t === "bajas") {
    return llamarFuncion("fn_auditoria_muestra_bajas", [n]);
  }
  throw new ErrorDominio("Tipo de muestreo no válido. Usa tickets, cambios o bajas.");
}

export async function listarInformes() {
  return llamarFuncion("fn_informe_listar");
}

export async function crearInforme(idAuditor: number, body: any) {
  const vTitulo = validarTexto(body.titulo, 5, 200, "El título del informe", true);
  if (!vTitulo.valido) throw new ErrorDominio(vTitulo.mensaje!);
  const vPeriodo = validarTexto(body.periodo, 4, 60, "El periodo", true);
  if (!vPeriodo.valido) throw new ErrorDominio(vPeriodo.mensaje!);
  const vHallazgos = validarTexto(body.hallazgos, 10, 8000, "Los hallazgos", true);
  if (!vHallazgos.valido) throw new ErrorDominio(vHallazgos.mensaje!);

  const fila = await llamarProcedimiento<any>(
    "sp_informe_crear",
    [String(body.titulo).trim(), String(body.periodo).trim(), String(body.hallazgos).trim(), body.recomendaciones ?? null, idAuditor],
    2
  );
  return { mensaje: "Informe de auditoría registrado.", informe: fila };
}

export async function actualizarEstadoInforme(idAuditor: number, idInforme: number, estado: string) {
  const normalizado = String(estado || "").toUpperCase();
  if (!["BORRADOR", "EMITIDO", "CERRADO"].includes(normalizado)) {
    throw new ErrorDominio("Estado no válido. Usa BORRADOR, EMITIDO o CERRADO.");
  }
  const fila = await llamarProcedimiento<any>("sp_informe_cambiar_estado", [idInforme, normalizado], 2);
  if (!fila?.id_informe) throw new ErrorDominio("El informe no existe.", 404);
  return { mensaje: "Estado del informe actualizado.", informe: fila };
}
