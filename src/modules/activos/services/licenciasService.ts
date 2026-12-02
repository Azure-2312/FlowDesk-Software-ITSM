import { llamarFuncion } from "@/shared/lib/db";

export async function listarLicencias() {
  return llamarFuncion("fn_licencia_software_listar_licencias");
}

