import { llamarFuncionFila } from "@/shared/lib/db";

const CONFIGURACION_RFC_DEFECTO = {
  perfiles_solicitantes: [2, 8],
  tipos_rfc: ["ESTANDAR", "NORMAL", "EMERGENCIA"],
  exige_ci: false,
  exige_plan_pruebas: false,
  permite_emergencia: true,
  campos_personalizados: [],
  exige_reversion: true,
  duracion_maxima_horas: 24,
};

export async function obtenerConfiguracionRfc() {
  const row = await llamarFuncionFila("fn_configuracion_rfc_obtener_cambio_crear");
  return row || CONFIGURACION_RFC_DEFECTO;
}

