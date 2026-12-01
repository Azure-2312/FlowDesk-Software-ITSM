import { llamarFuncion } from "@/shared/lib/db";
import {
  TipoTicket,
  ImpactoTicket,
  UrgenciaTicket,
  PrioridadTicket,
  EstadoTicket,
  MotivoEsperaTicket,
  CategoriaTicket,
} from "@/types";

export async function listarCatalogosTickets(sesion: any) {
  const [
    tipos,
    impactos,
    urgencias,
    prioridades,
    estados,
    motivosEspera,
    categorias,
    tecnicos,
    servicios,
    departamentos,
    cis,
  ] = await Promise.all([
    llamarFuncion<TipoTicket>("fn_ticket_catalogo_tipos"),
    llamarFuncion<ImpactoTicket>("fn_ticket_catalogo_impactos"),
    llamarFuncion<UrgenciaTicket>("fn_ticket_catalogo_urgencias"),
    llamarFuncion<PrioridadTicket>("fn_ticket_catalogo_prioridades"),
    llamarFuncion<EstadoTicket>("fn_ticket_catalogo_estados"),
    llamarFuncion<MotivoEsperaTicket>("fn_ticket_catalogo_motivos_espera"),
    llamarFuncion<CategoriaTicket>("fn_ticket_catalogo_categorias"),
    sesion.perfilActivo?.id_perfil === 4 ? llamarFuncion<{
      id_usuario: number;
      nombre: string;
      correo: string;
      id_departamento?: number;
      departamento_nombre?: string;
      nivel_soporte?: number;
      estado_operativo?: string;
      capacidad_maxima_tickets?: number;
      tickets_activos?: number;
    }>(
      "fn_ticket_catalogo_tecnicos", [sesion.id_usuario]) : Promise.resolve([]),
    llamarFuncion<any>("fn_ticket_catalogo_servicios"),
    sesion.perfilActivo?.id_perfil === 4
      ? llamarFuncion<any>("fn_ticket_catalogo_departamentos", [sesion.id_usuario])
      : Promise.resolve([]),
    llamarFuncion<{
      id_ci: number;
      codigo_ci: string;
      nombre: string;
      tipo_ci: string;
    }>("fn_ticket_catalogo_ci"),
  ]);

  // Misma matriz Impacto × Urgencia que usa el servidor al crear el ticket
  const matrizPrioridad = await llamarFuncion<{ nivel_impacto: number; nivel_urgencia: number; codigo: string }>(
    "fn_ticket_matriz_prioridad"
  );

  return {
    matrizPrioridad,
    tipos,
    impactos,
    urgencias,
    prioridades,
    estados,
    motivosEspera,
    categorias,
    tecnicos,
    servicios,
    departamentos,
    cis,
  };
}
