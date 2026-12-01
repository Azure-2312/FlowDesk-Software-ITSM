// ============================================================================
// COMPROBANTES ELECTRÓNICOS DE PROVEEDORES — servicio de dominio
// Una sola base de información (comprobante_proveedor) con alcance por perfil:
//   Administrador (1), Gestor de Activos (9), Auditor (6): todos los comprobantes
//   Gestor de Área (5): solo los dirigidos a su departamento
// Acciones: registrar (9/1) · emitir y enviar a SUNAT (9/1) · consultar estado
// (9/1) · conformidad (5 de su área / 1) · descargar archivos (todos con acceso).
// ============================================================================

import crypto from "crypto";
import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import type { SesionUsuario } from "@/types";
import {
  TIPO_NUBEFACT,
  consultarComprobante,
  describirError,
  generarComprobante,
  obtenerConfigNubefact,
  enlaceArchivo,
  type RespuestaNubefact,
  type TipoComprobante,
} from "./nubefactCliente";

export const PERFILES_ALCANCE_TOTAL = [1, 6, 9];

export interface ItemComprobanteEntrada {
  id_activo?: number | null;
  codigo: string;
  descripcion: string;
  unidad?: string;
  cantidad: number;
  valor_unitario: number;
  porcentaje_igv?: number;
}

export interface ComprobanteEntrada {
  id_proveedor: number;
  id_recepcion?: number | null;
  id_contrato?: number | null;
  id_departamento_empresa?: number | null;
  tipo_documento: TipoComprobante;
  fecha_emision: string;
  fecha_vencimiento?: string | null;
  moneda?: "PEN" | "USD";
  forma_pago?: "Contado" | "Credito";
  observaciones?: string | null;
  items: ItemComprobanteEntrada[];
}

const redondear = (n: number) => Math.round(n * 100) / 100;

function perfil(sesion: SesionUsuario): number {
  return sesion.perfilActivo?.id_perfil || 0;
}

async function areaDelUsuario(idUsuario: number): Promise<number | null> {
  const fila = await llamarFuncionFila<{ id_departamento_empresa: number | null }>("fn_usuario_area", [idUsuario, false]);
  return fila?.id_departamento_empresa ?? null;
}

/** Alcance según el perfil activo (misma tabla, distinto alcance): todo, o solo el área indicada. */
async function alcanceDe(sesion: SesionUsuario): Promise<{ todo: boolean; area: number | null }> {
  const p = perfil(sesion);
  if (PERFILES_ALCANCE_TOTAL.includes(p)) return { todo: true, area: null };
  return { todo: false, area: p === 5 ? await areaDelUsuario(sesion.id_usuario) : null };
}

async function registrarEvento(
  idComprobante: number,
  accion: string,
  sesion: SesionUsuario,
  estado: string | null,
  detalle: Record<string, unknown>
) {
  await llamarProcedimiento("sp_comprobante_evento", [
    idComprobante, accion, estado, estado, JSON.stringify(detalle), sesion.id_usuario, perfil(sesion),
  ]);
}

// ---------------------------------------------------------------------------
// Consultas
// ---------------------------------------------------------------------------

export async function listarComprobantes(
  sesion: SesionUsuario,
  filtros: { estado?: string; conformidad?: string; texto?: string } = {}
) {
  const { todo, area } = await alcanceDe(sesion);
  return llamarFuncion("fn_comprobante_listar", [todo, area, filtros.estado || null, filtros.conformidad || null, filtros.texto || null]);
}

export async function obtenerComprobante(id: number, sesion: SesionUsuario) {
  const { todo, area } = await alcanceDe(sesion);
  const cabecera = await llamarFuncionFila<any>("fn_comprobante_obtener", [id, todo, area]);
  if (!cabecera) throw new ErrorDominio("Comprobante no encontrado o fuera de su alcance.", 404);
  const [items, eventos, archivos] = await Promise.all([
    llamarFuncion("fn_comprobante_items", [id]),
    llamarFuncion("fn_comprobante_eventos", [id]),
    // Solo metadatos: el contenido se entrega por la ruta de descarga.
    llamarFuncion("fn_comprobante_archivos", [id]),
  ]);
  return { ...cabecera, items, eventos, archivos };
}

