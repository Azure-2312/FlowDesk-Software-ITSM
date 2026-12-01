// Administración de credenciales de la API externa y consulta de su bitácora.
// Solo el Administrador usa estas funciones (lo valida el controlador).
import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import {
  PERMISO_SOLICITANTES,
  generarClientId,
  generarClientSecret,
  hmacSecreto,
  apiConfigurada,
  registrarBitacora,
} from "@/shared/lib/seguridad-api-externa";

const IPV4 = /^(25[0-5]|2[0-4]\d|1?\d?\d)(\.(25[0-5]|2[0-4]\d|1?\d?\d)){3}$/;
const IPV6 = /^[0-9a-fA-F:]{2,45}$/;

export interface DatosNuevaCredencial {
  nombre_grupo?: unknown;
  contacto?: unknown;
  dias_vigencia?: unknown;
  limite_por_minuto?: unknown;
  ips_permitidas?: unknown;
}

function texto(valor: unknown, max: number): string {
  return typeof valor === "string" ? valor.trim().replace(/[<>]/g, "").substring(0, max) : "";
}

function leerIps(valor: unknown): string[] {
  const lista = Array.isArray(valor)
    ? valor
    : typeof valor === "string"
      ? valor.split(/[\s,;]+/)
      : [];
  const ips = lista.map((v) => String(v).trim()).filter(Boolean);
  const invalida = ips.find((ip) => !IPV4.test(ip) && !(ip.includes(":") && IPV6.test(ip)));
  if (invalida) throw new ErrorDominio(`La IP "${invalida.substring(0, 45)}" no es válida.`, 400);
  if (ips.length > 10) throw new ErrorDominio("Se permiten como máximo 10 IPs por credencial.", 400);
  return Array.from(new Set(ips));
}

function exigirApiConfigurada() {
  if (!apiConfigurada()) {
    throw new ErrorDominio(
      "Falta configurar la variable de entorno API_KEY_SALT (mínimo 32 caracteres) en el servidor.",
      503
    );
  }
}

export async function listarCredenciales() {
  return llamarFuncion<any>("fn_api_listar_credenciales");
}

export async function crearCredencial(datos: DatosNuevaCredencial, idUsuario: number, ip: string) {
  exigirApiConfigurada();
  const inicio = Date.now();
  const nombre = texto(datos.nombre_grupo, 100);
  if (nombre.length < 3) throw new ErrorDominio("Indique el nombre del equipo o sistema (mínimo 3 caracteres).", 400);
  const contacto = texto(datos.contacto, 100) || null;
  const dias = Number(datos.dias_vigencia ?? 30);
  if (!Number.isInteger(dias) || dias < 1 || dias > 180)
    throw new ErrorDominio("La vigencia debe estar entre 1 y 180 días.", 400);
  const limite = Number(datos.limite_por_minuto ?? 60);
  if (!Number.isInteger(limite) || limite < 5 || limite > 600)
    throw new ErrorDominio("El límite por minuto debe estar entre 5 y 600.", 400);
  const ips = leerIps(datos.ips_permitidas);

  const clientId = generarClientId();
  const secreto = generarClientSecret();
  const fila = await llamarProcedimiento<{ id_credencial: number; fecha_expiracion: string }>(
    "sp_api_crear_credencial",
    [
      nombre,
      contacto,
      clientId,
      clientId.substring(0, 12),
      hmacSecreto(secreto),
      JSON.stringify([PERMISO_SOLICITANTES]),
      limite,
      dias,
      ips.length ? ips : null,
      idUsuario,
    ],
    2
  );
  await registrarBitacora({
    direccion: "ADMIN",
    idCredencial: fila!.id_credencial,
    grupo: nombre,
    idUsuario,
    metodo: "POST",
    ruta: "admin/credenciales",
    codigo: 201,
    ip,
    inicio,
    detalle: `Credencial emitida · vigencia ${dias} días`,
  });
  return {
    id_credencial: fila!.id_credencial,
    client_id: clientId,
    client_secret: secreto,
    fecha_expiracion: fila!.fecha_expiracion,
  };
}

async function obtenerActiva(id: number) {
  const cred = await llamarFuncionFila<any>("fn_api_obtener_credencial", [id]);
  if (!cred) throw new ErrorDominio("La credencial no existe.", 404);
  if (!cred.estado) throw new ErrorDominio("La credencial ya está revocada.", 409);
  return cred;
}

export async function revocarCredencial(id: number, idUsuario: number, ip: string) {
  const inicio = Date.now();
  const cred = await obtenerActiva(id);
  await llamarProcedimiento("sp_api_revocar_credencial", [id, idUsuario]);
  await registrarBitacora({
    direccion: "ADMIN", idCredencial: id, grupo: cred.nombre_grupo, idUsuario,
    metodo: "PATCH", ruta: "admin/credenciales", codigo: 200, ip, inicio,
    detalle: "Credencial revocada y tokens anulados",
  });
}

export async function rotarSecreto(id: number, idUsuario: number, ip: string) {
  exigirApiConfigurada();
  const inicio = Date.now();
  const cred = await obtenerActiva(id);
  const secreto = generarClientSecret();
  await llamarProcedimiento("sp_api_rotar_secreto", [id, hmacSecreto(secreto)]);
  await registrarBitacora({
    direccion: "ADMIN", idCredencial: id, grupo: cred.nombre_grupo, idUsuario,
    metodo: "PATCH", ruta: "admin/credenciales", codigo: 200, ip, inicio,
    detalle: "Secreto rotado y tokens anulados",
  });
  return { client_id: cred.identificador_cliente, client_secret: secreto };
}

export async function listarBitacora(filtros: { direccion?: string | null; resultado?: string | null }) {
  const direccion = filtros.direccion && ["ENTRANTE", "SALIENTE", "ADMIN"].includes(filtros.direccion) ? filtros.direccion : null;
  const resultado = filtros.resultado === "exito" || filtros.resultado === "error" ? filtros.resultado : null;

  const [registros, resumen] = await Promise.all([
    llamarFuncion<any>("fn_api_listar_bitacora", [direccion, resultado]),
    llamarFuncionFila<any>("fn_api_resumen_bitacora_24h"),
  ]);
  return { registros, resumen_24h: resumen };
}
