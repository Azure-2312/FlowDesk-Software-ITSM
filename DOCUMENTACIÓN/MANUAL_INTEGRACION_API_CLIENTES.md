# Manual de integración: qué API usar

> Este manual describía la API de clientes v2.0 con clave fija (`X-API-KEY`), que **ya no existe**. La sustituyen las conexiones de abajo. Sus claves quedan revocadas al ejecutar `db/07_api_integraciones_seguras.sql`.

| Necesidad | Documento |
|---|---|
| Otro equipo quiere leer los solicitantes de FlowDesk | [Guía de la API de Solicitantes](../docs/integraciones/GUIA_API_SOLICITANTES.md) |
| Entender cómo consumimos e importamos los clientes del Equipo 10 | [API de clientes y de solicitantes](GUIAS/API_CLIENTES_Y_SOLICITANTES.md) |
| Entender la facturación electrónica | [SUNAT con Nubefact](GUIAS/API_SUNAT_NUBEFACT.md) |
| Publicar y configurar las variables | [Despliegue en Vercel](../docs/integraciones/DESPLIEGUE_VERCEL.md) |
| Preparar la sustentación | [Guía de sustentación](GUIA_EXPLICACION_PROFESOR_API.md) |

## Rutas públicas vigentes

| Método | Ruta | Acceso |
|---|---|---|
| `GET` | `/api/v1/health` | Público |
| `GET` | `/api/v1/info` | Público |
| `POST` | `/api/v1/auth/token` | `client_id` y `client_secret` |
| `GET` | `/api/v1/solicitantes` | Token `Bearer` de 15 minutos |

## Qué cambió

| Antes (retirado) | Ahora |
|---|---|
| Clave fija `X-API-KEY` | Credencial con vencimiento, canjeada por un token de 15 minutos |
| `/api/v1/clientes` y `/api/v1/usuarios` (lectura y registro) | `/api/v1/solicitantes`, solo lectura |
| Búsqueda por DNI | Búsqueda por correo corporativo; DNI enmascarado |
| Registro de usuarios por otro equipo | El Administrador importa a los clientes del Equipo 10 desde FlowDesk |
| `/api/v1/trazabilidad` | Bitácora en Plataforma → Seguridad → Integraciones API |
| `/panel` y `npm run test:api-clientes` | Pantalla Integraciones API y `/api/v1/health` |
