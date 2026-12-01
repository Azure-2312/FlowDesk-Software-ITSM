import { llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function registrarVotoCab(idUsuario: number, idCambio: number, decision: unknown, comentario: unknown) {
  let normalizada = String(decision || "").toUpperCase();
  let texto = typeof comentario === "string" ? comentario.trim() : "";
  if (normalizada === "APROBADO_CON_CONDICIONES") {
    normalizada = "APROBADO";
    texto = `Condiciones: ${texto}`;
  }
  if (!["APROBADO", "RECHAZADO", "OBSERVADO"].includes(normalizada)) {
    throw new ErrorDominio("La decisión debe ser APROBADO, RECHAZADO, OBSERVADO o APROBADO_CON_CONDICIONES.");
  }
  if (texto.length < 3) throw new ErrorDominio("El sustento del voto es obligatorio.");

  const cambio = await llamarFuncionFila<{ id_estado: number; id_usuario_solicitante: number; id_usuario_responsable: number | null }>("fn_cambio_obtener_voto_cab_registrar", [idCambio]);
  if (!cambio) throw new ErrorDominio("El cambio no existe.", 404);
  if (cambio.id_estado !== 2) throw new ErrorDominio("La RFC no está en evaluación CAB.", 409);
  if (cambio.id_usuario_solicitante === idUsuario || cambio.id_usuario_responsable === idUsuario) {
    throw new ErrorDominio("Segregación de funciones: el solicitante o el responsable de la RFC no puede votarla.", 403);
  }

  const previo = await llamarFuncionFila<{ id_cambio_aprobacion: number }>("fn_cambio_aprobacion_obtener_voto_cab_registrar", [idCambio, idUsuario]);
  if (previo) throw new ErrorDominio("Ya registraste tu voto para esta RFC.", 409);

  const miembros = await llamarFuncionFila<{ total: number }>("fn_usuario_perfiles_contar");
  const total = Number(miembros?.total || 0);
  if (total === 0) throw new ErrorDominio("No hay Aprobadores CAB activos.", 409);

  const voto = await llamarProcedimientoFila<any>("sp_cambio_aprobacion_crear_voto_cab_registrar", [idCambio, idUsuario, normalizada, texto], 3);

  const conteo = await llamarFuncionFila<{ aprobados: number; rechazados: number }>("fn_cambio_aprobacion_conteo_cab", [idCambio]);
  const quorum = Math.floor(total / 2) + 1;
  let nuevoEstado = 2;
  if ((conteo?.aprobados ?? 0) >= quorum) nuevoEstado = 3;
  else if ((conteo?.rechazados ?? 0) >= quorum) nuevoEstado = 8;

  if (nuevoEstado !== 2) {
    await llamarProcedimiento("sp_cambio_actualizar_voto_cab_registrar", [nuevoEstado, idUsuario, idCambio]);
  }

  return {
    mensaje:
      nuevoEstado === 3
        ? "Voto registrado: se alcanzó el quórum y la RFC quedó aprobada."
        : nuevoEstado === 8
          ? "Voto registrado: se alcanzó el quórum y la RFC quedó rechazada."
          : `Voto registrado. Faltan votos para el quórum (${quorum} de ${total}).`,
    nuevo_estado: nuevoEstado,
    aprobacion: voto,
  };
}
