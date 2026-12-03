# Matriz de Trazabilidad — FlowDesk ITSM

> **Versión:** 6.0 · **Fecha:** 2026-12-03 · **Estado:** vigente.  
> **Alcance:** relación entre requerimientos funcionales (RF), las historias de usuario (HU) que derivan de ellos, las reglas de negocio (RN) que aplican y la evidencia en el sistema.  
> **Fuentes:** `REQUERIMIENTOS.md` (v5.0) e `HISTORIAS_DE_USUARIO.md` (v7.0), verificados contra el código, el menú en la base de datos y sus scripts de creación (`db/`).

## Información del Documento

- **Proyecto:** Sistema de Gestión de Tickets y Servicios de TI (Mesa de Ayuda / Service Desk - ITSM)
- **Asignatura:** Programación Aplicada III / Ingeniería de Software
- **Marcos de referencia:** ITIL v4, ISO/IEC 20000-1, ISO/IEC 27001, ISO/IEC 19770-1 (SAM) y normativa de comprobantes electrónicos de la SUNAT.
- **Documentos relacionados:**
  - [REQUERIMIENTOS.md](REQUERIMIENTOS.md): RF-01 a RF-62, RNF-01 a RNF-08, RN-01 a RN-60.
  - [HISTORIAS_DE_USUARIO.md](HISTORIAS_DE_USUARIO.md): HU-01 a HU-81.
  - [MATRIZ_COBERTURA_HU_PAGINAS_FLUJOS.md](MATRIZ_COBERTURA_HU_PAGINAS_FLUJOS.md): páginas, flujos y criterios por historia.
- **Regla de derivación:** cada historia deriva de un único RF y cada RF tiene al menos una historia. Todas las historias están **HECHAS** y todos los RF, **implementados**.

---

## 1. Tabla Maestra RF → HU → RN

**Total:** 81 historias, todas **HECHO**, derivadas de 62 requerimientos funcionales.

