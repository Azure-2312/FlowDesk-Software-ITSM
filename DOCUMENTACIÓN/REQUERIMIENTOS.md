# Requerimientos, Reglas de Negocio y Criterios de Calidad — FlowDesk ITSM

> **Versión:** 5.0 · **Fecha:** 2026-12-03 · **Estado:** vigente.  
> **Alcance:** especificación funcional (RF), criterios no funcionales (RNF) y reglas de negocio (RN) del sistema, verificados contra el código, el menú vigente en la base de datos y sus scripts de creación (`db/`). Las historias de usuario están en `HISTORIAS_DE_USUARIO.md`; la trazabilidad HU → RF → RN, en `TRAZABILIDAD.md`.

---

## Resumen del Documento

| Catálogo | Cantidad | Numeración |
| :--- | :---: | :---: |
| Requerimientos funcionales (RF) | 62 | RF-01 a RF-62 |
| Requerimientos no funcionales (RNF) | 8 | RNF-01 a RNF-08 |
| Reglas de negocio (RN) | 60 | RN-01 a RN-60 |
| Historias de usuario derivadas (HU) | 81 | HU-01 a HU-81 |

- **Todos los requerimientos están implementados:** el sistema cumple cada RF, RNF y RN descrito en este documento.
- **De los requerimientos a las historias:** cada RF se descompone en una o más historias de usuario y cada historia deriva de un único RF. La columna *Historias* de cada requerimiento indica cuáles.
- **Dominio 11 — Integraciones externas:** facturación electrónica ante la SUNAT mediante Nubefact, consulta e importación de clientes del Equipo 10 y API de solicitantes para otros equipos.

---

## Parte I — Requerimientos Funcionales

## Información del Documento y Roles Oficiales

- **Proyecto:** Sistema de Gestión de Tickets y Servicios de TI (Mesa de Ayuda / Service Desk - ITSM)
- **Asignatura:** Programación Aplicada III / Ingeniería de Software
- **Concepto de Requerimiento Funcional (RF):** describe las acciones, tareas y capacidades que el software debe realizar para satisfacer las necesidades de los usuarios y de la organización.
- **Roles oficiales del sistema (10):**
  1. **Solicitante:** Colaborador o cliente que reporta fallas, pide servicios del catálogo, consulta la base de conocimiento, adjunta evidencias, califica la atención y, si su nivel de prioridad lo permite, registra tickets a nombre de otra persona.
  2. **Técnico:** Especialista que toma o recibe tickets, registra notas internas, documenta la solución, redacta artículos de conocimiento y registra RFC operativas.
  3. **Supervisor:** Coordina a los técnicos de sus grupos: asigna desde el Centro de asignación respetando el tope y la disponibilidad de cada técnico, registra ausencias con reemplazo, vigila el SLA, declara incidentes mayores y publica artículos.
  4. **Gestor de Área:** Jefe de un área de negocio: aprueba o rechaza con motivo las solicitudes de su personal, da conformidad a los comprobantes de su área y aprueba cambios o bajas que la afectan.
  5. **Auditor:** Revisa en solo lectura bitácoras, cambios, activos, accesos y hallazgos de segregación de funciones.
  6. **Administrador:** Custodio de la configuración: usuarios y perfiles, catálogo, SLA, formularios, facturación electrónica y credenciales de las integraciones. No tiene bandejas personales de autoservicio.
  7. **Aprobador:** Miembro del CAB/ECAB: vota las RFC, decide bajas y renovaciones de alto monto y acepta el riesgo residual de los problemas mayores.
  8. **Gestor de Cambios:** Change Manager: evalúa y programa RFC, coordina el CAB, mantiene los modelos estándar y fiscaliza las PIR.
  9. **Gestor de Activos y Configuración:** Administra el inventario (HAM), la CMDB, las licencias (SAM), los contratos, los proveedores y los comprobantes electrónicos de compras.
  10. **Gestor de Problemas:** Registra y prioriza problemas, coordina el análisis de causa raíz, publica errores conocidos (KEDB) y promueve cambios definitivos.
- **Terminología:** se utiliza exclusivamente el término "usuario" o "usuarios".

---

## 1. Resumen de Requerimientos Funcionales por Dominio

| Dominio | RF | Requerimiento | Reglas vinculadas | Historias derivadas |
| :--- | :---: | :--- | :--- | :--- |
| **1. GOBERNANZA Y ACCESO AL SERVICIO** | RF-01 | Acceso e Identificacion en el Portal | RN-01, RN-08 | HU-01, HU-02 |
|  | RF-02 | Restablecimiento Asistido de Acceso | RN-01 | HU-03, HU-04 |
|  | RF-03 | Gestion de Perfil y Preferencias | RN-08 | HU-05 |
|  | RF-04 | Trazabilidad y Consulta de Auditoria Operativa | RN-03, RN-04, RN-30 | HU-06 |
| **2. USUARIOS Y ROLES ORGANIZACIONALES** | RF-05 | Administracion de Personal y Colaboradores | RN-05, RN-08, RN-47 | HU-07, HU-08 |
|  | RF-06 | Vistas por Perfil y Cambio de Perfil Activo | RN-05, RN-06, RN-07 | HU-09 |
| **3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA)** | RF-07 | Lista Oficial de Servicios | RN-09, RN-10, RN-12 | HU-10, HU-11 |
|  | RF-08 | Portal de Solicitudes Asistido | RN-09, RN-19 | HU-12 |
|  | RF-09 | Pasos de Atencion por Servicio | RN-11, RN-30 | HU-13 |
| **4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA** | RF-10 | Estructura Departamental de TI y de Negocio | RN-14 | HU-14, HU-15 |
|  | RF-11 | Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad | RN-15, RN-16, RN-17 | HU-16 |
|  | RF-12 | Centro de Asignacion con Control de Carga | RN-16, RN-17 | HU-17 |
|  | RF-13 | Ausencias de Tecnicos con Reemplazo | RN-18 | HU-18 |
| **5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE** | RF-14 | Registro Integral de Incidentes y Solicitudes con Evidencias | RN-02, RN-19, RN-20, RN-28 | HU-19, HU-20 |
|  | RF-15 | Priorizacion Automatizada por Matriz de Impacto y Urgencia | RN-21 | HU-21 |
|  | RF-16 | Flujo de Aprobacion de Requerimientos Criticos | RN-04, RN-12, RN-22, RN-33 | HU-22, HU-23 |
|  | RF-17 | Asignacion y Autoasignacion de Casos | RN-15, RN-16, RN-17 | HU-24 |
|  | RF-18 | Suspension Operativa del Tiempo de SLA | RN-23 | HU-25 |
|  | RF-19 | Comunicacion Publica y Notas Tecnicas Privadas | RN-24 | HU-26 |
|  | RF-20 | Documentacion Obligatoria de Solucion | RN-25 | HU-27 |
|  | RF-21 | Evaluacion de Satisfaccion del Servicio | RN-26 | HU-28 |
|  | RF-22 | Cierre Formal y Tacito de Tickets | RN-27 | HU-29 |
|  | RF-23 | Alerta Preventiva por Riesgo de SLA | RN-29 | HU-30, HU-31 |
|  | RF-24 | Reportes Gerenciales por Proceso | RN-31, RN-51 | HU-32, HU-33, HU-34, HU-35 |
|  | RF-25 | Reclamacion y Reapertura Justificada de Tickets | RN-27, RN-34 | HU-36 |
|  | RF-26 | Incidentes Mayores y Sala de Crisis | RN-03 | HU-37 |
|  | RF-27 | Registro de Tickets a Nombre de Otra Persona | RN-01, RN-32 | HU-38 |
|  | RF-28 | Plantillas de Servicio y Activo Afectado | RN-09 | HU-39 |
|  | RF-29 | Centros de Aprobaciones | RN-04, RN-22, RN-44 | HU-40 |
| **6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4)** | RF-30 | Registro y Formulacion de Solicitudes RFC | RN-37, RN-38, RN-39 | HU-41 |
|  | RF-31 | Mesa de Evaluacion y Votacion Colegiada CAB | RN-35, RN-36 | HU-42 |
|  | RF-32 | Calendario de Cambios y Deteccion de Cruces | RN-39 | HU-43 |
|  | RF-33 | Historial Consolidado y Evaluacion Post-Implementacion (PIR) | RN-03, RN-37 | HU-44 |
|  | RF-34 | Origen de la RFC: Incidente, Problema o Solicitud | RN-33 | HU-45 |
|  | RF-35 | Modelos de Cambio Estandar | RN-35 | HU-46 |
|  | RF-36 | Cambios de Emergencia y ECAB | RN-35 | HU-47 |
| **7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM)** | RF-37 | Inventario y Ciclo de Vida de Activos (HAM) | RN-40, RN-41, RN-42 | HU-48 |
|  | RF-38 | Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB) | RN-40 | HU-49 |
|  | RF-39 | Control de Licencias de Software (SAM) | RN-41, RN-43 | HU-50 |
|  | RF-40 | Bajas de Activos y Renovaciones por Monto | RN-44 | HU-51, HU-52 |
|  | RF-41 | Contratos de Proveedores y Renovaciones | RN-55 | HU-53 |
|  | RF-42 | Importacion Masiva de Activos | RN-42 | HU-54 |
|  | RF-43 | Asignacion de Custodia y Actas de Entrega | RN-42 | HU-55 |
|  | RF-44 | Mantenimiento y Garantias | RN-42 | HU-56 |
| **8. GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA** | RF-45 | Configurador de Formularios, Campos y Plantillas | RN-09, RN-45 | HU-57 |
|  | RF-46 | Consulta de la Matriz de Menu y Permisos por Perfil | RN-05, RN-07, RN-46 | HU-58 |
|  | RF-47 | Monitoreo de Logs de Seguridad e Intentos Fallidos | RN-03, RN-46 | HU-59 |
|  | RF-48 | Formularios Dinamicos y Enrutamiento por Servicio | RN-09, RN-45 | HU-60 |
| **9. GESTION DE PROBLEMAS Y BASE DE ERRORES CONOCIDOS (KEDB)** | RF-49 | Gestion de Problemas y Base de Errores Conocidos (KEDB) | RN-19 | HU-61, HU-62, HU-63, HU-64, HU-65 |
|  | RF-50 | Cierre de Problemas Mayores con Riesgo Residual | RN-49 | HU-66 |
| **10. GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES** | RF-51 | Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion | RN-13, RN-50 | HU-67, HU-68, HU-69 |
|  | RF-52 | Paneles de Inicio por Perfil | RN-07 | HU-70 |
| **11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10)** | RF-53 | Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact | RN-52, RN-53 | HU-71, HU-72 |
|  | RF-54 | Custodia Integra de XML, PDF y CDR | RN-03, RN-60 | HU-73 |
|  | RF-55 | Conformidad del Area Usuaria sobre Comprobantes | RN-54 | HU-74 |
|  | RF-56 | Configuracion de la Facturacion Electronica | RN-52 | HU-75 |
|  | RF-57 | Registro de Proveedores con RUC Validado | RN-55 | HU-76 |
|  | RF-58 | Consulta y Descarga de Clientes del Equipo 10 | RN-52, RN-60 | HU-77 |
|  | RF-59 | Importacion de Clientes del Equipo 10 como Solicitantes | RN-08, RN-56 | HU-78 |
|  | RF-60 | Emision, Rotacion y Revocacion de Credenciales de API | RN-52, RN-58 | HU-79 |
|  | RF-61 | API de Consulta de Solicitantes con Token Temporal | RN-52, RN-57, RN-58, RN-59 | HU-80 |
|  | RF-62 | Bitacora Inmutable de Integraciones y Reporte por Registro | RN-03, RN-60 | HU-81 |

---

## 2. Desarrollo Detallado de Requerimientos Funcionales

### Dominio 1: GOBERNANZA Y ACCESO AL SERVICIO

#### [RF-01] Acceso e Identificacion en el Portal
- **Descripción:** El sistema permite a los colaboradores identificarse con su correo corporativo, su clave personal y un codigo CAPTCHA. Al tercer intento fallido consecutivo bloquea la cuenta. Si el usuario tiene varios perfiles, le pide elegir con cual trabajar.
- **Qué entrega al usuario:** Acceso ordenado a su entorno de trabajo segun su puesto laboral.
- **Dónde está en el sistema:** /login, /api/auth/login, /api/auth/captcha
- **Reglas vinculadas:** RN-01, RN-08 · **Historias derivadas:** HU-01, HU-02
- **Roles autorizados:** Todos los usuarios.