/** Catálogos para el formulario de registro */
export async function catalogosRegistro() {
  const [proveedores, recepciones, areas, activos, contratos] = await Promise.all([
    llamarFuncion("fn_proveedor_catalogo"),
    llamarFuncion("fn_recepcion_catalogo"),
    llamarFuncion("fn_departamento_empresa_activos"),
    llamarFuncion("fn_activo_catalogo"),
    llamarFuncion("fn_contrato_catalogo"),
  ]);
  return { proveedores, recepciones, areas, activos, contratos };
}

// ---------------------------------------------------------------------------
// Registro (BORRADOR)
// ---------------------------------------------------------------------------

export async function registrarComprobante(entrada: ComprobanteEntrada, sesion: SesionUsuario) {
  if (!entrada.id_proveedor) throw new ErrorDominio("Seleccione el proveedor.");
  if (!["01", "03"].includes(entrada.tipo_documento)) throw new ErrorDominio("Tipo de comprobante no válido (01 factura, 03 boleta).");
  if (!entrada.fecha_emision) throw new ErrorDominio("Indique la fecha de emisión.");
  if (entrada.fecha_vencimiento && entrada.fecha_vencimiento < entrada.fecha_emision) {
    throw new ErrorDominio("La fecha de vencimiento no puede ser anterior a la de emisión.");
  }
  const items = (entrada.items || []).filter((i) => i && String(i.descripcion || "").trim());
  if (items.length === 0) throw new ErrorDominio("Agregue al menos un ítem.");
  for (const [n, i] of items.entries()) {
    if (!(Number(i.cantidad) > 0)) throw new ErrorDominio(`Ítem ${n + 1}: la cantidad debe ser mayor a 0.`);
    if (!(Number(i.valor_unitario) >= 0)) throw new ErrorDominio(`Ítem ${n + 1}: el valor unitario no es válido.`);
  }

  const proveedor = await llamarFuncionFila<{ ruc: string | null }>("fn_proveedor_ruc", [entrada.id_proveedor]);
  if (!proveedor) throw new ErrorDominio("Proveedor no encontrado.", 404);
  if (entrada.tipo_documento === "01" && !proveedor.ruc) {
    throw new ErrorDominio("El proveedor no tiene RUC registrado; regístrelo en la configuración de facturación electrónica.");
  }

  const calculados = items.map((i) => {
    const cantidad = Number(i.cantidad);
    const valor = Number(i.valor_unitario);
    const pIgv = i.porcentaje_igv == null ? 18 : Number(i.porcentaje_igv);
    const subtotal = redondear(cantidad * valor);
    const igv = redondear((subtotal * pIgv) / 100);
    return { ...i, cantidad, valor_unitario: valor, porcentaje_igv: pIgv, unidad: (i.unidad || "NIU").toUpperCase().slice(0, 3), subtotal, igv, total: redondear(subtotal + igv) };
  });
  const subtotal = redondear(calculados.reduce((s, i) => s + i.subtotal, 0));
  const igv = redondear(calculados.reduce((s, i) => s + i.igv, 0));
  // Las series pertenecen a la cuenta emisora de Nubefact (configuración de la integración).
  const config = await obtenerConfigNubefact();
  const serie = entrada.tipo_documento === "01" ? config.serie_factura || "FFF1" : config.serie_boleta || "BBB1";

  return llamarProcedimiento<{ id_comprobante: number; codigo: string }>(
    "sp_comprobante_registrar",
    [
      entrada.id_proveedor, entrada.id_recepcion || null, entrada.id_contrato || null, entrada.id_departamento_empresa || null,
      entrada.tipo_documento, serie, entrada.fecha_emision, entrada.fecha_vencimiento || null, entrada.moneda || "PEN",
      entrada.forma_pago || "Contado", subtotal, igv, redondear(subtotal + igv), entrada.observaciones || null,
      JSON.stringify(
        calculados.map((i) => ({
          id_activo: i.id_activo || null, codigo: String(i.codigo || "ITEM").slice(0, 50), descripcion: String(i.descripcion).slice(0, 500),
          unidad: i.unidad, cantidad: i.cantidad, valor_unitario: i.valor_unitario, porcentaje_igv: i.porcentaje_igv,
          subtotal: i.subtotal, igv: i.igv, total: i.total,
        }))
      ),
      sesion.id_usuario, perfil(sesion),
    ],
    2
  );
}

