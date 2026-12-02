import { Ticket, ComentarioTicket, CatalogosTickets, SesionUsuario, ActualizarTicketPayload } from "@/types";  // Alias de retrocompatibilidad

export interface PropsVistaPresentadorTicket {
  ticket: Ticket;
  comentarios: ComentarioTicket[];
  catalogos: CatalogosTickets | null;
  sesion: SesionUsuario;
  onEjecutarAccion: (payload: Partial<ActualizarTicketPayload> & Record<string, any>) => Promise<void>;
  onEnviarComentario: (comentario: string, esInterno: boolean) => Promise<void>;
  onElevarAProblema?: () => Promise<void>;
  ejecutandoAccion: boolean;
  enviandoComentario: boolean;
  elevandoProblema?: boolean;
  onCerrarModal: () => void;
  onActualizado: () => void;
}
