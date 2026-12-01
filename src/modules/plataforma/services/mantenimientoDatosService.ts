import { llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export interface ContextoMantenimientoDatos {
  idUsuario: number;
  nombres: string;
  ip: string;
}

export async function procesarMantenimientoDatos(body: any, contexto: ContextoMantenimientoDatos) {
  const { aniosAntiguedad = 5, accion = "SIMULAR" } = body;

  const fechaLimite = new Date();
  fechaLimite.setFullYear(fechaLimite.getFullYear() - aniosAntiguedad);

  // Conteo de tickets cerrados anteriores a la fecha limite
  const conteo = await llamarFuncionFila<{ total: number }>("fn_mantenimiento_candidatos", [fechaLimite.toISOString()]);

  const totalCandidatos = conteo?.total || 0;

  if (accion === "SIMULAR") {
    return {
      simulacion: true,
      aniosAntiguedad,
      fechaCorte: fechaLimite.toLocaleDateString(),
      totalTicketsCandidatos: totalCandidatos,
      estimadoKbLiberados: (totalCandidatos * 12.5).toFixed(1) + " KB",
      mensaje: `Se identificaron ${totalCandidatos} tickets cerrados con más de ${aniosAntiguedad} años de antigüedad elegibles para archivado o purga.`,
    };
  }

  if (accion === "PURGAR") {
    // Purgado / Archivado seguro: actualización inmutable
    // y lo registra en la auditoría, en una sola operación
    await llamarProcedimiento("sp_mantenimiento_archivar_tickets", [
      fechaLimite.toISOString(),
      contexto.idUsuario,
      `El usuario ${contexto.nombres} ejecutó una purga de datos archivando ${totalCandidatos} tickets anteriores al ${fechaLimite.toLocaleDateString()}`,
      JSON.stringify({ aniosAntiguedad, ticketsAfectados: totalCandidatos }),
      contexto.ip,
    ]);

    return {
      exito: true,
      ticketsPurgados: totalCandidatos,
      mensaje: `Se archivaron exitosamente ${totalCandidatos} tickets históricos del sistema.`,
    };
  }

  throw new ErrorDominio("Acción no reconocida.");
}
