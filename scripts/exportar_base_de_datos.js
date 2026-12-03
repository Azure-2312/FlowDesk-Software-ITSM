// Exporta la base de datos indicada en DATABASE_URL a los scripts de db/, uno por
// tipo de objeto: tablas, datos, llaves foráneas, funciones, procedimientos,
// vistas, triggers y permisos. Lee el catálogo de PostgreSQL (las mismas
// funciones que usa pg_dump), así que sirve con cualquier versión del servidor.
// Uso:  DATABASE_URL="postgresql://..." node scripts/exportar_base_de_datos.js
const path = require("path");
const fs = require("fs");
const { Client } = require("pg");

const SALIDA = process.argv[2] || path.join(__dirname, "..", "db");
const HOY = new Date().toLocaleDateString("es-PE", { day: "2-digit", month: "2-digit", year: "numeric" });
const NO_EXTENSION = `NOT EXISTS (SELECT 1 FROM pg_depend d WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.deptype = 'e')`;
const TABLAS_SIN_DATOS = new Set(["api_token_acceso"]); // tokens temporales: caducan en minutos

const q = (id) => '"' + id.replace(/"/g, '""') + '"';
const ident = (id) => (/^[a-z_][a-z0-9_]*$/.test(id) ? id : q(id));

function cabecera(numero, titulo, lineas) {
  const barra = "-- " + "=".repeat(76);
  return [barra, `-- ${numero} · ${titulo}`, "-- " + "-".repeat(76), ...lineas.map((l) => (l ? "-- " + l : "--")), barra, ""].join("\n");
}

(async () => {
  if (!process.env.DATABASE_URL) throw new Error("Define DATABASE_URL con la base de origen.");
  // Supabase exige SSL; un PostgreSQL local (localhost) no lo tiene.
  const local = /@(localhost|127\.0\.0\.1)[:/]/.test(process.env.DATABASE_URL);
  const db = new Client({ connectionString: process.env.DATABASE_URL, ssl: local ? false : { rejectUnauthorized: false } });
  await db.connect();
  await db.query("SET TimeZone = 'UTC'; SET DateStyle = 'ISO, YMD'; SET IntervalStyle = 'postgres'; SET extra_float_digits = 3; SET bytea_output = 'hex'");
  const rows = async (sql, p) => (await db.query(sql, p)).rows;

  // ---------- Tablas ----------
  const tablas = await rows(`SELECT c.oid, c.relname, c.relrowsecurity, c.relforcerowsecurity, obj_description(c.oid, 'pg_class') AS comentario
                               FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r' ORDER BY c.relname`);
  const columnas = await rows(`SELECT a.attrelid AS oid, a.attname, format_type(a.atttypid, a.atttypmod) AS tipo, a.attnotnull,
                                      pg_get_expr(d.adbin, d.adrelid) AS defecto, col_description(a.attrelid, a.attnum) AS comentario,
                                      CASE WHEN a.attcollation <> t.typcollation THEN co.collname END AS collation
                                 FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_type t ON t.oid = a.atttypid
                                 LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
                                 LEFT JOIN pg_collation co ON co.oid = a.attcollation
                                WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r' AND a.attnum > 0 AND NOT a.attisdropped
                                ORDER BY a.attrelid, a.attnum`);
  const restricciones = await rows(`SELECT conrelid AS oid, conname, contype, pg_get_constraintdef(oid) AS def
                                      FROM pg_constraint WHERE connamespace = 'public'::regnamespace AND contype IN ('p','u','c','f','x')
                                      ORDER BY conrelid, CASE contype WHEN 'p' THEN 0 WHEN 'u' THEN 1 WHEN 'x' THEN 2 WHEN 'c' THEN 3 ELSE 4 END, conname`);
  const indices = await rows(`SELECT i.indrelid AS oid, ic.relname, pg_get_indexdef(i.indexrelid) AS def
                                FROM pg_index i JOIN pg_class ic ON ic.oid = i.indexrelid JOIN pg_class c ON c.oid = i.indrelid
                               WHERE c.relnamespace = 'public'::regnamespace AND c.relkind = 'r'
                                 AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.indexrelid AND k.contype IN ('p','u','x'))
                               ORDER BY c.relname, ic.relname`);
  const secuencias = await rows(`SELECT sequencename, data_type::text AS tipo, start_value, min_value, max_value, increment_by, cycle, cache_size, last_value
                                   FROM pg_sequences WHERE schemaname = 'public' ORDER BY sequencename`);
  const duenosSecuencia = await rows(`SELECT s.relname AS secuencia, t.relname AS tabla, a.attname AS columna
                                        FROM pg_depend d JOIN pg_class s ON s.oid = d.objid AND s.relkind = 'S'
                                        JOIN pg_class t ON t.oid = d.refobjid JOIN pg_attribute a ON a.attrelid = t.oid AND a.attnum = d.refobjsubid
                                       WHERE d.deptype = 'a' AND s.relnamespace = 'public'::regnamespace ORDER BY 1`);
  const extensiones = await rows(`SELECT extname FROM pg_extension WHERE extnamespace = 'public'::regnamespace ORDER BY 1`);

  const porTabla = (lista) => { const m = new Map(); for (const r of lista) { if (!m.has(r.oid)) m.set(r.oid, []); m.get(r.oid).push(r); } return m; };
  const colsDe = porTabla(columnas), consDe = porTabla(restricciones), idxDe = porTabla(indices);

  // Los CHECK que llaman a funciones propias van después de las funciones (no hay ninguno hoy, pero no se pierden si aparecen).
  const checkConFuncion = (r) => r.contype === "c" && /\bfn_\w+\s*\(/.test(r.def);

  let t = cabecera("01", "TABLAS", [
    "Crea las tablas de FlowDesk con sus columnas, valores por defecto, llaves primarias,",
    "restricciones UNIQUE y CHECK, secuencias e índices. Las llaves foráneas van en",
    "03_llaves_foraneas.sql, después de cargar los datos.",
    "",
    `Generado desde la base en producción el ${HOY}. Ejecutar en una base vacía.`,
  ]);
  t += "\nSET client_encoding = 'UTF8';\nSET client_min_messages = warning;\n\nBEGIN;\n\n";
  for (const e of extensiones) t += `CREATE EXTENSION IF NOT EXISTS ${ident(e.extname)} WITH SCHEMA public;\n`;
  t += `\n-- Secuencias ${"-".repeat(66)}\n`;
  for (const s of secuencias) {
    t += `CREATE SEQUENCE public.${ident(s.sequencename)} AS ${s.tipo} START WITH ${s.start_value} INCREMENT BY ${s.increment_by} MINVALUE ${s.min_value} MAXVALUE ${s.max_value} CACHE ${s.cache_size}${s.cycle ? " CYCLE" : ""};\n`;
  }
  let nIndices = 0;
  for (const tb of tablas) {
    t += `\n-- ${tb.relname} ${"-".repeat(Math.max(3, 75 - tb.relname.length))}\n`;
    const partes = (colsDe.get(tb.oid) || []).map((c) =>
      `  ${ident(c.attname)} ${c.tipo}${c.collation ? ` COLLATE ${q(c.collation)}` : ""}${c.defecto != null ? ` DEFAULT ${c.defecto}` : ""}${c.attnotnull ? " NOT NULL" : ""}`);
    for (const r of consDe.get(tb.oid) || []) {
      if (r.contype === "f" || checkConFuncion(r)) continue;
      partes.push(`  CONSTRAINT ${ident(r.conname)} ${r.def}`);
    }
    t += `CREATE TABLE public.${ident(tb.relname)} (\n${partes.join(",\n")}\n);\n`;
    for (const i of idxDe.get(tb.oid) || []) { t += i.def + ";\n"; nIndices++; }
    if (tb.relrowsecurity) t += `ALTER TABLE public.${ident(tb.relname)} ENABLE ROW LEVEL SECURITY;\n`;
    if (tb.relforcerowsecurity) t += `ALTER TABLE public.${ident(tb.relname)} FORCE ROW LEVEL SECURITY;\n`;
    if (tb.comentario) t += `COMMENT ON TABLE public.${ident(tb.relname)} IS ${lit(tb.comentario)};\n`;
    for (const c of colsDe.get(tb.oid) || []) if (c.comentario) t += `COMMENT ON COLUMN public.${ident(tb.relname)}.${ident(c.attname)} IS ${lit(c.comentario)};\n`;
  }
  t += `\n-- Cada secuencia pertenece a su columna ${"-".repeat(40)}\n`;
  for (const d of duenosSecuencia) t += `ALTER SEQUENCE public.${ident(d.secuencia)} OWNED BY public.${ident(d.tabla)}.${ident(d.columna)};\n`;
  t += "\nCOMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "01_tablas.sql"), t);

  // ---------- Datos ----------
  let dt = cabecera("02", "DATOS", [
    "Carga los datos de todas las tablas: catálogos, menús, perfiles, usuarios, servicios,",
    "tickets, cambios, problemas, CMDB, activos, conocimiento, facturación e integraciones.",
    "Las claves de usuario y los secretos de la API están guardados como hash.",
    "No se cargan los tokens temporales de la API (api_token_acceso): caducan en minutos.",
    "La ruta de la cuenta de Nubefact (configuracion_sistema, clave integracion_nubefact)",
    "queda como marcador: reemplázala por la de tu cuenta.",
    "",
    `Generado desde la base en producción el ${HOY}. Requiere 01.`,
  ]);
  dt += "\nSET client_encoding = 'UTF8';\nSET client_min_messages = warning;\n\nBEGIN;\n";
  let totalFilas = 0;
  const conteos = {};
  for (const tb of tablas) {
    if (TABLAS_SIN_DATOS.has(tb.relname)) continue;
    const cols = (colsDe.get(tb.oid) || []).map((c) => c.attname);
    const pk = (consDe.get(tb.oid) || []).find((r) => r.contype === "p");
    const orden = pk ? pk.def.replace(/^PRIMARY KEY \((.*)\)$/, "$1") : cols.map(ident).join(", ");
    const sel = `SELECT '(' || ${cols.map((c) => `quote_nullable(${ident(c)})`).join(" || ', ' || ")} || ')' AS v FROM public.${ident(tb.relname)} ORDER BY ${orden}`;
    let filas = (await rows(sel)).map((r) => r.v);
    if (tb.relname === "configuracion_sistema") {
      filas = filas.map((f) => f.replace(/(api\.nubefact\.com\/api\/v1\/)[0-9a-f-]{36}/gi, "$1RUTA-DE-TU-CUENTA-NUBEFACT"));
    }
    conteos[tb.relname] = filas.length;
    if (!filas.length) continue;
    totalFilas += filas.length;
    dt += `\n-- ${tb.relname} (${filas.length}) ${"-".repeat(Math.max(3, 70 - tb.relname.length - String(filas.length).length))}\n`;
    for (let i = 0; i < filas.length; i += 100) {
      dt += `INSERT INTO public.${ident(tb.relname)} (${cols.map(ident).join(", ")}) VALUES\n  ${filas.slice(i, i + 100).join(",\n  ")};\n`;
    }
  }
  dt += `\n-- Las secuencias siguen desde el último valor usado ${"-".repeat(27)}\n`;
  dt += "DO $$\nBEGIN\n";
  for (const s of secuencias) if (s.last_value != null) dt += `  PERFORM setval('public.${ident(s.sequencename)}', ${s.last_value}, true);\n`;
  dt += "END $$;\n\nCOMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "02_datos.sql"), dt);

  // ---------- Llaves foráneas ----------
  const fks = restricciones.filter((r) => r.contype === "f" || checkConFuncion(r));
  const nombreTabla = new Map(tablas.map((x) => [x.oid, x.relname]));
  let fk = cabecera("03", "LLAVES FORÁNEAS", [
    "Relaciona las tablas entre sí. Va después de los datos para que el orden de carga",
    "no importe; al crearlas, PostgreSQL comprueba que todos los datos las cumplen.",
    "",
    `Generado desde la base en producción el ${HOY}. Requiere 01 y 02.`,
  ]);
  fk += "\nSET client_min_messages = warning;\n\nBEGIN;\n\n";
  let anterior = null;
  for (const r of fks.sort((a, b) => nombreTabla.get(a.oid).localeCompare(nombreTabla.get(b.oid)) || a.conname.localeCompare(b.conname))) {
    const tn = nombreTabla.get(r.oid);
    if (tn !== anterior) { fk += `${anterior ? "\n" : ""}-- ${tn}\n`; anterior = tn; }
    fk += `ALTER TABLE ONLY public.${ident(tn)} ADD CONSTRAINT ${ident(r.conname)} ${r.def};\n`;
  }
  fk += "\nCOMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "03_llaves_foraneas.sql"), fk);

  // ---------- Funciones y procedimientos ----------
  const rutinas = await rows(`SELECT p.oid, p.proname, p.prokind, p.prorettype = 'trigger'::regtype AS es_trigger,
                                     pg_get_functiondef(p.oid) AS def, pg_get_function_identity_arguments(p.oid) AS args,
                                     EXISTS (SELECT 1 FROM aclexplode(COALESCE(p.proacl, acldefault('f', p.proowner))) e WHERE e.grantee = 0 AND e.privilege_type = 'EXECUTE') AS publica
                                FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND ${NO_EXTENSION}
                               ORDER BY p.proname, pg_get_function_identity_arguments(p.oid)`);
  const escribirRutinas = (archivo, numero, titulo, descripcion, lista) => {
    let s = cabecera(numero, titulo, [...descripcion, "", `${lista.length} rutinas, en orden alfabético. Generado desde la base en producción el ${HOY}.`]);
    s += "\nSET client_encoding = 'UTF8';\nSET client_min_messages = warning;\n-- Las rutinas se llaman entre sí: no se valida su cuerpo al crearlas, sino al usarlas.\nSET check_function_bodies = false;\n\nBEGIN;\n\n";
    for (const r of lista) s += r.def.trim() + ";\n\n";
    s += "COMMIT;\n";
    fs.writeFileSync(path.join(SALIDA, archivo), s);
  };
  const funciones = rutinas.filter((r) => r.prokind === "f" && !r.es_trigger);
  const procedimientos = rutinas.filter((r) => r.prokind === "p");
  const fnTrigger = rutinas.filter((r) => r.es_trigger);
  escribirRutinas("04_funciones.sql", "04", "FUNCIONES (fn_)", [
    "Funciones de lectura que usa la aplicación a través de llamarFuncion en",
    "src/shared/lib/db.ts. Devuelven filas y no modifican datos. Requiere 01.",
  ], funciones);
  escribirRutinas("05_procedimientos.sql", "05", "PROCEDIMIENTOS ALMACENADOS (sp_)", [
    "Procedimientos de escritura que usa la aplicación a través de llamarProcedimiento",
    "en src/shared/lib/db.ts. Devuelven sus resultados en parámetros OUT. Requiere 01.",
  ], procedimientos);

  // ---------- Vistas ----------
  const vistas = await rows(`SELECT relname, pg_get_viewdef(oid, true) AS def FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'v' ORDER BY relname`);
  let v = cabecera("06", "VISTAS", ["Vistas de consulta. Requiere 01.", "", `Generado desde la base en producción el ${HOY}.`]);
  v += "\nBEGIN;\n\n";
  for (const x of vistas) v += `CREATE OR REPLACE VIEW public.${ident(x.relname)} AS\n${x.def.replace(/;\s*$/, "")};\n\n`;
  v += "COMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "06_vistas.sql"), v);

  // ---------- Triggers ----------
  const triggers = await rows(`SELECT c.relname, t.tgname, pg_get_triggerdef(t.oid, true) AS def FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
                                WHERE c.relnamespace = 'public'::regnamespace AND NOT t.tgisinternal ORDER BY c.relname, t.tgname`);
  let tr = cabecera("07", "TRIGGERS", [
    "Funciones de trigger y los triggers que las disparan. Van al final para que no",
    "actúen sobre la carga de datos de 02. Requiere 01.",
    "",
    `Generado desde la base en producción el ${HOY}.`,
  ]);
  tr += "\nSET client_min_messages = warning;\n\nBEGIN;\n\n-- Funciones de trigger\n\n";
  for (const r of fnTrigger) tr += r.def.trim() + ";\n\n";
  tr += "-- Triggers\n\n";
  for (const x of triggers) tr += x.def + ";\n\n";
  tr += "COMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "07_triggers.sql"), tr);

  // ---------- Permisos ----------
  // Sin permisos explícitos (proacl nulo), PostgreSQL deja ejecutar a todos: acldefault lo tiene en cuenta.
  const cerradas = rutinas.filter((r) => !r.publica);
  let pe = cabecera("08", "PERMISOS", [
    "Solo la aplicación ejecuta las rutinas. Supabase publica las rutinas de \"public\" en",
    "su API REST para los roles anon y authenticated; aquí se les quita ese permiso.",
    "Las tablas conservan los permisos que Supabase da por defecto.",
    "",
    `${cerradas.length} rutinas cerradas. Generado desde la base en producción el ${HOY}. Requiere 04, 05 y 07.`,
  ]);
  pe += "\nBEGIN;\n\nDO $$\nDECLARE firma TEXT; rol TEXT;\nBEGIN\n  FOREACH firma IN ARRAY ARRAY[\n";
  pe += cerradas.map((r) => `    ${lit(`public.${ident(r.proname)}(${r.args})`)}`).join(",\n");
  pe += "\n  ] LOOP\n    EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', firma);\n    FOREACH rol IN ARRAY ARRAY['anon', 'authenticated'] LOOP\n      IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = rol) THEN\n        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', firma, rol);\n      END IF;\n    END LOOP;\n  END LOOP;\nEND $$;\n\nCOMMIT;\n";
  fs.writeFileSync(path.join(SALIDA, "08_permisos.sql"), pe);

  console.log(JSON.stringify({
    tablas: tablas.length, columnas: columnas.length, secuencias: secuencias.length, indices: nIndices,
    restricciones_en_tablas: restricciones.length - fks.length, llaves_foraneas: fks.length,
    funciones: funciones.length, procedimientos: procedimientos.length, funciones_trigger: fnTrigger.length,
    triggers: triggers.length, vistas: vistas.length, rutinas_cerradas: cerradas.length, filas: totalFilas,
  }, null, 2));
  await db.end();
})().catch((e) => { console.error(e.message); process.exit(1); });

function lit(s) { return "'" + String(s).replace(/'/g, "''") + "'"; }
