import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function obtenerTopologia(idCi: number, profundidad = 2) {
  const ci = await llamarFuncionFila("fn_elemento_configuracion_obtener_topologia", [idCi]);
  if (!ci) throw new ErrorDominio("Elemento de configuración no encontrado.", 404);

  const nodos = await llamarFuncion("fn_cmdb_listar_topologia", [idCi, profundidad]);

  const aristas = await llamarFuncion("fn_ci_relacion_listar_topologia", [idCi, profundidad]);

  return { ci, nodos, aristas, profundidad };
}

export async function analizarImpacto(idCi: number) {
  const ci = await llamarFuncionFila("fn_elemento_configuracion_obtener_topologia", [idCi]);
  if (!ci) throw new ErrorDominio("Elemento de configuración no encontrado.", 404);

  // CIs que dependen (transitivamente) de este: si cae el CI, caen ellos.
  const afectados = await llamarFuncion("fn_cmdb_afectados", [idCi]);

  // CIs de los que este depende (transitivamente): su falla tambien arrastra.
  const origenes = await llamarFuncion("fn_cmdb_origenes", [idCi]);

  const idsAfectados = [idCi, ...afectados.map((a: any) => a.id_ci)];

  const tickets = await llamarFuncion("fn_ticket_listar_impacto_analizar", [idsAfectados]);

  const cambios = await llamarFuncion("fn_cambio_listar_impacto_analizar", [idsAfectados]);

  const problemas = await llamarFuncion("fn_problema_listar_impacto_analizar", [idsAfectados]);

  return { ci, afectados, origenes, tickets, cambios, problemas };
}

export async function obtenerReconciliacion() {
  const activosSinCi = await llamarFuncion("fn_activo_listar_reconciliacion");

  const ciSinActivo = await llamarFuncion("fn_elemento_configuracion_sin_activo");

  const ciSinRelaciones = await llamarFuncion("fn_elemento_configuracion_sin_relaciones");

  const ciSinSoporte = await llamarFuncion("fn_elemento_configuracion_sin_soporte");

  const totales = await llamarFuncionFila("fn_cmdb_obtener");

  const resumen = {
    totalCi: (totales as any)?.total_ci ?? 0,
    totalActivos: (totales as any)?.total_activos ?? 0,
    totalRelaciones: (totales as any)?.total_relaciones ?? 0,
    activosSinCi: activosSinCi.length,
    ciSinActivo: ciSinActivo.length,
    ciSinRelaciones: ciSinRelaciones.length,
    ciSinSoporte: ciSinSoporte.length,
  };

  return { resumen, activosSinCi, ciSinActivo, ciSinRelaciones, ciSinSoporte };
}

export async function obtenerHistorialCi(idCi: number) {
  const ci = await llamarFuncionFila("fn_elemento_configuracion_obtener_topologia", [idCi]);
  if (!ci) throw new ErrorDominio("Elemento de configuración no encontrado.", 404);

  const actualizaciones = await llamarFuncion("fn_cmdb_actualizacion_listar_historial_ci", [idCi]);

  const lineasBase = await llamarFuncion("fn_cmdb_linea_base_listar_historial_ci", [idCi]);

  const inexactitudes = await llamarFuncion("fn_cmdb_inexactitud_listar_historial_ci", [idCi]);

  return { ci, actualizaciones, lineasBase, inexactitudes };
}