#### [RF-02] Restablecimiento Asistido de Acceso
- **Descripción:** El colaborador que olvido su clave recibe en la pantalla de inicio de sesion la indicacion de pedirla al Administrador o a la Mesa de Ayuda. El Administrador genera una contrasena temporal que cumple la politica de fortaleza y el colaborador la cambia por una propia en Mi cuenta. El sistema no envia contrasenas ni codigos por correo.
- **Qué entrega al usuario:** Recuperacion del acceso sin exponer la contrasena en canales externos.
- **Dónde está en el sistema:** /login, /plataforma/seguridad/usuarios, /plataforma/mi-cuenta/perfil
- **Reglas vinculadas:** RN-01 · **Historias derivadas:** HU-03, HU-04
- **Roles autorizados:** Todos los usuarios (cambian su clave) y Administrador (emite la temporal).

#### [RF-03] Gestion de Perfil y Preferencias
- **Descripción:** El sistema permite a cada colaborador consultar sus datos personales y empresariales, cambiar su foto (hasta 5 MB) y su contrasena. Los datos de identidad (nombres, DNI, departamento) son de solo lectura.
- **Qué entrega al usuario:** Cuenta al dia sin alterar la identidad oficial.
- **Dónde está en el sistema:** /plataforma/mi-cuenta/perfil, /api/mi-cuenta
- **Reglas vinculadas:** RN-08 · **Historias derivadas:** HU-05
- **Roles autorizados:** Todos los usuarios.

#### [RF-04] Trazabilidad y Consulta de Auditoria Operativa
- **Descripción:** El sistema guarda una constancia de cada evento de servicio (registro de tickets, asignaciones, pausas, aprobaciones, soluciones, cambios de configuracion y operaciones de integracion) en bitacoras que no se modifican ni se borran. El Auditor la consulta en solo lectura junto con bandejas, cambios, activos y bajas, y su panel muestra los hallazgos de segregacion de funciones (autoaprobaciones).
- **Qué entrega al usuario:** Registro permanente para control de calidad y fiscalizacion del servicio.
- **Dónde está en el sistema:** /plataforma/inicio (panel del Auditor), /plataforma/seguridad/auditoria-sistema, bitacora de cada ticket
- **Reglas vinculadas:** RN-03, RN-04, RN-30 · **Historias derivadas:** HU-06
- **Roles autorizados:** Auditor y Administrador.

---

### Dominio 2: USUARIOS Y ROLES ORGANIZACIONALES

#### [RF-05] Administracion de Personal y Colaboradores
- **Descripción:** El sistema permite al Administrador dar de alta colaboradores (con correo corporativo generado), actualizar sus datos, activarlos o desactivarlos, desbloquearlos y asignarles perfiles, sin dejar nunca la plataforma sin administradores.
- **Qué entrega al usuario:** Control centralizado del personal autorizado.
- **Dónde está en el sistema:** /plataforma/seguridad/usuarios, /api/usuarios
- **Reglas vinculadas:** RN-05, RN-08, RN-47 · **Historias derivadas:** HU-07, HU-08
- **Roles autorizados:** Administrador.

#### [RF-06] Vistas por Perfil y Cambio de Perfil Activo
- **Descripción:** El sistema muestra en el menu, en las pestanas y en los botones solo lo autorizado para el perfil activo, y quien tiene varios perfiles elige con cual opera desde el encabezado sin cerrar sesion. El servidor aplica la misma regla en cada pagina (opcion y vista) y en cada API (capacidades); una URL no permitida lleva a la pagina 403.
- **Qué entrega al usuario:** Minimo privilegio y confidencialidad.
- **Dónde está en el sistema:** opciones_menu_perfiles, opciones_menu_vistas_perfiles, /api/auth/cambiar-perfil, /403
- **Reglas vinculadas:** RN-05, RN-06, RN-07 · **Historias derivadas:** HU-09
- **Roles autorizados:** Todos los usuarios.

---

### Dominio 3: CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA)

#### [RF-07] Lista Oficial de Servicios
- **Descripción:** El sistema permite mantener el catalogo de servicios (56 al 2026-12-03) y sus categorias (21), con tipo de ticket, grupo resolutor, SLA propio, flujo de pasos, formulario, plantilla y compuerta de aprobacion. La configuracion tiene sus propias opciones: Servicios del catalogo, Categorias del catalogo y Asignaciones.
- **Qué entrega al usuario:** Formalizacion de los compromisos de TI.
- **Dónde está en el sistema:** /plataforma/servicios/configuracion/servicios, /categorias, /asignaciones
- **Reglas vinculadas:** RN-09, RN-10, RN-12 · **Historias derivadas:** HU-10, HU-11
- **Roles autorizados:** Administrador y Tecnico.

#### [RF-08] Portal de Solicitudes Asistido
- **Descripción:** El sistema presenta un catalogo por categorias con buscador desde el que se registra el incidente o la solicitud del servicio elegido.
- **Qué entrega al usuario:** Tramitacion guiada sin canales informales.
- **Dónde está en el sistema:** /plataforma/servicios/catalogo
- **Reglas vinculadas:** RN-09, RN-19 · **Historias derivadas:** HU-12
- **Roles autorizados:** Solicitante, Tecnico y Administrador.

#### [RF-09] Pasos de Atencion por Servicio
- **Descripción:** El Administrador define los pasos de atencion de cada servicio. Toda solicitud de ese servicio nace en el primer paso; la ficha de la solicitud muestra el paso actual y el Supervisor o el Administrador la avanzan al siguiente mientras esta aprobada y en atencion. Cada avance queda en la bitacora.
- **Qué entrega al usuario:** Atencion estandarizada por servicio.
- **Dónde está en el sistema:** /plataforma/servicios/configuracion/servicios, /plataforma/solicitudes/[id], /api/servicios/[id]/workflow, /api/tickets/[id]
- **Reglas vinculadas:** RN-11, RN-30 · **Historias derivadas:** HU-13
- **Roles autorizados:** Administrador (configura); Supervisor y Administrador (avanzan).

---

### Dominio 4: DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA

#### [RF-10] Estructura Departamental de TI y de Negocio
- **Descripción:** El sistema permite organizar los departamentos empresariales y los grupos resolutores de TI, y designar al Supervisor de cada grupo. No permite inactivar un departamento con usuarios activos.
- **Qué entrega al usuario:** Lineas de mando claras por especialidad y por area.
- **Dónde está en el sistema:** /plataforma/organizacion/departamentos-empresa, /plataforma/organizacion/grupos-ti
- **Reglas vinculadas:** RN-14 · **Historias derivadas:** HU-14, HU-15
- **Roles autorizados:** Administrador y Supervisor.

#### [RF-11] Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad
- **Descripción:** El sistema registra a cada tecnico en su grupo con su nivel de soporte (N1, N2, N3), su tope de tickets activos (8 por defecto) y su disponibilidad (disponible, en atencion, en guardia, en receso, de vacaciones o licencia). El propio tecnico puede actualizar su disponibilidad.
- **Qué entrega al usuario:** Proteccion contra la sobrecarga y reparto segun la capacidad real.
- **Dónde está en el sistema:** /plataforma/organizacion/grupos-ti (Tecnicos)
- **Reglas vinculadas:** RN-15, RN-16, RN-17 · **Historias derivadas:** HU-16
- **Roles autorizados:** Administrador y Supervisor.

#### [RF-12] Centro de Asignacion con Control de Carga
- **Descripción:** El Centro de asignacion muestra al Supervisor los tickets por asignar y la carga de cada tecnico frente a su tope. El sistema rechaza la asignacion si el tecnico alcanzo su tope, esta de vacaciones o licencia, o tiene una ausencia registrada para ese dia.
- **Qué entrega al usuario:** Informacion para repartir el trabajo.
- **Dónde está en el sistema:** /plataforma/tickets/gestion/asignar, /api/tickets/[id]
- **Reglas vinculadas:** RN-16, RN-17 · **Historias derivadas:** HU-17
- **Roles autorizados:** Supervisor.

#### [RF-13] Ausencias de Tecnicos con Reemplazo
- **Descripción:** El Supervisor registra las ausencias de sus tecnicos con fechas, motivo y reemplazo; el sistema rechaza cruces de fechas y reemplazos ausentes o iguales al ausente. Durante la ausencia el tecnico no recibe tickets.
- **Qué entrega al usuario:** Continuidad de la atencion.
- **Dónde está en el sistema:** /plataforma/organizacion/grupos-ti, /api/organizacion/tecnicos/ausencias
- **Reglas vinculadas:** RN-18 · **Historias derivadas:** HU-18
- **Roles autorizados:** Supervisor y Administrador.

---

### Dominio 5: CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE

#### [RF-14] Registro Integral de Incidentes y Solicitudes con Evidencias
- **Descripción:** El sistema registra incidentes (INC-AAAA-NNNN) y solicitudes (REQ-AAAA-NNNN) con servicio, titulo (5 a 150 caracteres), descripcion (15 a 5 000), impacto, urgencia, campos del formulario del servicio, activo afectado y archivos de evidencia de hasta 5 MB. Rechaza los archivos ejecutables por extension y por su firma binaria.
- **Qué entrega al usuario:** Expediente formal con codigo irrepetible.
- **Dónde está en el sistema:** /plataforma/incidentes/crear, /plataforma/solicitudes/crear, /api/tickets, src/shared/lib/validaciones.ts
- **Reglas vinculadas:** RN-02, RN-19, RN-20, RN-28 · **Historias derivadas:** HU-19, HU-20
- **Roles autorizados:** Solicitante y Tecnico.

#### [RF-15] Priorizacion Automatizada por Matriz de Impacto y Urgencia
- **Descripción:** El sistema calcula la prioridad (P1 a P4) con la matriz institucional configurada; si una celda no esta configurada usa la matriz ITIL de referencia. El usuario no elige la prioridad.
- **Qué entrega al usuario:** Atencion imparcial segun el impacto real.
- **Dónde está en el sistema:** /plataforma/servicios/configuracion/sla (Matriz), fn_calcular_prioridad_itil (db/04_funciones.sql)
- **Reglas vinculadas:** RN-21 · **Historias derivadas:** HU-21
- **Roles autorizados:** Todos (calculo) y Administrador (matriz).

#### [RF-16] Flujo de Aprobacion de Requerimientos Criticos
- **Descripción:** Las solicitudes de servicios con aprobacion nacen pendientes y el Gestor de Area de su area las aprueba o rechaza con motivo en el Centro de aprobaciones. Mientras esperan no son trabajo de TI.
- **Qué entrega al usuario:** Control de gastos y de accesos.
- **Dónde está en el sistema:** /plataforma/solicitudes/aprobaciones, /api/aprobaciones
- **Reglas vinculadas:** RN-04, RN-12, RN-22, RN-33 · **Historias derivadas:** HU-22, HU-23
- **Roles autorizados:** Gestor de Area y Administrador.

#### [RF-17] Asignacion y Autoasignacion de Casos
- **Descripción:** El tecnico toma tickets sin asignar de su grupo (operacion atomica) y el Supervisor asigna desde el Centro de asignacion, respetando el tope y la disponibilidad de cada tecnico.
- **Qué entrega al usuario:** Inicio rapido de la atencion.
- **Dónde está en el sistema:** /plataforma/incidentes/bandeja, /plataforma/tickets/gestion/asignar
- **Reglas vinculadas:** RN-15, RN-16, RN-17 · **Historias derivadas:** HU-24
- **Roles autorizados:** Supervisor y Tecnico.

#### [RF-18] Suspension Operativa del Tiempo de SLA
- **Descripción:** El ticket pasa a En espera con un motivo obligatorio (informacion del solicitante, repuesto, proveedor o autorizacion) y el reloj del SLA se detiene; al reanudar, el tiempo pausado se suma al limite. El SLA se cuenta en horas corridas.
- **Qué entrega al usuario:** Medicion justa del desempeno.
- **Dónde está en el sistema:** Detalle del ticket
- **Reglas vinculadas:** RN-23 · **Historias derivadas:** HU-25
- **Roles autorizados:** Tecnico y Supervisor.

#### [RF-19] Comunicacion Publica y Notas Tecnicas Privadas
- **Descripción:** La bitacora del ticket tiene comentarios publicos (los ve el solicitante) y notas internas (solo tecnicos y supervisores).
- **Qué entrega al usuario:** Claridad con el usuario y reserva interna.
- **Dónde está en el sistema:** /api/tickets/[id]/comentarios
- **Reglas vinculadas:** RN-24 · **Historias derivadas:** HU-26
- **Roles autorizados:** Tecnico, Supervisor y Solicitante (publicos).

#### [RF-20] Documentacion Obligatoria de Solucion
- **Descripción:** El sistema exige la solucion aplicada y la categoria de resolucion para pasar a Resuelto.
- **Qué entrega al usuario:** Sustento verificable del trabajo.
- **Dónde está en el sistema:** Detalle del ticket
- **Reglas vinculadas:** RN-25 · **Historias derivadas:** HU-27
- **Roles autorizados:** Tecnico.

