import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import {
  ESTADOS_INCIDENTE_MAYOR,
  SEVERIDADES_INCIDENTE_MAYOR,
  TRANSICIONES_INCIDENTE_MAYOR,
  type EstadoIncidenteMayor,
} from "@/shared/lib/incidente-mayor";

/**
 * Incidentes mayores: único servicio para la bandeja, la declaración y la sala
 * de crisis (módulo `incidentes`). Un incidente mayor puede vincular el ticket
 * de incidente que lo originó y el problema que investiga su causa.
 */

export interface Comunicado {
  texto: string;
  fecha: string | null;
  usuario: string | null;
}

interface SesionMayor {
  id_usuario: number;
}

/** Los comunicados antiguos se guardaron como texto plano: se presentan con el mismo formato. */
function normalizarComunicados(valor: unknown, fechaPorDefecto: string | null): Comunicado[] {
  if (!Array.isArray(valor)) return [];
  return valor
    .map((c: any) =>
      typeof c === "string"
        ? { texto: c, fecha: fechaPorDefecto, usuario: null }
        : {
            texto: String(c?.texto ?? ""),
            fecha: c?.fecha ?? fechaPorDefecto,
            usuario: typeof c?.usuario === "string" ? c.usuario : null,
          }
    )
    .filter((c) => c.texto.trim().length > 0);
}

export async function listarIncidentesMayores() {
  const filas = await llamarFuncion<any>("fn_incidente_mayor_listar");

  // Tickets vinculados: el de origen y los incidentes asociados al problema.
  const idsProblema = filas.map((f) => f.id_problema).filter((x): x is number => typeof x === "number");
  const porProblema: Record<number, any[]> = {};
  if (idsProblema.length > 0) {
    const vinculados = await llamarFuncion<any>("fn_problema_incidentes", [idsProblema]);
    for (const v of vinculados) (porProblema[v.id_problema] ??= []).push(v);
  }

  return filas.map((f) => {
    const tickets: any[] = [];
    if (f.id_ticket) tickets.push({ id_ticket: f.id_ticket, codigo_ticket: f.codigo_ticket, titulo: f.ticket_titulo, origen: true });
    for (const t of f.id_problema ? porProblema[f.id_problema] ?? [] : []) {
      if (t.id_ticket !== f.id_ticket) tickets.push({ ...t, origen: false });
    }
    return { ...f, comunicados: normalizarComunicados(f.comunicados, f.fecha_declaracion), tickets };
  });
}

export async function listarInvolucradosDisponibles() {
  const usuarios = await llamarFuncion<{
    id_usuario: number;
    nombre: string;
    correo: string;
    id_perfil: number;
    perfil_nombre: string;
    departamento_nombre: string | null;
  }>("fn_incidente_mayor_involucrados");

  const tecnicos: any[] = [];
  const gestoresArea: any[] = [];
  const gestoresModulo: any[] = [];
  const otros: any[] = [];
  const vistos = new Set<number>();

  for (const u of usuarios) {
    if (vistos.has(u.id_usuario)) continue;
    vistos.add(u.id_usuario);

    const item = {
      id_usuario: u.id_usuario,
      nombre: u.nombre,
      correo: u.correo,
      cargo: u.perfil_nombre,
      departamento: u.departamento_nombre || "General",
    };

    if (u.id_perfil === 2) {
      tecnicos.push({ ...item, tipo: "tecnico" });
    } else if (u.id_perfil === 5) {
      gestoresArea.push({ ...item, tipo: "gestor_area" });
    } else if ([8, 9, 10].includes(u.id_perfil)) {
      gestoresModulo.push({ ...item, tipo: "gestor_modulo" });
    } else {
      otros.push({ ...item, tipo: "otro" });
    }
  }

  return { tecnicos, gestoresArea, gestoresModulo, otros };
}

/** Incidentes en atención y problemas abiertos que se pueden vincular al declarar. */
export async function listarVinculosDisponibles() {
  const [incidentes, problemas] = await Promise.all([
    llamarFuncion<any>("fn_incidente_mayor_incidentes"),
    llamarFuncion<any>("fn_problema_abiertos"),
  ]);
  return { incidentes, problemas };
}

async function validarTicketOrigen(idTicket: number) {
  const ticket = await llamarFuncionFila<{ id_departamento: number | null; es_incidente: boolean; en_atencion: boolean }>(
    "fn_incidente_mayor_ticket_origen",
    [idTicket]
  );
  if (!ticket) throw new ErrorDominio("El ticket de origen no existe.", 404);
  if (!ticket.es_incidente) throw new ErrorDominio("El ticket de origen debe ser un incidente.");
  if (!ticket.en_atencion) throw new ErrorDominio("El incidente de origen ya está resuelto, cerrado o cancelado.");
  return ticket;
}

async function validarProblema(idProblema: number) {
  const problema = await llamarFuncionFila<{ id_problema: number }>("fn_problema_activo", [idProblema]);
  if (!problema) throw new ErrorDominio("El problema vinculado no existe.", 404);
}

