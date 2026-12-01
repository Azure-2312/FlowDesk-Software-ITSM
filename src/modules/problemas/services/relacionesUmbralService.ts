import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

/**
 * Reglas de detección de candidatos a problema (Gestión de Problemas proactiva).
 * Una regla NO crea problemas: cuando un servicio, categoría, CI o código de
 * resolución acumula incidentes por encima del umbral, el grupo aparece en
 * Gestión de Problemas → Candidatos y el Gestor decide si lo convierte en problema.
 */

export const DIMENSIONES_UMBRAL = ["servicio", "categoria", "ci", "resolucion"] as const;
const PRIORIDADES = ["P1", "P2", "P3", "P4"];

interface DatosRegla {
  nombre: string;
  descripcion: string;
  agrupar_por: string;
  umbral_incidentes: number;
  ventana_horas: number;
  prioridad_minima: string;
  activa: boolean;
}

function entero(valor: unknown, min: number, max: number, campo: string): number {
  const n = Number(valor);
  if (!Number.isInteger(n) || n < min || n > max) {
    throw new ErrorDominio(`${campo} debe ser un número entero entre ${min} y ${max}.`);
  }
  return n;
}

function validarRegla(regla: any, base?: Partial<DatosRegla>): DatosRegla {
  const nombre = String(regla?.nombre ?? base?.nombre ?? "").trim();
  if (nombre.length < 3) throw new ErrorDominio("El nombre de la regla debe tener al menos 3 caracteres.");
  const agrupar = String(regla?.agrupar_por ?? base?.agrupar_por ?? "servicio");
  if (!(DIMENSIONES_UMBRAL as readonly string[]).includes(agrupar)) {
    throw new ErrorDominio("El criterio de agrupación no es válido.");
  }
  const prioridad = String(regla?.prioridad_minima ?? base?.prioridad_minima ?? "P4").toUpperCase();
  if (!PRIORIDADES.includes(prioridad)) throw new ErrorDominio("La prioridad mínima no es válida.");
  return {
    nombre: nombre.substring(0, 150),
    descripcion: String(regla?.descripcion ?? base?.descripcion ?? "").trim(),
    agrupar_por: agrupar,
    umbral_incidentes: entero(regla?.umbral_incidentes ?? base?.umbral_incidentes ?? 3, 1, 100, "El umbral de incidentes"),
    ventana_horas: entero(regla?.ventana_horas ?? base?.ventana_horas ?? 24, 1, 720, "La ventana de evaluación (horas)"),
    prioridad_minima: prioridad,
    activa: Boolean(regla?.activa ?? base?.activa ?? false),
  };
}

export async function listarReglasUmbral() {
  const reglas = await llamarFuncion<any>("fn_problema_regla_umbral_listar_relaciones_problemas");
  return { ok: true, reglas };
}

export async function crearReglaUmbral(regla: any) {
  const d = validarRegla(regla);
  const orden = await llamarFuncionFila<{ n: number }>("fn_problema_regla_umbral_maximo");
  const nueva = await llamarProcedimientoFila<any>("sp_problema_regla_umbral_crear_regla_umbral_crear", [d.nombre, d.descripcion, orden?.n ?? 1, d.activa, d.prioridad_minima, d.agrupar_por, d.umbral_incidentes, d.ventana_horas], 14);
  return { ok: true, regla: nueva };
}

export async function duplicarReglaUmbral(regla: any) {
  const id = Number(regla?.id_regla);
  if (!id) throw new ErrorDominio("ID de regla requerido");
  const orig = await llamarFuncionFila<any>("fn_problema_regla_umbral_obtener", [id]);
  if (!orig) throw new ErrorDominio("Regla no encontrada", 404);
  return crearReglaUmbral({ ...orig, nombre: `${orig.nombre} (Copia)`.substring(0, 150), activa: false });
}

export async function actualizarReglaUmbral(body: any) {
  const id = Number(body?.id_regla);
  if (!id) throw new ErrorDominio("ID de regla requerido");
  const actual = await llamarFuncionFila<any>("fn_problema_regla_umbral_obtener", [id]);
  if (!actual) throw new ErrorDominio("Regla no encontrada", 404);

  const d = validarRegla(body, actual);
  const actualizada = await llamarProcedimientoFila<any>("sp_problema_regla_umbral_actualizar", [d.nombre, d.descripcion, d.agrupar_por, d.umbral_incidentes, d.ventana_horas, d.prioridad_minima, d.activa, id], 14);
  return { ok: true, regla: actualizada };
}

export async function eliminarReglaUmbral(id: string) {
  const n = Number(id);
  if (!Number.isInteger(n) || n <= 0) throw new ErrorDominio("ID de regla inválido");
  await llamarProcedimiento("sp_problema_regla_umbral_eliminar_regla_umbral_eliminar", [n]);
  return { ok: true, mensaje: "Regla eliminada" };
}