#### [RF-21] Evaluacion de Satisfaccion del Servicio
- **Descripción:** Solo el solicitante titular califica una vez (1 a 5 estrellas y comentario) un ticket resuelto.
- **Qué entrega al usuario:** Medicion de la percepcion del usuario.
- **Dónde está en el sistema:** Detalle del ticket (Mis incidentes / Mis solicitudes)
- **Reglas vinculadas:** RN-26 · **Historias derivadas:** HU-28
- **Roles autorizados:** Solicitante.

#### [RF-22] Cierre Formal y Tacito de Tickets
- **Descripción:** El solicitante, después de calificar la atención (encuesta CSAT), confirma el cierre de un ticket resuelto con el botón «Confirmar cierre del ticket». Si no lo confirma ni lo reabre dentro del plazo configurado (48 h por defecto), el sistema lo cierra por aceptacion tacita y lo anota en la bitacora.
- **Qué entrega al usuario:** Finalizacion ordenada de los casos.
- **Dónde está en el sistema:** /plataforma/incidentes/configuracion (Reglas operativas), detalle del ticket, sp_ticket_cerrar_tacitos
- **Reglas vinculadas:** RN-27 · **Historias derivadas:** HU-29
- **Roles autorizados:** Solicitante.

#### [RF-23] Alerta Preventiva por Riesgo de SLA
- **Descripción:** El sistema marca como por vencer el ticket al que le queda menos del 25 % de su tiempo y como vencido el que supero su limite. Los umbrales de alerta preventiva (75 %) y critica (90 %) se configuran. El Monitor de SLA del Supervisor agrupa los tickets en riesgo e incumplidos.
- **Qué entrega al usuario:** Intervencion anticipada.
- **Dónde está en el sistema:** /plataforma/servicios/sla, bandejas
- **Reglas vinculadas:** RN-29 · **Historias derivadas:** HU-30, HU-31
- **Roles autorizados:** Supervisor, Tecnico y Gestor de Problemas.

#### [RF-24] Reportes Gerenciales por Proceso
- **Descripción:** El sistema ofrece reportes por proceso segun el perfil (indicadores operativos y SLA, cambios y problemas, activos, productividad) y exporta los indicadores operativos a CSV.
- **Qué entrega al usuario:** Datos consolidados para decidir.
- **Dónde está en el sistema:** /plataforma/reportes/operativos, /cambios, /activos, /productividad
- **Reglas vinculadas:** RN-31, RN-51 · **Historias derivadas:** HU-32, HU-33, HU-34, HU-35
- **Roles autorizados:** Administrador, Supervisor, Gestor de Area, Auditor y Gestores de proceso.

#### [RF-25] Reclamacion y Reapertura Justificada de Tickets
- **Descripción:** El solicitante reabre un ticket Resuelto dentro de la ventana configurada (48 h por defecto) con un motivo de al menos 8 caracteres; vuelve a En proceso y suma una reapertura. Un ticket Cerrado no se reabre.
- **Qué entrega al usuario:** Solucion definitiva sin duplicar el registro.
- **Dónde está en el sistema:** Detalle del ticket
- **Reglas vinculadas:** RN-27, RN-34 · **Historias derivadas:** HU-36
- **Roles autorizados:** Solicitante.

#### [RF-26] Incidentes Mayores y Sala de Crisis
- **Descripción:** El Supervisor o el Administrador declara un incidente mayor (IM-AAAA-NNNN, severidad P1 o P2) con incidente de origen y problema vinculado opcionales; se coordina en una sala de crisis con comunicados y estados Abierto, Mitigado y Cerrado.
- **Qué entrega al usuario:** Respuesta coordinada a fallas graves.
- **Dónde está en el sistema:** /plataforma/incidentes/mayores, /api/tickets/incidentes-mayores
- **Reglas vinculadas:** RN-03 · **Historias derivadas:** HU-37
- **Roles autorizados:** Administrador, Supervisor y Tecnico (comunicados).

#### [RF-27] Registro de Tickets a Nombre de Otra Persona
- **Descripción:** El personal de soporte registra tickets a nombre de cualquier colaborador; los solicitantes, solo si su nivel de prioridad es Operativa o superior (1 a 4).
- **Qué entrega al usuario:** Registro asistido sin perder la identidad del solicitante.
- **Dónde está en el sistema:** /plataforma/incidentes/crear, /plataforma/solicitudes/crear
- **Reglas vinculadas:** RN-01, RN-32 · **Historias derivadas:** HU-38
- **Roles autorizados:** Personal de soporte y Solicitantes de nivel 1 a 4.

#### [RF-28] Plantillas de Servicio y Activo Afectado
- **Descripción:** Al elegir el servicio, el formulario se completa con su plantilla; el usuario indica el activo afectado entre sus equipos y los compartidos.
- **Qué entrega al usuario:** Registro rapido y con datos utiles.
- **Dónde está en el sistema:** /api/tickets/activos, formulario del servicio
- **Reglas vinculadas:** RN-09 · **Historias derivadas:** HU-39
- **Roles autorizados:** Solicitante y Tecnico.

#### [RF-29] Centros de Aprobaciones
- **Descripción:** Cada proceso tiene su centro de aprobaciones con pendientes e historial: cambios (Aprobador, Gestor de Area, Gestor de Cambios) y activos (bajas y renovaciones por monto). Las solicitudes se aprueban en su propia bandeja (RF-16).
- **Qué entrega al usuario:** Decisiones ordenadas y trazables.
- **Dónde está en el sistema:** /plataforma/cambios/aprobaciones, /plataforma/activos/aprobaciones
- **Reglas vinculadas:** RN-04, RN-22, RN-44 · **Historias derivadas:** HU-40
- **Roles autorizados:** Gestor de Area, Aprobador, Gestor de Cambios y Administrador.

---

### Dominio 6: GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4)

#### [RF-30] Registro y Formulacion de Solicitudes RFC
- **Descripción:** El sistema registra RFC Estandar, Normal o de Emergencia con CI afectado activo en la CMDB, ventana (no en el pasado, dentro de la duracion maxima) y planes de implementacion, pruebas, reversa y criterios de exito. Rechaza el cruce con otro cambio activo sobre el mismo CI (409).
- **Qué entrega al usuario:** Cambios estandarizados y con menor riesgo.
- **Dónde está en el sistema:** /plataforma/cambios/nuevo, /api/cambios
- **Reglas vinculadas:** RN-37, RN-38, RN-39 · **Historias derivadas:** HU-41
- **Roles autorizados:** Administrador, Tecnico, Gestor de Area y Gestor de Cambios.

#### [RF-31] Mesa de Evaluacion y Votacion Colegiada CAB
- **Descripción:** Los miembros del CAB votan las RFC de la agenda; con quorum (mitad mas uno de los miembros activos) la mayoria aprueba o rechaza. Nadie vota su propio cambio y cada miembro vota una vez.
- **Qué entrega al usuario:** Gobierno colegiado de los cambios.
- **Dónde está en el sistema:** /plataforma/cambios/cab, /api/cambios/cab/agenda
- **Reglas vinculadas:** RN-35, RN-36 · **Historias derivadas:** HU-42
- **Roles autorizados:** Aprobador, Gestor de Cambios y Administrador.

#### [RF-32] Calendario de Cambios y Deteccion de Cruces
- **Descripción:** El calendario muestra los cambios aprobados, programados y en ejecucion, permite programarlos y marca los que se solapan sobre un mismo CI o son de alto impacto.
- **Qué entrega al usuario:** Planificacion visual sin colisiones.
- **Dónde está en el sistema:** /plataforma/cambios/gestion/calendario
- **Reglas vinculadas:** RN-39 · **Historias derivadas:** HU-43
- **Roles autorizados:** Administrador, Tecnico, Supervisor, Gestor de Area, Aprobador y Gestor de Cambios.

#### [RF-33] Historial Consolidado y Evaluacion Post-Implementacion (PIR)
- **Descripción:** El sistema registra la ejecucion (exitoso, fallido o rollback, con extension de ventana justificada) y la PIR (minimo 10 caracteres e incidentes inducidos) con plazo de 5 dias.
- **Qué entrega al usuario:** Mejora continua y auditoria de cambios.
- **Dónde está en el sistema:** /plataforma/cambios/gestion, /plataforma/cambios/gestion/pir
- **Reglas vinculadas:** RN-03, RN-37 · **Historias derivadas:** HU-44
- **Roles autorizados:** Gestor de Cambios, Administrador y Auditor (consulta).

#### [RF-34] Origen de la RFC: Incidente, Problema o Solicitud
- **Descripción:** La RFC guarda su incidente, problema o solicitud de origen. La de emergencia exige el incidente; la de una solicitud exige que este en atencion y aprobada. Ambos detalles muestran el vinculo.
- **Qué entrega al usuario:** Trazabilidad entre procesos.
- **Dónde está en el sistema:** /plataforma/cambios/nuevo, detalles de ticket, problema y cambio
- **Reglas vinculadas:** RN-33 · **Historias derivadas:** HU-45
- **Roles autorizados:** Administrador, Tecnico, Gestor de Cambios y Gestor de Problemas.

#### [RF-35] Modelos de Cambio Estandar
- **Descripción:** El sistema mantiene modelos preautorizados; la RFC estandar elige uno, confirma su elegibilidad y nace Aprobada.
- **Qué entrega al usuario:** Cambios repetitivos sin burocracia.
- **Dónde está en el sistema:** /plataforma/cambios/modelos
- **Reglas vinculadas:** RN-35 · **Historias derivadas:** HU-46
- **Roles autorizados:** Gestor de Cambios, Aprobador y quienes solicitan cambios.

#### [RF-36] Cambios de Emergencia y ECAB
- **Descripción:** El ECAB emite un dictamen unico, con condiciones y plazo, sobre las RFC de emergencia; la documentacion puede regularizarse despues.
- **Qué entrega al usuario:** Restablecimiento rapido con control.
- **Dónde está en el sistema:** /plataforma/cambios/cab (Emergencia)
- **Reglas vinculadas:** RN-35 · **Historias derivadas:** HU-47
- **Roles autorizados:** Aprobador, Gestor de Cambios y Administrador.

---

### Dominio 7: GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM)

#### [RF-37] Inventario y Ciclo de Vida de Activos (HAM)
- **Descripción:** El sistema gestiona el inventario de activos (tipo, modelo, serie, custodio, ubicacion y estado), los tipos y modelos de hardware y software con su vida util, y la matriz de transiciones del ciclo de vida (transicion_activo), que exige motivo; cada cambio queda en el historial del activo (activo_historial).
- **Qué entrega al usuario:** Control patrimonial exacto.
- **Dónde está en el sistema:** /plataforma/activos/inventario, /plataforma/activos/configuracion, /api/activos, /api/activos/tipos, /api/activos/modelos
- **Reglas vinculadas:** RN-40, RN-41, RN-42 · **Historias derivadas:** HU-48
- **Roles autorizados:** Gestor de Activos, Administrador, Tecnico, Supervisor, Gestor de Area (su area) y Auditor.

#### [RF-38] Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB)
- **Descripción:** El sistema administra los CI y sus relaciones, dibuja la topologia, analiza el impacto de un CI y muestra su historial y sus líneas base.
- **Qué entrega al usuario:** Dependencias claras ante incidentes y cambios.
- **Dónde está en el sistema:** /plataforma/cmdb/cis, /topologia, /analisis, /configuracion
- **Reglas vinculadas:** RN-40 · **Historias derivadas:** HU-49
- **Roles autorizados:** Gestor de Activos, Administrador, Tecnico y Auditor.

#### [RF-39] Control de Licencias de Software (SAM)
- **Descripción:** El sistema gestiona el catalogo de software autorizado, las licencias y sus asignaciones, con un semaforo de uso (Superavit < 80 %, Limite 80-99 %, Deficit >= 100 %).
- **Qué entrega al usuario:** Cumplimiento legal y gasto optimizado.
- **Dónde está en el sistema:** /plataforma/activos/licencias
- **Reglas vinculadas:** RN-41, RN-43 · **Historias derivadas:** HU-50
- **Roles autorizados:** Gestor de Activos, Administrador, Tecnico, Supervisor y Auditor.

#### [RF-40] Bajas de Activos y Renovaciones por Monto
- **Descripción:** La baja de un activo la decide, segun su valor, el Gestor de Activos, el Gestor de Area o el Supervisor (menos de 2 000) o el Aprobador (2 000 o mas), nunca quien la solicito. El Aprobador tambien decide la renovacion de licencias de alto costo que vencen en 90 dias.
- **Qué entrega al usuario:** Control patrimonial y del gasto.
- **Dónde está en el sistema:** /plataforma/activos/bajas, /plataforma/activos/aprobaciones
- **Reglas vinculadas:** RN-44 · **Historias derivadas:** HU-51, HU-52
- **Roles autorizados:** Gestor de Activos, Gestor de Area, Supervisor, Aprobador y Administrador.

