// ============================================================================
// CIERRE TÁCITO DE TICKETS RESUELTOS
// ============================================================================
// Un ticket Resuelto que el solicitante no confirma ni reabre dentro del plazo
// configurado (flujo_estados_acciones.horas_cierre_tacito, 48 h por defecto)
// pasa a Cerrado por aceptación tácita (RN-27).
//
// El despliegue no tiene tareas programadas, así que el cierre se ejecuta al
// consultar tickets (bandejas, ficha y paneles). Para no repetir la consulta en
// cada petición, cada instancia del servidor la ejecuta como mucho una vez por
// minuto. La rutina es idempotente: cerrar dos veces no cambia nada.
// ============================================================================

import { llamarProcedimiento } from "@/shared/lib/db";

const INTERVALO_MS = 60_000;
let ultimaEjecucion = 0;

export async function cerrarTicketsVencidos(): Promise<void> {
  const ahora = Date.now();
  if (ahora - ultimaEjecucion < INTERVALO_MS) return;
  ultimaEjecucion = ahora;
  try {
    await llamarProcedimiento("sp_ticket_cerrar_tacitos", [], 1);
  } catch (err) {
    // Un fallo aquí no debe impedir ver los tickets; se reintenta en la siguiente consulta.
    ultimaEjecucion = 0;
    console.error("No se pudo ejecutar el cierre tácito de tickets:", err);
  }
}
