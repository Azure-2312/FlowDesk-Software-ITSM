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

export interface ActivoParaTicket {
  id_activo: number;
  codigo_patrimonial: string;
  tipo_activo: string;
  marca: string | null;
  modelo: string | null;
  ubicacion: string | null;
  es_propio: boolean;
  id_ci: number | null;
}

/**
 * Equipos que se pueden indicar como "Activo afectado" al registrar un ticket:
 * los que el solicitante tiene en custodia y los compartidos (impresoras, red).
 * Solo el personal de soporte que registra a nombre de otro puede consultar los
 * equipos de otro usuario; los demás ven siempre los suyos.
 */
export async function listarActivosParaTicket(sesion: any, idUsuarioPedido: number | null) {
  const idPerfil = sesion.perfilActivo?.id_perfil || 0;
  const puedeVerOtro = [1, 2, 4, 8].includes(idPerfil);
  const idUsuario = puedeVerOtro && idUsuarioPedido ? idUsuarioPedido : sesion.id_usuario;
  return llamarFuncion<ActivoParaTicket>("fn_ticket_activos_usuario", [idUsuario]);
}