#### [RF-41] Contratos de Proveedores y Renovaciones
- **Descripción:** El sistema registra proveedores y contratos de TI, su vigencia y sus renovaciones; el Gestor de Area ve los de su area.
- **Qué entrega al usuario:** Soporte de proveedores sin vencimientos sorpresivos.
- **Dónde está en el sistema:** /plataforma/activos/contratos
- **Reglas vinculadas:** RN-55 · **Historias derivadas:** HU-53
- **Roles autorizados:** Gestor de Activos, Gestor de Area y Administrador.

#### [RF-42] Importacion Masiva de Activos
- **Descripción:** El sistema valida un lote de hasta 2 000 filas, lo aplica solo si esta validado y permite revertirlo.
- **Qué entrega al usuario:** Carga de inventario sin errores.
- **Dónde está en el sistema:** /plataforma/activos/inventario (Importar), /api/activos/importacion
- **Reglas vinculadas:** RN-42 · **Historias derivadas:** HU-54
- **Roles autorizados:** Gestor de Activos y Administrador.

#### [RF-43] Asignacion de Custodia y Actas de Entrega
- **Descripción:** La asignacion de un activo genera un acta de entrega pendiente que luego se registra firmada; el historial guarda cada custodio.
- **Qué entrega al usuario:** Responsable conocido para cada equipo.
- **Dónde está en el sistema:** /plataforma/activos/asignaciones
- **Reglas vinculadas:** RN-42 · **Historias derivadas:** HU-55
- **Roles autorizados:** Gestor de Activos y Administrador.

#### [RF-44] Mantenimiento y Garantias
- **Descripción:** El sistema registra reparaciones y muestra la vigencia de las garantias.
- **Qué entrega al usuario:** Disponibilidad y costos de los equipos controlados.
- **Dónde está en el sistema:** /plataforma/activos/mantenimiento
- **Reglas vinculadas:** RN-42 · **Historias derivadas:** HU-56
- **Roles autorizados:** Gestor de Activos, Tecnico y Administrador.

---

### Dominio 8: GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA

#### [RF-45] Configurador de Formularios, Campos y Plantillas
- **Descripción:** Cada proceso tiene su opcion Configuracion del formulario (incidentes, solicitudes, cambios y problemas) con campos, listas, reglas y campos personalizados; los servicios tienen plantilla y formulario propios.
- **Qué entrega al usuario:** Procesos configurables sin tocar el codigo.
- **Dónde está en el sistema:** /plataforma/incidentes/configuracion, /solicitudes/configuracion, /cambios/configuracion, /problemas/configuracion
- **Reglas vinculadas:** RN-09, RN-45 · **Historias derivadas:** HU-57
- **Roles autorizados:** Administrador; Gestor de Cambios y Gestor de Problemas en sus formularios.

#### [RF-46] Consulta de la Matriz de Menu y Permisos por Perfil
- **Descripción:** El Administrador asigna perfiles a los usuarios y, junto con el Auditor, consulta las opciones y pestanas que tiene cada perfil.
- **Qué entrega al usuario:** Seguridad granular y auditable.
- **Dónde está en el sistema:** /plataforma/seguridad/usuarios, /plataforma/seguridad/perfiles
- **Reglas vinculadas:** RN-05, RN-07, RN-46 · **Historias derivadas:** HU-58
- **Roles autorizados:** Administrador y Auditor.

#### [RF-47] Monitoreo de Logs de Seguridad e Intentos Fallidos
- **Descripción:** El sistema registra y muestra los accesos (exitosos, fallidos y bloqueos) con IP y la auditoria de cambios de configuracion.
- **Qué entrega al usuario:** Evidencia para ISO/IEC 27001.
- **Dónde está en el sistema:** /plataforma/seguridad/auditoria-sistema
- **Reglas vinculadas:** RN-03, RN-46 · **Historias derivadas:** HU-59
- **Roles autorizados:** Administrador y Auditor.

#### [RF-48] Formularios Dinamicos y Enrutamiento por Servicio
- **Descripción:** Cada servicio define sus campos (texto, area, numero, fecha, correo, lista, casilla), su grupo resolutor y su plantilla (descripcion guia, impacto, urgencia, CI por defecto y tipos de activo).
- **Qué entrega al usuario:** Formularios adaptados a cada tramite.
- **Dónde está en el sistema:** /plataforma/servicios/configuracion/[id]/formulario
- **Reglas vinculadas:** RN-09, RN-45 · **Historias derivadas:** HU-60
- **Roles autorizados:** Administrador (configura); Solicitante y Tecnico (usan).

---

### Dominio 9: GESTION DE PROBLEMAS Y BASE DE ERRORES CONOCIDOS (KEDB)

#### [RF-49] Gestion de Problemas y Base de Errores Conocidos (KEDB)
- **Descripción:** El sistema registra problemas (PRB-AAAA-NNNN) o los escala desde un incidente, vincula incidentes del mismo grupo, registra el analisis de causa raiz (5 porques, Ishikawa, linea de tiempo o combinado) con su categoria, publica errores conocidos (KEDB-NNN) y deriva RFC y articulos de conocimiento.
- **Qué entrega al usuario:** Eliminacion de fallas recurrentes.
- **Dónde está en el sistema:** /plataforma/problemas/*, /api/problemas
- **Reglas vinculadas:** RN-19 · **Historias derivadas:** HU-61, HU-62, HU-63, HU-64, HU-65
- **Roles autorizados:** Gestor de Problemas, Tecnico, Administrador; Supervisor (consulta).

#### [RF-50] Cierre de Problemas Mayores con Riesgo Residual
- **Descripción:** Los problemas mayores (impacto alto o prioridad critica) resueltos necesitan que el Aprobador autorice el cierre describiendo el riesgo residual o lo devuelva con observacion.
- **Qué entrega al usuario:** Cierre formal de las fallas graves.
- **Dónde está en el sistema:** /plataforma/problemas/mayores, /api/problemas/mayores
- **Reglas vinculadas:** RN-49 · **Historias derivadas:** HU-66
- **Roles autorizados:** Aprobador y Administrador.

---

### Dominio 10: GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES

#### [RF-51] Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion
- **Descripción:** El tecnico redacta articulos que pasan a revision; el Supervisor los publica. Todos los perfiles buscan y leen los articulos publicados para su audiencia y los valoran como utiles o no utiles. El Administrador configura categorias y politicas.
- **Qué entrega al usuario:** Conocimiento verificado y con audiencia controlada.
- **Dónde está en el sistema:** /plataforma/conocimiento/*
- **Reglas vinculadas:** RN-13, RN-50 · **Historias derivadas:** HU-67, HU-68, HU-69
- **Roles autorizados:** Tecnico, Supervisor y Administrador (contenido); todos los perfiles (consulta y valoracion).

#### [RF-52] Paneles de Inicio por Perfil
- **Descripción:** Cada perfil tiene un panel de inicio con sus indicadores y pendientes (10 paneles).
- **Qué entrega al usuario:** Prioridades visibles al entrar.
- **Dónde está en el sistema:** /plataforma/inicio, /api/operacion/paneles/*
- **Reglas vinculadas:** RN-07 · **Historias derivadas:** HU-70
- **Roles autorizados:** Todos.

---

### Dominio 11: INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10)

#### [RF-53] Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact
- **Descripción:** El sistema registra comprobantes de proveedores (01 factura, 03 boleta) con calculo de IGV del 18 % y codigo CPE-AAAA-NNNN, y los emite a traves de Nubefact (proveedor autorizado OSE/PSE), que firma el XML y lo envia a la SUNAT. Maneja los estados Borrador, Registrado (pendiente), Aceptado, Rechazado, Error y Anulado; al reintentar primero consulta para no duplicar el numero.
- **Qué entrega al usuario:** Comprobantes electronicos validos sin salir de FlowDesk.
- **Dónde está en el sistema:** /plataforma/activos/comprobantes, /api/facturacion/comprobantes/*, src/modules/facturacion/services/nubefactCliente.ts
- **Reglas vinculadas:** RN-52, RN-53 · **Historias derivadas:** HU-71, HU-72
- **Roles autorizados:** Gestor de Activos y Administrador.

#### [RF-54] Custodia Integra de XML, PDF y CDR
- **Descripción:** El sistema guarda el XML, el PDF y el CDR de cada comprobante con su huella SHA-256 en una tabla inmutable y la recalcula al descargar; si no coincide, no entrega el archivo y registra INTEGRIDAD_FALLIDA.
- **Qué entrega al usuario:** Evidencia tributaria confiable.
- **Dónde está en el sistema:** /api/facturacion/comprobantes/[id]/archivo, comprobante_proveedor_archivo (db/01_tablas.sql y db/07_triggers.sql)
- **Reglas vinculadas:** RN-03, RN-60 · **Historias derivadas:** HU-73
- **Roles autorizados:** Administrador, Auditor, Gestor de Activos y Gestor de Area (su area).

#### [RF-55] Conformidad del Area Usuaria sobre Comprobantes
- **Descripción:** El Gestor de Area da conformidad u observa (con motivo) los comprobantes aceptados de su area; la conformidad puede actualizar el costo de compra y la fecha de adquisicion de los activos vinculados.
- **Qué entrega al usuario:** Lo facturado coincide con lo recibido.
- **Dónde está en el sistema:** /api/facturacion/comprobantes/[id]/conformidad
- **Reglas vinculadas:** RN-54 · **Historias derivadas:** HU-74
- **Roles autorizados:** Gestor de Area y Administrador.

#### [RF-56] Configuracion de la Facturacion Electronica
- **Descripción:** El Administrador configura la ruta de Nubefact, las series y los datos de la institucion, y prueba la conexion con los datos del formulario antes de guardarlos. El token vive solo en la variable de entorno NUBEFACT_TOKEN.
- **Qué entrega al usuario:** Integracion operativa sin exponer secretos.
- **Dónde está en el sistema:** /plataforma/activos/configuracion, /api/facturacion/configuracion, /probar
- **Reglas vinculadas:** RN-52 · **Historias derivadas:** HU-75
- **Roles autorizados:** Administrador.

#### [RF-57] Registro de Proveedores con RUC Validado
- **Descripción:** El RUC del proveedor se guarda en una sola columna, con 11 digitos, prefijo 10, 15, 17 o 20, digito verificador de la SUNAT (modulo 11) y sin repetirse entre proveedores activos. No se consulta el padron de la SUNAT.
- **Qué entrega al usuario:** Comprobantes sin rechazos por datos del proveedor.
- **Dónde está en el sistema:** /api/proveedores, /api/facturacion/proveedores/[id], validarRuc()
- **Reglas vinculadas:** RN-55 · **Historias derivadas:** HU-76
- **Roles autorizados:** Gestor de Activos y Administrador.

#### [RF-58] Consulta y Descarga de Clientes del Equipo 10
- **Descripción:** El servidor consulta la API de clientes del Equipo 10 (GET /api/clientes, encabezado X-API-Key leido de EQUIPO10_API_KEY) con paginacion, la muestra y la descarga en JSON, CSV, XLSX o PDF sin guardar nada. Ante un servidor dormido reintenta una vez y responde 504.
- **Qué entrega al usuario:** Conocer a los clientes externos antes de registrarlos.
- **Dónde está en el sistema:** /plataforma/seguridad/integraciones-api, /api/integraciones/clientes-externos
- **Reglas vinculadas:** RN-52, RN-60 · **Historias derivadas:** HU-77
- **Roles autorizados:** Administrador.

#### [RF-59] Importacion de Clientes del Equipo 10 como Solicitantes
- **Descripción:** El sistema registra a los clientes como Solicitantes en una sola transaccion, sin duplicar por DNI o correo; clasifica cada fila (Ingresado, Ya existe, Duplicado en el lote, Invalido), entrega las contrasenas temporales una sola vez y guarda el detalle inmutable.
- **Qué entrega al usuario:** Alta masiva controlada.
- **Dónde está en el sistema:** /api/integraciones/clientes-externos/importar, api_importacion_usuario (db/01_tablas.sql y db/07_triggers.sql)
- **Reglas vinculadas:** RN-08, RN-56 · **Historias derivadas:** HU-78
- **Roles autorizados:** Administrador.

#### [RF-60] Emision, Rotacion y Revocacion de Credenciales de API
- **Descripción:** El Administrador emite credenciales (client_id y client_secret) con vigencia de 1 a 180 dias, limite por minuto e IPs permitidas; el secreto se muestra una vez y se guarda como HMAC-SHA256. Rotar o revocar anula los tokens activos en la misma transaccion.
- **Qué entrega al usuario:** Acceso controlado y revocable para otros equipos.
- **Dónde está en el sistema:** /api/integraciones/credenciales, /api/integraciones/credenciales/[id]
- **Reglas vinculadas:** RN-52, RN-58 · **Historias derivadas:** HU-79
- **Roles autorizados:** Administrador.

#### [RF-61] API de Consulta de Solicitantes con Token Temporal
- **Descripción:** Otros equipos canjean su credencial por un token de 15 minutos (POST /api/v1/auth/token) y consultan GET /api/v1/solicitantes: solo solicitantes activos y no bloqueados, datos minimos, DNI enmascarado, paginacion y busqueda por correo corporativo. Es de solo lectura (405 ante escritura) y nunca devuelve a los importados del Equipo 10. GET /api/v1/health informa si la API esta operativa (503 si falta API_KEY_SALT o la base de datos) y GET /api/v1/info la describe.
- **Qué entrega al usuario:** Integracion entrante segura.
- **Dónde está en el sistema:** /api/v1/auth/token, /api/v1/solicitantes, /api/v1/health, /api/v1/info, src/shared/lib/seguridad-api-externa.ts
- **Reglas vinculadas:** RN-52, RN-57, RN-58, RN-59 · **Historias derivadas:** HU-80
- **Roles autorizados:** Sistemas externos con credencial.

#### [RF-62] Bitacora Inmutable de Integraciones y Reporte por Registro
- **Descripción:** Cada peticion atendida, extraccion, importacion y operacion de credenciales queda en la bitacora (entrante, saliente o admin), protegida por trigger contra cambios y borrados; cada registro se descarga como reporte PDF y la pantalla resume las ultimas 24 horas.
- **Qué entrega al usuario:** Rendicion de cuentas sobre los datos que entran y salen.
- **Dónde está en el sistema:** /api/integraciones/bitacora, /api/integraciones/bitacora/[id]/reporte
- **Reglas vinculadas:** RN-03, RN-60 · **Historias derivadas:** HU-81
- **Roles autorizados:** Administrador.

---

## Parte II — Requerimientos No Funcionales

## Información del Documento

- **Concepto de Requerimiento No Funcional (RNF):** define los atributos de calidad, restricciones técnicas y condiciones operativas que determinan cómo debe comportarse el sistema.
- **Estándar de referencia:** ISO/IEC 25010 (SQuaRE).
- **Aplicación:** los RNF aplican a los 10 perfiles con independencia del perfil activo.

## 1. Catálogo de Requerimientos No Funcionales

| Código | Requerimiento | Atributo de calidad (ISO/IEC 25010) | Métrica |
| :---: | :--- | :--- | :--- |
| RNF-01 | Eficiencia de Rendimiento y Tiempos de Respuesta | Rendimiento / Eficiencia de Desempeno | Respuestas transaccionales < 2.0 s |
| RNF-02 | Disponibilidad y Continuidad Operativa | Confiabilidad / Disponibilidad | Operatividad minima del 99.5% laboral |
| RNF-03 | Seguridad del Software y Proteccion de Datos | Seguridad | HTTPS, hash de claves y SQL parametrizado |
| RNF-04 | Usabilidad y Adaptabilidad Multidispositivo | Usabilidad | Diseno responsivo y sistema de diseno unico |
| RNF-05 | Escalabilidad y Capacidad Concurrente | Capacidad y Escalabilidad | 50 sesiones simultaneas sin demora |
| RNF-06 | Mantenibilidad, Modularidad y Arquitectura | Mantenibilidad | Capas desacopladas y modulos por dominio |
| RNF-07 | Interoperabilidad Segura con Sistemas Externos | Compatibilidad / Interoperabilidad | APIs REST JSON con autenticacion y limites |
| RNF-08 | Tolerancia a Fallas de Servicios Externos | Confiabilidad / Tolerancia a Fallas | Reintento controlado y sin duplicados |

## 2. Desarrollo Detallado de Requerimientos No Funcionales

### [RNF-01] Eficiencia de Rendimiento y Tiempos de Respuesta
- **Atributo de calidad:** Rendimiento / Eficiencia de Desempeno.
- **Qué define para el sistema:** El software debe responder de manera agil ante las solicitudes del personal.
- **Criterio de medición y aceptación:**
  - Las transacciones cotidianas (filtrado de bandejas, busqueda en el catalogo, comentarios y cambios de estado) deben completarse en no mas de 1.5 a 2.0 segundos en condiciones habituales de red.
  - La exportacion de reportes en CSV debe completarse en menos de 3.5 segundos para hasta diez mil registros.
- **Impacto en el servicio:** Evita que la plataforma sea un cuello de botella para la atencion.

### [RNF-02] Disponibilidad y Continuidad Operativa
- **Atributo de calidad:** Confiabilidad / Disponibilidad.
- **Qué define para el sistema:** La plataforma debe estar operativa durante la jornada productiva.
- **Criterio de medición y aceptación:**
  - Disponibilidad no menor al 99.5 % en el horario laboral (lunes a sabado de 07:00 a 20:00).
  - Tiempo medio de recuperacion (MTTR) ante una falla no mayor a 30 minutos.
- **Impacto en el servicio:** Siempre hay un canal formal para reportar contingencias.

### [RNF-03] Seguridad del Software y Proteccion de Datos
- **Atributo de calidad:** Seguridad.
- **Qué define para el sistema:** El software debe proteger la privacidad e integridad de los datos transmitidos y almacenados.
- **Criterio de medición y aceptación:**
  - Todo el trafico debe cursar por HTTPS.
  - Las contrasenas se guardan con bcrypt; los secretos de las credenciales de API, como HMAC-SHA256 con un pepper (API_KEY_SALT).
  - La sesion viaja en una cookie HttpOnly firmada (JWT).
  - Las consultas a la base son parametrizadas y la logica SQL vive en rutinas fn_/sp_ de la base.
  - Las operaciones de escritura de la pantalla de integraciones exigen el mismo origen (proteccion CSRF).
- **Impacto en el servicio:** Previene accesos no autorizados y fugas de informacion.

### [RNF-04] Usabilidad y Adaptabilidad Multidispositivo
- **Atributo de calidad:** Usabilidad.
- **Qué define para el sistema:** La interfaz debe ser clara y accesible desde distintos dispositivos.
- **Criterio de medición y aceptación:**
  - La interfaz se adapta a anchos desde 360 pixeles sin perdida de funcionalidad.
  - Cualquier colaborador registra una solicitud en menos de 3 minutos.
  - Todas las pantallas usan el mismo sistema de diseno (pestanas, botones, titulos y estados vacios); `npm run test:estilos` detecta las desviaciones.
- **Impacto en el servicio:** Adopcion inmediata de la herramienta.

### [RNF-05] Escalabilidad y Capacidad Concurrente
- **Atributo de calidad:** Capacidad y Escalabilidad.
- **Qué define para el sistema:** La arquitectura debe soportar el crecimiento de la demanda.
- **Criterio de medición y aceptación:**
  - Minimo 50 usuarios concurrentes y mas de 10 000 expedientes sin bloqueos ni aumentos mayores al 20 % en los tiempos de respuesta.
- **Impacto en el servicio:** Viabilidad para organizaciones medianas.

### [RNF-06] Mantenibilidad, Modularidad y Arquitectura
- **Atributo de calidad:** Mantenibilidad.
- **Qué define para el sistema:** La aplicacion debe estructurarse en componentes desacoplados y legibles.
- **Criterio de medición y aceptación:**
  - Separacion en presentacion (src/app y vistas), servicios (src/modules/*/services) y persistencia (rutinas fn_/sp_ en PostgreSQL); el codigo TypeScript no contiene SQL.
  - Modulos independientes por dominio (tickets, cambios, problemas, activos, facturacion, integraciones, etc.).
  - La base de datos se define en los scripts db/01 a db/08, uno por tipo de objeto, y se regeneran desde la base con scripts/exportar_base_de_datos.js.
