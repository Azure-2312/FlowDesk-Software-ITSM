// Importación de los clientes de la empresa externa (Equipo 10) como Solicitantes de FlowDesk.
// · Los datos se vuelven a pedir a la API desde el servidor: nunca se confía en lo que
//   envíe el navegador.
// · Validación: DNI y correo personal contra los usuarios que ya existen en FlowDesk y
//   contra las demás filas del mismo lote; los datos incompletos o mal formados se rechazan.
// · Cada usuario nuevo recibe el correo corporativo según la regla del sistema
//   (generarCorreoCorporativo), su correo del Equipo 10 queda como correo personal y una
//   contraseña temporal generada aquí que debe cambiar en su primer ingreso.
// · Todo ocurre en una transacción junto con el registro de la bitácora y el detalle de
//   cada fila (api_importacion_usuario), que es de solo inserción.
// · Las contraseñas temporales se devuelven una sola vez en la respuesta; en la base de
//   datos solo queda su hash.
import crypto from "crypto";
import { llamarFuncion, llamarProcedimiento, transaccion } from "@/shared/lib/db";
import { hashearClave, validarFortalezaClave } from "@/shared/lib/auth";
import { generarCorreoCorporativo } from "@/shared/lib/correo-util";
import { validarCelular, validarCorreo, validarDni, validarNombre } from "@/shared/lib/validaciones";
import { extraerClientesEquipo10, type ClienteExterno } from "./clientesExternosService";

export const GRUPO_EQUIPO10 = "EQUIPO10";
const PERFIL_SOLICITANTE = 3;
const MAX_NOMBRE = 40; // usuario.nombres / apellido_paterno / apellido_materno
const MAX_CORREO_CORPORATIVO = 40; // usuario.correo_electronico

export type ResultadoFila = "INSERTADO" | "YA_EXISTE" | "DUPLICADO_LOTE" | "INVALIDO";

export interface FilaImportacion {
  fila: number;
  id_externo: string;
  dni: string;
  nombres: string;
  apellidos: string;
  correo_personal: string;
  telefono: string;
  resultado: ResultadoFila;
  motivo: string | null;
  id_usuario: number | null;
  correo_corporativo: string | null;
}

export interface ResumenImportacion {
  recibidos: number;
  insertados: number;
  ya_existen: number;
  duplicados_lote: number;
  invalidos: number;
}

/** Contraseña temporal con generador criptográfico; cumple validarFortalezaClave. */
function generarClaveTemporal(): string {
  const grupos = ["ABCDEFGHJKLMNPQRSTUVWXYZ", "abcdefghijkmnpqrstuvwxyz", "23456789", "@#$%&*!"];
  const todos = grupos.join("");
  const partes = grupos.map((g) => g[crypto.randomInt(g.length)]);
  while (partes.length < 12) partes.push(todos[crypto.randomInt(todos.length)]);
  for (let i = partes.length - 1; i > 0; i--) {
    const j = crypto.randomInt(i + 1);
    [partes[i], partes[j]] = [partes[j], partes[i]];
  }
  return partes.join("");
}

// Partículas que forman parte del apellido siguiente ("De la Cruz", "Del Río", "San Martín").
const PARTICULAS = new Set(["de", "del", "la", "las", "los", "san", "santa", "y", "da", "di", "van", "von"]);

/** "Pérez Gómez" → ["Pérez", "Gómez"]; "De la Cruz Ruiz" → ["De la Cruz", "Ruiz"]. */
export function separarApellidos(apellidos: string): [string, string] {
  const palabras = apellidos.trim().split(/\s+/).filter(Boolean);
  const bloques: string[] = [];
  let actual: string[] = [];
  for (const p of palabras) {
    actual.push(p);
    if (!PARTICULAS.has(p.toLowerCase())) {
      bloques.push(actual.join(" "));
      actual = [];
    }
  }
  if (actual.length) bloques.push(actual.join(" "));
  if (bloques.length === 0) return ["", ""];
  return [bloques[0], bloques.slice(1).join(" ")];
}

