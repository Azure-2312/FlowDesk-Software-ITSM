import { llamarFuncionFila, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function resolverAprobacionNegocio(
  idUsuario: number,
  idCambio: number,
  idDepartamentoEmpresa: number,
  decision: string,
  comentario?: string
) {
  const normalizada = String(decision || "").toUpperCase();
  if (!["APROBADO", "RECHAZADO", "OBSERVADO"].includes(normalizada)) {
    throw new ErrorDominio("La decisión debe ser APROBADO, RECHAZADO u OBSERVADO.");
  }
  if (!comentario || String(comentario).trim().length < 3) {
    throw new ErrorDominio("El comentario de la decisión es obligatorio.");
  }

  const alcance = await llamarFuncionFila<{ existe: boolean }>("fn_cambio_existe_aprobacion_negocio_resolver", [idCambio, idDepartamentoEmpresa]);
  if (!alcance?.existe) throw new ErrorDominio("El cambio no afecta a tu área.", 404);

  const aprobacion = await llamarProcedimientoFila<any>("sp_cambio_aprobacion_crear_aprobacion_negocio_resolver", [idCambio, idUsuario, normalizada, String(comentario).trim()], 4);

  // El V°B° del área queda como opinión para el CAB: no cambia el estado de la
  // RFC ni cuenta para el quórum (ver votacionCabService).
  return { mensaje: "V°B° del área registrado. La decisión final es del CAB.", aprobacion };
}