- **Impacto en el servicio:** Menor costo de mantenimiento y evolucion ordenada.

### [RNF-07] Interoperabilidad Segura con Sistemas Externos
- **Atributo de calidad:** Compatibilidad / Interoperabilidad.
- **Qué define para el sistema:** FlowDesk debe intercambiar datos con Nubefact/SUNAT y con otros equipos mediante contratos REST documentados, sin exponer secretos.
- **Criterio de medición y aceptación:**
  - Las llamadas salientes (Nubefact, Equipo 10) se hacen siempre desde el servidor; los secretos (NUBEFACT_TOKEN, EQUIPO10_API_KEY, API_KEY_SALT) solo existen como variables de entorno.
  - La API entrante exige HTTPS, token de 15 minutos, limite por minuto (60 por defecto) y bloqueo por fuerza bruta calculado en la base (funciona en Vercel, que no guarda memoria entre peticiones).
  - Los contratos estan documentados para los otros equipos (docs/integraciones/GUIA_API_SOLICITANTES.md).
  - Las respuestas de error usan codigos HTTP y un campo `error` estandar (400, 401, 403, 405, 429, 500, 503).
- **Impacto en el servicio:** Integraciones auditables y seguras con terceros.

### [RNF-08] Tolerancia a Fallas de Servicios Externos
- **Atributo de calidad:** Confiabilidad / Tolerancia a Fallas.
- **Qué define para el sistema:** Una falla de Nubefact o del Equipo 10 no debe dejar datos inconsistentes ni bloquear el resto del sistema.
- **Criterio de medición y aceptación:**
  - Ante falta de respuesta del Equipo 10, un reintento y luego 504 con aviso; ante 502/503/504 de arranque, espera de 4 s y reintento.
  - Un comprobante que falla por red queda en ERROR con su numero; al reintentar se consulta primero a Nubefact para no emitir dos veces.
  - La importacion de clientes es todo o nada (una transaccion).
  - Las descargas de archivos de Nubefact tienen limite de 30 s y 5 MB.
- **Impacto en el servicio:** El sistema sigue operando aunque un tercero falle.

---

## Parte III — Reglas de Negocio

## Información del Documento y Marco Metodológico

- **Concepto de Regla de Negocio:** directriz, restricción o condición que dicta cómo opera la organización. **Existe independientemente del software**; el sistema la cumple y la automatiza.
- **Roles de la organización:** los mismos 10 roles de la Parte I.
- **Regla de lectura:** el apartado *Automatización en el software* describe cómo el sistema hace cumplir la regla.

## 1. Secuencia Operativa del Negocio

Las reglas se ordenan siguiendo las dependencias naturales del servicio:

1. **GOBERNANZA Y ACCESO AL SERVICIO** — Sin identidad, confidencialidad y trazabilidad ninguna atención es válida.
2. **USUARIOS Y ROLES ORGANIZACIONALES** — Define quién compone la organización y qué facultades tiene cada perfil.
3. **CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA)** — Fija los compromisos que TI asume antes de recibir solicitudes.
4. **DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA** — Organiza la estructura y la capacidad del equipo que atiende.
5. **CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE** — Regula la ejecución real del servicio: atención oportuna, justa y transparente.
6. **GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4)** — Evita interrupciones causadas por cambios no controlados.
7. **GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM)** — Mantiene la visibilidad de la infraestructura y del patrimonio que soporta el negocio.
8. **GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA** — Separa la configuración de la plataforma de la operación diaria.
9. **GESTION DE PROBLEMAS Y BASE DE ERRORES CONOCIDOS (KEDB)** — Elimina las causas de los incidentes recurrentes.
10. **GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES** — Convierte la experiencia en conocimiento y los datos en decisiones.
11. **INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10)** — Asegura que los datos que entran y salen hacia terceros sean válidos, mínimos y auditables.

## 2. Resumen del Catálogo de Reglas de Negocio