function validarFila(c: ClienteExterno): string | null {
  const dni = c.dni.trim();
  if (!dni) return "No tiene DNI.";
  const vDni = validarDni(dni);
  if (!vDni.valido) return "DNI inválido: debe tener 8 dígitos.";

  const vNom = validarNombre(c.nombres, "El nombre", true);
  if (!vNom.valido) return "Nombre vacío o con caracteres no permitidos.";
  if (c.nombres.trim().length > MAX_NOMBRE) return `El nombre supera ${MAX_NOMBRE} caracteres.`;

  const [paterno, materno] = separarApellidos(c.apellidos);
  const vPat = validarNombre(paterno, "El apellido paterno", true);
  if (!vPat.valido) return "Apellido vacío o con caracteres no permitidos.";
  if (paterno.length > MAX_NOMBRE || materno.length > MAX_NOMBRE)
    return `Un apellido supera ${MAX_NOMBRE} caracteres.`;
  if (materno) {
    const vMat = validarNombre(materno, "El apellido materno", false);
    if (!vMat.valido) return "Apellido con caracteres no permitidos.";
  }

  const vCorreo = validarCorreo(c.correo, "El correo", true);
  if (!vCorreo.valido) return "Correo vacío o con formato inválido.";
  if (c.correo.trim().length > 100) return "El correo supera 100 caracteres.";
  return null;
}

interface UsuarioExistente {
  id_usuario: number;
  dni: string;
  correo_electronico: string;
  correo_personal: string | null;
}

/** Clasifica cada fila del lote sin escribir nada (también sirve para pruebas). */
export function clasificarLote(clientes: ClienteExterno[], existentes: UsuarioExistente[]): FilaImportacion[] {
  const porDni = new Map<string, UsuarioExistente>();
  const porCorreo = new Map<string, UsuarioExistente>();
  for (const u of existentes) {
    if (u.dni) porDni.set(u.dni.trim(), u);
    if (u.correo_electronico) porCorreo.set(u.correo_electronico.trim().toLowerCase(), u);
    if (u.correo_personal) porCorreo.set(u.correo_personal.trim().toLowerCase(), u);
  }

  const dnisLote = new Map<string, number>();
  const correosLote = new Map<string, number>();
  const idsLote = new Map<string, number>();

  return clientes.map((c, i) => {
    const fila = i + 1;
    const dni = c.dni.trim();
    const correo = c.correo.trim().toLowerCase();
    const base: FilaImportacion = {
      fila,
      id_externo: c.id,
      dni,
      nombres: c.nombres.trim(),
      apellidos: c.apellidos.trim(),
      correo_personal: correo,
      telefono: c.telefono.trim(),
      resultado: "INVALIDO",
      motivo: null,
      id_usuario: null,
      correo_corporativo: null,
    };

    const invalido = validarFila(c);
    if (invalido) return { ...base, motivo: invalido };

    // Duplicados dentro del mismo lote: se queda la primera aparición.
    const repetida =
      (c.id && idsLote.get(c.id)) || dnisLote.get(dni) || correosLote.get(correo);
    if (repetida) {
      const campo = dnisLote.get(dni) ? "DNI" : correosLote.get(correo) ? "correo" : "ID";
      return { ...base, resultado: "DUPLICADO_LOTE", motivo: `Mismo ${campo} que la fila ${repetida}.` };
    }
    if (c.id) idsLote.set(c.id, fila);
    dnisLote.set(dni, fila);
    correosLote.set(correo, fila);

    // Ya registrados en FlowDesk (por DNI o por correo, corporativo o personal).
    const mismoDni = porDni.get(dni);
    const mismoCorreo = porCorreo.get(correo);
    const existente = mismoDni || mismoCorreo;
    if (existente) {
      const campo = mismoDni ? "DNI" : "correo";
      return {
        ...base,
        resultado: "YA_EXISTE",
        motivo: `Ya registrado en FlowDesk (mismo ${campo}).`,
        id_usuario: existente.id_usuario,
        correo_corporativo: existente.correo_electronico,
      };
    }

    return { ...base, resultado: "INSERTADO" };
  });
}

function correoCorporativoUnico(c: FilaImportacion, ocupados: string[]): string {
  const [paterno, materno] = separarApellidos(c.apellidos);
  let correo = generarCorreoCorporativo(c.nombres, paterno, materno, ocupados);
  if (correo.length > MAX_CORREO_CORPORATIVO) {
    // Apellidos muy largos: se recorta la parte local para respetar la columna.
    const [local, dominio] = correo.split("@");
    const base = local.replace(/\d+$/, "").substring(0, MAX_CORREO_CORPORATIVO - dominio.length - 4);
    let n = 1;
    correo = `${base}@${dominio}`;
    while (ocupados.includes(correo)) correo = `${base}${++n}@${dominio}`;
  }
  return correo;
}