| RF | Requerimiento | HU | Historia | RN | Evidencia en el sistema |
| :---: | :--- | :---: | :--- | :--- | :--- |
| | **Dominio 1: Gobernanza y Acceso al Servicio** | | | | |
| **RF-01** | Acceso e Identificacion en el Portal | **HU-01** | Autenticación Segura de Usuarios | RN-01, RN-08 | `/login`<br>`/api/auth/login`<br>`/api/auth/captcha`<br>(+2) |
|  |  | **HU-02** | Bloqueo Preventivo de Cuentas Comprometidas | RN-03, RN-46 | `/login`<br>`/plataforma/seguridad/usuarios`<br>`/api/usuarios/[id]/desbloquear`<br>(+1) |
| **RF-02** | Restablecimiento Asistido de Acceso | **HU-03** | Restablecimiento Asistido de Contraseña | RN-01 | `/login`<br>`/plataforma/mi-cuenta/perfil`<br>`/api/mi-cuenta`<br>(+1) |
|  |  | **HU-04** | Provisión Segura de Credenciales Temporales | RN-01 | `/plataforma/seguridad/usuarios`<br>`/api/usuarios` |
| **RF-03** | Gestion de Perfil y Preferencias | **HU-05** | Actualización de Perfil de Usuario | RN-08 | `/plataforma/mi-cuenta/perfil`<br>`/api/mi-cuenta` |
| **RF-04** | Trazabilidad y Consulta de Auditoria Operativa | **HU-06** | Auditoría Forense de Segregación de Funciones (SoD) | RN-04, RN-30 | `/plataforma/inicio`<br>`/api/operacion/paneles/auditor`<br>`/plataforma/seguridad/auditoria-sistema` |
| | **Dominio 2: Usuarios y Roles Organizacionales** | | | | |
| **RF-05** | Administracion de Personal y Colaboradores | **HU-07** | Administración Centralizada de Cuentas de Usuario | RN-05, RN-08, RN-47 | `/plataforma/seguridad/usuarios`<br>`/api/usuarios`<br>`/api/usuarios/[id]` |
|  |  | **HU-08** | Asignación de Perfiles RBAC Institucionales | RN-05, RN-07, RN-47, RN-48 | `/plataforma/seguridad/usuarios`<br>`/api/usuarios/[id]` |
| **RF-06** | Vistas por Perfil y Cambio de Perfil Activo | **HU-09** | Navegación Segura y Cambio de Perfil Activo | RN-06, RN-07 | `/plataforma/inicio`<br>`/403`<br>`/api/menu`<br>(+1) |
| | **Dominio 3: Catálogo de Servicios y SLA** | | | | |
| **RF-07** | Lista Oficial de Servicios | **HU-10** | Clasificación de Categorías de Servicio | RN-09 | `/plataforma/servicios/configuracion/categorias`<br>`/plataforma/servicios/configuracion/asignaciones`<br>`/api/servicios/categorias`<br>(+1) |
|  |  | **HU-11** | Parametrización de Acuerdos de Nivel de Servicio (SLA) | RN-10, RN-29 | `/plataforma/servicios/configuracion/sla`<br>`/api/servicios/sla` |
| **RF-08** | Portal de Solicitudes Asistido | **HU-12** | Catálogo de Autoservicio de Solicitudes Institucionales | RN-09, RN-12 | `/plataforma/servicios/catalogo`<br>`/api/servicios` |
| **RF-09** | Pasos de Atencion por Servicio | **HU-13** | Pasos de Atención por Servicio en las Solicitudes | RN-11, RN-30 | `/plataforma/servicios/configuracion/servicios`<br>`/plataforma/solicitudes/[id]`<br>`/api/servicios/[id]/workflow`<br>(+1) |
| | **Dominio 4: Departamentos Técnicos y Capacidad Operativa** | | | | |
| **RF-10** | Estructura Departamental de TI y de Negocio | **HU-14** | Estructura de Departamentos Empresariales | RN-14 | `/plataforma/organizacion/departamentos-empresa`<br>`/api/departamentos-empresa`<br>`/api/departamentos-empresa/[id]` |
|  |  | **HU-15** | Configuración de Grupos Resolutores de TI | RN-14, RN-15 | `/plataforma/organizacion/grupos-ti`<br>`/api/departamentos-ti`<br>`/api/tecnicos`<br>(+1) |
| **RF-11** | Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad | **HU-16** | Ficha del Técnico con Nivel, Tope de Carga y Disponibilidad | RN-15, RN-16, RN-17 | `/plataforma/organizacion/grupos-ti`<br>`/api/tecnicos`<br>`/api/tecnicos/[id]` |
| **RF-12** | Centro de Asignacion con Control de Carga | **HU-17** | Centro de Asignación con Control de Carga | RN-16, RN-17 | `/plataforma/tickets/gestion/asignar`<br>`/api/tickets/[id]` |
| **RF-13** | Ausencias de Tecnicos con Reemplazo | **HU-18** | Control de Ausencias en Mesa de Ayuda | RN-17, RN-18 | `/plataforma/organizacion/grupos-ti`<br>`/api/organizacion/tecnicos/ausencias` |
| | **Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre** | | | | |
| **RF-14** | Registro Integral de Incidentes y Solicitudes con Evidencias | **HU-19** | Reporte Asistido de Incidente Operativo | RN-02, RN-19, RN-20, RN-28 | `/plataforma/incidentes/crear`<br>`/plataforma/incidentes/mios`<br>`/api/tickets`<br>(+1) |
|  |  | **HU-20** | Captura de Solicitud con Formulario del Servicio | RN-02, RN-12, RN-19, RN-20 | `/plataforma/solicitudes/crear`<br>`/plataforma/solicitudes/mios`<br>`/api/tickets` |
| **RF-15** | Priorizacion Automatizada por Matriz de Impacto y Urgencia | **HU-21** | Priorización ITIL según Matriz Impacto-Urgencia | RN-21 | `/plataforma/servicios/configuracion/sla`<br>`/api/servicios/sla/matriz`<br>`/plataforma/incidentes/crear`<br>(+1) |
| **RF-16** | Flujo de Aprobacion de Requerimientos Criticos | **HU-22** | Bandeja Jurisdiccional de Aprobaciones de Área | RN-12, RN-22, RN-33 | `/plataforma/solicitudes/aprobaciones`<br>`/api/aprobaciones`<br>`/api/solicitudes/historial`<br>(+1) |
|  |  | **HU-23** | Blindaje de Segregación de Funciones en Aprobaciones | RN-04 | `/plataforma/solicitudes/aprobaciones`<br>`/api/tickets/[id]` |
| **RF-17** | Asignacion y Autoasignacion de Casos | **HU-24** | Autoasignación de Incidentes en Mesa | RN-16 | `/plataforma/incidentes/bandeja`<br>`/plataforma/incidentes/[id]`<br>`/api/tickets/[id]` |
| **RF-18** | Suspension Operativa del Tiempo de SLA | **HU-25** | Pausa del SLA por Espera | RN-23 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>(+1) |
| **RF-19** | Comunicacion Publica y Notas Tecnicas Privadas | **HU-26** | Bitácora Técnica de Comentarios Operativos | RN-24 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/api/tickets/[id]/comentarios` |
| **RF-20** | Documentacion Obligatoria de Solucion | **HU-27** | Resolución Documentada del Ticket | RN-25 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>(+1) |
| **RF-21** | Evaluacion de Satisfaccion del Servicio | **HU-28** | Calificación de Satisfacción del Servicio | RN-26 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>(+1) |
| **RF-22** | Cierre Formal y Tacito de Tickets | **HU-29** | Cierre Formal y Tácito del Ticket | RN-27 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>(+1) |
| **RF-23** | Alerta Preventiva por Riesgo de SLA | **HU-30** | Consola Técnica de Incidentes con Indicadores SLA | RN-10, RN-29 | `/plataforma/incidentes/bandeja`<br>`/plataforma/solicitudes/bandeja`<br>`/plataforma/incidentes/[id]`<br>(+1) |
|  |  | **HU-31** | Escalamiento Funcional y Jerárquico por Riesgo de SLA | RN-29 | `/plataforma/servicios/sla`<br>`/api/servicios/sla/escalamientos`<br>`/api/servicios/sla/incumplimientos`<br>(+1) |
| **RF-24** | Reportes Gerenciales por Proceso | **HU-32** | Tablero de Indicadores Operativos y de Cumplimiento SLA | RN-31, RN-51 | `/plataforma/reportes/operativos`<br>`/api/reportes/indicadores`<br>`/api/reportes/area`<br>(+1) |
|  |  | **HU-33** | Reportes de Cambios y Problemas | RN-31 | `/plataforma/reportes/cambios`<br>`/api/reportes/cambios`<br>`/api/problemas/gestion/reportes` |
|  |  | **HU-34** | Reportes de Activos | RN-31 | `/plataforma/reportes/activos`<br>`/api/activos/reportes` |
|  |  | **HU-35** | Productividad Individual de Técnicos | RN-31 | `/plataforma/reportes/productividad`<br>`/api/reportes/productividad` |
| **RF-25** | Reclamacion y Reapertura Justificada de Tickets | **HU-36** | Reapertura Acotada del Ticket | RN-34 | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>(+1) |
| **RF-26** | Incidentes Mayores y Sala de Crisis | **HU-37** | Protocolo de Gestión de Incidentes Mayores | RN-03 | `/plataforma/incidentes/mayores`<br>`/plataforma/incidentes/[id]`<br>`/api/tickets/incidentes-mayores` |
| **RF-27** | Registro de Tickets a Nombre de Otra Persona | **HU-38** | Registro de Tickets a Nombre de Otra Persona | RN-01, RN-32 | `/plataforma/incidentes/crear`<br>`/plataforma/solicitudes/crear`<br>`/api/tickets` |
| **RF-28** | Plantillas de Servicio y Activo Afectado | **HU-39** | Plantillas de Servicio y Activo Afectado en el Formulario | RN-09 | `/plataforma/incidentes/crear`<br>`/plataforma/solicitudes/crear`<br>`/api/tickets/activos`<br>(+1) |
| **RF-29** | Centros de Aprobaciones | **HU-40** | Centro de Aprobaciones de Cambios | RN-04, RN-36 | `/plataforma/cambios/aprobaciones`<br>`/api/cambios/aprobaciones`<br>`/api/cambios/area/aprobaciones` |
| | **Dominio 6: Gestión de Cambios** | | | | |
| **RF-30** | Registro y Formulacion de Solicitudes RFC | **HU-41** | Registro de Solicitud de Cambio (RFC) | RN-37, RN-38, RN-39 | `/plataforma/cambios/nuevo`<br>`/plataforma/cambios/mis-cambios`<br>`/plataforma/cambios/gestion`<br>(+2) |
| **RF-31** | Mesa de Evaluacion y Votacion Colegiada CAB | **HU-42** | Evaluación de Impacto por Comité de Cambios (CAB) | RN-35, RN-36 | `/plataforma/cambios/cab`<br>`/api/cambios/cab/agenda`<br>`/plataforma/cambios/gestion/[id]` |
| **RF-32** | Calendario de Cambios y Deteccion de Cruces | **HU-43** | Calendario de Cambios con Detección de Cruces | RN-39 | `/plataforma/cambios/gestion/calendario`<br>`/api/cambios/gestion/programacion` |
| **RF-33** | Historial Consolidado y Evaluacion Post-Implementacion (PIR) | **HU-44** | Ejecución y Revisión Post-Implementación (PIR) | RN-37 | `/plataforma/cambios/gestion`<br>`/plataforma/cambios/gestion/pir`<br>`/api/cambios/gestion/ejecucion`<br>(+3) |
| **RF-34** | Origen de la RFC: Incidente, Problema o Solicitud | **HU-45** | Solicitud de Cambio desde una Solicitud de Servicio | RN-33 | `/plataforma/solicitudes/[id]`<br>`/plataforma/cambios/nuevo`<br>`/api/cambios` |
| **RF-35** | Modelos de Cambio Estandar | **HU-46** | Cambio Estándar desde Modelo Preautorizado | RN-35 | `/plataforma/cambios/modelos`<br>`/plataforma/cambios/nuevo`<br>`/api/cambios/gestion/modelos` |
| **RF-36** | Cambios de Emergencia y ECAB | **HU-47** | Cambio de Emergencia Evaluado por el ECAB | RN-35 | `/plataforma/cambios/nuevo`<br>`/plataforma/cambios/cab`<br>`/api/cambios/cab/emergencia`<br>(+1) |
| | **Dominio 7: Gestión de Activos y Configuración** | | | | |
| **RF-37** | Inventario y Ciclo de Vida de Activos (HAM) | **HU-48** | Inventario de Activos con Ciclo de Vida | RN-42 | `/plataforma/activos/inventario`<br>`/plataforma/activos/configuracion`<br>`/api/activos`<br>(+3) |
| **RF-38** | Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB) | **HU-49** | Inventario Maestro de Elementos de Configuración en CMDB | RN-38, RN-40 | `/plataforma/cmdb/cis`<br>`/plataforma/cmdb/topologia`<br>`/plataforma/cmdb/analisis`<br>(+4) |
| **RF-39** | Control de Licencias de Software (SAM) | **HU-50** | Licencias de Software y Cumplimiento SAM | RN-41, RN-43 | `/plataforma/activos/licencias`<br>`/api/activos/licencias`<br>`/api/activos/licencias/asignaciones`<br>(+1) |
| **RF-40** | Bajas de Activos y Renovaciones por Monto | **HU-51** | Baja de Activos con Aprobación por Monto | RN-42, RN-44 | `/plataforma/activos/bajas`<br>`/plataforma/activos/aprobaciones`<br>`/api/activos/bajas`<br>(+1) |
|  |  | **HU-52** | Renovación de Licencias Aprobada por Monto | RN-44 | `/plataforma/activos/aprobaciones`<br>`/api/activos/aprobaciones` |
| **RF-41** | Contratos de Proveedores y Renovaciones | **HU-53** | Contratos de Proveedores y Renovaciones | RN-55 | `/plataforma/activos/contratos`<br>`/api/activos/contratos`<br>`/api/activos/contratos-area`<br>(+2) |
| **RF-42** | Importacion Masiva de Activos | **HU-54** | Importación Masiva de Activos | RN-42 | `/plataforma/activos/inventario`<br>`/api/activos/importacion` |
| **RF-43** | Asignacion de Custodia y Actas de Entrega | **HU-55** | Asignación de Custodia con Acta de Entrega | RN-42 | `/plataforma/activos/asignaciones`<br>`/api/activos/asignaciones` |
| **RF-44** | Mantenimiento y Garantias | **HU-56** | Mantenimiento y Garantías de Activos | RN-42 | `/plataforma/activos/mantenimiento`<br>`/api/activos/mantenimiento` |
| | **Dominio 8: Configuración de la Plataforma** | | | | |
| **RF-45** | Configurador de Formularios, Campos y Plantillas | **HU-57** | Campos Personalizados en los Formularios | RN-45 | `/plataforma/incidentes/configuracion`<br>`/plataforma/solicitudes/configuracion`<br>`/plataforma/cambios/configuracion`<br>(+4) |
| **RF-46** | Consulta de la Matriz de Menu y Permisos por Perfil | **HU-58** | Consulta de la Matriz de Opciones de Menú por Perfil | RN-07, RN-46 | `/plataforma/seguridad/perfiles`<br>`/api/menu/admin`<br>`/api/identidades/perfiles` |
| **RF-47** | Monitoreo de Logs de Seguridad e Intentos Fallidos | **HU-59** | Auditoría Forense de Sesiones de Usuario | RN-03, RN-46 | `/plataforma/seguridad/auditoria-sistema`<br>`/api/seguridad/logs`<br>`/api/seguridad/auditoria` |
| **RF-48** | Formularios Dinamicos y Enrutamiento por Servicio | **HU-60** | Ficha Técnica de Servicios Corporativos | RN-09, RN-12 | `/plataforma/servicios/configuracion/servicios`<br>`/plataforma/servicios/configuracion/[id]/formulario`<br>`/api/servicios`<br>(+2) |
| | **Dominio 9: Gestión de Problemas y KEDB** | | | | |
| **RF-49** | Gestion de Problemas y Base de Errores Conocidos (KEDB) | **HU-61** | Formalización de Expediente de Problema Operativo | RN-19 | `/plataforma/problemas/crear`<br>`/plataforma/problemas/mios`<br>`/plataforma/problemas/todos`<br>(+2) |
|  |  | **HU-62** | Vinculación de Incidentes Recurrentes a un Problema | RN-19 | `/plataforma/problemas/[id]`<br>`/api/problemas/[id]`<br>`/plataforma/problemas/equipo`<br>(+1) |
|  |  | **HU-63** | Repositorio de Errores Conocidos (KEDB) | RN-19 | `/plataforma/problemas/kedb`<br>`/plataforma/problemas/[id]`<br>`/api/problemas/[id]` |
|  |  | **HU-64** | Análisis Estructurado de Causa Raíz (RCA) | RN-19 | `/plataforma/problemas/[id]`<br>`/api/problemas/gestion/analisis`<br>`/plataforma/problemas/configuracion` |
|  |  | **HU-65** | Cambio y Artículo Derivados de un Problema | RN-19 | `/plataforma/problemas/[id]`<br>`/api/problemas/[id]`<br>`/api/cambios` |
| **RF-50** | Cierre de Problemas Mayores con Riesgo Residual | **HU-66** | Cierre de Problema Mayor con Aceptación de Riesgo Residual | RN-49 | `/plataforma/problemas/mayores`<br>`/api/problemas/mayores` |
| | **Dominio 10: Conocimiento, Paneles y Reportes** | | | | |
| **RF-51** | Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion | **HU-67** | Redacción de Artículos de Conocimiento | RN-50 | `/plataforma/conocimiento/crear`<br>`/plataforma/conocimiento/mis-articulos`<br>`/api/conocimiento` |
|  |  | **HU-68** | Revisión y Publicación de Artículos | RN-50 | `/plataforma/conocimiento/publicacion`<br>`/plataforma/conocimiento/configuracion`<br>`/api/conocimiento/publicacion`<br>(+3) |
|  |  | **HU-69** | Consulta y Valoración de la Base de Conocimiento | RN-13, RN-50 | `/plataforma/conocimiento/base`<br>`/plataforma/conocimiento/[id]`<br>`/api/conocimiento/[id]` |
| **RF-52** | Paneles de Inicio por Perfil | **HU-70** | Panel de Inicio según el Perfil | RN-07 | `/plataforma/inicio`<br>`/api/operacion/paneles/administrador`<br>`/api/operacion/paneles/aprobador`<br>(+7) |
| | **Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10)** | | | | |
| **RF-53** | Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact | **HU-71** | Registro de Comprobantes Electrónicos de Proveedores | RN-53 | `/plataforma/activos/comprobantes`<br>`/api/facturacion/comprobantes`<br>`/api/facturacion/comprobantes/[id]`<br>(+1) |
|  |  | **HU-72** | Emisión de Comprobantes ante SUNAT mediante Nubefact | RN-52, RN-53 | `/plataforma/activos/comprobantes`<br>`/api/facturacion/comprobantes/[id]/emitir`<br>`/api/facturacion/comprobantes/[id]/estado` |
| **RF-54** | Custodia Integra de XML, PDF y CDR | **HU-73** | Custodia Íntegra de XML, PDF y CDR | RN-03, RN-60 | `/plataforma/activos/comprobantes`<br>`/api/facturacion/comprobantes/[id]/archivo` |
| **RF-55** | Conformidad del Area Usuaria sobre Comprobantes | **HU-74** | Conformidad del Área Usuaria sobre Comprobantes | RN-54 | `/plataforma/activos/comprobantes`<br>`/api/facturacion/comprobantes/[id]/conformidad` |
| **RF-56** | Configuracion de la Facturacion Electronica | **HU-75** | Configuración de la Facturación Electrónica | RN-52 | `/plataforma/activos/configuracion`<br>`/api/facturacion/configuracion`<br>`/api/facturacion/configuracion/probar` |
| **RF-57** | Registro de Proveedores con RUC Validado | **HU-76** | Registro de Proveedores con RUC Validado | RN-55 | `/plataforma/activos/contratos`<br>`/api/proveedores`<br>`/api/proveedores/[id]`<br>(+1) |
| **RF-58** | Consulta y Descarga de Clientes del Equipo 10 | **HU-77** | Consulta de Clientes del Equipo 10 | RN-52, RN-60 | `/plataforma/seguridad/integraciones-api`<br>`/api/integraciones/clientes-externos` |
| **RF-59** | Importacion de Clientes del Equipo 10 como Solicitantes | **HU-78** | Importación de Clientes del Equipo 10 como Solicitantes | RN-08, RN-56 | `/plataforma/seguridad/integraciones-api`<br>`/api/integraciones/clientes-externos/importar` |
| **RF-60** | Emision, Rotacion y Revocacion de Credenciales de API | **HU-79** | Credenciales de API para Otros Equipos | RN-52, RN-58 | `/plataforma/seguridad/integraciones-api`<br>`/api/integraciones/credenciales`<br>`/api/integraciones/credenciales/[id]` |
| **RF-61** | API de Consulta de Solicitantes con Token Temporal | **HU-80** | Consulta de Solicitantes por API con Token Temporal | RN-57, RN-58, RN-59 | `/api/v1/auth/token`<br>`/api/v1/solicitantes`<br>`/api/v1/health`<br>(+1) |
| **RF-62** | Bitacora Inmutable de Integraciones y Reporte por Registro | **HU-81** | Bitácora Inmutable de Integraciones | RN-03, RN-60 | `/plataforma/seguridad/integraciones-api`<br>`/api/integraciones/bitacora`<br>`/api/integraciones/bitacora/[id]/reporte` |

---

## 2. Cobertura de los Requerimientos Funcionales (RF → HU)

| RF | Requerimiento | Dominio | Historias derivadas | Reglas que aplica |
| :---: | :--- | :--- | :--- | :--- |
| RF-01 | Acceso e Identificacion en el Portal | 1 | HU-01, HU-02 | RN-01, RN-08 |
| RF-02 | Restablecimiento Asistido de Acceso | 1 | HU-03, HU-04 | RN-01 |
| RF-03 | Gestion de Perfil y Preferencias | 1 | HU-05 | RN-08 |
| RF-04 | Trazabilidad y Consulta de Auditoria Operativa | 1 | HU-06 | RN-03, RN-04, RN-30 |
| RF-05 | Administracion de Personal y Colaboradores | 2 | HU-07, HU-08 | RN-05, RN-08, RN-47 |
| RF-06 | Vistas por Perfil y Cambio de Perfil Activo | 2 | HU-09 | RN-05, RN-06, RN-07 |
| RF-07 | Lista Oficial de Servicios | 3 | HU-10, HU-11 | RN-09, RN-10, RN-12 |
| RF-08 | Portal de Solicitudes Asistido | 3 | HU-12 | RN-09, RN-19 |
| RF-09 | Pasos de Atencion por Servicio | 3 | HU-13 | RN-11, RN-30 |
| RF-10 | Estructura Departamental de TI y de Negocio | 4 | HU-14, HU-15 | RN-14 |
| RF-11 | Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad | 4 | HU-16 | RN-15, RN-16, RN-17 |
| RF-12 | Centro de Asignacion con Control de Carga | 4 | HU-17 | RN-16, RN-17 |
| RF-13 | Ausencias de Tecnicos con Reemplazo | 4 | HU-18 | RN-18 |
| RF-14 | Registro Integral de Incidentes y Solicitudes con Evidencias | 5 | HU-19, HU-20 | RN-02, RN-19, RN-20, RN-28 |
| RF-15 | Priorizacion Automatizada por Matriz de Impacto y Urgencia | 5 | HU-21 | RN-21 |
| RF-16 | Flujo de Aprobacion de Requerimientos Criticos | 5 | HU-22, HU-23 | RN-04, RN-12, RN-22, RN-33 |
| RF-17 | Asignacion y Autoasignacion de Casos | 5 | HU-24 | RN-15, RN-16, RN-17 |
| RF-18 | Suspension Operativa del Tiempo de SLA | 5 | HU-25 | RN-23 |
| RF-19 | Comunicacion Publica y Notas Tecnicas Privadas | 5 | HU-26 | RN-24 |
| RF-20 | Documentacion Obligatoria de Solucion | 5 | HU-27 | RN-25 |
| RF-21 | Evaluacion de Satisfaccion del Servicio | 5 | HU-28 | RN-26 |
| RF-22 | Cierre Formal y Tacito de Tickets | 5 | HU-29 | RN-27 |
| RF-23 | Alerta Preventiva por Riesgo de SLA | 5 | HU-30, HU-31 | RN-29 |
| RF-24 | Reportes Gerenciales por Proceso | 5 | HU-32, HU-33, HU-34, HU-35 | RN-31, RN-51 |
| RF-25 | Reclamacion y Reapertura Justificada de Tickets | 5 | HU-36 | RN-27, RN-34 |
| RF-26 | Incidentes Mayores y Sala de Crisis | 5 | HU-37 | RN-03 |
| RF-27 | Registro de Tickets a Nombre de Otra Persona | 5 | HU-38 | RN-01, RN-32 |
| RF-28 | Plantillas de Servicio y Activo Afectado | 5 | HU-39 | RN-09 |
| RF-29 | Centros de Aprobaciones | 5 | HU-40 | RN-04, RN-22, RN-44 |
| RF-30 | Registro y Formulacion de Solicitudes RFC | 6 | HU-41 | RN-37, RN-38, RN-39 |
| RF-31 | Mesa de Evaluacion y Votacion Colegiada CAB | 6 | HU-42 | RN-35, RN-36 |
| RF-32 | Calendario de Cambios y Deteccion de Cruces | 6 | HU-43 | RN-39 |
| RF-33 | Historial Consolidado y Evaluacion Post-Implementacion (PIR) | 6 | HU-44 | RN-03, RN-37 |
| RF-34 | Origen de la RFC: Incidente, Problema o Solicitud | 6 | HU-45 | RN-33 |
| RF-35 | Modelos de Cambio Estandar | 6 | HU-46 | RN-35 |
| RF-36 | Cambios de Emergencia y ECAB | 6 | HU-47 | RN-35 |
| RF-37 | Inventario y Ciclo de Vida de Activos (HAM) | 7 | HU-48 | RN-40, RN-41, RN-42 |
| RF-38 | Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB) | 7 | HU-49 | RN-40 |
| RF-39 | Control de Licencias de Software (SAM) | 7 | HU-50 | RN-41, RN-43 |
| RF-40 | Bajas de Activos y Renovaciones por Monto | 7 | HU-51, HU-52 | RN-44 |
| RF-41 | Contratos de Proveedores y Renovaciones | 7 | HU-53 | RN-55 |
| RF-42 | Importacion Masiva de Activos | 7 | HU-54 | RN-42 |
| RF-43 | Asignacion de Custodia y Actas de Entrega | 7 | HU-55 | RN-42 |
| RF-44 | Mantenimiento y Garantias | 7 | HU-56 | RN-42 |
| RF-45 | Configurador de Formularios, Campos y Plantillas | 8 | HU-57 | RN-09, RN-45 |
| RF-46 | Consulta de la Matriz de Menu y Permisos por Perfil | 8 | HU-58 | RN-05, RN-07, RN-46 |
| RF-47 | Monitoreo de Logs de Seguridad e Intentos Fallidos | 8 | HU-59 | RN-03, RN-46 |
| RF-48 | Formularios Dinamicos y Enrutamiento por Servicio | 8 | HU-60 | RN-09, RN-45 |
| RF-49 | Gestion de Problemas y Base de Errores Conocidos (KEDB) | 9 | HU-61, HU-62, HU-63, HU-64, HU-65 | RN-19 |
| RF-50 | Cierre de Problemas Mayores con Riesgo Residual | 9 | HU-66 | RN-49 |
| RF-51 | Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion | 10 | HU-67, HU-68, HU-69 | RN-13, RN-50 |
| RF-52 | Paneles de Inicio por Perfil | 10 | HU-70 | RN-07 |
| RF-53 | Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact | 11 | HU-71, HU-72 | RN-52, RN-53 |
| RF-54 | Custodia Integra de XML, PDF y CDR | 11 | HU-73 | RN-03, RN-60 |
| RF-55 | Conformidad del Area Usuaria sobre Comprobantes | 11 | HU-74 | RN-54 |
| RF-56 | Configuracion de la Facturacion Electronica | 11 | HU-75 | RN-52 |
| RF-57 | Registro de Proveedores con RUC Validado | 11 | HU-76 | RN-55 |
| RF-58 | Consulta y Descarga de Clientes del Equipo 10 | 11 | HU-77 | RN-52, RN-60 |
| RF-59 | Importacion de Clientes del Equipo 10 como Solicitantes | 11 | HU-78 | RN-08, RN-56 |
| RF-60 | Emision, Rotacion y Revocacion de Credenciales de API | 11 | HU-79 | RN-52, RN-58 |
| RF-61 | API de Consulta de Solicitantes con Token Temporal | 11 | HU-80 | RN-52, RN-57, RN-58, RN-59 |
| RF-62 | Bitacora Inmutable de Integraciones y Reporte por Registro | 11 | HU-81 | RN-03, RN-60 |

---

## 3. Cobertura de las Reglas de Negocio (RN → RF / HU)

| RN | Regla | RF | HU |
| :---: | :--- | :--- | :--- |
| RN-01 | Identificacion Obligatoria y No Repudio del Solicitante | RF-01, RF-02, RF-27 | HU-01, HU-03, HU-04, HU-38 |
| RN-02 | Confidencialidad de la Informacion Institucional en Servicios | RF-14 | HU-19, HU-20 |
| RN-03 | Trazabilidad e Inalterabilidad de la Evidencia Operativa | RF-04, RF-26, RF-33, RF-47, RF-54, RF-62 | HU-02, HU-37, HU-59, HU-73, HU-81 |
| RN-04 | Segregacion de Funciones y Prevencion de Conflicto de Interes | RF-04, RF-16, RF-29 | HU-06, HU-23, HU-40 |
| RN-05 | Delimitacion de Responsabilidades por Puesto | RF-05, RF-06, RF-46 | HU-07, HU-08 |
| RN-06 | Exclusividad de Rol en Ejecucion | RF-06 | HU-09 |
| RN-07 | Restriccion de Atribuciones y Minimo Privilegio Operativo | RF-06, RF-46, RF-52 | HU-08, HU-09, HU-58, HU-70 |
| RN-08 | Unicidad de Identidad Corporativa por Trabajador | RF-01, RF-03, RF-05, RF-59 | HU-01, HU-05, HU-07, HU-78 |
| RN-09 | Formalizacion del Portafolio de Servicios | RF-07, RF-08, RF-28, RF-45, RF-48 | HU-10, HU-12, HU-39, HU-60 |
| RN-10 | Cumplimiento Obligatorio de Tiempos de Servicio (SLA) | RF-07 | HU-11, HU-30 |
| RN-11 | Estandarizacion de Protocolos de Atencion | RF-09 | HU-13 |
| RN-12 | Autorizacion Previa para Recursos Criticos | RF-07, RF-16 | HU-12, HU-20, HU-22, HU-60 |
| RN-13 | Politica de Fomento al Autoservicio | RF-51 | HU-69 |
| RN-14 | Responsabilidad Jerarquica y Supervision por Area | RF-10 | HU-14, HU-15 |
| RN-15 | Asignacion Escalonada por Niveles de Complejidad | RF-11, RF-17 | HU-15, HU-16 |
| RN-16 | Tope de Carga por Tecnico | RF-11, RF-12, RF-17 | HU-16, HU-17, HU-24 |
| RN-17 | Asignacion Exclusiva a Personal Disponible | RF-11, RF-12, RF-17 | HU-16, HU-17, HU-18 |
| RN-18 | Ausencias de Tecnicos con Reemplazo Obligatorio | RF-13 | HU-18 |
| RN-19 | Diferenciacion Operativa entre Incidentes y Solicitudes de Servicio | RF-08, RF-14, RF-49 | HU-19, HU-20, HU-61, HU-62, HU-63, HU-64, HU-65 |
| RN-20 | Codigo Institucional Unico de Expediente | RF-14 | HU-19, HU-20 |
| RN-21 | Priorizacion Objetiva por Matriz de Impacto y Urgencia | RF-15 | HU-21 |
| RN-22 | Sustento Obligatorio ante Denegacion de Solicitudes | RF-16, RF-29 | HU-22 |
| RN-23 | Suspension de Tiempos de SLA por Espera | RF-18 | HU-25 |
| RN-24 | Reserva de la Coordinacion y Deliberacion Tecnica | RF-19 | HU-26 |
| RN-25 | Sustento Obligatorio de la Solucion Tecnica | RF-20 | HU-27 |
| RN-26 | Evaluacion de Satisfaccion Exclusiva por el Solicitante Titular | RF-21 | HU-28 |
| RN-27 | Cierre por Aceptacion Tacita tras Plazo de Conformidad | RF-22, RF-25 | HU-29 |
| RN-28 | Admisibilidad Segura de Evidencias Documentales | RF-14 | HU-19 |
| RN-29 | Alerta Proactiva ante Riesgo de Vencimiento de SLA | RF-23 | HU-11, HU-30, HU-31 |
| RN-30 | Visibilidad de los Hitos del Servicio | RF-04, RF-09 | HU-06, HU-13 |
| RN-31 | Custodia de Indicadores Gerenciales del Servicio | RF-24 | HU-32, HU-33, HU-34, HU-35 |
| RN-32 | Registro a Nombre de Otro segun Nivel de Prioridad | RF-27 | HU-38 |
| RN-33 | Solicitud pendiente de Aprobacion no es Trabajo de TI | RF-16, RF-34 | HU-22, HU-45 |
| RN-34 | Reapertura Acotada | RF-25 | HU-36 |
| RN-35 | Autorizacion Obligatoria de Cambios | RF-31, RF-35, RF-36 | HU-42, HU-46, HU-47 |
| RN-36 | Autoexclusion por Conflicto de Interes en Votacion CAB | RF-31 | HU-40, HU-42 |
| RN-37 | Plan Obligatorio de Reversion (Rollback) y Revision Post-Implementacion (PIR) | RF-30, RF-33 | HU-41, HU-44 |
| RN-38 | Validacion Estricta de CI y Trazabilidad CMDB en Cambios | RF-30 | HU-41, HU-49 |
| RN-39 | Prevencion de Solapamiento Horario en RFCs | RF-30, RF-32 | HU-41, HU-43 |
| RN-40 | Integridad y Relaciones Topologicas en CMDB | RF-37, RF-38 | HU-49 |
| RN-41 | Trazabilidad Legal de Licenciamiento de Software (SAM) | RF-37, RF-39 | HU-50 |
| RN-42 | Transiciones Controladas del Ciclo de Vida y Custodia de Activos (ITAM) | RF-37, RF-42, RF-43, RF-44 | HU-48, HU-51, HU-54, HU-55, HU-56 |
| RN-43 | Semaforo de Cumplimiento de Licencias SAM | RF-39 | HU-50 |
| RN-44 | Decision de Bajas y Renovaciones por Monto | RF-29, RF-40 | HU-51, HU-52 |
| RN-45 | Segregacion entre Configuracion de Plataforma y Operacion del Servicio | RF-45, RF-48 | HU-57 |
| RN-46 | Inmutabilidad de la Matriz RBAC y Registro de Auditoria | RF-46, RF-47 | HU-02, HU-58, HU-59 |
| RN-47 | Blindaje RBAC Anti-Bloqueo de la Plataforma | RF-05 | HU-07, HU-08 |
| RN-48 | Segregacion SoD del Administrador en la Mesa de Servicio | — | HU-08 |
| RN-49 | Cierre de Problema Mayor con Riesgo Residual Aceptado | RF-50 | HU-66 |
| RN-50 | Ciclo Editorial y Audiencia del Conocimiento (KCS) | RF-51 | HU-67, HU-68, HU-69 |
| RN-51 | Reportabilidad Ejecutiva Consolidada y Exportacion CSV | RF-24 | HU-32 |
| RN-52 | Custodia de Secretos de Integracion | RF-53, RF-56, RF-58, RF-60, RF-61 | HU-72, HU-75, HU-77, HU-79 |
| RN-53 | Emision Electronica solo mediante Proveedor Autorizado y sin Duplicar Numero | RF-53 | HU-71, HU-72 |
| RN-54 | Conformidad del Area Usuaria antes de Afectar el Costo del Activo | RF-55 | HU-74 |
| RN-55 | RUC Valido y Unico por Proveedor | RF-41, RF-57 | HU-53, HU-76 |
| RN-56 | Importacion de Clientes Externos sin Duplicados y Todo o Nada | RF-59 | HU-78 |
| RN-57 | Minimo Dato y No Reexportacion | RF-61 | HU-80 |
| RN-58 | Credenciales de API con Vigencia, Limite y Revocacion | RF-60, RF-61 | HU-79, HU-80 |
| RN-59 | Bloqueo por Abuso de la API | RF-61 | HU-80 |
| RN-60 | Bitacora de Integraciones Inmutable | RF-54, RF-58, RF-62 | HU-73, HU-77, HU-81 |

---

## 4. Requerimientos No Funcionales y su Evidencia

| RNF | Requerimiento | Evidencia en el sistema |
| :---: | :--- | :--- |
| RNF-01 | Eficiencia de Rendimiento y Tiempos de Respuesta | Consultas paginadas en las bandejas; exportación CSV en `/plataforma/reportes/operativos`. |
| RNF-02 | Disponibilidad y Continuidad Operativa | Despliegue en Vercel con base de datos en Supabase; `/api/v1/health` informa el estado. |
| RNF-03 | Seguridad del Software y Proteccion de Datos | bcrypt, JWT en cookie HttpOnly, SQL parametrizado en rutinas `fn_`/`sp_`, HMAC-SHA256 de secretos, verificación de origen en integraciones. |
| RNF-04 | Usabilidad y Adaptabilidad Multidispositivo | Sistema de diseño único (`/plataforma/guia-estilo`) y verificación `npm run test:estilos`. |
| RNF-05 | Escalabilidad y Capacidad Concurrente | Pool de conexiones de PostgreSQL y consultas paginadas. |
| RNF-06 | Mantenibilidad, Modularidad y Arquitectura | Capas `src/app` → `src/modules/*/services` → rutinas SQL; base de datos en `db/01` a `db/08`, un script por tipo de objeto. |
| RNF-07 | Interoperabilidad Segura con Sistemas Externos | `/api/v1/*`, `docs/integraciones/GUIA_API_SOLICITANTES.md`, `src/shared/lib/seguridad-api-externa.ts`, cliente Nubefact del servidor. |
| RNF-08 | Tolerancia a Fallas de Servicios Externos | Reintentos y tiempo límite en los clientes de Nubefact y del Equipo 10; importación en una transacción. |

---

## 5. Resumen Cuantitativo

| Dominio | RF | HU | RN |
| :--- | :---: | :---: | :---: |
| Dominio 1: Gobernanza y Acceso al Servicio | 4 | 6 | 4 |
| Dominio 2: Usuarios y Roles Organizacionales | 2 | 3 | 4 |
| Dominio 3: Catálogo de Servicios y SLA | 3 | 4 | 5 |
| Dominio 4: Departamentos Técnicos y Capacidad Operativa | 4 | 5 | 5 |
| Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre | 16 | 22 | 16 |
| Dominio 6: Gestión de Cambios | 7 | 7 | 5 |
| Dominio 7: Gestión de Activos y Configuración | 8 | 9 | 5 |
| Dominio 8: Configuración de la Plataforma | 4 | 4 | 4 |
| Dominio 9: Gestión de Problemas y KEDB | 2 | 6 | 1 |
| Dominio 10: Conocimiento, Paneles y Reportes | 2 | 4 | 2 |
| Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10) | 10 | 11 | 9 |
| **Total** | **62** | **81** | **60** |

- **Requerimientos funcionales:** 62, todos implementados.
- **Requerimientos no funcionales:** 8.
- **Reglas de negocio:** 60.
- **Páginas del sistema:** 80 (77 cubiertas por historias, 3 de navegación o diseño, 0 sin historia).
- **Rutas de API:** 153.

### Verificaciones cruzadas

- RF sin historia: —.
- Historias que no derivan de exactamente un RF: —.
- RN sin RF ni historia: —.
- Referencias de historias a RF o RN inexistentes: —.
- Todas las rutas citadas en las historias y en los requerimientos existen en `src/app` (verificado el 2026-12-03).

### Aspectos destacados

1. **Integraciones externas:** la facturación electrónica ante la SUNAT mediante Nubefact y el intercambio de datos con el Equipo 10 y otros equipos están en RF-53 a RF-62, con sus historias HU-71 a HU-81, las reglas RN-52 a RN-60 y los criterios RNF-07 y RNF-08.
2. **Cierre tácito automático:** un ticket resuelto que el solicitante no confirma ni reabre dentro del plazo configurado (48 h por defecto) se cierra solo y queda anotado en la bitácora (HU-29).
3. **Control de carga por técnico:** cada técnico tiene su propio tope de tickets activos (8 por defecto) y no recibe trabajo si está ausente o de vacaciones (HU-16).
4. **Pasos de atención por servicio:** las solicitudes nacen en el primer paso de su servicio y el Supervisor las avanza desde la ficha (HU-13).