| Código | Regla | Dominio | RF que la aplican | Historias |
| :---: | :--- | :--- | :--- | :--- |
| RN-01 | Identificacion Obligatoria y No Repudio del Solicitante | 1. GOBERNANZA Y ACCESO AL SERVICIO | RF-01, RF-02, RF-27 | HU-01, HU-03, HU-04, HU-38 |
| RN-02 | Confidencialidad de la Informacion Institucional en Servicios | 1. GOBERNANZA Y ACCESO AL SERVICIO | RF-14 | HU-19, HU-20 |
| RN-03 | Trazabilidad e Inalterabilidad de la Evidencia Operativa | 1. GOBERNANZA Y ACCESO AL SERVICIO | RF-04, RF-26, RF-33, RF-47, RF-54, RF-62 | HU-02, HU-37, HU-59, HU-73, HU-81 |
| RN-04 | Segregacion de Funciones y Prevencion de Conflicto de Interes | 1. GOBERNANZA Y ACCESO AL SERVICIO | RF-04, RF-16, RF-29 | HU-06, HU-23, HU-40 |
| RN-05 | Delimitacion de Responsabilidades por Puesto | 2. USUARIOS Y ROLES ORGANIZACIONALES | RF-05, RF-06, RF-46 | HU-07, HU-08 |
| RN-06 | Exclusividad de Rol en Ejecucion | 2. USUARIOS Y ROLES ORGANIZACIONALES | RF-06 | HU-09 |
| RN-07 | Restriccion de Atribuciones y Minimo Privilegio Operativo | 2. USUARIOS Y ROLES ORGANIZACIONALES | RF-06, RF-46, RF-52 | HU-08, HU-09, HU-58, HU-70 |
| RN-08 | Unicidad de Identidad Corporativa por Trabajador | 2. USUARIOS Y ROLES ORGANIZACIONALES | RF-01, RF-03, RF-05, RF-59 | HU-01, HU-05, HU-07, HU-78 |
| RN-09 | Formalizacion del Portafolio de Servicios | 3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA) | RF-07, RF-08, RF-28, RF-45, RF-48 | HU-10, HU-12, HU-39, HU-60 |
| RN-10 | Cumplimiento Obligatorio de Tiempos de Servicio (SLA) | 3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA) | RF-07 | HU-11, HU-30 |
| RN-11 | Estandarizacion de Protocolos de Atencion | 3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA) | RF-09 | HU-13 |
| RN-12 | Autorizacion Previa para Recursos Criticos | 3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA) | RF-07, RF-16 | HU-12, HU-20, HU-22, HU-60 |
| RN-13 | Politica de Fomento al Autoservicio | 3. CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA) | RF-51 | HU-69 |
| RN-14 | Responsabilidad Jerarquica y Supervision por Area | 4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA | RF-10 | HU-14, HU-15 |
| RN-15 | Asignacion Escalonada por Niveles de Complejidad | 4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA | RF-11, RF-17 | HU-15, HU-16 |
| RN-16 | Tope de Carga por Tecnico | 4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA | RF-11, RF-12, RF-17 | HU-16, HU-17, HU-24 |
| RN-17 | Asignacion Exclusiva a Personal Disponible | 4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA | RF-11, RF-12, RF-17 | HU-16, HU-17, HU-18 |
| RN-18 | Ausencias de Tecnicos con Reemplazo Obligatorio | 4. DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA | RF-13 | HU-18 |
| RN-19 | Diferenciacion Operativa entre Incidentes y Solicitudes de Servicio | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-08, RF-14, RF-49 | HU-19, HU-20, HU-61, HU-62, HU-63, HU-64, HU-65 |
| RN-20 | Codigo Institucional Unico de Expediente | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-14 | HU-19, HU-20 |
| RN-21 | Priorizacion Objetiva por Matriz de Impacto y Urgencia | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-15 | HU-21 |
| RN-22 | Sustento Obligatorio ante Denegacion de Solicitudes | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-16, RF-29 | HU-22 |
| RN-23 | Suspension de Tiempos de SLA por Espera | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-18 | HU-25 |
| RN-24 | Reserva de la Coordinacion y Deliberacion Tecnica | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-19 | HU-26 |
| RN-25 | Sustento Obligatorio de la Solucion Tecnica | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-20 | HU-27 |
| RN-26 | Evaluacion de Satisfaccion Exclusiva por el Solicitante Titular | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-21 | HU-28 |
| RN-27 | Cierre por Aceptacion Tacita tras Plazo de Conformidad | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-22, RF-25 | HU-29 |
| RN-28 | Admisibilidad Segura de Evidencias Documentales | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-14 | HU-19 |
| RN-29 | Alerta Proactiva ante Riesgo de Vencimiento de SLA | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-23 | HU-11, HU-30, HU-31 |
| RN-30 | Visibilidad de los Hitos del Servicio | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-04, RF-09 | HU-06, HU-13 |
| RN-31 | Custodia de Indicadores Gerenciales del Servicio | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-24 | HU-32, HU-33, HU-34, HU-35 |
| RN-32 | Registro a Nombre de Otro segun Nivel de Prioridad | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-27 | HU-38 |
| RN-33 | Solicitud pendiente de Aprobacion no es Trabajo de TI | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-16, RF-34 | HU-22, HU-45 |
| RN-34 | Reapertura Acotada | 5. CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE | RF-25 | HU-36 |
| RN-35 | Autorizacion Obligatoria de Cambios | 6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4) | RF-31, RF-35, RF-36 | HU-42, HU-46, HU-47 |
| RN-36 | Autoexclusion por Conflicto de Interes en Votacion CAB | 6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4) | RF-31 | HU-40, HU-42 |
| RN-37 | Plan Obligatorio de Reversion (Rollback) y Revision Post-Implementacion (PIR) | 6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4) | RF-30, RF-33 | HU-41, HU-44 |
| RN-38 | Validacion Estricta de CI y Trazabilidad CMDB en Cambios | 6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4) | RF-30 | HU-41, HU-49 |
| RN-39 | Prevencion de Solapamiento Horario en RFCs | 6. GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4) | RF-30, RF-32 | HU-41, HU-43 |
| RN-40 | Integridad y Relaciones Topologicas en CMDB | 7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM) | RF-37, RF-38 | HU-49 |
| RN-41 | Trazabilidad Legal de Licenciamiento de Software (SAM) | 7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM) | RF-37, RF-39 | HU-50 |
| RN-42 | Transiciones Controladas del Ciclo de Vida y Custodia de Activos (ITAM) | 7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM) | RF-37, RF-42, RF-43, RF-44 | HU-48, HU-51, HU-54, HU-55, HU-56 |
| RN-43 | Semaforo de Cumplimiento de Licencias SAM | 7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM) | RF-39 | HU-50 |
| RN-44 | Decision de Bajas y Renovaciones por Monto | 7. GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM) | RF-29, RF-40 | HU-51, HU-52 |
| RN-45 | Segregacion entre Configuracion de Plataforma y Operacion del Servicio | 8. GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA | RF-45, RF-48 | HU-57 |
| RN-46 | Inmutabilidad de la Matriz RBAC y Registro de Auditoria | 8. GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA | RF-46, RF-47 | HU-02, HU-58, HU-59 |
| RN-47 | Blindaje RBAC Anti-Bloqueo de la Plataforma | 8. GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA | RF-05 | HU-07, HU-08 |
| RN-48 | Segregacion SoD del Administrador en la Mesa de Servicio | 8. GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA | — | HU-08 |
| RN-49 | Cierre de Problema Mayor con Riesgo Residual Aceptado | 9. GESTION DE PROBLEMAS Y BASE DE ERRORES CONOCIDOS (KEDB) | RF-50 | HU-66 |
| RN-50 | Ciclo Editorial y Audiencia del Conocimiento (KCS) | 10. GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES | RF-51 | HU-67, HU-68, HU-69 |
| RN-51 | Reportabilidad Ejecutiva Consolidada y Exportacion CSV | 10. GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES | RF-24 | HU-32 |
| RN-52 | Custodia de Secretos de Integracion | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-53, RF-56, RF-58, RF-60, RF-61 | HU-72, HU-75, HU-77, HU-79 |
| RN-53 | Emision Electronica solo mediante Proveedor Autorizado y sin Duplicar Numero | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-53 | HU-71, HU-72 |
| RN-54 | Conformidad del Area Usuaria antes de Afectar el Costo del Activo | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-55 | HU-74 |
| RN-55 | RUC Valido y Unico por Proveedor | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-41, RF-57 | HU-53, HU-76 |
| RN-56 | Importacion de Clientes Externos sin Duplicados y Todo o Nada | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-59 | HU-78 |
| RN-57 | Minimo Dato y No Reexportacion | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-61 | HU-80 |
| RN-58 | Credenciales de API con Vigencia, Limite y Revocacion | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-60, RF-61 | HU-79, HU-80 |
| RN-59 | Bloqueo por Abuso de la API | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-61 | HU-80 |
| RN-60 | Bitacora de Integraciones Inmutable | 11. INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10) | RF-54, RF-58, RF-62 | HU-73, HU-77, HU-81 |

## 3. Especificación Detallada de Reglas de Negocio

### Dominio 1: GOBERNANZA Y ACCESO AL SERVICIO

#### [RN-01] Identificacion Obligatoria y No Repudio del Solicitante
- **Directriz de negocio:** Toda solicitud debe estar vinculada a un colaborador activo con identidad acreditada. Se prohiben las atenciones anonimas. El registro a nombre de un tercero solo lo hacen el personal de soporte y los usuarios autorizados por su nivel de prioridad, y queda constancia de quien lo registro.
- **Razón de negocio:** Garantizar el no repudio y la legitimidad en el uso de los recursos.
- **Automatización en el software:** El software exige autenticacion y asocia el solicitante real y quien registro el ticket.
- **Roles involucrados:** Solicitante, personal de soporte y Administrador.

#### [RN-02] Confidencialidad de la Informacion Institucional en Servicios
- **Directriz de negocio:** La informacion expuesta durante la atencion de un ticket esta amparada por reserva profesional.
- **Razón de negocio:** Proteger los activos de informacion y la privacidad.
- **Automatización en el software:** El software restringe el detalle y los adjuntos del ticket a las partes autorizadas segun el alcance de cada perfil.
- **Roles involucrados:** Todos los roles.

#### [RN-03] Trazabilidad e Inalterabilidad de la Evidencia Operativa
- **Directriz de negocio:** Todo evento del ciclo de vida del servicio constituye un registro probatorio que nadie puede modificar ni eliminar.
- **Razón de negocio:** Transparencia y cumplimiento de auditorias (ITIL / ISO 20000).
- **Automatización en el software:** Las bitacoras de tickets y la auditoria del sistema son acumulativas; las bitacoras de integraciones, de importaciones y los archivos de comprobantes estan protegidos por triggers contra modificacion y borrado.
- **Roles involucrados:** Todos; ni el Administrador puede borrar trazas.

#### [RN-04] Segregacion de Funciones y Prevencion de Conflicto de Interes
- **Directriz de negocio:** Quien solicita un servicio, un cambio o una baja no puede autorizar su propio pedido.
- **Razón de negocio:** Evitar fraudes y autoaprobaciones.
- **Automatización en el software:** El software bloquea la aprobacion propia en solicitudes, cambios (voto CAB y aprobaciones) y bajas de activos, y el panel del Auditor lista las autoaprobaciones detectadas.
- **Roles involucrados:** Solicitante, Gestor de Area, Aprobador, Gestor de Activos y Auditor.

---

### Dominio 2: USUARIOS Y ROLES ORGANIZACIONALES

#### [RN-05] Delimitacion de Responsabilidades por Puesto
- **Directriz de negocio:** La mesa de ayuda opera con diez perfiles: Administrador, Tecnico, Solicitante, Supervisor, Gestor de Area, Auditor, Aprobador, Gestor de Cambios, Gestor de Activos y Configuracion, y Gestor de Problemas.
- **Razón de negocio:** Organizar el trabajo segun la estructura funcional.
- **Automatización en el software:** Control de acceso basado en roles.
- **Roles involucrados:** Los 10 perfiles.

#### [RN-06] Exclusividad de Rol en Ejecucion
- **Directriz de negocio:** Quien tiene varios perfiles actua bajo uno solo a la vez.
- **Razón de negocio:** Impedir que se usen facultades de un rol en tramites de otro.
- **Automatización en el software:** El software exige elegir el perfil activo y registra bajo cual se ejecuto cada accion.
- **Roles involucrados:** Colaboradores con mas de un perfil.

#### [RN-07] Restriccion de Atribuciones y Minimo Privilegio Operativo
- **Directriz de negocio:** Cada colaborador solo consulta y gestiona lo pertinente a sus funciones.
- **Razón de negocio:** Privacidad y no interferencia.
- **Automatización en el software:** Menu, pestanas, acciones y APIs filtrados por perfil; las URL no permitidas llevan a 403.
- **Roles involucrados:** Todos.

#### [RN-08] Unicidad de Identidad Corporativa por Trabajador
- **Directriz de negocio:** Cada colaborador tiene una unica identidad respaldada por su correo y su documento.
- **Razón de negocio:** Historial univoco de cada persona.
- **Automatización en el software:** El software valida la unicidad del DNI y de los correos en el alta manual y en la importacion de clientes externos.
- **Roles involucrados:** Administrador.

---

### Dominio 3: CATALOGO DE SERVICIOS Y ACUERDOS DE NIVEL DE SERVICIO (SLA)

#### [RN-09] Formalizacion del Portafolio de Servicios
- **Directriz de negocio:** Toda asistencia debe estar catalogada con su objetivo, area responsable, impacto y compuerta de aprobacion.
- **Razón de negocio:** Ordenar la demanda segun compromisos oficiales.
- **Automatización en el software:** El registro de solicitudes parte del catalogo formal.
- **Roles involucrados:** Administrador y Solicitante.

