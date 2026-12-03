# Base de datos de FlowDesk

Esta carpeta crea la base de datos completa de FlowDesk en una base PostgreSQL vacía: un archivo por tipo de objeto. No hay migraciones ni scripts de corrección; cada archivo describe la base tal como está.

| Archivo | Qué crea | Contenido |
|---|---|---|
| **`01_tablas.sql`** | Tablas | 93 tablas con sus columnas, valores por defecto, llaves primarias, restricciones `UNIQUE` y `CHECK`; 82 secuencias y 48 índices. Activa la extensión `btree_gist`. |
| **`02_datos.sql`** | Datos | 10 784 filas: catálogos, menú, perfiles, usuarios, servicios, tickets, cambios, problemas, CMDB, activos, conocimiento, facturación e integraciones. Deja cada secuencia en su último valor. **Solo en local:** no se sube a git (ver abajo). |
| **`03_llaves_foraneas.sql`** | Relaciones | 206 llaves foráneas. Van después de los datos para que el orden de carga no importe. |
| **`04_funciones.sql`** | Funciones `fn_` | 431 funciones de lectura que la aplicación llama con `llamarFuncion` (`src/shared/lib/db.ts`). |
| **`05_procedimientos.sql`** | Procedimientos `sp_` | 203 procedimientos almacenados de escritura que la aplicación llama con `llamarProcedimiento`. |
| **`06_vistas.sql`** | Vistas | `vista_ticket`: el ticket con los datos de su subtipo (incidente o solicitud). |
| **`07_triggers.sql`** | Triggers | 4 funciones de trigger y sus 4 triggers: subtipo del ticket, bitácora inmutable de la API, archivos de comprobantes e importaciones de clientes. |
| **`08_permisos.sql`** | Permisos | Quita a los roles `anon` y `authenticated` de Supabase el permiso de ejecutar 622 rutinas: solo la aplicación las usa. |

## Cómo crear la base

Ejecuta los archivos **en orden, del 01 al 08**, en una base vacía. Cada uno va en una transacción: si algo falla, no deja nada a medias.

**Con `psql`** (recomendado; `02_datos.sql` pesa unos 2 MB):

```bash
for f in db/0*.sql; do psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f "$f" || break; done
```

**En Supabase:** en el *SQL Editor*, pega y ejecuta cada archivo en orden. Si el editor rechaza `02_datos.sql` por su tamaño, ejecútalo con `psql` usando la cadena de conexión del proyecto (*Project Settings → Database*).

## Los datos no están en el repositorio

`02_datos.sql` contiene los datos reales de la base, entre ellos los de las personas registradas (DNI, celular, correos y foto de perfil). Por eso está en `.gitignore`: existe solo en el equipo que lo generó. Para obtenerlo, expórtalo desde Supabase (ver *Cómo regenerar estos archivos*).

Sin ese archivo, los demás crean la base completa pero vacía (sin perfiles, menú ni usuarios, así que nadie podrá iniciar sesión): ejecuta `01`, `03`, `04`, `05`, `06`, `07` y `08`, en ese orden.

## Lo que no se incluye en los datos

- **Tokens temporales de la API** (`api_token_acceso`): caducan en minutos; la tabla se crea vacía.
- **Ruta de la cuenta de Nubefact**: en `configuracion_sistema`, clave `integracion_nubefact`, la ruta queda como `RUTA-DE-TU-CUENTA-NUBEFACT`. Reemplázala por la de tu cuenta. El token va en la variable `NUBEFACT_TOKEN`.
- **Secretos**: las claves de usuario (bcrypt) y los secretos de la API ya están guardados como hash; la aplicación necesita `JWT_SECRET`, `API_KEY_SALT` y las demás variables de `.env.local`.

## Cómo regenerar estos archivos

Cuando la base cambie, vuelve a exportarla. El script lee el catálogo de PostgreSQL (las mismas funciones que usa `pg_dump`), así que funciona con cualquier versión del servidor:

```bash
DATABASE_URL="postgresql://..." node scripts/exportar_base_de_datos.js
```

Reescribe los ocho archivos de esta carpeta, incluido `02_datos.sql`, que git ignora.

## Comprobación

Los archivos se probaron creando una base vacía en PostgreSQL 16 y comparándola con la base de Supabase (PostgreSQL 17): coinciden las tablas, columnas, restricciones, índices, secuencias, el código de todas las rutinas, los triggers, la vista, los permisos y el contenido de todas las tablas, salvo los tokens temporales y la ruta de Nubefact descritos arriba.
