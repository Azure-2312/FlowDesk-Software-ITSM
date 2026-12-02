import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";

export async function listarCamposPersonalizadosCambio() {
  const campos = await llamarFuncion<any>("fn_campo_personalizado_listar_campos_personalizados_cambio");

  const limiteRow = await llamarFuncionFila<{ valor: string }>("fn_configuracion_limite_campos");
  const limite = limiteRow ? parseInt(limiteRow.valor, 10) : 30;

  return {
    ok: true,
    campos,
    total: campos.length,
    limite,
  };
}
