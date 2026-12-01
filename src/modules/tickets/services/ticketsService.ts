// ============================================================================
// SERVICIO DE TICKETS: REGLAS DE NEGOCIO Y OPERACIÓN ITIL v4
// ============================================================================
// Lógica de negocio para incidentes y solicitudes: cálculo de matriz de
// prioridad ITIL, gestión de transacciones ACID, control de SLA y balance WIP.
// ============================================================================

import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { Ticket, CrearTicketPayload } from "@/types";
import { calcularFechaLimiteHorasHabiles, calcularFechaLimiteHorasHabilesAsync } from "@/shared/lib/sla";
import { validarTexto, validarArchivoAdjunto } from "@/shared/lib/validaciones";
import { validarCargaTecnico } from "./tecnicoCargaService";
import { ErrorDominio } from "@/shared/lib/errores";
import { calcularSla } from "@/shared/lib/reglas-ticket";

// ----------------------------------------------------------------------------
// 1. MATRIZ DE PRIORIDAD ITIL: Cálculo bidimensional de Impacto × Urgencia O(1)
// ----------------------------------------------------------------------------
// Tabla constante indexada por coordenadas "impacto-urgencia"
const MATRIZ_PRIORIDAD_ITIL: Record<string, string> = {
  "3-3": "P1", // Crítica
  "3-2": "P2", // Alta
  "3-1": "P3", // Media
  "2-3": "P2", // Alta
  "2-2": "P3", // Media
  "2-1": "P4", // Baja
  "1-3": "P3", // Media
  "1-2": "P4", // Baja
  "1-1": "P4", // Baja
};

export function calcularPrioridadITIL(nivelImpacto: number, nivelUrgencia: number): string {
  return MATRIZ_PRIORIDAD_ITIL[`${nivelImpacto}-${nivelUrgencia}`] || "P4";
}

/**
 * Prioridad según la matriz institucional configurada por el administrador
 * (Servicios → Configuración SLA → Matriz). La constante solo se usa si la
 * celda no está configurada.
 */
export async function resolverCodigoPrioridad(nivelImpacto: number, nivelUrgencia: number): Promise<string> {
  const celda = await llamarFuncionFila<{ codigo: string }>("fn_ticket_prioridad_por_matriz", [nivelImpacto, nivelUrgencia]);
  return celda?.codigo || calcularPrioridadITIL(nivelImpacto, nivelUrgencia);
}

export interface ContextoTickets {
  idUsuario: number;
  idPerfil: number;
}

export interface FiltrosTickets {
  vista: string;
  idTipo?: string | null;
  idPrioridad?: string | null;
  idEstado?: string | null;
  idDepartamento?: string | null;
  idServicio?: string | null;
  estadoAprobacion?: string | null;
  buscar?: string | null;
  soloAsignadosAMi?: string | null;
  slaVencido?: string | null;
  solicitante?: string | null;
  tecnico?: string | null;
}

// ----------------------------------------------------------------------------
// 2. CONSULTAS DE BANDEJAS: Listado de tickets filtrado por perfil y estado
// ----------------------------------------------------------------------------
export async function listarTickets(contexto: ContextoTickets, filtros: FiltrosTickets) {
  const { idUsuario, idPerfil } = contexto;
  const {
    vista,
    idTipo,
    idPrioridad,
    idEstado,
    idDepartamento,
    idServicio,
    estadoAprobacion,
    buscar,
    soloAsignadosAMi,
    slaVencido,
    solicitante,
    tecnico,
  } = filtros;

  const entero = (v?: string | null) => (v ? parseInt(v, 10) : null);
  const contiene = (v?: string | null) => (v && v.trim() ? `%${v.trim()}%` : null);

  // El alcance por perfil, la vista y los filtros se aplican en fn_ticket_listar.
  const tickets = await llamarFuncion<Ticket>("fn_ticket_listar", [
    idUsuario,
    idPerfil,
    vista,
    entero(idTipo),
    entero(idPrioridad),
    entero(idEstado),
    entero(idDepartamento),
    entero(idServicio),
    estadoAprobacion || null,
    slaVencido === "1" ? true : slaVencido === "0" ? false : null,
    contiene(solicitante),
    contiene(tecnico),
    soloAsignadosAMi === "1",
    contiene(buscar),
  ]);

  // Calcular estado dinámico de SLA en minutos
  const ahora = Date.now();
  // Regla común de SLA (shared/lib/reglas-ticket): pausa, resueltos y aprobación
  const ticketsConSLA = tickets.map((t: any) => ({ ...t, ...calcularSla(t, ahora) }));

  return { tickets: ticketsConSLA, id_usuario_actual: idUsuario };
}

