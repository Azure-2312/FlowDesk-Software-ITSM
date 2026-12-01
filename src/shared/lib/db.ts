import { Pool, PoolClient } from "pg";

// Un "Pool" mantiene varias conexiones abiertas y las reutiliza,
// en vez de abrir/cerrar una conexión nueva en cada consulta (muy lento).
//
// En desarrollo, Next.js recarga el código muy seguido (hot reload), y si
// creáramos un Pool nuevo cada vez, se nos acabarían las conexiones
// permitidas por Supabase. Por eso lo guardamos en una variable global.

declare global {
  // eslint-disable-next-line no-var
  var _pgPool: Pool | undefined;
}

const dbUrl = process.env.DATABASE_URL || "";
const esLocal =
  !dbUrl ||
  dbUrl.includes("localhost") ||
  dbUrl.includes("127.0.0.1") ||
  dbUrl.includes("::1") ||
  dbUrl.includes("sslmode=disable");

export const pool =
  global._pgPool ??
  new Pool({
    connectionString: dbUrl,
    ssl: esLocal ? false : { rejectUnauthorized: false }, // Supabase / remoto requiere SSL; PostgreSQL local no soporta SSL
    // En hosting serverless (Vercel) cada instancia abre su propio pool: pocas
    // conexiones y liberación rápida para no agotar el pooler de Supabase (puerto 6543).
    max: process.env.VERCEL ? 3 : 10,
    idleTimeoutMillis: process.env.VERCEL ? 10_000 : 30_000,
  });

// Se reutiliza entre recargas (desarrollo) y entre invocaciones de la misma instancia (Vercel).
global._pgPool = pool;

/**
 * Helper para ejecutar una consulta SQL con parámetros.
 * Usar siempre placeholders ($1, $2, ...) y nunca concatenar texto del
 * usuario directo en el SQL, para evitar inyección SQL.
 *
 * Ejemplo:
 *   const { rows } = await query("SELECT * FROM usuario WHERE id_usuario = $1", [5]);
 */
export async function query<T = any>(text: string, params: any[] = []): Promise<T[]> {
  const resultado = await pool.query(text, params);
  return resultado.rows as T[];
}

/**
 * Helper para obtener una sola fila o null.
 */
export async function queryRow<T = any>(text: string, params: any[] = []): Promise<T | null> {
  const rows = await query<T>(text, params);
  return rows.length > 0 ? rows[0] : null;
}

/** Cualquiera que pueda ejecutar SQL: el pool o la conexión de una transacción. */
type Ejecutor = Pick<PoolClient, "query">;

function marcadores(n: number): string {
  return Array.from({ length: n }, (_, i) => `$${i + 1}`).join(", ");
}

/**
 * Lee datos con una función de la base (fn_...). Devuelve todas las filas.
 * Dentro de una transacción, pasar su conexión en `cliente`.
 */
export async function llamarFuncion<T = any>(nombre: string, params: any[] = [], cliente?: Ejecutor): Promise<T[]> {
  if (!/^fn_[a-z0-9_]+$/.test(nombre)) throw new Error(`Función no válida: ${nombre}`);
  const r = await (cliente ?? pool).query(`SELECT * FROM ${nombre}(${marcadores(params.length)})`, params);
  return r.rows as T[];
}

/** Igual que llamarFuncion, pero devuelve una sola fila o null. */
export async function llamarFuncionFila<T = any>(nombre: string, params: any[] = [], cliente?: Ejecutor): Promise<T | null> {
  return (await llamarFuncion<T>(nombre, params, cliente))[0] ?? null;
}

/**
 * Modifica datos con un procedimiento de la base (sp_...). `salidas` es la
 * cantidad de parámetros OUT; si los hay, devuelve la fila con sus valores.
 */
export async function llamarProcedimiento<T = any>(
  nombre: string,
  params: any[] = [],
  salidas = 0,
  cliente?: Ejecutor
): Promise<T | null> {
  if (!/^sp_[a-z0-9_]+$/.test(nombre)) throw new Error(`Procedimiento no válido: ${nombre}`);
  const args = [marcadores(params.length), ...Array(salidas).fill("NULL")].filter(Boolean).join(", ");
  const r = await (cliente ?? pool).query(`CALL ${nombre}(${args})`, params);
  return (r.rows?.[0] as T) ?? null;
}

/** Comprueba que la base responde. */
export async function baseDisponible(): Promise<boolean> {
  try {
    await pool.query("SELECT 1");
    return true;
  } catch {
    return false;
  }
}

/**
 * Ejecuta varias consultas como una sola operación "todo o nada".
 * Ejemplo de uso: crear un usuario Y asignarle sus perfiles — si falla
 * cualquiera de los dos pasos, ninguno queda guardado (ROLLBACK).
 */
export async function transaccion<T>(fn: (client: PoolClient) => Promise<T>): Promise<T> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    const resultado = await fn(client);
    await client.query("COMMIT");
    return resultado;
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}