#### [RN-10] Cumplimiento Obligatorio de Tiempos de Servicio (SLA)
- **Directriz de negocio:** Todo servicio tiene plazo de primera respuesta y de resolucion.
- **Razón de negocio:** Continuidad del negocio y medicion objetiva.
- **Automatización en el software:** El software fija el limite al crear el ticket (SLA del servicio o de la prioridad) y lo calcula en horas corridas, descontando solo el tiempo En espera.
- **Roles involucrados:** Tecnico, Supervisor y Solicitante.

#### [RN-11] Estandarizacion de Protocolos de Atencion
- **Directriz de negocio:** Los servicios delicados se atienden siguiendo pasos definidos.
- **Razón de negocio:** Calidad homogenea.
- **Automatización en el software:** Cada servicio define sus pasos; la solicitud nace en el primero y el Supervisor la avanza desde la ficha; la bitacora registra cada paso.
- **Roles involucrados:** Tecnicos y Supervisores.

#### [RN-12] Autorizacion Previa para Recursos Criticos
- **Directriz de negocio:** Las peticiones de equipos, licencias con costo o accesos estrategicos requieren aprobacion del jefe de area.
- **Razón de negocio:** Control del gasto y de la seguridad.
- **Automatización en el software:** La solicitud de un servicio con aprobacion queda pendiente hasta la decision del Gestor de Area.
- **Roles involucrados:** Solicitante, Gestor de Area y Tecnico.

#### [RN-13] Politica de Fomento al Autoservicio
- **Directriz de negocio:** La organizacion promueve la resolucion autonoma mediante articulos de ayuda.
- **Razón de negocio:** Liberar capacidad tecnica.
- **Automatización en el software:** La base de conocimiento esta disponible para todos los perfiles, filtrada por la audiencia de cada articulo.
- **Roles involucrados:** Solicitante, Tecnico, Supervisor y Administrador.

---

### Dominio 4: DEPARTAMENTOS TECNICOS Y CAPACIDAD OPERATIVA

#### [RN-14] Responsabilidad Jerarquica y Supervision por Area
- **Directriz de negocio:** Cada grupo tecnico tiene un Supervisor formal.
- **Razón de negocio:** Liderazgo y responsabilidad por especialidad.
- **Automatización en el software:** El Supervisor solo ve, asigna y reporta sobre los grupos que supervisa.
- **Roles involucrados:** Administrador y Supervisor.

#### [RN-15] Asignacion Escalonada por Niveles de Complejidad
- **Directriz de negocio:** Los casos se distribuyen por nivel: N1 soporte basico, N2 especialistas, N3 infraestructura central.
- **Razón de negocio:** Resolver en primer contacto y reservar a los especialistas.
- **Automatización en el software:** El tecnico tiene su nivel registrado y el Supervisor escala de grupo cuando hace falta.
- **Roles involucrados:** Supervisor y Tecnico.

#### [RN-16] Tope de Carga por Tecnico
- **Directriz de negocio:** Ningun tecnico puede superar el tope de tickets activos definido en su ficha (8 por defecto).
- **Razón de negocio:** Prevenir la sobrecarga.
- **Automatización en el software:** El software rechaza la asignacion o la toma que alcanza el tope e informa la carga actual.
- **Roles involucrados:** Tecnico y Supervisor.

#### [RN-17] Asignacion Exclusiva a Personal Disponible
- **Directriz de negocio:** Los tickets solo deben asignarse a tecnicos disponibles.
- **Razón de negocio:** Evitar casos desatendidos en bandejas de ausentes.
- **Automatización en el software:** El software rechaza asignar o tomar un ticket si el tecnico tiene una ausencia registrada para ese dia o esta de vacaciones o licencia.
- **Roles involucrados:** Tecnicos y Supervisores.

#### [RN-18] Ausencias de Tecnicos con Reemplazo Obligatorio
- **Directriz de negocio:** Las ausencias programadas se registran con un tecnico de reemplazo disponible.
- **Razón de negocio:** Continuidad de la atencion.
- **Automatización en el software:** Grupos y tecnicos de TI registra las ausencias y rechaza cruces de fechas y reemplazos ausentes o iguales al ausente.
- **Roles involucrados:** Supervisor y Administrador.

---

### Dominio 5: CICLO DE VIDA DE TICKETS, CALIDAD Y CIERRE

#### [RN-19] Diferenciacion Operativa entre Incidentes y Solicitudes de Servicio
- **Directriz de negocio:** Incidente: interrupcion no planificada que requiere restauracion. Solicitud: peticion prevista en el catalogo, sujeta a aprobacion. Problema: causa de uno o varios incidentes.
- **Razón de negocio:** Priorizar la continuidad operativa.
- **Automatización en el software:** Reglas y validaciones distintas por tipo; solo los incidentes se vinculan a problemas.
- **Roles involucrados:** Solicitante, Tecnico y Gestor de Problemas.

#### [RN-20] Codigo Institucional Unico de Expediente
- **Directriz de negocio:** Toda atencion tiene una clave unica e irrepetible.
- **Razón de negocio:** Expediente localizable e inalterable.
- **Automatización en el software:** Correlativos INC-AAAA-NNNN, REQ-AAAA-NNNN, PRB-AAAA-NNNN, RFC-AAAA-NNNN, IM-AAAA-NNNN, KB-AAAA-NNNN, KEDB-NNN y CPE-AAAA-NNNN.
- **Roles involucrados:** Todos.

#### [RN-21] Priorizacion Objetiva por Matriz de Impacto y Urgencia
- **Directriz de negocio:** El orden de atencion lo determina la gravedad objetiva del caso.
- **Razón de negocio:** Atender primero lo que paraliza al negocio.
- **Automatización en el software:** La prioridad se calcula con la matriz institucional configurada; el usuario no la elige.
- **Roles involucrados:** Solicitante, Tecnico y Administrador.

#### [RN-22] Sustento Obligatorio ante Denegacion de Solicitudes
- **Directriz de negocio:** Toda denegacion debe tener un motivo y cancela el pedido.
- **Razón de negocio:** Transparencia de las decisiones.
- **Automatización en el software:** El rechazo exige un motivo de al menos 5 caracteres y deja la solicitud Cancelada con el motivo visible.
- **Roles involucrados:** Gestor de Area y Solicitante.

#### [RN-23] Suspension de Tiempos de SLA por Espera
- **Directriz de negocio:** El SLA se detiene cuando el trabajo depende del solicitante, de un proveedor, de un repuesto o de una autorizacion.
- **Razón de negocio:** Medir con justicia al equipo tecnico.
- **Automatización en el software:** El estado En espera exige un motivo, detiene el reloj y suma el tiempo pausado al limite.
- **Roles involucrados:** Tecnico y Solicitante.

#### [RN-24] Reserva de la Coordinacion y Deliberacion Tecnica
- **Directriz de negocio:** Las notas de diagnostico interno no se exponen al solicitante.
- **Razón de negocio:** Comunicacion formal y clara.
- **Automatización en el software:** Notas internas visibles solo para tecnicos y supervisores.
- **Roles involucrados:** Tecnicos y Supervisores.

#### [RN-25] Sustento Obligatorio de la Solucion Tecnica
- **Directriz de negocio:** Ningun caso se resuelve sin describir la solucion y su categoria.
- **Razón de negocio:** Memoria operativa y constancia del trabajo.
- **Automatización en el software:** El estado Resuelto exige solucion y categoria de resolucion.
- **Roles involucrados:** Tecnico y Auditor.

#### [RN-26] Evaluacion de Satisfaccion Exclusiva por el Solicitante Titular
- **Directriz de negocio:** Solo el solicitante califica la atencion.
- **Razón de negocio:** Indicadores fieles.
- **Automatización en el software:** La calificacion se habilita solo al titular, una vez, en tickets resueltos.
- **Roles involucrados:** Solicitante y Supervisor.

#### [RN-27] Cierre por Aceptacion Tacita tras Plazo de Conformidad
- **Directriz de negocio:** Resuelto el caso, el solicitante tiene 48 horas para confirmar o reabrir; vencido el plazo se asume la conformidad.
- **Razón de negocio:** Evitar casos pendientes de cierre indefinidamente.
- **Automatización en el software:** Si el solicitante no confirma ni reabre dentro del plazo configurado, el sistema cierra el ticket por aceptacion tacita y lo anota en la bitacora.
- **Roles involucrados:** Solicitante.

#### [RN-28] Admisibilidad Segura de Evidencias Documentales
- **Directriz de negocio:** Las evidencias no pueden ser archivos ejecutables.
- **Razón de negocio:** Proteger la red.
- **Automatización en el software:** Adjuntos de hasta 5 MB; se rechazan las extensiones ejecutables.
- **Roles involucrados:** Solicitante y Tecnico.

#### [RN-29] Alerta Proactiva ante Riesgo de Vencimiento de SLA
- **Directriz de negocio:** Cuando un caso consume la mayor parte de su plazo, la jefatura debe poder intervenir.
- **Razón de negocio:** Prevenir incumplimientos.
- **Automatización en el software:** Marca por vencer con menos del 25 % del tiempo y vencido al superarlo; umbrales preventivo (75 %) y critico (90 %) configurables; Monitor de SLA del Supervisor.
- **Roles involucrados:** Supervisor y Tecnico.

#### [RN-30] Visibilidad de los Hitos del Servicio
- **Directriz de negocio:** Los colaboradores deben poder conocer el avance de su caso sin pedirlo.
- **Razón de negocio:** Reducir consultas reiterativas.
- **Automatización en el software:** Cada registro, asignacion, cambio de estado, paso del flujo y comentario publico queda en la bitacora del ticket, visible para el solicitante en Mis incidentes y Mis solicitudes.
- **Roles involucrados:** Solicitante, Gestor de Area y Tecnico.

#### [RN-31] Custodia de Indicadores Gerenciales del Servicio
- **Directriz de negocio:** Los indicadores consolidados son informacion reservada para la gestion.
- **Razón de negocio:** Confidencialidad de los indicadores.
- **Automatización en el software:** Los reportes se muestran segun el perfil y su alcance (Administrador, Supervisor, Gestor de Area, Auditor y Gestores de proceso).
- **Roles involucrados:** Perfiles de gestion y Auditor.

#### [RN-32] Registro a Nombre de Otro segun Nivel de Prioridad
- **Directriz de negocio:** El personal de soporte puede registrar tickets a nombre de cualquier colaborador; los solicitantes, solo si su nivel de prioridad es de 1 (VIP) a 4 (Operativa).
- **Razón de negocio:** Agilidad sin abrir la puerta al uso indebido.
- **Automatización en el software:** El campo en_nombre_de_otro se muestra y se acepta segun prioridad_minima (configuracion_sistema, clave formularios_solicitante_config, en db/02_datos.sql).
- **Roles involucrados:** Personal de soporte y Solicitante.

#### [RN-33] Solicitud pendiente de Aprobacion no es Trabajo de TI
- **Directriz de negocio:** Mientras una solicitud espera la aprobacion del jefe, no se asigna, no se atiende, no cuenta como por asignar y su SLA no se marca vencido; tampoco puede originar un cambio.
- **Razón de negocio:** No consumir capacidad tecnica en pedidos no autorizados.
- **Automatización en el software:** Regla unica ticketEsperaAprobacion / sqlEsperaAprobacion usada en paneles, bandejas y reportes.
- **Roles involucrados:** Gestor de Area, Tecnico y Supervisor.

#### [RN-34] Reapertura Acotada
- **Directriz de negocio:** Solo se reabre un ticket Resuelto, dentro de la ventana configurada (48 h) y con motivo; un ticket Cerrado no se reabre.
- **Razón de negocio:** Evitar reaperturas indefinidas y duplicados.
- **Automatización en el software:** Motivo de al menos 8 caracteres; vuelve a En proceso y suma conteo_reaperturas.
- **Roles involucrados:** Solicitante.

---

### Dominio 6: GESTION DE CAMBIOS (CHANGE ENABLEMENT - ITIL v4)

#### [RN-35] Autorizacion Obligatoria de Cambios
- **Directriz de negocio:** Todo cambio Normal requiere la autorizacion del CAB; los de Emergencia, el dictamen del ECAB; los Estandar estan preautorizados por su modelo.
- **Razón de negocio:** Mitigar el riesgo de caidas por cambios.
- **Automatización en el software:** La RFC Normal solo pasa a Aprobado con quorum mayoritario; la Estandar nace Aprobada al cumplir su modelo; la de Emergencia depende del dictamen ECAB.
- **Roles involucrados:** Aprobador y Gestor de Cambios.

#### [RN-36] Autoexclusion por Conflicto de Interes en Votacion CAB
- **Directriz de negocio:** Nadie vota ni aprueba una RFC en la que es solicitante o responsable.
- **Razón de negocio:** Objetividad en la evaluacion.
- **Automatización en el software:** El software impide el voto y la aprobacion propios; cada miembro vota una sola vez.
- **Roles involucrados:** Aprobador y Gestor de Cambios.

