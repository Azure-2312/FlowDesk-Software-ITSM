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

/** Cualquiera que pueda ejecutar SQL: el pool o la conexión de una transacción. */
type Ejecutor = Pick<PoolClient, "query">;

function marcadores(n: number): string {
  return Array.from({ length: n }, (_, i) => `$${i + 1}`).join(", ");
}

// Columnas que devuelve cada función, por su nombre: las de su RETURNS TABLE
// (o parámetros OUT), las de la tabla de su RETURNS SETOF tabla o, si devuelve
// un solo valor, la columna que lleva el nombre de la función.
const SQL_COLUMNAS_FUNCION = `
  SELECT COALESCE(
           (SELECT string_agg(quote_ident(x.nombre), ', ' ORDER BY x.posicion)
              FROM unnest(p.proargnames, p.proargmodes) WITH ORDINALITY AS x(nombre, modo, posicion)
             WHERE x.modo IN ('o', 'b', 't')),
           (SELECT string_agg(quote_ident(a.attname), ', ' ORDER BY a.attnum)
              FROM pg_type t
              JOIN pg_attribute a ON a.attrelid = t.typrelid AND a.attnum > 0 AND NOT a.attisdropped
             WHERE t.oid = p.prorettype AND t.typrelid <> 0),
           quote_ident(p.proname)) AS columnas
    FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace AND p.prokind = 'f' AND p.proname = $1`;

// Se consulta una vez por función y se guarda unos minutos. Si una migración
// agrega columnas a una función, la aplicación las toma sin reiniciar (antes se
// guardaba mientras el proceso vivía y las columnas nuevas no llegaban nunca).
const VIGENCIA_COLUMNAS_MS = 2 * 60 * 1000;
const columnasPorFuncion = new Map<string, Promise<string>>();
const leidasEn = new Map<string, number>();

function columnasDe(nombre: string): Promise<string> {
  let columnas = columnasPorFuncion.get(nombre);
  if (columnas && Date.now() - (leidasEn.get(nombre) ?? 0) > VIGENCIA_COLUMNAS_MS) {
    columnas = undefined;
  }
  if (!columnas) {
    leidasEn.set(nombre, Date.now());
    columnas = pool.query<{ columnas: string }>(SQL_COLUMNAS_FUNCION, [nombre]).then((r) => {
      if (!r.rows[0]) throw new Error(`La función ${nombre} no existe en la base`);
      return r.rows[0].columnas;
    });
    columnas.catch(() => columnasPorFuncion.delete(nombre));
    columnasPorFuncion.set(nombre, columnas);
  }
  return columnas;
}

/**
 * Lee datos con una función de la base (fn_...). Devuelve todas las filas.
 * Pide las columnas por su nombre (sin SELECT *).
 * Dentro de una transacción, pasar su conexión en `cliente`.
 */
export async function llamarFuncion<T = any>(nombre: string, params: any[] = [], cliente?: Ejecutor): Promise<T[]> {
  if (!/^fn_[a-z0-9_]+$/.test(nombre)) throw new Error(`Función no válida: ${nombre}`);
  const consultar = async () =>
    (await (cliente ?? pool).query(`SELECT ${await columnasDe(nombre)} FROM ${nombre}(${marcadores(params.length)})`, params)).rows as T[];
  try {
    return await consultar();
  } catch (error: any) {
    // 42703 = columna inexistente: la función cambió desde que se guardaron sus columnas.
    if (error?.code !== "42703") throw error;
    columnasPorFuncion.delete(nombre);
    return consultar();
  }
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

/** Igual que llamarProcedimiento, pero devuelve null si no se modificó ninguna fila. */
export async function llamarProcedimientoFila<T = any>(
  nombre: string,
  params: any[],
  salidas: number,
  cliente?: Ejecutor
): Promise<T | null> {
  const fila = await llamarProcedimiento<any>(nombre, params, salidas, cliente);
  return fila && Object.values(fila).some((valor) => valor !== null) ? (fila as T) : null;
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
 * Ejecuta varias rutinas como una sola operación "todo o nada".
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