// ----------------------------------------------------------------------------
// 3. REGISTRO DE TICKETS: Transacción ACID, numeración correlativa y cálculo SLA
// ----------------------------------------------------------------------------
export async function crearTicket(sesion: any, body: CrearTicketPayload) {
  const {
    titulo,
    descripcion,
    id_tipo_ticket,
    id_categoria,
    id_servicio,
    id_departamento,
    canal_comunicacion,
    id_impacto,
    id_urgencia,
    campos_adicionales,
    archivos,
  } = body;

  const esSolicitud = Number(id_tipo_ticket) === 2;

  const vTit = validarTexto(titulo, 5, 150, "El título del ticket", true);
  if (!vTit.valido) throw new ErrorDominio(vTit.mensaje!);

  const vDesc = validarTexto(descripcion, 15, 5000, "La descripción del ticket", true);
  if (!vDesc.valido) throw new ErrorDominio(vDesc.mensaje!);

  if (!id_tipo_ticket || !id_categoria || !id_impacto || !id_urgencia) {
    throw new ErrorDominio("Todos los campos de clasificación son obligatorios según ITIL 4");
  }

  if (Array.isArray(archivos)) {
    for (const a of archivos) {
      const vArch = validarArchivoAdjunto(a.nombre || "", a.tamano || 0, 5, a.base64);
      if (!vArch.valido) throw new ErrorDominio(vArch.mensaje!);
    }
  }

  // 1. Obtener niveles de impacto y urgencia, prefijo del tipo y tipo de la categoría
  const clasificacion = await llamarFuncionFila<{
    nivel_impacto: number | null;
    nivel_urgencia: number | null;
    prefijo_codigo: string | null;
    id_tipo_categoria: number | null;
  }>("fn_ticket_clasificacion", [id_impacto, id_urgencia, id_tipo_ticket, id_categoria]);

  if (clasificacion?.nivel_impacto == null || clasificacion.nivel_urgencia == null || clasificacion.prefijo_codigo == null) {
    throw new ErrorDominio("Catálogo de clasificación inválido");
  }
  if (clasificacion.id_tipo_categoria !== Number(id_tipo_ticket)) {
    throw new ErrorDominio("La categoría no corresponde al tipo de ticket seleccionado.");
  }

  // 2. Calcular código de prioridad según matriz Impacto x Urgencia
  const codigoPrioridad = await resolverCodigoPrioridad(clasificacion.nivel_impacto, clasificacion.nivel_urgencia);

  // 3. Obtener id_prioridad y horas base de SLA
  const prioridad = await llamarFuncionFila<{ id_prioridad: number; tiempo_resolucion_horas: number; tiempo_primera_respuesta_hrs: number }>(
    "fn_ticket_prioridad_por_codigo",
    [codigoPrioridad]
  );

  if (!prioridad) {
    throw new ErrorDominio("Prioridad no configurada", 500);
  }

  // 4. Analizar servicio corporativo si fue especificado
  let estadoAprobacion = "NO_APLICA";
  let idPasoInicial: number | null = null;
  let horasResolucion = prioridad.tiempo_resolucion_horas;
  let horasRespuesta = prioridad.tiempo_primera_respuesta_hrs;
  let servicioElegido: any = null;

  if (id_servicio) {
    const servicio = await llamarFuncionFila<any>("fn_ticket_servicio_activo", [id_servicio]);

    if (servicio) {
      servicioElegido = servicio;
      if (servicio.id_tipo_ticket !== Number(id_tipo_ticket) || servicio.id_categoria !== Number(id_categoria)) {
        throw new ErrorDominio("El servicio no corresponde al tipo y categoría seleccionados.");
      }
      if (esSolicitud && servicio.requiere_aprobacion) {
        estadoAprobacion = "PENDIENTE_APROBACION";
      }
      if (servicio.sla_horas_resolucion && servicio.sla_horas_resolucion > 0) {
        // El SLA del servicio corporativo rige el compromiso oficial
        horasResolucion = servicio.sla_horas_resolucion;
      }
      if (servicio.sla_horas_respuesta && servicio.sla_horas_respuesta > 0) horasRespuesta = servicio.sla_horas_respuesta;

      // El workflow por servicio solo aplica a solicitudes.
      if (esSolicitud) {
        const primerPaso = await llamarFuncionFila<{ id_paso: number }>("fn_ticket_servicio_primer_paso", [id_servicio]);
        if (primerPaso) {
          idPasoInicial = primerPaso.id_paso;
        }
      }
    }
    if (!servicio) {
      throw new ErrorDominio("El servicio seleccionado no está disponible.");
    }
  }

  // 5. Determinar grupo resolutor. Solicitantes y gestores de área no
  // eligen el destino técnico: el registro entra por Mesa de Ayuda (N1).
  // Un Supervisor solo puede escoger un grupo que tenga asignado.
  let idDeptoFinal = 1;
  if (servicioElegido?.id_departamento_resolutor) idDeptoFinal = Number(servicioElegido.id_departamento_resolutor);
  const esquema = Array.isArray(servicioElegido?.esquema_formulario) ? servicioElegido.esquema_formulario : [];
  const campos = campos_adicionales && typeof campos_adicionales === "object" ? campos_adicionales as Record<string, unknown> : {};
  for (const campo of esquema) {
    const valor = campos[campo.clave];
    if (campo.obligatorio && (valor === undefined || valor === null || String(valor).trim() === "")) {
      throw new ErrorDominio(`Completa el campo obligatorio: ${campo.etiqueta}.`);
    }
    if (valor !== undefined && campo.tipo === "lista" && !(campo.opciones || []).includes(String(valor))) {
      throw new ErrorDominio(`El valor elegido para ${campo.etiqueta} no es válido.`);
    }
  }
  if (sesion.perfilActivo?.id_perfil === 4 && id_departamento) {
    const grupoSupervisado = await llamarFuncionFila<{ existe: boolean }>(
      "fn_supervisor_tiene_departamento",
      [id_departamento, sesion.id_usuario]
    );
    if (!grupoSupervisado?.existe) {
      throw new ErrorDominio("Solo puedes enrutar a grupos de TI que supervisas.", 403);
    }
    idDeptoFinal = Number(id_departamento);
  }

  // 6. Determinar solicitante real si se registra a nombre de otro por personal autorizado
  const idPerfilActual = sesion.perfilActivo?.id_perfil || 0;
  const esPersonalSoporte = [1, 2, 4, 8].includes(idPerfilActual);
  const idSolicitante = (body.id_usuario_solicitante && esPersonalSoporte)
    ? Number(body.id_usuario_solicitante)
    : sesion.id_usuario;

  const idAsignadoInicial = (body.autoasignar_tecnico && [1, 2, 4].includes(idPerfilActual))
    ? sesion.id_usuario
    : null;
  if (idAsignadoInicial) {
    await validarCargaTecnico(idAsignadoInicial);
  }
  const idCi = body.id_ci ? Number(body.id_ci) : null;

  // 7. Invocación al Stored Procedure: sp_crear_ticket (PostgreSQL PL/pgSQL)
  // Genera correlativo atómico, calcula prioridad ITIL, resuelve SLA,
  // inserta ticket, subtipo (trg_ticket_subtipo) y bitácora inicial en una sola llamada ACID.
  const spResultado = await llamarProcedimiento<{ id_ticket: number }>(
    "sp_crear_ticket",
    [
      titulo.trim(),
      descripcion.trim(),
      Number(id_tipo_ticket),
      Number(id_categoria),
      id_servicio ? Number(id_servicio) : null,
      Number(id_impacto),
      Number(id_urgencia),
      canal_comunicacion || "PORTAL_WEB",
      idSolicitante,
      idAsignadoInicial,
      idDeptoFinal,
      idCi,
      JSON.stringify(campos_adicionales || {}),
      sesion.id_usuario,
    ],
    7
  );

  if (!spResultado?.id_ticket) {
    throw new ErrorDominio("Error en la ejecución del procedimiento almacenado de creación de tickets", 500);
  }

  const idTicket = spResultado.id_ticket;
  const nuevoTicket = await llamarFuncionFila<Ticket>("fn_ticket_obtener", [idTicket, false]);

  // 8.1. Guardar archivos adjuntos de evidencias técnicas en adjunto_ticket
  if (nuevoTicket && archivos && Array.isArray(archivos) && archivos.length > 0) {
    for (const arch of archivos) {
      if (arch.nombre && arch.base64) {
        await llamarProcedimiento(
          "sp_ticket_adjuntar_archivo",
          [
            nuevoTicket.id_ticket,
            arch.nombre.slice(0, 255),
            arch.tipo ? arch.tipo.slice(0, 100) : "application/octet-stream",
            arch.tamano || 0,
            arch.base64,
            sesion.id_usuario,
          ]
        );
      }
    }
  }

  return { ticket: nuevoTicket };
}