export function resumir(filas: FilaImportacion[]): ResumenImportacion {
  return {
    recibidos: filas.length,
    insertados: filas.filter((f) => f.resultado === "INSERTADO").length,
    ya_existen: filas.filter((f) => f.resultado === "YA_EXISTE").length,
    duplicados_lote: filas.filter((f) => f.resultado === "DUPLICADO_LOTE").length,
    invalidos: filas.filter((f) => f.resultado === "INVALIDO").length,
  };
}

export function textoResumen(r: ResumenImportacion): string {
  return (
    `Importación de usuarios: ${r.recibidos} recibidos · ${r.insertados} ingresados · ` +
    `${r.ya_existen} ya existían · ${r.duplicados_lote} duplicados en el lote · ${r.invalidos} inválidos`
  );
}

export interface ContextoImportacion {
  idUsuario: number;
  ip: string | null;
  inicio: number;
}

export async function importarClientesEquipo10(ctx: ContextoImportacion) {
  const datos = await extraerClientesEquipo10();

  return transaccion(async (client) => {
    // Bloqueo transaccional: dos importaciones simultáneas no generan el mismo correo ni DNI.
    await llamarProcedimiento("sp_importacion_bloquear", [], 0, client);

    const existentes = await llamarFuncion<UsuarioExistente>("fn_importacion_usuarios_existentes", [], client);
    const filas = clasificarLote(datos.clientes, existentes);
    const ocupados = existentes.map((u) => (u.correo_electronico || "").trim().toLowerCase());
    const credenciales: { fila: number; correo_corporativo: string; clave_temporal: string }[] = [];

    for (const f of filas) {
      if (f.resultado !== "INSERTADO") continue;
      const [paterno, materno] = separarApellidos(f.apellidos);
      const correo = correoCorporativoUnico(f, ocupados);
      ocupados.push(correo);
      const clave = generarClaveTemporal();
      if (validarFortalezaClave(clave)) throw new Error("Contraseña temporal no cumple la política");
      const celular = validarCelular(f.telefono, false).valido && f.telefono ? f.telefono.replace(/[\s-]/g, "") : null;

      // Crea el usuario y le asigna el perfil Solicitante.
      const creado = await llamarProcedimiento<{ id_usuario: number }>(
        "sp_importar_usuario_externo",
        [f.dni, f.nombres, paterno, materno || null, celular, f.correo_personal, correo,
         await hashearClave(clave), ctx.idUsuario, GRUPO_EQUIPO10, PERFIL_SOLICITANTE],
        1,
        client
      );
      f.id_usuario = creado!.id_usuario;
      f.correo_corporativo = correo;
      credenciales.push({ fila: f.fila, correo_corporativo: correo, clave_temporal: clave });
    }

    const resumen = resumir(filas);
    const log = await llamarProcedimiento<{ id_bitacora: string }>(
      "sp_api_registrar_importacion",
      ["Equipo 10 · Importación de usuarios", ctx.idUsuario, ctx.ip, Date.now() - ctx.inicio,
       textoResumen(resumen).substring(0, 255),
       JSON.stringify(filas.map((f) => ({
         fila: f.fila,
         id_externo: f.id_externo || null,
         dni: f.dni || null,
         nombres: f.nombres.substring(0, 120),
         apellidos: f.apellidos.substring(0, 120),
         correo_personal: f.correo_personal.substring(0, 150) || null,
         telefono: f.telefono.substring(0, 30) || null,
         resultado: f.resultado,
         motivo: f.motivo ? f.motivo.substring(0, 255) : null,
         id_usuario: f.id_usuario,
         correo_corporativo: f.correo_corporativo,
       })))],
      1,
      client
    );
    const idBitacora = Number(log!.id_bitacora);

    return {
      id_bitacora: idBitacora,
      origen: datos.origen,
      fecha_importacion: new Date().toISOString(),
      resumen,
      filas,
      // Solo en esta respuesta: no se guardan en texto plano en ningún lugar.
      credenciales,
    };
  });
}

/** Detalle de una importación para el reporte de la bitácora (sin contraseñas). */
export async function listarDetalleImportacion(idBitacora: number) {
  return llamarFuncion<FilaImportacion>("fn_api_detalle_importacion", [idBitacora]);
}
