import { llamarFuncion } from "@/shared/lib/db";

export async function listarTiposActivo() {
  return llamarFuncion("fn_tipo_activo_catalogo_listar");
}