function idOpcional(valor: unknown, campo: string): number | null {
  if (valor === undefined || valor === null || valor === "") return null;
  const n = Number(valor);
  if (!Number.isInteger(n) || n <= 0) throw new ErrorDominio(`El ${campo} no es válido.`);
  return n;
}

async function nombreUsuario(idUsuario: number): Promise<string | null> {
  const fila = await llamarFuncionFila<{ nombre: string }>("fn_usuario_nombre", [idUsuario]);
  return fila?.nombre || null;
}

export async function declararIncidenteMayor(sesion: SesionMayor, body: any) {
  const titulo = String(body?.titulo || "").trim();
  if (titulo.length < 5) throw new ErrorDominio("El título del incidente mayor debe tener al menos 5 caracteres.");
  const severidad = String(body?.severidad || "P1").toUpperCase();
  if (!(SEVERIDADES_INCIDENTE_MAYOR as readonly string[]).includes(severidad)) {
    throw new ErrorDominio("La severidad debe ser P1 o P2.");
  }

  const idTicket = idOpcional(body?.id_ticket, "ticket de origen");
  const idProblema = idOpcional(body?.id_problema, "problema vinculado");
  let idDepartamento = idOpcional(body?.id_departamento, "grupo resolutor");

  if (idTicket) {
    const ticket = await validarTicketOrigen(idTicket);
    idDepartamento = idDepartamento ?? ticket.id_departamento;
    const yaDeclarado = await llamarFuncionFila<{ codigo: string }>("fn_incidente_mayor_de_ticket", [idTicket]);
    if (yaDeclarado) {
      throw new ErrorDominio(`Este incidente ya forma parte del incidente mayor ${yaDeclarado.codigo}.`, 409);
    }
  }
  if (idProblema) await validarProblema(idProblema);

  const involucrados = JSON.stringify(Array.isArray(body?.involucrados) ? body.involucrados : []);
  const descripcion = body?.descripcion ? String(body.descripcion).trim() : null;
  const salaVirtual = body?.sala_virtual ? String(body.sala_virtual).trim() : null;

  const fila = await llamarProcedimiento<any>(
    "sp_incidente_mayor_declarar",
    [titulo, descripcion, severidad, idTicket, idProblema, idDepartamento, salaVirtual, involucrados, sesion.id_usuario],
    6
  );

  return { mensaje: "Incidente mayor declarado exitosamente.", incidente: fila };
}

export async function actualizarIncidenteMayor(sesion: SesionMayor, idIncidente: number, body: any) {
  const actual = await llamarFuncionFila<{ estado: EstadoIncidenteMayor; codigo: string }>("fn_incidente_mayor_fila", [idIncidente]);
  if (!actual) throw new ErrorDominio("El incidente mayor no existe.", 404);
  if (actual.estado === "CERRADO") {
    throw new ErrorDominio(`El incidente mayor ${actual.codigo} ya está cerrado y no se puede modificar.`, 409);
  }

  let estado: EstadoIncidenteMayor | null = null;
  if (body?.estado !== undefined && body?.estado !== null && body?.estado !== "") {
    const destino = String(body.estado).toUpperCase() as EstadoIncidenteMayor;
    if (!(ESTADOS_INCIDENTE_MAYOR as readonly string[]).includes(destino)) {
      throw new ErrorDominio("Estado de incidente mayor no válido.");
    }
    if (destino !== actual.estado) {
      if (!TRANSICIONES_INCIDENTE_MAYOR[actual.estado].includes(destino)) {
        throw new ErrorDominio(`No se puede pasar de ${actual.estado} a ${destino}.`, 409);
      }
      estado = destino;
    }
  }

  const texto = body?.comunicado ? String(body.comunicado).trim() : "";
  if (texto.length > 2000) throw new ErrorDominio("El comunicado no puede superar los 2000 caracteres.");
  const comunicado = texto
    ? JSON.stringify([{ texto, fecha: new Date().toISOString(), usuario: await nombreUsuario(sesion.id_usuario) }])
    : null;

  let idProblema: number | null = null;
  if (body?.id_problema !== undefined) {
    idProblema = idOpcional(body.id_problema, "problema vinculado");
    if (idProblema) await validarProblema(idProblema);
  }

  const involucrados = Array.isArray(body?.involucrados) ? JSON.stringify(body.involucrados) : null;

  const fila = await llamarProcedimiento<any>(
    "sp_incidente_mayor_actualizar",
    [
      idIncidente,
      estado,
      body?.descripcion ? String(body.descripcion).trim() : null,
      body?.sala_virtual ? String(body.sala_virtual).trim() : null,
      involucrados,
      comunicado,
      body?.id_problema !== undefined,
      idProblema,
      sesion.id_usuario,
    ],
    3
  );
  if (!fila?.id_incidente_mayor) throw new ErrorDominio("El incidente mayor ya fue cerrado por otro usuario.", 409);
  return { mensaje: "Incidente mayor actualizado.", incidente: fila };
}
