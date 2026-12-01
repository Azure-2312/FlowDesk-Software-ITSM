import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

/**
 * Auditoría de exactitud de la CMDB (solo lectura): controles de consistencia
 * entre activos (ITAM), elementos de configuración (CI) y sus relaciones.
 * Lógica de dominio movida desde src/modules/perfiles/auditor para que el rol
 * solo conserve su UI.
 */

type Conteo = { total: number };

const total = (fila: Conteo | null) => fila?.total ?? 0;

export async function obtenerResultadosCmdb() {
  const [sinCi, ciSinActivo, ciSinRelacion, ciCriticosSinRelacion, activosSinCustodio, ciSinSoporte, seriesDuplicadas] = (
    await Promise.all([
      llamarFuncionFila<Conteo>("fn_activo_contar_sin_ci"),
      llamarFuncionFila<Conteo>("fn_elemento_configuracion_contar_sin_activo"),
      llamarFuncionFila<Conteo>("fn_elemento_configuracion_contar_sin_relaciones"),
      llamarFuncionFila<Conteo>("fn_elemento_configuracion_contar_criticos_sin_relaciones"),
      llamarFuncionFila<Conteo>("fn_activo_contar_sin_custodio"),
      llamarFuncionFila<Conteo>("fn_elemento_configuracion_contar_sin_soporte"),
      llamarFuncionFila<Conteo>("fn_cmdb_contar"),
    ])
  ).map(total);

  const muestraSinCi = await llamarFuncion("fn_activo_listar_resultados_cmdb");
  const muestraCiHuerfano = await llamarFuncion("fn_elemento_configuracion_muestra_sin_activo");
  const muestraCiSinRelacion = await llamarFuncion("fn_elemento_configuracion_muestra_sin_relaciones");

  return {
    controles: [
      { codigo: "CMDB-01", nombre: "Activos sin CI asociado", severidad: "MEDIA", total: sinCi, muestra: muestraSinCi },
      { codigo: "CMDB-02", nombre: "CI sin activo de origen", severidad: "BAJA", total: ciSinActivo, muestra: muestraCiHuerfano },
      { codigo: "CMDB-03", nombre: "CI sin relaciones", severidad: "MEDIA", total: ciSinRelacion, muestra: muestraCiSinRelacion },
      { codigo: "CMDB-04", nombre: "CI crítico sin relaciones", severidad: "ALTA", total: ciCriticosSinRelacion, muestra: [] },
      { codigo: "CMDB-05", nombre: "Activo en operación sin custodio", severidad: "MEDIA", total: activosSinCustodio, muestra: [] },
      { codigo: "CMDB-06", nombre: "CI sin departamento de soporte", severidad: "BAJA", total: ciSinSoporte, muestra: [] },
      { codigo: "CMDB-07", nombre: "Números de serie duplicados", severidad: "ALTA", total: seriesDuplicadas, muestra: [] },
    ],
  };
}
