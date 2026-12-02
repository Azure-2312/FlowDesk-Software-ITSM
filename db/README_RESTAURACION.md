# 🛡️ Guía de Restauración y Disaster Recovery — FlowDesk BD

Esta carpeta contiene la arquitectura consolidada de la base de datos de **FlowDesk ITSM v2.0**.
Si Supabase presenta caídas, se cambia de instancia en la nube o se desea desplegar el sistema en un PostgreSQL local o en Docker, se deben ejecutar estos archivos en orden secuencial (`01` a `24`).

---

## 📁 Estructura de Archivos

| Archivo | Descripción | Contenido Clave |
| :--- | :--- | :--- |
| **`01_schema_completo.sql`** | Esquema DDL maestro consolidado | 129 tablas, llaves primarias, llaves foráneas, checks, vistas e índices |
| **`02_stored_procedures.sql`** | Lógica de negocio y seguridad en motor BD | 4 procedimientos almacenados que usa la aplicación (`sp_crear_ticket`, `sp_resolver_aprobacion_ticket`, `sp_cambiar_estado_ticket`, `sp_evaluar_csat_ticket`; `CREATE PROCEDURE`, se invocan con `CALL`), la función `fn_calcular_prioridad_itil` y los triggers (`trg_`) con su función `fn_`. Idempotente y en una sola transacción: para pasar una base existente a esta versión basta con volver a ejecutarlo. Requiere PostgreSQL 14 o superior. |
| **`03_seed_data.sql`** | Catálogos iniciales y datos base | 10 perfiles, 150+ opciones de menú jerárquico, usuario admin, servicios y credenciales API |
| **`04_menu_y_configuracion.sql`** | Menú vigente, permisos/vistas por perfil y `configuracion_sistema` | Se genera desde la BD real con `DATABASE_URL="..." node scripts/exportar_menu_actual.js`. **Sin este archivo el menú de `03` es el anterior a la reestructuración y el admin cae en 403.** |
| **`05_vista_umbral_problemas.sql`** | Pestaña "Umbral de recurrencia" en Problemas → Configuración | Idempotente |
| **`06_facturacion_electronica_proveedores.sql`** | Integración SUNAT vía Nubefact (proveedor autorizado) para comprobantes de proveedores de activos | RUC y razón social en `proveedor_ti`, tablas `comprobante_proveedor` (+ detalle y bitácora), clave `integracion_nubefact`, menú *Activos → Comprobantes electrónicos* (#21276) y vistas por perfil (9 registro/consulta, 5 conformidad, 6 consulta). Idempotente. Requiere `NUBEFACT_TOKEN` en el entorno; la ruta de la cuenta se registra en la pantalla de configuración. |
| **`07_api_integraciones_seguras.sql`** | API de Solicitantes para otros equipos y consumo de la API de clientes del Equipo 10 | Credenciales con `client_id`, vigencia, IPs permitidas y rotación; tabla `api_token_acceso` (tokens temporales hasheados); columnas `direccion`/`id_usuario`/`detalle` en la bitácora inmutable `api_log_auditoria`; clave `integracion_equipo10_clientes`; menú *Plataforma → Integraciones API* (#21277, solo Administrador). Revoca las claves del esquema anterior. Idempotente. Requiere `API_KEY_SALT` (≥ 32 caracteres) y `EQUIPO10_API_KEY`. |
| **`08_comprobantes_archivos.sql`** | Archivo propio de los comprobantes electrónicos | Tabla `comprobante_proveedor_archivo` con el XML firmado, el CDR de SUNAT y el PDF de cada comprobante, su huella SHA-256 y un trigger que impide modificarlos o borrarlos. Requiere `06`. Idempotente. |
| **`09_vista_en_atencion_bandejas.sql`** | Pestaña "En atención" en las bandejas | Vistas por perfil. Idempotente. |
| **`10_incidentes_mayores_y_limpieza.sql`** | Incidentes mayores unificados y limpieza | Estados, severidad y reglas de umbral. Idempotente, en una transacción. |
| **`11_cambio_desde_solicitud.sql`** | Cambio (RFC) originado por una solicitud | Columna `cambio.id_solicitud_origen`. Idempotente. |
| **`12_ciclo_vida_activos.sql`** | El Aprobador decide las bajas por monto | Menú y pestañas de *Centro de aprobaciones* (#21275). Idempotente. |
| **`13_aprobaciones_del_aprobador.sql`** | Pantallas del Aprobador | Cierre de problemas mayores (#21278) y renovaciones de licencias. Requiere `12`. Idempotente. |
| **`14_importacion_clientes_externos.sql`** | Importación de los clientes del Equipo 10 como Solicitantes | Tabla inmutable `api_importacion_usuario` con el resultado de cada fila. Requiere `07`. Idempotente. |
| **`15_ruc_proveedor_unico.sql`** | RUC del proveedor en `proveedor_ti.ruc` | Pasa los RUC que estaban en observaciones y agrega la regla de formato. Requiere `06`. Idempotente. |
| **`16_rutinas_integraciones.sql`** | Integraciones sin SQL en el código | 14 funciones `fn_` y 9 procedimientos `sp_`, y nombres en español (`api_log_auditoria` pasa a `api_bitacora`, entre otros). Después de este ya no se ejecuta `07`. Requiere `07` y `14`. Idempotente. |
| **`17_rutinas_tickets.sql`** | Tickets, solicitudes y aprobaciones sin SQL en el código | 44 funciones `fn_` y 3 procedimientos `sp_`; `servicio_workflow_paso` pasa a `servicio_flujo_paso`. Requiere `02`, `10` y `11`. Idempotente. |
| **`18_rutinas_servicios.sql`** | Servicios, categorías, SLA y supervisión sin SQL en el código | 34 funciones `fn_` y 15 procedimientos `sp_`; `sla_default_*` pasa a `sla_predeterminado_*`. Requiere `17`. Idempotente. |
| **`19_rutinas_conocimiento.sql`** | Base de conocimiento sin SQL en el código | 14 funciones `fn_` y 9 procedimientos `sp_`; `articulo_conocimiento_feedback` pasa a `articulo_conocimiento_valoracion`. Requiere `18`. Idempotente. |
| **`20_rutinas_seguridad_usuarios.sql`** | Inicio de sesión, usuarios, perfiles, menú, notificaciones, organización y auditoría sin SQL en el código | 68 funciones `fn_` y 34 procedimientos `sp_`; `log_auditoria_sistema` pasa a `auditoria_sistema` y `log_acceso` a `registro_acceso`. Requiere `17` y `18`. Idempotente. |
| **`21_rutinas_operacion_plataforma.sql`** | Paneles, configuración, auditoría, menú y salud del sistema sin SQL en el código | 25 funciones `fn_` y 11 procedimientos `sp_`. Requiere `20`. Idempotente. |
| **`22_rutinas_facturacion_incidentes_reportes.sql`** | Facturación, proveedores, incidentes mayores y reportes sin SQL en el código | 38 funciones `fn_` y 13 procedimientos `sp_`. Renombra `hash_sha256` a `huella_sha256`. Requiere `21`. Idempotente. |
| **`23_rutinas_cmdb_activos_cambios_problemas.sql`** | CMDB, activos, cambios y problemas sin SQL en el código | 339 funciones `fn_` y 185 procedimientos `sp_`. Renombra a español las columnas que quedaban en inglés. Requiere `22`. Idempotente. |
| **`24_limpieza_rutinas_sin_uso.sql`** | Limpieza de rutinas sin uso | Borra 163 rutinas (112 `fn_` y 51 `sp_`) que el código dejó de llamar al eliminarse pantallas y API sin uso. No toca tablas ni datos. Requiere `23`. Idempotente. |
| **`EJECUTAR_EN_SUPABASE.sql`** | Lo pendiente en un solo script | Contiene `24`, en una transacción. Solo para una base existente; en una base nueva se ejecutan `01` a `24`. |
| **`archive/migrations_historicas.zip`** | Respaldo histórico | Las 67 migraciones incrementales previas comprimidas para trazabilidad |

---

## 🚀 Cómo Restaurar la Base de Datos desde Cero

### Opción A: En una nueva instancia de Supabase (Web UI)
1. Inicia sesión en [Supabase Console](https://supabase.com/dashboard) y crea o abre el proyecto.
2. Ve a la pestaña **SQL Editor** en el menú lateral.
3. Ejecuta los archivos en el siguiente orden estricto:
   1. Pega y corre el contenido de **`db/01_schema_completo.sql`** *(Crea las 129 tablas y relaciones)*.
   2. Pega y corre el contenido de **`db/02_stored_procedures.sql`** *(Crea los procedimientos almacenados y triggers)*.
   3. Pega y corre el contenido de **`db/03_seed_data.sql`** *(Inserta los catálogos, roles, menús y usuarios)*.
   4. Corre en orden los complementos **`04`** a **`24`** (todos son idempotentes).
4. En el archivo `.env.local` de FlowDesk, actualiza la variable `DATABASE_URL` con la nueva cadena de conexión.
5. Comprueba el resultado con la verificación del final de esta guía.

---

### Opción B: En PostgreSQL Local o Servidor On-Premise (CLI / psql)
1. Crear la base de datos:
   ```bash
   createdb -U postgres -h localhost flowdesk
   ```
2. Ejecutar los scripts en orden:
   ```bash
   psql -U postgres -h localhost -d flowdesk -f db/01_schema_completo.sql
   psql -U postgres -h localhost -d flowdesk -f db/02_stored_procedures.sql
   psql -U postgres -h localhost -d flowdesk -f db/03_seed_data.sql
   psql -U postgres -h localhost -d flowdesk -f db/04_menu_y_configuracion.sql
   psql -U postgres -h localhost -d flowdesk -f db/05_vista_umbral_problemas.sql
   psql -U postgres -h localhost -d flowdesk -f db/06_facturacion_electronica_proveedores.sql
   psql -U postgres -h localhost -d flowdesk -f db/07_api_integraciones_seguras.sql
   psql -U postgres -h localhost -d flowdesk -f db/08_comprobantes_archivos.sql
   psql -U postgres -h localhost -d flowdesk -f db/09_vista_en_atencion_bandejas.sql
   psql -U postgres -h localhost -d flowdesk -f db/10_incidentes_mayores_y_limpieza.sql
   psql -U postgres -h localhost -d flowdesk -f db/11_cambio_desde_solicitud.sql
   psql -U postgres -h localhost -d flowdesk -f db/12_ciclo_vida_activos.sql
   psql -U postgres -h localhost -d flowdesk -f db/13_aprobaciones_del_aprobador.sql
   psql -U postgres -h localhost -d flowdesk -f db/14_importacion_clientes_externos.sql
   psql -U postgres -h localhost -d flowdesk -f db/15_ruc_proveedor_unico.sql
   psql -U postgres -h localhost -d flowdesk -f db/16_rutinas_integraciones.sql
   psql -U postgres -h localhost -d flowdesk -f db/17_rutinas_tickets.sql
   psql -U postgres -h localhost -d flowdesk -f db/18_rutinas_servicios.sql
   psql -U postgres -h localhost -d flowdesk -f db/19_rutinas_conocimiento.sql
   psql -U postgres -h localhost -d flowdesk -f db/20_rutinas_seguridad_usuarios.sql
   psql -U postgres -h localhost -d flowdesk -f db/21_rutinas_operacion_plataforma.sql
   psql -U postgres -h localhost -d flowdesk -f db/22_rutinas_facturacion_incidentes_reportes.sql
   psql -U postgres -h localhost -d flowdesk -f db/23_rutinas_cmdb_activos_cambios_problemas.sql
   psql -U postgres -h localhost -d flowdesk -f db/24_limpieza_rutinas_sin_uso.sql
   ```
3. En `.env.local`, configurar:
   ```env
   DATABASE_URL="postgresql://postgres:postgres@localhost:5432/flowdesk"
   ```

---

## 🧪 Verificación de Salud Post-Restauración

Con la aplicación en marcha (`npm run dev`) y `API_KEY_SALT` configurado, abre `http://localhost:3000/api/v1/health`.
Debe responder `"estado": "operativo"`. Si responde `degradado` (503), falla la base de datos o falta `API_KEY_SALT`.
