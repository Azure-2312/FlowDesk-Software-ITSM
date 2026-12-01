# Guías de funcionamiento de FlowDesk

Explicaciones de cómo funciona cada pieza, con los archivos, el código y las reglas reales del sistema.

## Integraciones

Cómo se conecta FlowDesk con otros sistemas:

```
Equipo 10 (Render)  ◀── SALIENTE: GET /api/clientes + X-API-Key ────────────┐
                                                                            │
Otros equipos ─── ENTRANTE: /api/v1/auth/token → /api/v1/solicitantes ──▶ FlowDesk ◀──▶ PostgreSQL
                                                                         (Vercel)      (Supabase)
SUNAT ◀── Nubefact ◀── SALIENTE: POST a la RUTA de la cuenta + Token ───────┘
```

| Conexión | Sentido | Secreto (variable de entorno) | Configuración no secreta |
|---|---|---|---|
| Clientes del Equipo 10 | FlowDesk pide | `EQUIPO10_API_KEY` | `integracion_equipo10_clientes` en `configuracion_sistema` |
| Solicitantes de FlowDesk | Otros equipos piden | `API_KEY_SALT` (firma secretos y tokens) | Credenciales en Plataforma → Seguridad → Integraciones API |
| SUNAT con Nubefact | FlowDesk envía y consulta | `NUBEFACT_TOKEN` | `integracion_nubefact` en `configuracion_sistema` |

Las tres se ejecutan siempre en el servidor. Ninguna de estas variables llega al navegador, a la base de datos ni a GitHub.

- [Facturación electrónica SUNAT con Nubefact](API_SUNAT_NUBEFACT.md): desde obtener el token hasta los finales ACEPTADO, REGISTRADO, RECHAZADO, ERROR y ANULADO.
- [API de clientes y API de solicitantes](API_CLIENTES_Y_SOLICITANTES.md): lo que consumimos del Equipo 10 y lo que exponemos a otros equipos.

## Gestión de servicios (ITIL 4)
- [Gestión de Incidentes](GESTION_INCIDENTES.md)
- [Gestión de Solicitudes de Servicio](GESTION_SOLICITUDES.md)
- [Gestión de Problemas](GESTION_PROBLEMAS.md)
- [Gestión de Cambios](GESTION_CAMBIOS.md)

Cada guía de gestión termina con sus **escalamientos** hacia las demás. El mapa general está al final de [Gestión de Cambios](GESTION_CAMBIOS.md#6-mapa-general-entre-las-cuatro-gestiones).
