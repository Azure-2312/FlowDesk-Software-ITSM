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
import { query, transaccion } from "@/shared/lib/db";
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
    await client.query("SELECT pg_advisory_xact_lock(hashtext('importacion_usuarios_externos'))");

    const existentes = (
      await client.query<UsuarioExistente>(
        `SELECT id_usuario, dni, correo_electronico, correo_personal FROM usuario`
      )
    ).rows;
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

      const { rows } = await client.query<{ id_usuario: number }>(
        `INSERT INTO usuario
           (dni, nombres, apellido_paterno, apellido_materno, celular, correo_personal, correo_electronico,
            clave, nivel_prioridad, usuario_creacion, estado_registro, debe_cambiar_clave, creado_por_grupo)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 5, $9, true, true, $10)
         RETURNING id_usuario`,
        [f.dni, f.nombres, paterno, materno || null, celular, f.correo_personal, correo,
         await hashearClave(clave), ctx.idUsuario, GRUPO_EQUIPO10]
      );
      f.id_usuario = rows[0].id_usuario;
      f.correo_corporativo = correo;
      await client.query(
        `INSERT INTO usuario_perfiles (id_usuario, id_perfil, estado_registro) VALUES ($1, $2, true)
         ON CONFLICT (id_usuario, id_perfil) DO UPDATE SET estado_registro = true`,
        [f.id_usuario, PERFIL_SOLICITANTE]
      );
      credenciales.push({ fila: f.fila, correo_corporativo: correo, clave_temporal: clave });
    }

    const resumen = resumir(filas);
    const { rows: log } = await client.query<{ id_log: string }>(
      `INSERT INTO api_log_auditoria
         (direccion, grupo_identificado, id_usuario, metodo, ruta, codigo_estado, ip_origen,
          tiempo_respuesta_ms, detalle)
       VALUES ('SALIENTE', $1, $2, 'POST', 'equipo10:/api/clientes -> usuarios', 201, $3, $4, $5)
       RETURNING id_log`,
      ["Equipo 10 · Importación de usuarios", ctx.idUsuario, ctx.ip, Date.now() - ctx.inicio,
       textoResumen(resumen).substring(0, 255)]
    );
    const idLog = Number(log[0].id_log);

    if (filas.length) {
      const valores: unknown[] = [];
      const marcas = filas.map((f, i) => {
        valores.push(idLog, f.fila, f.id_externo || null, f.dni || null, f.nombres.substring(0, 120),
          f.apellidos.substring(0, 120), f.correo_personal.substring(0, 150) || null, f.telefono.substring(0, 30) || null,
          f.resultado, f.motivo ? f.motivo.substring(0, 255) : null, f.id_usuario, f.correo_corporativo);
        const b = i * 12;
        return `(${Array.from({ length: 12 }, (_, k) => `$${b + k + 1}`).join(",")})`;
      });
      await client.query(
        `INSERT INTO api_importacion_usuario
           (id_log, fila, id_externo, dni, nombres, apellidos, correo_personal, telefono,
            resultado, motivo, id_usuario, correo_corporativo)
         VALUES ${marcas.join(",")}`,
        valores
      );
    }

    return {
      id_log: idLog,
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
export async function listarDetalleImportacion(idLog: number) {
  return query<FilaImportacion>(
    `SELECT fila, COALESCE(id_externo, '') AS id_externo, COALESCE(dni, '') AS dni, nombres, apellidos,
            COALESCE(correo_personal, '') AS correo_personal, COALESCE(telefono, '') AS telefono,
            resultado, motivo, id_usuario, correo_corporativo
       FROM api_importacion_usuario
      WHERE id_log = $1
      ORDER BY CASE resultado WHEN 'INSERTADO' THEN 1 WHEN 'YA_EXISTE' THEN 2 WHEN 'DUPLICADO_LOTE' THEN 3 ELSE 4 END, fila`,
    [idLog]
  );
}
