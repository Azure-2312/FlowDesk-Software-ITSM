# API de Solicitantes de FlowDesk · Guía para el Equipo 10

FlowDesk ITSM comparte la lista de **usuarios registrados como Solicitantes** (personas que piden atención a la mesa de servicio). Solo se comparte en modo lectura y con los datos mínimos.

| Dato | Valor |
|---|---|
| URL base | `https://<dominio-de-flowdesk>.vercel.app` *(se entrega por privado al publicar)* |
| Formato | JSON (UTF-8) |
| Transporte | Solo HTTPS |
| Identificador común entre equipos | **correo** |

## 1. Cómo se autentica (sin enlaces directos ni claves fijas)

FlowDesk entrega a cada equipo una **credencial de cliente** por un canal privado. La credencial tiene dos partes:

- `client_id`, que empieza con `fdc_`.
- `client_secret`, que empieza con `fds_`. Se muestra una sola vez y FlowDesk solo guarda su huella HMAC-SHA256.

Esa credencial **no sirve para pedir datos**. Solo sirve para obtener un **token temporal de 15 minutos**, y con ese token se consultan los datos.

### Paso 1: pedir el token

**Qué es:** su servidor demuestra quién es con la credencial y recibe a cambio un permiso temporal. Este paso no devuelve ningún solicitante.

```http
POST /api/v1/auth/token
Content-Type: application/json

{ "client_id": "fdc_xxxxxxxxxxxxxxxxxx", "client_secret": "fds_xxxxxxxx..." }
```

| Parte de la petición | Para qué sirve |
|---|---|
| `POST` | La credencial viaja en el cuerpo y nunca en la URL, porque las URL quedan en historiales y registros. Con `GET` responde `405` |
| `Content-Type: application/json` | Indica que el cuerpo es JSON |
| `client_id` | Identifica a su equipo. No es secreto por sí solo |
| `client_secret` | Demuestra que son ustedes. **Es secreto** |

También pueden enviar la credencial con `Authorization: Basic base64(client_id:client_secret)`. Si llega ese encabezado, se usa en lugar del cuerpo.

**Qué revisa FlowDesk, en este orden:**

1. Que la API esté habilitada (`503`) y que la conexión sea HTTPS (`400`).
2. Que no haya un bloqueo por intentos fallidos (`429 bloqueo_temporal`).
3. Que el secreto sea correcto y que la credencial no esté revocada ni vencida (`401`).
4. Que la IP esté permitida, si la credencial tiene lista de IPs (`403`).
5. Que no se haya superado el límite por minuto (`429 limite_excedido`).

Si todo está bien, crea un token aleatorio, guarda **solo su huella** y responde `200`:

```json
{
  "access_token": "fdt_Qm9mT2xx...",
  "token_type": "Bearer",
  "expires_in": 900,
  "alcance": ["solicitantes:leer"]
}
```

| Campo | Significado |
|---|---|
| `access_token` | El token. Guárdenlo **en memoria** del servidor, no en el navegador |
| `token_type` | `Bearer`: "quien lo lleva, entra". Por eso no debe compartirse |
| `expires_in` | Segundos de vida: 900 = 15 minutos |
| `alcance` | Lo que permite hacer: solo leer solicitantes |

**Recomendaciones:**

- Pidan **un token y reutilícenlo** durante sus 15 minutos. Pedir uno por consulta gasta el límite por minuto, porque cada petición de token también cuenta.
- Renuévenlo un poco antes de que venza, por ejemplo a los 14 minutos.
- Pedir un token nuevo no anula el anterior. Revocar la credencial o cambiar su secreto sí anula todos.

### Paso 2: consultar con el token

**Qué es:** con el token se piden los datos. Aquí ya no se envían ni el `client_id` ni el `client_secret`.

```http
GET /api/v1/solicitantes?pagina=1&por_pagina=50
Authorization: Bearer fdt_Qm9mT2xx...
```

| Parte de la petición | Para qué sirve |
|---|---|
| `GET` | Solo lectura. `POST`, `PUT`, `PATCH` y `DELETE` responden `405` |
| `pagina` y `por_pagina` | Qué parte de la lista se pide (hasta 100 por página) |
| `correo` | Opcional: busca un solicitante por su correo corporativo exacto. Debe ir codificado en la URL |
| `Authorization: Bearer <token>` | El token del paso 1, con un espacio después de `Bearer` |

**Qué revisa FlowDesk, en este orden:**

1. Que la API esté habilitada (`503`) y que la conexión sea HTTPS (`400`).
2. Que la IP no esté bloqueada por intentos fallidos (`429 bloqueo_temporal`).
3. Que el token tenga el formato correcto, exista, no haya vencido ni se haya anulado, y que su credencial siga vigente (`401`).
4. Que la IP esté permitida (`403 ip_no_permitida`) y que el token tenga el permiso `solicitantes:leer` (`403 permiso_insuficiente`).
5. Que no se haya superado el límite por minuto (`429 limite_excedido`).
6. Que los parámetros sean válidos (`400 parametro_invalido`).

Después busca los solicitantes, oculta parte del DNI y responde `200` con la página pedida. La respuesta trae dos encabezados útiles:

| Encabezado | Significado |
|---|---|
| `X-RateLimit-Limit` | Peticiones por minuto que permite la credencial |
| `X-RateLimit-Remaining` | Cuántas quedan en este minuto |