#### [RN-37] Plan Obligatorio de Reversion (Rollback) y Revision Post-Implementacion (PIR)
- **Directriz de negocio:** Toda RFC Normal tiene plan de reversa y de pruebas; todo cambio exitoso o fallido tiene PIR.
- **Razón de negocio:** Minimizar la indisponibilidad y aprender.
- **Automatización en el software:** El formulario exige los planes (en emergencias pueden quedar pendientes de regularizacion); la PIR exige 10 caracteres y se marca vencida a los 5 dias.
- **Roles involucrados:** Tecnico, Gestor de Cambios y Auditor.

#### [RN-38] Validacion Estricta de CI y Trazabilidad CMDB en Cambios
- **Directriz de negocio:** Toda RFC se asocia a un CI activo de la CMDB y deja constancia en su trazabilidad.
- **Razón de negocio:** Historial completo de intervenciones.
- **Automatización en el software:** crearCambio verifica el CI y registra el evento en cmdb_actualizacion.
- **Roles involucrados:** Gestor de Cambios, Tecnico y Gestor de Activos.

#### [RN-39] Prevencion de Solapamiento Horario en RFCs
- **Directriz de negocio:** No se programan dos cambios simultaneos sobre el mismo CI.
- **Razón de negocio:** Evitar intervenciones que se interfieren.
- **Automatización en el software:** Al crear la RFC se rechaza el cruce con cambios activos (estados 3, 4 y 5) sobre el mismo CI (409); el calendario marca los cruces.
- **Roles involucrados:** Gestor de Cambios y Aprobador.

---

### Dominio 7: GESTION DE ACTIVOS Y CONFIGURACION (ITAM / SACM)

#### [RN-40] Integridad y Relaciones Topologicas en CMDB
- **Directriz de negocio:** Todo CI debe estar documentado con sus relaciones de dependencia.
- **Razón de negocio:** Analizar el impacto antes de intervenir.
- **Automatización en el software:** La CMDB guarda las relaciones, la topologia y el historial de cada CI.
- **Roles involucrados:** Gestor de Activos y Gestor de Cambios.

#### [RN-41] Trazabilidad Legal de Licenciamiento de Software (SAM)
- **Directriz de negocio:** Todo software usado debe estar amparado por una licencia vigente sin superar lo adquirido.
- **Razón de negocio:** Evitar contingencias legales y sobrecostos.
- **Automatización en el software:** El sistema calcula el uso de cada licencia frente a lo adquirido con el semaforo de cumplimiento.
- **Roles involucrados:** Gestor de Activos y Auditor.

#### [RN-42] Transiciones Controladas del Ciclo de Vida y Custodia de Activos (ITAM)
- **Directriz de negocio:** Ningun activo cambia de estado sin respetar la matriz de ciclo de vida; toda transicion restrictiva o baja exige motivo.
- **Razón de negocio:** Evitar perdidas patrimoniales.
- **Automatización en el software:** La API de activos valida cada cambio contra transicion_activo y lo registra en activo_historial; la baja pasa por aprobacion segun su monto.
- **Roles involucrados:** Gestor de Activos y Auditor.

#### [RN-43] Semaforo de Cumplimiento de Licencias SAM
- **Directriz de negocio:** El uso de licencias se clasifica en Superavit (< 80 %), Limite (80 a 99 %) y Deficit (>= 100 %).
- **Razón de negocio:** ISO/IEC 19770-1.
- **Automatización en el software:** La pantalla de licencias calcula el semaforo con el uso frente a lo adquirido.
- **Roles involucrados:** Gestor de Activos y Auditor.

#### [RN-44] Decision de Bajas y Renovaciones por Monto
- **Directriz de negocio:** Las bajas de activos de 2 000 o mas y las renovaciones de licencias de alto costo las decide el Aprobador; las menores, el Gestor de Activos, el Gestor de Area o el Supervisor; nunca quien solicito.
- **Razón de negocio:** Control del gasto proporcional al riesgo.
- **Automatización en el software:** UMBRAL_MONTO_APROBACION = 2000; aprobacion_monto registra cada decision.
- **Roles involucrados:** Aprobador, Gestor de Activos, Gestor de Area, Supervisor y Administrador.

---

### Dominio 8: GOBERNANZA ADMINISTRATIVA Y CONFIGURACION DE PLATAFORMA

#### [RN-45] Segregacion entre Configuracion de Plataforma y Operacion del Servicio
- **Directriz de negocio:** El Administrador es el custodio de la configuracion; la operacion diaria la hacen los perfiles operativos.
- **Razón de negocio:** Evitar que quien define las reglas manipule la operacion.
- **Automatización en el software:** El Administrador no tiene bandejas personales de autoservicio; las configuraciones de cada proceso tienen su opcion propia y quedan en la auditoria.
- **Roles involucrados:** Administrador.

#### [RN-46] Inmutabilidad de la Matriz RBAC y Registro de Auditoria
- **Directriz de negocio:** Toda asignacion de perfiles y cambio de configuracion debe quedar registrado con autor y fecha.
- **Razón de negocio:** Auditoria forense (ISO/IEC 27001).
- **Automatización en el software:** Los cambios de usuarios, perfiles y configuraciones quedan en la auditoria del sistema con autor y fecha.
- **Roles involucrados:** Administrador y Auditor.

#### [RN-47] Blindaje RBAC Anti-Bloqueo de la Plataforma
- **Directriz de negocio:** La plataforma nunca queda sin administrador activo.
- **Razón de negocio:** Gobernanza permanente.
- **Automatización en el software:** usuarioDetalleService.ts rechaza quitar el perfil o desactivar al ultimo administrador activo.
- **Roles involucrados:** Administrador y Auditor.

#### [RN-48] Segregacion SoD del Administrador en la Mesa de Servicio
- **Directriz de negocio:** El Administrador no tiene bandejas de Mis incidentes ni Mis solicitudes.
- **Razón de negocio:** Evitar que altere metricas de atencion.
- **Automatización en el software:** Esas opciones de menu solo estan asignadas al Solicitante.
- **Roles involucrados:** Administrador y Auditor.

---

### Dominio 9: GESTION DE PROBLEMAS Y BASE DE ERRORES CONOCIDOS (KEDB)

#### [RN-49] Cierre de Problema Mayor con Riesgo Residual Aceptado
- **Directriz de negocio:** Un problema mayor solo se cierra si el Aprobador acepta por escrito el riesgo residual; si lo devuelve, explica por que.
- **Razón de negocio:** Responsabilidad formal sobre fallas graves.
- **Automatización en el software:** problema_cierre_aprobacion registra cada decision; la devolucion regresa el problema a investigacion.
- **Roles involucrados:** Aprobador y Gestor de Problemas.

---

### Dominio 10: GESTION DEL CONOCIMIENTO (KCS), PANELES Y REPORTES

#### [RN-50] Ciclo Editorial y Audiencia del Conocimiento (KCS)
- **Directriz de negocio:** Todo articulo pasa por revision antes de publicarse y se muestra solo a su audiencia.
- **Razón de negocio:** Veracidad del conocimiento y confidencialidad.
- **Automatización en el software:** Estados En revision y Publicado, historial en articulo_conocimiento_historial y lectura filtrada por audiencia_perfiles.
- **Roles involucrados:** Tecnico, Supervisor y Administrador.

#### [RN-51] Reportabilidad Ejecutiva Consolidada y Exportacion CSV
- **Directriz de negocio:** Los perfiles de gestion cuentan con indicadores consolidados exportables.
- **Razón de negocio:** Decisiones basadas en evidencia.
- **Automatización en el software:** Indicadores operativos y SLA (/plataforma/reportes/operativos) con exportacion CSV.
- **Roles involucrados:** Administrador, Supervisor, Gestor de Area y Auditor.

---

### Dominio 11: INTEGRACIONES EXTERNAS (SUNAT / NUBEFACT Y EQUIPO 10)

#### [RN-52] Custodia de Secretos de Integracion
- **Directriz de negocio:** Ningun secreto de integracion (token de Nubefact, clave del Equipo 10, pepper de credenciales) puede estar en el codigo, en la base de datos, en el navegador ni en el repositorio.
- **Razón de negocio:** Evitar suplantaciones y fugas.
- **Automatización en el software:** Los secretos son variables de entorno del servidor (NUBEFACT_TOKEN, EQUIPO10_API_KEY, API_KEY_SALT); las llamadas externas se hacen desde el servidor; la configuracion no secreta (rutas, series) vive en configuracion_sistema.
- **Roles involucrados:** Administrador.

#### [RN-53] Emision Electronica solo mediante Proveedor Autorizado y sin Duplicar Numero
- **Directriz de negocio:** Los comprobantes electronicos se emiten a traves de un proveedor autorizado por la SUNAT (OSE/PSE) y un mismo numero no se emite dos veces.
- **Razón de negocio:** Validez tributaria y control de correlativos.
- **Automatización en el software:** FlowDesk emite via Nubefact; ante una falla de red primero consulta si el comprobante ya existe; ante el codigo 23 (numero usado) toma el siguiente hasta 3 intentos; un comprobante Rechazado se corrige con uno nuevo.
- **Roles involucrados:** Gestor de Activos y Administrador.

#### [RN-54] Conformidad del Area Usuaria antes de Afectar el Costo del Activo
- **Directriz de negocio:** El costo de compra de un activo solo se actualiza con un comprobante aceptado por la SUNAT y con conformidad del area usuaria; la observacion exige motivo.
- **Razón de negocio:** Que el valor patrimonial refleje lo realmente recibido.
- **Automatización en el software:** La conformidad actualiza el costo (con IGV) y la fecha de adquisicion de los activos vinculados si la opcion esta activa.
- **Roles involucrados:** Gestor de Area y Administrador.

#### [RN-55] RUC Valido y Unico por Proveedor
- **Directriz de negocio:** Todo proveedor activo tiene un RUC de 11 digitos con prefijo 10, 15, 17 o 20, digito verificador correcto y no repetido.
- **Razón de negocio:** Evitar rechazos de la SUNAT y proveedores duplicados.
- **Automatización en el software:** validarRuc() en pantalla y servidor, restriccion de formato y unicidad en la base (db/01_tablas.sql).
- **Roles involucrados:** Gestor de Activos y Administrador.

#### [RN-56] Importacion de Clientes Externos sin Duplicados y Todo o Nada
- **Directriz de negocio:** Los clientes de otra empresa solo se registran como Solicitantes si no existen (por DNI o correo) y el lote se registra completo o no se registra.
- **Razón de negocio:** Identidad unica y datos consistentes.
- **Automatización en el software:** Una transaccion por lote, resultado por fila y detalle inmutable; repetir la importacion no duplica.
- **Roles involucrados:** Administrador.

#### [RN-57] Minimo Dato y No Reexportacion
- **Directriz de negocio:** Hacia otros equipos se entregan solo los datos minimos de los Solicitantes activos, con el DNI enmascarado, y nunca los datos que vinieron de otra empresa.
- **Razón de negocio:** Proteccion de datos personales.
- **Automatización en el software:** La API de solicitantes filtra activos, no bloqueados, perfil Solicitante, excluye creado_por_grupo = 'EQUIPO10' y enmascara el DNI.
- **Roles involucrados:** Administrador y sistemas externos.

#### [RN-58] Credenciales de API con Vigencia, Limite y Revocacion
- **Directriz de negocio:** Todo acceso de otro sistema usa una credencial con vencimiento (1 a 180 dias), limite por minuto e IPs opcionales, canjeada por tokens de 15 minutos; puede revocarse en cualquier momento.
- **Razón de negocio:** Acceso controlado y reversible.
- **Automatización en el software:** Secretos guardados como HMAC-SHA256; revocar o rotar anula los tokens activos en la misma transaccion.
- **Roles involucrados:** Administrador.

#### [RN-59] Bloqueo por Abuso de la API
- **Directriz de negocio:** Cinco fallos por client_id o diez por IP en 15 minutos bloquean temporalmente el acceso; superar el limite por minuto tambien se rechaza.
- **Razón de negocio:** Prevenir fuerza bruta y abuso.
- **Automatización en el software:** Respuesta 429, calculada sobre la bitacora en la base.
- **Roles involucrados:** Sistemas externos.

#### [RN-60] Bitacora de Integraciones Inmutable
- **Directriz de negocio:** Toda extraccion, importacion, acceso y operacion de credenciales queda registrada y no puede modificarse ni borrarse.
- **Razón de negocio:** Rendicion de cuentas sobre datos compartidos.
- **Automatización en el software:** Triggers trg_proteger_bitacora y trg_proteger_importacion_usuario; reporte PDF por registro.
- **Roles involucrados:** Administrador y Auditor.

---
