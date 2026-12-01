import { llamarFuncion, llamarFuncionFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { ACCIONES, perfilPuedeAccion } from "@/shared/lib/capacidades";

/**
 * Historial de un activo. El custodio de cada movimiento solo lo ven los
 * perfiles que pueden saber quién tiene cada equipo (ACCIONES.CUSTODIO_VER);
 * el Gestor de Área, solo de los activos cuyo custodio actual es de su área.
 */
export async function listarHistorialActivo(idActivo: number, idPerfil = 0, idUsuario = 0) {
  if (idPerfil === 5) {
    const delArea = await llamarFuncionFila<{ existe: boolean }>("fn_activo_existe_historial_activo", [idUsuario, idActivo]);
    if (!delArea?.existe) throw new ErrorDominio("Activo no encontrado.", 404);
  }
  const filas = await llamarFuncion<any>("fn_activo_historial_listar", [idActivo]);
  if (!perfilPuedeAccion(idPerfil, ACCIONES.CUSTODIO_VER)) {
    filas.forEach((f) => {
      f.custodio_anterior = null;
      f.custodio_anterior_nombre = null;
      f.custodio_nuevo = null;
      f.custodio_nuevo_nombre = null;
    });
  }
  return filas;
}
