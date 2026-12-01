# Guía de sustentación: cómo están conectadas las APIs de FlowDesk

Resumen para explicar las integraciones al profesor. El detalle está en [API de clientes y solicitantes](GUIAS/API_CLIENTES_Y_SOLICITANTES.md) y en [Facturación SUNAT con Nubefact](GUIAS/API_SUNAT_NUBEFACT.md).

> La API anterior (`/api/v1/clientes`, `/api/v1/usuarios`, `/api/v1/trazabilidad` y `/panel`, con una clave fija `X-API-KEY`) se **retiró**. Sus claves quedan revocadas al ejecutar `db/07_api_integraciones_seguras.sql`.

## 1. Las tres conexiones

| Conexión | Sentido | Para qué |
|---|---|---|
| Clientes del Equipo 10 | FlowDesk → Equipo 10 | Consultar, descargar o importar a sus clientes como Solicitantes |
| Solicitantes de FlowDesk | Otros equipos → FlowDesk | Que otro equipo lea nuestros solicitantes activos |
| SUNAT con Nubefact | FlowDesk → Nubefact → SUNAT | Emitir comprobantes electrónicos y guardar XML, PDF y CDR |

## 2. Preguntas probables

### ¿Dónde están las claves? ¿Están en el código?
No. Los secretos son variables de entorno del servidor (`EQUIPO10_API_KEY`, `API_KEY_SALT`, `NUBEFACT_TOKEN`). De las credenciales que emitimos, la base solo guarda un HMAC-SHA256: el secreto se muestra una vez y no se puede recuperar.

### ¿Cómo entra otro equipo a nuestra API?
1. El Administrador emite una credencial (`client_id` + `client_secret`).
2. El otro equipo la canjea en `POST /api/v1/auth/token` por un token de 15 minutos.
3. Con ese token consulta `GET /api/v1/solicitantes`.

Código: `src/shared/lib/seguridad-api-externa.ts`.

### ¿Qué datos entregamos?
Solo Solicitantes activos y no bloqueados, con campos mínimos y el DNI enmascarado. Es de solo lectura. No se devuelven los clientes que importamos del Equipo 10. Código: `solicitantesApiService.ts`.

### ¿Cómo evitan duplicados al importar?
Se compara el DNI y el correo con los usuarios existentes y con las demás filas del lote. Todo va en una transacción: si algo falla, no se registra nadie. Código: `importacionClientesService.ts`.

### ¿Cuántos intentos se permiten?
Con 5 fallos por `client_id`, o 10 por IP, en 15 minutos, se bloquea el acceso (429). Además hay un límite por minuto por credencial (60 por defecto). Se calcula sobre la bitácora en la base, por eso funciona en Vercel.

### ¿Hay trazabilidad?
Sí. `api_log_auditoria` guarda las peticiones atendidas, y `api_importacion_usuario` el resultado de cada fila importada. Un trigger impide modificarlas o borrarlas. Cada registro se descarga en PDF desde Integraciones API → Bitácora.

### ¿Qué pasa si una API se cae?
| Falla | Respuesta |
|---|---|
| Equipo 10 "dormido" o sin conexión | Un reintento; si no responde, 504 con aviso |
| Nubefact sin conexión | El comprobante queda en ERROR con su número; al reintentar primero consulta, para no duplicar |
| Falta `API_KEY_SALT` o no hay base de datos | `/api/v1/health` responde 503 y `degradado` |

### ¿Se conectan directo a la SUNAT?
No. Nubefact firma el XML y lo envía. El RUC se valida con su dígito verificador, pero no se consulta en la SUNAT.

## 3. Demostración

1. Abrir `/api/v1/health`: debe responder `operativo`.
2. Entrar como Administrador a **Plataforma → Seguridad → Integraciones API**.
3. **Credenciales:** emitir una y pedir un token con ella (ejemplos en la [guía para otros equipos](../docs/integraciones/GUIA_API_SOLICITANTES.md)).
4. Repetir con un secreto incorrecto: 401.
5. **Clientes de empresa externa:** listar y descargar el Excel. *Agregar todos a FlowDesk* crea usuarios reales; úselo solo si quiere registrarlos.
6. **Bitácora:** mostrar los accesos anteriores y descargar el reporte de uno.