**Cómo traer toda la lista:**

1. Pidan `pagina=1` y lean `total_paginas`.
2. Pidan las páginas siguientes hasta llegar a ese número, **con el mismo token**.
3. Si no hay coincidencias, o la página no existe, la respuesta es `200` con la lista vacía: no es un error.

**Qué hacer según la respuesta:**

| Respuesta | Qué hacer |
|---|---|
| `401` | Pedir **un** token nuevo (paso 1) y repetir **una** vez. Si vuelve a fallar, detenerse y avisarnos |
| `403` | No reintentar: falta un permiso o la IP no está autorizada |
| `429` | Esperar los segundos de `Retry-After` y después reintentar |
| `500` o `503` | Reintentar más tarde |

> **Cuidado con repetir el mismo token vencido:** cada `401` cuenta como intento fallido. Con 10 desde la misma IP en 15 minutos, esa IP queda bloqueada temporalmente, incluso para tokens válidos.

## 2. Paginación y filtros

| Parámetro | Valores | Por defecto |
|---|---|---|
| `pagina` | entero ≥ 1 | 1 |
| `por_pagina` | 1 a 100 | 50 |
| `correo` | correo **corporativo** exacto de FlowDesk, opcional | — |

Para traer todo: se pide la `pagina=1` y luego se recorre hasta `total_paginas`.

## 3. Ejemplo real de respuesta

```json
{
  "sistema": "FlowDesk ITSM",
  "recurso": "solicitantes",
  "pagina": 1,
  "por_pagina": 50,
  "total": 2,
  "total_paginas": 1,
  "solicitantes": [
    {
      "id": 8,
      "nombres": "Lucía",
      "apellidos": "Ramírez Torres",
      "correo": "lucia.ramirez@empresa.pe",
      "telefono": "987654321",
      "dni_enmascarado": "****5678",
      "departamento": "Contabilidad",
      "fecha_registro": "2026-10-03T14:22:10.000Z"
    }
  ]
}
```

No se entregan contraseñas, el DNI completo, perfiles internos ni usuarios que no sean Solicitantes o que estén inactivos o bloqueados. Tampoco se devuelven los clientes que FlowDesk importó del Equipo 10, para que no "reboten".

## 4. Códigos de respuesta

| Código | `error` | Significado |
|---|---|---|
| 200 | — | Correcto |
| 400 | `parametro_invalido` / `https_requerido` | Parámetro fuera de rango, o la conexión no es HTTPS |
| 401 | `no_autorizado` | Credencial o token inválido, vencido o revocado |
| 403 | `ip_no_permitida` / `permiso_insuficiente` | Origen no autorizado o recurso no permitido |
| 405 | `metodo_no_permitido` | `/solicitantes` solo admite `GET`; `/auth/token`, solo `POST` |
| 429 | `limite_excedido` / `bloqueo_temporal` | Más de N peticiones por minuto, o bloqueo por intentos fallidos. Ver el encabezado `Retry-After` |
| 500 | `error_interno` | Error del servidor: reintentar más tarde |
| 503 | `servicio_no_disponible` | Servicio en mantenimiento |

Los errores son genéricos a propósito: no indican si falló el `client_id` o el secreto.

## 5. Medidas de seguridad

1. **Ningún enlace directo:** sin token vigente, la API no devuelve datos.
2. **Tokens temporales de 15 minutos:** se guardan hasheados, así que una filtración de la base de datos no permite usarlos.
3. **Secreto no recuperable:** se guarda con HMAC-SHA256 y una clave del servidor (*pepper*) que no está en la base de datos.
4. **Vigencia, revocación y rotación:** la credencial vence (de 1 a 180 días). El administrador puede revocarla o cambiar el secreto, y eso anula todos sus tokens al instante.
5. **IPs permitidas (opcional):** se puede restringir la credencial a las IPs de su servidor.
6. **Anti fuerza bruta:**
   - 5 intentos fallidos sobre un `client_id` lo bloquean 15 minutos.
   - 10 fallos desde una misma IP la bloquean 15 minutos.
7. **Límite por minuto:** cada credencial tiene su propio límite (60 peticiones por minuto por defecto).
8. **Solo lectura y datos mínimos:** en `/solicitantes`, `POST`, `PUT`, `PATCH` y `DELETE` responden `405`, y el DNI va enmascarado.
9. **Bitácora inmutable:** cada petición de token o de datos que se atiende, aceptada o rechazada, queda registrada (quién, cuándo, desde qué IP y con qué resultado). La base de datos impide modificar o borrar esos registros.
10. **HTTPS obligatorio, sin caché (`no-store`) y sin CORS:** la API se consume de servidor a servidor, nunca desde el navegador.

## 6. Prueba rápida con curl

```bash
TOKEN=$(curl -s -X POST https://<dominio>/api/v1/auth/token \
  -H "Content-Type: application/json" \
  -d '{"client_id":"fdc_...","client_secret":"fds_..."}' | jq -r .access_token)

curl -s "https://<dominio>/api/v1/solicitantes?pagina=1&por_pagina=10" \
  -H "Authorization: Bearer $TOKEN"
```

`GET /api/v1/info` describe la API y `GET /api/v1/health` indica si el servicio está operativo. Ninguna de las dos devuelve datos personales.