export async function anularBorrador(id: number, sesion: SesionUsuario) {
  const c = await obtenerComprobante(id, sesion);
  if (c.estado !== "BORRADOR") throw new ErrorDominio("Solo se anulan comprobantes en borrador (aún no enviados a SUNAT).", 409);
  await llamarProcedimiento("sp_comprobante_anular", [id, sesion.id_usuario, perfil(sesion)]);
}

// ---------------------------------------------------------------------------
// Emisión y envío a SUNAT (Nubefact, proveedor autorizado por SUNAT)
// ---------------------------------------------------------------------------

const ESTADO_SUNAT: Record<string, string> = {
  ACEPTADO: "ACEPTADA POR SUNAT",
  REGISTRADO: "PENDIENTE EN SUNAT",
  RECHAZADO: "RECHAZADA POR SUNAT",
  ANULADO: "ANULADA",
};

const dos = (n: number) => String(n).padStart(2, "0");

/** Fecha AAAA-MM-DD (las columnas DATE llegan como Date en hora local). */
function fechaIso(v: unknown): string {
  if (v instanceof Date) return `${v.getFullYear()}-${dos(v.getMonth() + 1)}-${dos(v.getDate())}`;
  return String(v || "").slice(0, 10);
}

function hoyLima(): string {
  return new Date().toLocaleDateString("en-CA", { timeZone: "America/Lima" });
}

function sumarDias(iso: string, dias: number): string {
  const f = new Date(`${iso}T12:00:00Z`);
  f.setUTCDate(f.getUTCDate() + dias);
  return f.toISOString().slice(0, 10);
}

/** Nubefact exige fechas DD-MM-AAAA. */
const aNubefact = (iso: string) => {
  const [a, m, d] = iso.split("-");
  return `${d}-${m}-${a}`;
};

