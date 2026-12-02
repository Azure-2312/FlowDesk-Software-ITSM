import { llamarFuncionFila } from "@/shared/lib/db";
import { VALORES_FABRICA_PESTANAS } from "./formularioConfiguracionService";

export async function obtenerCuestionarioConfig() {
  const confRow = await llamarFuncionFila<any>("fn_version_vigente_contenido", ["gestion_de_cambios", "1.3.3.1", "cuestionario_riesgo"]);
  return (confRow?.instantanea && Object.keys(confRow.instantanea).length > 0)
    ? confRow.instantanea
    : VALORES_FABRICA_PESTANAS.cuestionario_riesgo;
}