/** Sin comillas dobles ni saltos (el manual pide evitarlos en textos). */
const texto = (v: unknown, max: number) => String(v ?? "").replace(/["“”]/g, "").replace(/\s+/g, " ").trim().slice(0, max);

function clasificar(r: RespuestaNubefact): "ACEPTADO" | "RECHAZADO" | "REGISTRADO" | "ANULADO" {
  if (r.anulado) return "ANULADO";
  if (r.aceptada_por_sunat) return "ACEPTADO";
  const codigo = Number(r.sunat_responsecode);
  // Códigos SUNAT 2000–3999 = rechazo; sin respuesta = pendiente (p. ej. boletas en resumen diario).
  if (Number.isFinite(codigo) && codigo >= 2000 && codigo < 4000) return "RECHAZADO";
  return "REGISTRADO";
}

function mensajeSunat(r: RespuestaNubefact): string | null {
  return r.sunat_description || r.sunat_soap_error || r.sunat_note || null;
}

/** Arma el JSON de "generar_comprobante" según el manual de Nubefact. */
function armarPayload(c: any, config: Awaited<ReturnType<typeof obtenerConfigNubefact>>, serie: string, numero: number, fecha: string) {
  const items = (c.items as any[]).map((i) => {
    const cantidad = Number(i.cantidad);
    const valor = Number(i.valor_unitario);
    const pIgv = Number(i.porcentaje_igv);
    return {
      unidad_de_medida: i.unidad || "NIU",
      codigo: texto(i.codigo, 30),
      codigo_producto_sunat: "",
      descripcion: texto(i.descripcion, 250),
      cantidad,
      valor_unitario: valor,
      precio_unitario: Math.round(valor * (1 + pIgv / 100) * 1e6) / 1e6,
      descuento: "",
      subtotal: Number(i.subtotal),
      tipo_de_igv: pIgv > 0 ? 1 : 8, // 1 = gravado, 8 = exonerado (operación onerosa)
      igv: Number(i.igv),
      total: Number(i.total),
      anticipo_regularizacion: false,
      anticipo_documento_serie: "",
      anticipo_documento_numero: "",
    };
  });
  const gravada = redondear(items.filter((i) => i.tipo_de_igv === 1).reduce((s, i) => s + i.subtotal, 0));
  const exonerada = redondear(items.filter((i) => i.tipo_de_igv === 8).reduce((s, i) => s + i.subtotal, 0));
  const total = redondear(items.reduce((s, i) => s + i.total, 0));
  const credito = c.forma_pago === "Credito";
  const vencimiento = c.fecha_vencimiento ? fechaIso(c.fecha_vencimiento) : credito ? sumarDias(fecha, 30) : "";

  return {
    tipo_de_comprobante: TIPO_NUBEFACT[c.tipo_documento as TipoComprobante],
    serie,
    numero,
    sunat_transaction: 1,
    cliente_tipo_de_documento: 6,
    cliente_numero_de_documento: config.ruc_institucion,
    cliente_denominacion: texto(config.razon_social_institucion || "INSTITUCION", 100),
    cliente_direccion: texto(config.direccion_institucion || "-", 100),
    cliente_email: "",
    fecha_de_emision: aNubefact(fecha),
    fecha_de_vencimiento: vencimiento ? aNubefact(vencimiento) : "",
    moneda: c.moneda === "USD" ? 2 : 1,
    tipo_de_cambio: "",
    porcentaje_de_igv: 18.0,
    total_gravada: gravada || "",
    total_exonerada: exonerada || "",
    total_igv: redondear(items.reduce((s, i) => s + i.igv, 0)) || "",
    total,
    detraccion: false,
    observaciones: texto(c.observaciones || `FlowDesk ${c.codigo}`, 1000),
    enviar_automaticamente_a_la_sunat: true,
    enviar_automaticamente_al_cliente: false,
    condiciones_de_pago: credito ? "CREDITO" : "CONTADO",
    ...(credito ? { venta_al_credito: [{ cuota: 1, fecha_de_pago: aNubefact(vencimiento), importe: total }] } : {}),
    items,
  };
}

/**
 * Reserva el siguiente número correlativo de la serie (Nubefact exige que el
 * sistema lo envíe). El bloqueo evita que dos emisiones tomen el mismo número.
 */
async function reservarNumero(id: number, tipo: TipoComprobante, serie: string, minimo = 1): Promise<number> {
  const r = await llamarProcedimiento<{ numero: number }>("sp_comprobante_reservar_numero", [id, tipo, serie, minimo], 1);
  return Number(r!.numero);
}

async function guardarRespuesta(
  id: number,
  r: RespuestaNubefact,
  sesion: SesionUsuario,
  estadoAnterior: string,
  accion: string,
  fechaEmision: string | null = null
) {
  const estado = clasificar(r);
  const mensaje = mensajeSunat(r);
  const detalle = {
    serie: r.serie, numero: r.numero, aceptada_por_sunat: r.aceptada_por_sunat ?? null, codigo_sunat: r.sunat_responsecode ?? null, mensaje,
  };
  await llamarProcedimiento("sp_comprobante_guardar_respuesta", [
    id, estado, ESTADO_SUNAT[estado], r.sunat_responsecode ? String(r.sunat_responsecode).slice(0, 20) : null, mensaje,
    r.numero ?? null, fechaEmision, accion, estadoAnterior, JSON.stringify(detalle), sesion.id_usuario, perfil(sesion),
  ]);
  const archivos = await almacenarArchivos(id, r, sesion);
  return { estado, mensaje, archivos_almacenados: archivos };
}

// ---------------------------------------------------------------------------
// Archivo propio de comprobantes (XML firmado, CDR de SUNAT y PDF)
// ---------------------------------------------------------------------------

type TipoArchivo = "xml" | "cdr" | "pdf";
const TIPOS_ARCHIVO: TipoArchivo[] = ["xml", "cdr", "pdf"];
const MAX_BYTES_ARCHIVO = 5 * 1024 * 1024;

const sha256 = (b: Buffer) => crypto.createHash("sha256").update(b).digest("hex");

/**
 * Comprueba que el contenido sea realmente el documento esperado. Es estricto
 * porque la tabla es de solo inserción: Nubefact responde "<xml>-</xml>"
 * mientras un archivo no existe, y eso no debe quedar guardado para siempre.
 */
function contenidoValido(tipo: TipoArchivo, b: Buffer): boolean {
  if (b.length < 200) return false;
  if (tipo === "pdf") return b.subarray(0, 5).toString("latin1") === "%PDF-";
  if (tipo === "cdr" && b.subarray(0, 2).toString("latin1") === "PK") return true; // CDR comprimido (ZIP)
  const textoXml = b.subarray(0, 4096).toString("utf8");
  if (!/^\s*(﻿)?<\?xml/.test(textoXml)) return false;
  return tipo === "xml" ? /<(\w+:)?Invoice[\s>]/.test(textoXml) : /<(\w+:)?ApplicationResponse[\s>]/.test(textoXml);
}

/** SUNAT ya respondió (aceptado o rechazado): solo entonces existe el CDR. */
const sunatRespondio = (r: RespuestaNubefact) =>
  Boolean(r.aceptada_por_sunat) || (r.sunat_responsecode != null && String(r.sunat_responsecode).trim() !== "");

function extension(tipo: TipoArchivo, tipoContenido: string, b: Buffer): string {
  if (tipo === "pdf") return "pdf";
  if (tipo === "xml") return "xml";
  return b.subarray(0, 2).toString("latin1") === "PK" || /zip/i.test(tipoContenido) ? "zip" : "xml";
}

async function descargarDeNubefact(url: string): Promise<{ contenido: Buffer; tipoContenido: string }> {
  const controlador = new AbortController();
  const temporizador = setTimeout(() => controlador.abort(), 30000);
  try {
    const res = await fetch(url, { cache: "no-store", signal: controlador.signal });
    if (!res.ok) throw new ErrorDominio(`Nubefact no devolvió el archivo (HTTP ${res.status}).`, res.status === 404 ? 404 : 502);
    const contenido = Buffer.from(await res.arrayBuffer());
    if (contenido.length === 0 || contenido.length > MAX_BYTES_ARCHIVO) throw new ErrorDominio("El archivo recibido de Nubefact no es válido.", 502);
    return { contenido, tipoContenido: (res.headers.get("content-type") || "application/octet-stream").slice(0, 100) };
  } catch (error: any) {
    if (error instanceof ErrorDominio) throw error;
    throw new ErrorDominio("No se pudo descargar el archivo desde Nubefact.", 502);
  } finally {
    clearTimeout(temporizador);
  }
}

/**
 * Descarga de Nubefact y guarda en FlowDesk los archivos que aún no tiene
 * (cada uno una sola vez, con su huella SHA-256). Si alguno todavía no está
 * disponible (p. ej. el CDR de una boleta pendiente) se guardará en la próxima
 * consulta. Nunca interrumpe la emisión: los fallos quedan en la trazabilidad.
 */
async function almacenarArchivos(id: number, r: RespuestaNubefact, sesion: SesionUsuario): Promise<TipoArchivo[]> {
  const guardados: TipoArchivo[] = [];
  try {
    const existentes = await llamarFuncion<{ tipo: TipoArchivo }>("fn_comprobante_archivos", [id]);
    const faltan = TIPOS_ARCHIVO.filter((t) => !existentes.some((e) => e.tipo === t));
    if (faltan.length === 0) return guardados;
    const c = await llamarFuncionFila<{ tipo_documento: string; serie: string; correlativo: string }>("fn_comprobante_numero", [id]);
    if (!c?.correlativo) return guardados;

    const detalle: Record<string, unknown> = {};
    for (const tipo of faltan) {
      if (tipo === "cdr" && !sunatRespondio(r)) continue;
      const url = enlaceArchivo(r, tipo);
      if (!url) continue;
      try {
        const { contenido, tipoContenido } = await descargarDeNubefact(url);
        if (!contenidoValido(tipo, contenido)) {
          detalle[tipo] = "contenido no válido";
          continue;
        }
        const nombre = `${tipo === "cdr" ? "R-" : ""}${c.tipo_documento}-${c.serie}-${c.correlativo}.${extension(tipo, tipoContenido, contenido)}`;
        const huella = sha256(contenido);
        const ins = await llamarProcedimiento<{ guardado: boolean }>(
          "sp_comprobante_archivo_guardar",
          [id, tipo, nombre, tipoContenido, huella, contenido, new URL(url).hostname, sesion.id_usuario],
          1
        );
        if (ins?.guardado) {
          guardados.push(tipo);
          detalle[tipo] = { bytes: contenido.length, sha256: huella };
        }
      } catch (e: any) {
        detalle[tipo] = e?.message || "no disponible";
      }
    }
    if (Object.keys(detalle).length > 0) {
      await registrarEvento(id, guardados.length > 0 ? "ARCHIVOS_ALMACENADOS" : "ARCHIVOS_PENDIENTES", sesion, null, detalle);
    }
  } catch (e: any) {
    console.error("No se pudieron almacenar los archivos del comprobante", id, e?.message);
  }
  return guardados;
}

async function marcarError(id: number, sesion: SesionUsuario, estadoAnterior: string, accion: string, mensaje: string) {
  await llamarProcedimiento("sp_comprobante_marcar_error", [id, accion, estadoAnterior, mensaje, sesion.id_usuario, perfil(sesion)]);
}

/**
 * Emite el comprobante en Nubefact, que genera el XML firmado y lo envía a SUNAT.
 * Estados: BORRADOR/ERROR → ACEPTADO | REGISTRADO (pendiente en SUNAT) | RECHAZADO, o ERROR.
 */
export async function emitirComprobante(id: number, sesion: SesionUsuario) {
  const c: any = await obtenerComprobante(id, sesion);
  if (!["BORRADOR", "ERROR"].includes(c.estado)) {
    throw new ErrorDominio(
      c.estado === "REGISTRADO"
        ? "El comprobante ya fue enviado y espera respuesta de SUNAT; use Consultar estado."
        : `El comprobante está ${c.estado}; no se puede volver a enviar.`,
      409
    );
  }
  const config = await obtenerConfigNubefact();
  if (!config.habilitado) {
    throw new ErrorDominio("La integración con SUNAT (Nubefact) está deshabilitada. Actívela en Activos → Configuración → Facturación electrónica.", 409);
  }
  if (!config.ruc_institucion) {
    throw new ErrorDominio("Configure el RUC de la institución (cliente de los comprobantes) en Activos → Configuración → Facturación electrónica.", 409);
  }
  const tipo = c.tipo_documento as TipoComprobante;
  const serie = tipo === "01" ? config.serie_factura : config.serie_boleta;
  const estadoAnterior = c.estado as string;
  const tieneNumero = Boolean(c.correlativo) && c.serie === serie;

  try {
    // Reintento tras un error: si Nubefact ya tiene ese número, solo se sincroniza (no se duplica).
    if (tieneNumero) {
      const previo = await consultarComprobante(tipo, serie, Number(c.correlativo), config);
      if (!previo.json.errors) return guardarRespuesta(id, previo.json, sesion, estadoAnterior, "SINCRONIZACION_SUNAT");
    }

    let numero = tieneNumero ? Number(c.correlativo) : await reservarNumero(id, tipo, serie);
    const fecha = hoyLima();
    for (let intento = 0; intento < 3; intento++) {
      const r = await generarComprobante(armarPayload(c, config, serie, numero, fecha));
      if (!r.json.errors) return guardarRespuesta(id, r.json, sesion, estadoAnterior, "EMISION_SUNAT", fecha);
      if (r.json.codigo === 23) {
        // Número ya usado en la cuenta (p. ej. emitido desde el panel de Nubefact): se toma el siguiente.
        numero = await reservarNumero(id, tipo, serie, numero + 1);
        continue;
      }
      const detalle = describirError(r.json);
      await marcarError(id, sesion, estadoAnterior, "EMISION_FALLIDA", detalle);
      throw new ErrorDominio(`Nubefact no emitió el comprobante: ${detalle}`, [10, 11, 50, 51].includes(Number(r.json.codigo)) ? 503 : 422);
    }
    const detalle = "Los números correlativos siguientes ya existen en Nubefact.";
    await marcarError(id, sesion, estadoAnterior, "EMISION_FALLIDA", detalle);
    throw new ErrorDominio(detalle, 409);
  } catch (error) {
    // Falla de red o tiempo agotado: queda en ERROR con su número para reintentar sin duplicar.
    if (error instanceof ErrorDominio && error.estado === 502) {
      await marcarError(id, sesion, estadoAnterior, "ENVIO_FALLIDO", error.message);
    }
    throw error;
  }
}

/** Consulta en Nubefact el estado del comprobante en SUNAT. */
export async function actualizarEstadoSunat(id: number, sesion: SesionUsuario) {
  const c: any = await obtenerComprobante(id, sesion);
  if (!c.correlativo || c.estado === "BORRADOR") throw new ErrorDominio("El comprobante aún no fue emitido.", 409);
  const r = await consultarComprobante(c.tipo_documento, c.serie, Number(c.correlativo));
  if (r.json.errors) {
    const detalle = describirError(r.json);
    await registrarEvento(id, "CONSULTA_SUNAT_FALLIDA", sesion, c.estado, { mensaje: detalle });
    throw new ErrorDominio(`Nubefact: ${detalle}`, 502);
  }
  return guardarRespuesta(id, r.json, sesion, c.estado, "CONSULTA_SUNAT");
}

/**
 * Entrega el XML, CDR o PDF desde el archivo propio de FlowDesk, verificando
 * su huella SHA-256. Si aún no está guardado, lo trae de Nubefact y lo guarda.
 */
export async function archivoComprobante(id: number, sesion: SesionUsuario, archivo: TipoArchivo) {
  const c: any = await obtenerComprobante(id, sesion); // aplica el alcance del perfil
  if (!c.correlativo || ["BORRADOR", "ERROR"].includes(c.estado)) throw new ErrorDominio("El comprobante aún no fue emitido.", 409);

  const leerGuardado = () =>
    llamarFuncionFila<{ nombre: string; tipo_contenido: string; huella_sha256: string; contenido: Buffer }>("fn_comprobante_archivo", [id, archivo]);

  let guardado = await leerGuardado();
  if (!guardado) {
    const r = await consultarComprobante(c.tipo_documento, c.serie, Number(c.correlativo));
    if (r.json.errors) throw new ErrorDominio(`Nubefact: ${describirError(r.json)}`, 502);
    await almacenarArchivos(id, r.json, sesion);
    guardado = await leerGuardado();
    if (!guardado) {
      throw new ErrorDominio(archivo === "cdr" ? "SUNAT aún no devolvió la constancia de recepción (CDR)." : "Nubefact aún no generó el archivo.", 409);
    }
  }
  if (sha256(guardado.contenido) !== guardado.huella_sha256.trim()) {
    await registrarEvento(id, "INTEGRIDAD_FALLIDA", sesion, null, { archivo });
    throw new ErrorDominio("La huella del archivo no coincide: el archivo fue alterado.", 500);
  }
  return { contenido: guardado.contenido, tipoContenido: guardado.tipo_contenido, nombre: guardado.nombre, hash: guardado.huella_sha256.trim() };
}

// ---------------------------------------------------------------------------
// Conformidad del área usuaria
// ---------------------------------------------------------------------------

export async function registrarConformidad(
  id: number,
  decision: "CONFORME" | "OBSERVADO",
  observacion: string | null,
  sesion: SesionUsuario
) {
  if (!["CONFORME", "OBSERVADO"].includes(decision)) throw new ErrorDominio("Decisión no válida.");
  if (decision === "OBSERVADO" && !String(observacion || "").trim()) {
    throw new ErrorDominio("Indique el motivo de la observación.");
  }
  const c: any = await obtenerComprobante(id, sesion); // aplica alcance del área
  if (c.estado !== "ACEPTADO") throw new ErrorDominio("Solo se da conformidad a comprobantes aceptados por SUNAT.", 409);
  if (c.conformidad === "CONFORME") throw new ErrorDominio("El comprobante ya tiene conformidad.", 409);
  const config = await obtenerConfigNubefact();

  // Con la conformidad, el costo de cada activo pasa a ser su valor unitario con IGV del comprobante.
  const actualizarCosto = decision === "CONFORME" && config.exigir_conformidad_para_costo;
  await llamarProcedimiento("sp_comprobante_conformidad", [id, decision, observacion || null, actualizarCosto, sesion.id_usuario, perfil(sesion)]);
}
