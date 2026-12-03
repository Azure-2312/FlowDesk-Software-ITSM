# Historias de Usuario — FlowDesk ITSM

> **Versión:** 7.0 · **Fecha:** 2026-12-03  
> **Metodología:** Scrum / ITIL v4 · **Modalidad:** Trabajo en Equipo Multidisciplinario (Swarming)  
> **Equipo Scrum:**
> - **Junior:** Arquitectura de Datos y Persistencia (PostgreSQL / Migraciones)
> - **Nain:** Lógica de Negocio y Servicios API (TypeScript / REST / Validaciones)
> - **Lourdes:** Interfaz de Usuario y Experiencia (React / Next.js / Formularios)
> - **Alexis:** Control de Calidad y Criterios de Aceptación (QA / Testing / Gherkin)
> - **Miguel:** Seguridad RBAC, Integración de Menú y Tech Lead (Git / Trazabilidad)

---

## 1. Lineamientos Metodológicos y Reglas de Calidad

Siguiendo las directrices formales de evaluación académica y metodológica Scrum:
1. **Las historias salen de los requerimientos:** cada historia de usuario deriva de un único requerimiento funcional (RF) del documento `REQUERIMIENTOS.md`, y cada requerimiento se descompone en una o más historias. El índice y la especificación se ordenan por dominio y, dentro de él, por requerimiento.
2. **Atomicidad estricta:** cada historia describe una sola capacidad de negocio. Las operaciones de ciclo de vida se formulan como capacidades globales (*Gestión de...*).
3. **Sin microfuncionalidades:** no existen historias para botones o elementos aislados de interfaz.
4. **Lenguaje de negocio:** la redacción se centra en el valor para el rol. Los nombres técnicos solo aparecen en la matriz de cobertura.
5. **Criterios de Aceptación (Gherkin):**
   - El contexto **Dado que** formula siempre el rol: *`Dado que ingreso al sistema como [Rol]...`*.
   - Toda historia tiene **al menos 2 escenarios** (camino feliz y control de excepciones o reglas de negocio).
6. **Verificación contra el sistema:** cada historia y cada escenario se contrastó con el código, el menú vigente en la base de datos y sus scripts de creación (`db/`). Todas las historias están **HECHAS**: el sistema cumple todos sus escenarios.

---

## 2. Resumen

El sistema tiene **81 historias de usuario**, todas en estado **HECHO**, derivadas de **62 requerimientos funcionales** agrupados en 11 dominios:

| Dominio | Requerimientos | Historias |
| :--- | :---: | :---: |
| Dominio 1: Gobernanza y Acceso al Servicio | RF-01 a RF-04 (4) | HU-01 a HU-06 (6) |
| Dominio 2: Usuarios y Roles Organizacionales | RF-05 a RF-06 (2) | HU-07 a HU-09 (3) |
| Dominio 3: Catálogo de Servicios y SLA | RF-07 a RF-09 (3) | HU-10 a HU-13 (4) |
| Dominio 4: Departamentos Técnicos y Capacidad Operativa | RF-10 a RF-13 (4) | HU-14 a HU-18 (5) |
| Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre | RF-14 a RF-29 (16) | HU-19 a HU-40 (22) |
| Dominio 6: Gestión de Cambios | RF-30 a RF-36 (7) | HU-41 a HU-47 (7) |
| Dominio 7: Gestión de Activos y Configuración | RF-37 a RF-44 (8) | HU-48 a HU-56 (9) |
| Dominio 8: Configuración de la Plataforma | RF-45 a RF-48 (4) | HU-57 a HU-60 (4) |
| Dominio 9: Gestión de Problemas y KEDB | RF-49 a RF-50 (2) | HU-61 a HU-66 (6) |
| Dominio 10: Conocimiento, Paneles y Reportes | RF-51 a RF-52 (2) | HU-67 a HU-70 (4) |
| Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10) | RF-53 a RF-62 (10) | HU-71 a HU-81 (11) |

Las integraciones externas (dominio 11) cubren la facturación electrónica ante la SUNAT mediante Nubefact y el intercambio de datos con el Equipo 10 (consulta e importación de sus clientes, y la API de solicitantes que FlowDesk les ofrece).

---

## 3. Índice General de Historias de Usuario

| ID | Título de la Historia de Usuario | Requerimiento | Estado | Complejidad | Prioridad |
| :---: | :--- | :--- | :---: | :---: | :---: |
| | **Dominio 1: Gobernanza y Acceso al Servicio** | | | | |
| **HU-01** | [Autenticación Segura de Usuarios](#hu-01-autenticación-segura-de-usuarios) | RF-01 | **HECHO** | Media (M) | Crítica |
| **HU-02** | [Bloqueo Preventivo de Cuentas Comprometidas](#hu-02-bloqueo-preventivo-de-cuentas-comprometidas) | RF-01 | **HECHO** | Media (M) | Alta |
| **HU-03** | [Restablecimiento Asistido de Contraseña](#hu-03-restablecimiento-asistido-de-contraseña) | RF-02 | **HECHO** | Baja (S) | Alta |
| **HU-04** | [Provisión Segura de Credenciales Temporales](#hu-04-provisión-segura-de-credenciales-temporales) | RF-02 | **HECHO** | Media (M) | Alta |
| **HU-05** | [Actualización de Perfil de Usuario](#hu-05-actualización-de-perfil-de-usuario) | RF-03 | **HECHO** | Baja (S) | Media |
| **HU-06** | [Auditoría Forense de Segregación de Funciones (SoD)](#hu-06-auditoría-forense-de-segregación-de-funciones-sod) | RF-04 | **HECHO** | Media (M) | Crítica |
| | **Dominio 2: Usuarios y Roles Organizacionales** | | | | |
| **HU-07** | [Administración Centralizada de Cuentas de Usuario](#hu-07-administración-centralizada-de-cuentas-de-usuario) | RF-05 | **HECHO** | Alta (L) | Alta |
| **HU-08** | [Asignación de Perfiles RBAC Institucionales](#hu-08-asignación-de-perfiles-rbac-institucionales) | RF-05 | **HECHO** | Media (M) | Crítica |
| **HU-09** | [Navegación Segura y Cambio de Perfil Activo](#hu-09-navegación-segura-y-cambio-de-perfil-activo) | RF-06 | **HECHO** | Alta (L) | Crítica |
| | **Dominio 3: Catálogo de Servicios y SLA** | | | | |
| **HU-10** | [Clasificación de Categorías de Servicio](#hu-10-clasificación-de-categorías-de-servicio) | RF-07 | **HECHO** | Media (M) | Alta |
| **HU-11** | [Parametrización de Acuerdos de Nivel de Servicio (SLA)](#hu-11-parametrización-de-acuerdos-de-nivel-de-servicio-sla) | RF-07 | **HECHO** | Alta (L) | Crítica |
| **HU-12** | [Catálogo de Autoservicio de Solicitudes Institucionales](#hu-12-catálogo-de-autoservicio-de-solicitudes-institucionales) | RF-08 | **HECHO** | Media (M) | Alta |
| **HU-13** | [Pasos de Atención por Servicio en las Solicitudes](#hu-13-pasos-de-atención-por-servicio-en-las-solicitudes) | RF-09 | **HECHO** | Media (M) | Media |
| | **Dominio 4: Departamentos Técnicos y Capacidad Operativa** | | | | |
| **HU-14** | [Estructura de Departamentos Empresariales](#hu-14-estructura-de-departamentos-empresariales) | RF-10 | **HECHO** | Media (M) | Alta |
| **HU-15** | [Configuración de Grupos Resolutores de TI](#hu-15-configuración-de-grupos-resolutores-de-ti) | RF-10 | **HECHO** | Media (M) | Alta |
| **HU-16** | [Ficha del Técnico con Nivel, Tope de Carga y Disponibilidad](#hu-16-ficha-del-técnico-con-nivel-tope-de-carga-y-disponibilidad) | RF-11 | **HECHO** | Media (M) | Alta |
| **HU-17** | [Centro de Asignación con Control de Carga](#hu-17-centro-de-asignación-con-control-de-carga) | RF-12 | **HECHO** | Alta (L) | Media |
| **HU-18** | [Control de Ausencias en Mesa de Ayuda](#hu-18-control-de-ausencias-en-mesa-de-ayuda) | RF-13 | **HECHO** | Media (M) | Media |
| | **Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre** | | | | |
| **HU-19** | [Reporte Asistido de Incidente Operativo](#hu-19-reporte-asistido-de-incidente-operativo) | RF-14 | **HECHO** | Alta (L) | Crítica |
| **HU-20** | [Captura de Solicitud con Formulario del Servicio](#hu-20-captura-de-solicitud-con-formulario-del-servicio) | RF-14 | **HECHO** | Alta (L) | Alta |
| **HU-21** | [Priorización ITIL según Matriz Impacto-Urgencia](#hu-21-priorización-itil-según-matriz-impacto-urgencia) | RF-15 | **HECHO** | Media (M) | Crítica |
| **HU-22** | [Bandeja Jurisdiccional de Aprobaciones de Área](#hu-22-bandeja-jurisdiccional-de-aprobaciones-de-área) | RF-16 | **HECHO** | Media (M) | Crítica |
| **HU-23** | [Blindaje de Segregación de Funciones en Aprobaciones](#hu-23-blindaje-de-segregación-de-funciones-en-aprobaciones) | RF-16 | **HECHO** | Media (M) | Crítica |
| **HU-24** | [Autoasignación de Incidentes en Mesa](#hu-24-autoasignación-de-incidentes-en-mesa) | RF-17 | **HECHO** | Media (M) | Alta |
| **HU-25** | [Pausa del SLA por Espera](#hu-25-pausa-del-sla-por-espera) | RF-18 | **HECHO** | Media (M) | Alta |
| **HU-26** | [Bitácora Técnica de Comentarios Operativos](#hu-26-bitácora-técnica-de-comentarios-operativos) | RF-19 | **HECHO** | Media (M) | Alta |
| **HU-27** | [Resolución Documentada del Ticket](#hu-27-resolución-documentada-del-ticket) | RF-20 | **HECHO** | Media (M) | Crítica |
| **HU-28** | [Calificación de Satisfacción del Servicio](#hu-28-calificación-de-satisfacción-del-servicio) | RF-21 | **HECHO** | Media (M) | Media |
| **HU-29** | [Cierre Formal y Tácito del Ticket](#hu-29-cierre-formal-y-tácito-del-ticket) | RF-22 | **HECHO** | Media (M) | Alta |
| **HU-30** | [Consola Técnica de Incidentes con Indicadores SLA](#hu-30-consola-técnica-de-incidentes-con-indicadores-sla) | RF-23 | **HECHO** | Alta (L) | Alta |
| **HU-31** | [Escalamiento Funcional y Jerárquico por Riesgo de SLA](#hu-31-escalamiento-funcional-y-jerárquico-por-riesgo-de-sla) | RF-23 | **HECHO** | Media (M) | Alta |
| **HU-32** | [Tablero de Indicadores Operativos y de Cumplimiento SLA](#hu-32-tablero-de-indicadores-operativos-y-de-cumplimiento-sla) | RF-24 | **HECHO** | Alta (L) | Alta |
| **HU-33** | [Reportes de Cambios y Problemas](#hu-33-reportes-de-cambios-y-problemas) | RF-24 | **HECHO** | Media (M) | Media |
| **HU-34** | [Reportes de Activos](#hu-34-reportes-de-activos) | RF-24 | **HECHO** | Baja (S) | Media |
| **HU-35** | [Productividad Individual de Técnicos](#hu-35-productividad-individual-de-técnicos) | RF-24 | **HECHO** | Baja (S) | Media |
| **HU-36** | [Reapertura Acotada del Ticket](#hu-36-reapertura-acotada-del-ticket) | RF-25 | **HECHO** | Media (M) | Alta |
| **HU-37** | [Protocolo de Gestión de Incidentes Mayores](#hu-37-protocolo-de-gestión-de-incidentes-mayores) | RF-26 | **HECHO** | Alta (L) | Crítica |
| **HU-38** | [Registro de Tickets a Nombre de Otra Persona](#hu-38-registro-de-tickets-a-nombre-de-otra-persona) | RF-27 | **HECHO** | Media (M) | Alta |
| **HU-39** | [Plantillas de Servicio y Activo Afectado en el Formulario](#hu-39-plantillas-de-servicio-y-activo-afectado-en-el-formulario) | RF-28 | **HECHO** | Media (M) | Media |
| **HU-40** | [Centro de Aprobaciones de Cambios](#hu-40-centro-de-aprobaciones-de-cambios) | RF-29 | **HECHO** | Media (M) | Alta |
| | **Dominio 6: Gestión de Cambios** | | | | |
| **HU-41** | [Registro de Solicitud de Cambio (RFC)](#hu-41-registro-de-solicitud-de-cambio-rfc) | RF-30 | **HECHO** | Alta (L) | Alta |
| **HU-42** | [Evaluación de Impacto por Comité de Cambios (CAB)](#hu-42-evaluación-de-impacto-por-comité-de-cambios-cab) | RF-31 | **HECHO** | Alta (L) | Alta |
| **HU-43** | [Calendario de Cambios con Detección de Cruces](#hu-43-calendario-de-cambios-con-detección-de-cruces) | RF-32 | **HECHO** | Media (M) | Media |
| **HU-44** | [Ejecución y Revisión Post-Implementación (PIR)](#hu-44-ejecución-y-revisión-post-implementación-pir) | RF-33 | **HECHO** | Media (M) | Media |
| **HU-45** | [Solicitud de Cambio desde una Solicitud de Servicio](#hu-45-solicitud-de-cambio-desde-una-solicitud-de-servicio) | RF-34 | **HECHO** | Media (M) | Media |
| **HU-46** | [Cambio Estándar desde Modelo Preautorizado](#hu-46-cambio-estándar-desde-modelo-preautorizado) | RF-35 | **HECHO** | Media (M) | Media |
| **HU-47** | [Cambio de Emergencia Evaluado por el ECAB](#hu-47-cambio-de-emergencia-evaluado-por-el-ecab) | RF-36 | **HECHO** | Media (M) | Alta |
| | **Dominio 7: Gestión de Activos y Configuración** | | | | |
| **HU-48** | [Inventario de Activos con Ciclo de Vida](#hu-48-inventario-de-activos-con-ciclo-de-vida) | RF-37 | **HECHO** | Alta (L) | Alta |
| **HU-49** | [Inventario Maestro de Elementos de Configuración en CMDB](#hu-49-inventario-maestro-de-elementos-de-configuración-en-cmdb) | RF-38 | **HECHO** | Alta (L) | Alta |
| **HU-50** | [Licencias de Software y Cumplimiento SAM](#hu-50-licencias-de-software-y-cumplimiento-sam) | RF-39 | **HECHO** | Media (M) | Alta |
| **HU-51** | [Baja de Activos con Aprobación por Monto](#hu-51-baja-de-activos-con-aprobación-por-monto) | RF-40 | **HECHO** | Media (M) | Alta |
| **HU-52** | [Renovación de Licencias Aprobada por Monto](#hu-52-renovación-de-licencias-aprobada-por-monto) | RF-40 | **HECHO** | Baja (S) | Media |
| **HU-53** | [Contratos de Proveedores y Renovaciones](#hu-53-contratos-de-proveedores-y-renovaciones) | RF-41 | **HECHO** | Media (M) | Media |
| **HU-54** | [Importación Masiva de Activos](#hu-54-importación-masiva-de-activos) | RF-42 | **HECHO** | Media (M) | Media |
| **HU-55** | [Asignación de Custodia con Acta de Entrega](#hu-55-asignación-de-custodia-con-acta-de-entrega) | RF-43 | **HECHO** | Media (M) | Alta |
| **HU-56** | [Mantenimiento y Garantías de Activos](#hu-56-mantenimiento-y-garantías-de-activos) | RF-44 | **HECHO** | Media (M) | Media |
| | **Dominio 8: Configuración de la Plataforma** | | | | |
| **HU-57** | [Campos Personalizados en los Formularios](#hu-57-campos-personalizados-en-los-formularios) | RF-45 | **HECHO** | Media (M) | Media |
| **HU-58** | [Consulta de la Matriz de Opciones de Menú por Perfil](#hu-58-consulta-de-la-matriz-de-opciones-de-menú-por-perfil) | RF-46 | **HECHO** | Media (M) | Alta |
| **HU-59** | [Auditoría Forense de Sesiones de Usuario](#hu-59-auditoría-forense-de-sesiones-de-usuario) | RF-47 | **HECHO** | Media (M) | Media |
| **HU-60** | [Ficha Técnica de Servicios Corporativos](#hu-60-ficha-técnica-de-servicios-corporativos) | RF-48 | **HECHO** | Alta (L) | Alta |
| | **Dominio 9: Gestión de Problemas y KEDB** | | | | |
| **HU-61** | [Formalización de Expediente de Problema Operativo](#hu-61-formalización-de-expediente-de-problema-operativo) | RF-49 | **HECHO** | Alta (L) | Alta |
| **HU-62** | [Vinculación de Incidentes Recurrentes a un Problema](#hu-62-vinculación-de-incidentes-recurrentes-a-un-problema) | RF-49 | **HECHO** | Media (M) | Alta |
| **HU-63** | [Repositorio de Errores Conocidos (KEDB)](#hu-63-repositorio-de-errores-conocidos-kedb) | RF-49 | **HECHO** | Media (M) | Crítica |
| **HU-64** | [Análisis Estructurado de Causa Raíz (RCA)](#hu-64-análisis-estructurado-de-causa-raíz-rca) | RF-49 | **HECHO** | Alta (L) | Media |
| **HU-65** | [Cambio y Artículo Derivados de un Problema](#hu-65-cambio-y-artículo-derivados-de-un-problema) | RF-49 | **HECHO** | Media (M) | Media |
| **HU-66** | [Cierre de Problema Mayor con Aceptación de Riesgo Residual](#hu-66-cierre-de-problema-mayor-con-aceptación-de-riesgo-residual) | RF-50 | **HECHO** | Media (M) | Media |
| | **Dominio 10: Conocimiento, Paneles y Reportes** | | | | |
| **HU-67** | [Redacción de Artículos de Conocimiento](#hu-67-redacción-de-artículos-de-conocimiento) | RF-51 | **HECHO** | Media (M) | Media |
| **HU-68** | [Revisión y Publicación de Artículos](#hu-68-revisión-y-publicación-de-artículos) | RF-51 | **HECHO** | Media (M) | Media |
| **HU-69** | [Consulta y Valoración de la Base de Conocimiento](#hu-69-consulta-y-valoración-de-la-base-de-conocimiento) | RF-51 | **HECHO** | Baja (S) | Media |
| **HU-70** | [Panel de Inicio según el Perfil](#hu-70-panel-de-inicio-según-el-perfil) | RF-52 | **HECHO** | Media (M) | Alta |
| | **Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10)** | | | | |
| **HU-71** | [Registro de Comprobantes Electrónicos de Proveedores](#hu-71-registro-de-comprobantes-electrónicos-de-proveedores) | RF-53 | **HECHO** | Alta (L) | Alta |
| **HU-72** | [Emisión de Comprobantes ante SUNAT mediante Nubefact](#hu-72-emisión-de-comprobantes-ante-sunat-mediante-nubefact) | RF-53 | **HECHO** | Alta (L) | Alta |
| **HU-73** | [Custodia Íntegra de XML, PDF y CDR](#hu-73-custodia-íntegra-de-xml-pdf-y-cdr) | RF-54 | **HECHO** | Media (M) | Alta |
| **HU-74** | [Conformidad del Área Usuaria sobre Comprobantes](#hu-74-conformidad-del-área-usuaria-sobre-comprobantes) | RF-55 | **HECHO** | Media (M) | Media |
| **HU-75** | [Configuración de la Facturación Electrónica](#hu-75-configuración-de-la-facturación-electrónica) | RF-56 | **HECHO** | Media (M) | Alta |
| **HU-76** | [Registro de Proveedores con RUC Validado](#hu-76-registro-de-proveedores-con-ruc-validado) | RF-57 | **HECHO** | Baja (S) | Alta |
| **HU-77** | [Consulta de Clientes del Equipo 10](#hu-77-consulta-de-clientes-del-equipo-10) | RF-58 | **HECHO** | Media (M) | Alta |
| **HU-78** | [Importación de Clientes del Equipo 10 como Solicitantes](#hu-78-importación-de-clientes-del-equipo-10-como-solicitantes) | RF-59 | **HECHO** | Alta (L) | Alta |
| **HU-79** | [Credenciales de API para Otros Equipos](#hu-79-credenciales-de-api-para-otros-equipos) | RF-60 | **HECHO** | Media (M) | Alta |
| **HU-80** | [Consulta de Solicitantes por API con Token Temporal](#hu-80-consulta-de-solicitantes-por-api-con-token-temporal) | RF-61 | **HECHO** | Alta (L) | Alta |
| **HU-81** | [Bitácora Inmutable de Integraciones](#hu-81-bitácora-inmutable-de-integraciones) | RF-62 | **HECHO** | Media (M) | Alta |

---

## 4. Especificación Detallada de Historias de Usuario

### Dominio 1: Gobernanza y Acceso al Servicio

#### RF-01: Acceso e Identificacion en el Portal

> Historias que derivan de este requerimiento: HU-01, HU-02.

##### HU-01: Autenticación Segura de Usuarios
- **Identificador:** `HU-01` · **Requerimiento de origen:** RF-01 (Acceso e Identificacion en el Portal)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Todos
- **Reglas de negocio:** RN-01, RN-08
- **Definición:**
  - **Como:** Colaborador de la organización.
  - **Deseo:** Iniciar sesión con mi correo corporativo, mi contraseña y un código CAPTCHA.
  - **Para:** Acceder a la plataforma de servicios protegiendo mi identidad laboral.
- **Criterios de Aceptación:**
  - **Escenario 1: Autenticación exitosa con credenciales válidas**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.
    - **Cuando** ingreso mi correo corporativo activo, mi contraseña correcta y el código CAPTCHA mostrado.
    - **Entonces** el sistema valida mis credenciales, crea una cookie de sesión HttpOnly firmada y me lleva al inicio de mi perfil (si tengo varios perfiles, primero me pide elegir con cuál trabajar).
  - **Escenario 2: Rechazo y bloqueo por intentos fallidos**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.
    - **Cuando** ingreso una contraseña incorrecta por tercera vez consecutiva.
    - **Entonces** el sistema deniega el acceso con un mensaje genérico, bloquea la cuenta y deja el intento en el registro de accesos y en la auditoría.

##### HU-02: Bloqueo Preventivo de Cuentas Comprometidas
- **Identificador:** `HU-02` · **Requerimiento de origen:** RF-01 (Acceso e Identificacion en el Portal)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador; todos (bloqueo)
- **Reglas de negocio:** RN-03, RN-46
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Que las cuentas se bloqueen solas ante intentos repetidos de acceso fallido y poder desbloquearlas tras verificar a la persona.
  - **Para:** Impedir ataques de fuerza bruta sin dejar sin acceso indefinido a un colaborador legítimo.
- **Criterios de Aceptación:**
  - **Escenario 1: Bloqueo automático al tercer intento fallido**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en el inicio de sesión.
    - **Cuando** fallo la contraseña por tercera vez.
    - **Entonces** la cuenta queda bloqueada, se me indica acudir a soporte y el evento queda en el registro de accesos.
  - **Escenario 2: Desbloqueo verificado por el Administrador**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Gestión de usuarios.
    - **Cuando** desbloqueo una cuenta bloqueada.
    - **Entonces** el sistema reinicia el contador de intentos, reactiva el acceso y registra quién hizo el desbloqueo en la auditoría.

#### RF-02: Restablecimiento Asistido de Acceso

> Historias que derivan de este requerimiento: HU-03, HU-04.

##### HU-03: Restablecimiento Asistido de Contraseña
- **Identificador:** `HU-03` · **Requerimiento de origen:** RF-02 (Restablecimiento Asistido de Acceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Alta
- **Perfiles:** Todos (consulta); Administrador (emite la temporal)
- **Reglas de negocio:** RN-01
- **Definición:**
  - **Como:** Colaborador que olvidó su contraseña.
  - **Deseo:** Saber desde la pantalla de inicio de sesión cómo recuperar el acceso y recibir del Administrador una contraseña temporal.
  - **Para:** Volver a trabajar sin que la contraseña viaje por correo externo.
- **Criterios de Aceptación:**
  - **Escenario 1: Orientación desde el inicio de sesión**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.
    - **Cuando** pulso «¿Olvidaste tu contraseña?».
    - **Entonces** el sistema me explica que las contraseñas no se envían por correo externo y que debo pedir al Administrador o a la Mesa de Ayuda una contraseña temporal.
  - **Escenario 2: Cambio de la contraseña temporal por una propia**
    - **Dado que** ingreso al sistema como *Colaborador institucional* que inició sesión con una contraseña temporal.
    - **Cuando** ingreso en Mi cuenta la contraseña actual y una nueva que cumple la política de fortaleza.
    - **Entonces** el sistema guarda la nueva contraseña cifrada; si la actual no coincide o la nueva es igual a la anterior, rechaza el cambio.

##### HU-04: Provisión Segura de Credenciales Temporales
- **Identificador:** `HU-04` · **Requerimiento de origen:** RF-02 (Restablecimiento Asistido de Acceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-01
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Generar una contraseña temporal que cumpla la política de fortaleza y copiarla para entregarla en privado.
  - **Para:** Dar acceso a colaboradores nuevos o que olvidaron su clave sin enviarla por correo.
- **Criterios de Aceptación:**
  - **Escenario 1: Generación de contraseña temporal**
    - **Dado que** ingreso al sistema como *Administrador institucional* al crear o editar una cuenta.
    - **Cuando** pulso generar contraseña.
    - **Entonces** el sistema propone una contraseña que cumple la política de fortaleza y la guarda solo como hash.
  - **Escenario 2: Copiado seguro al portapapeles**
    - **Dado que** ingreso al sistema como *Administrador institucional* en el diálogo de la cuenta.
    - **Cuando** pulso copiar.
    - **Entonces** el sistema copia la contraseña y me confirma la acción en pantalla; la contraseña no vuelve a mostrarse después.

#### RF-03: Gestion de Perfil y Preferencias

> Historias que derivan de este requerimiento: HU-05.

##### HU-05: Actualización de Perfil de Usuario
- **Identificador:** `HU-05` · **Requerimiento de origen:** RF-03 (Gestion de Perfil y Preferencias)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Media
- **Perfiles:** Todos
- **Reglas de negocio:** RN-08
- **Definición:**
  - **Como:** Colaborador autenticado en la plataforma.
  - **Deseo:** Ver mis datos personales y empresariales, cambiar mi foto de perfil y mi contraseña.
  - **Para:** Mantener mi cuenta al día sin alterar los datos oficiales de identidad.
- **Criterios de Aceptación:**
  - **Escenario 1: Cambio de foto de perfil**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en Mi cuenta.
    - **Cuando** subo una imagen de hasta 5 MB y guardo.
    - **Entonces** el sistema actualiza mi foto y la muestra en el encabezado.
  - **Escenario 2: Datos de identidad en solo lectura**
    - **Dado que** ingreso al sistema como *Colaborador institucional* en Mi cuenta.
    - **Cuando** reviso mis nombres, apellidos, DNI, departamento y, según mi perfil activo, mi nivel de prioridad (Solicitante) o mi nivel de soporte N1/N2/N3 (Técnico).
    - **Entonces** esos campos se muestran en modo de solo lectura porque solo el Administrador puede corregirlos.

#### RF-04: Trazabilidad y Consulta de Auditoria Operativa

> Historias que derivan de este requerimiento: HU-06.

##### HU-06: Auditoría Forense de Segregación de Funciones (SoD)
- **Identificador:** `HU-06` · **Requerimiento de origen:** RF-04 (Trazabilidad y Consulta de Auditoria Operativa)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Auditor, Administrador
- **Reglas de negocio:** RN-04, RN-30
- **Definición:**
  - **Como:** Auditor de sistemas.
  - **Deseo:** Ver en mi panel los hallazgos de segregación de funciones, como las autoaprobaciones, y los indicadores de auditoría.
  - **Para:** Verificar que nadie actuó como juez y parte.
- **Criterios de Aceptación:**
  - **Escenario 1: Hallazgos SoD**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* en mi Inicio.
    - **Cuando** reviso los hallazgos.
    - **Entonces** el panel lista las autoaprobaciones detectadas con su código de ticket; si no hay, lo indica.
  - **Escenario 2: Consulta en solo lectura**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* en bandejas, cambios y bajas.
    - **Cuando** abro cualquier expediente.
    - **Entonces** puedo consultarlo pero no tengo acciones de modificación.

---

### Dominio 2: Usuarios y Roles Organizacionales

#### RF-05: Administracion de Personal y Colaboradores

> Historias que derivan de este requerimiento: HU-07, HU-08.

##### HU-07: Administración Centralizada de Cuentas de Usuario
- **Identificador:** `HU-07` · **Requerimiento de origen:** RF-05 (Administracion de Personal y Colaboradores)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-05, RN-08, RN-47
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Registrar, consultar, editar, activar y desactivar las cuentas de los colaboradores desde un catálogo central.
  - **Para:** Controlar quién puede usar la plataforma y con qué datos.
- **Criterios de Aceptación:**
  - **Escenario 1: Alta de un colaborador con datos únicos**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Gestión de usuarios.
    - **Cuando** registro nombres, apellidos, DNI, correo personal, departamento y perfiles.
    - **Entonces** el sistema genera el correo corporativo, crea la cuenta activa y la muestra en el listado.
  - **Escenario 2: Control de duplicidad**
    - **Dado que** ingreso al sistema como *Administrador institucional* en el formulario de usuario.
    - **Cuando** intento registrar un DNI o un correo que ya pertenece a otra cuenta.
    - **Entonces** el sistema no guarda y señala el campo en conflicto.

##### HU-08: Asignación de Perfiles RBAC Institucionales
- **Identificador:** `HU-08` · **Requerimiento de origen:** RF-05 (Administracion de Personal y Colaboradores)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-05, RN-07, RN-47, RN-48
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Asignar uno o varios de los 10 perfiles institucionales a una cuenta de usuario.
  - **Para:** Conceder solo las capacidades que exige el puesto del colaborador.
- **Criterios de Aceptación:**
  - **Escenario 1: Concesión de un perfil**
    - **Dado que** ingreso al sistema como *Administrador institucional* editando un usuario.
    - **Cuando** marco el perfil Técnico y guardo.
    - **Entonces** la cuenta recibe ese perfil y en su próxima sesión ve el menú del Técnico.
  - **Escenario 2: Protección del último Administrador**
    - **Dado que** ingreso al sistema como *Administrador institucional* editando el único administrador activo.
    - **Cuando** intento quitarle el perfil de Administrador o desactivarlo.
    - **Entonces** el sistema rechaza la operación para que la plataforma nunca quede sin administradores.

#### RF-06: Vistas por Perfil y Cambio de Perfil Activo

> Historias que derivan de este requerimiento: HU-09.

##### HU-09: Navegación Segura y Cambio de Perfil Activo
- **Identificador:** `HU-09` · **Requerimiento de origen:** RF-06 (Vistas por Perfil y Cambio de Perfil Activo)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Crítica
- **Perfiles:** Todos
- **Reglas de negocio:** RN-06, RN-07
- **Definición:**
  - **Como:** Colaborador con un perfil activo.
  - **Deseo:** Ver en el menú y en cada pantalla solo las opciones, pestañas y acciones que mi perfil puede usar.
  - **Para:** Trabajar sin toparme con accesos indebidos.
- **Criterios de Aceptación:**
  - **Escenario 1: Menú filtrado para el Solicitante**
    - **Dado que** ingreso al sistema como *Solicitante de autoservicio*.
    - **Cuando** se carga el menú lateral.
    - **Entonces** veo Inicio, Registrar incidente, Registrar solicitud, Mis incidentes, Mis solicitudes, Catálogo de servicios y Base de conocimiento, y no veo opciones de configuración ni auditoría.
  - **Escenario 2: Cambio de perfil sin cerrar sesión**
    - **Dado que** ingreso al sistema como *Usuario con los perfiles Técnico y Supervisor*.
    - **Cuando** elijo otro perfil en el selector del encabezado.
    - **Entonces** el menú y el inicio se reconstruyen con las opciones del perfil elegido, y una URL de otro perfil me lleva a la página 403.

---

### Dominio 3: Catálogo de Servicios y SLA

#### RF-07: Lista Oficial de Servicios

> Historias que derivan de este requerimiento: HU-10, HU-11.

##### HU-10: Clasificación de Categorías de Servicio
- **Identificador:** `HU-10` · **Requerimiento de origen:** RF-07 (Lista Oficial de Servicios)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico
- **Reglas de negocio:** RN-09
- **Definición:**
  - **Como:** Administrador del catálogo de servicios.
  - **Deseo:** Gestionar las categorías del catálogo, indicar si son de incidentes o de solicitudes y asignar cada servicio a su categoría.
  - **Para:** Ordenar el catálogo y aplicar a cada categoría su SLA base.
- **Criterios de Aceptación:**
  - **Escenario 1: Creación de categoría con tipo y SLA**
    - **Dado que** ingreso al sistema como *Administrador del catálogo* en Categorías del catálogo.
    - **Cuando** creo una categoría eligiendo el tipo de ticket y sus horas de respuesta y resolución.
    - **Entonces** la categoría queda creada con ese tipo y ese SLA.
  - **Escenario 2: Asignación de servicios a una categoría**
    - **Dado que** ingreso al sistema como *Administrador del catálogo* en Asignaciones.
    - **Cuando** asigno un servicio a una categoría del mismo tipo.
    - **Entonces** el servicio se muestra en esa categoría del catálogo.

##### HU-11: Parametrización de Acuerdos de Nivel de Servicio (SLA)
- **Identificador:** `HU-11` · **Requerimiento de origen:** RF-07 (Lista Oficial de Servicios)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Crítica
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-10, RN-29
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Fijar por prioridad las horas de primera respuesta y de resolución, los umbrales de alerta y los objetivos internos (OLA) de problemas.
  - **Para:** Medir el cumplimiento con reglas iguales para todos.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de tiempos por prioridad**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Objetivos SLA y matriz de prioridad.
    - **Cuando** fijo P1 en 1 h de respuesta y 4 h de resolución.
    - **Entonces** los tickets nuevos P1 toman esos límites, salvo que su servicio tenga SLA propio.
  - **Escenario 2: Coherencia entre respuesta y resolución**
    - **Dado que** ingreso al sistema como *Administrador institucional* en los tiempos de una prioridad.
    - **Cuando** ingreso una primera respuesta mayor que la resolución.
    - **Entonces** el sistema rechaza el valor.

#### RF-08: Portal de Solicitudes Asistido

> Historias que derivan de este requerimiento: HU-12.

##### HU-12: Catálogo de Autoservicio de Solicitudes Institucionales
- **Identificador:** `HU-12` · **Requerimiento de origen:** RF-08 (Portal de Solicitudes Asistido)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Solicitante
- **Reglas de negocio:** RN-09, RN-12
- **Definición:**
  - **Como:** Colaborador de la organización.
  - **Deseo:** Explorar el catálogo por categorías, buscar un servicio y abrir desde él mi incidente o solicitud.
  - **Para:** Pedir lo que necesito por un canal formal.
- **Criterios de Aceptación:**
  - **Escenario 1: Búsqueda de servicio**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en Catálogo de servicios.
    - **Cuando** escribo «laptop» en el buscador.
    - **Entonces** se muestran los servicios que coinciden, con su descripción y tiempos.
  - **Escenario 2: Servicio con aprobación**
    - **Dado que** ingreso al sistema como *Solicitante institucional* explorando el catálogo.
    - **Cuando** veo un servicio que requiere aprobación.
    - **Entonces** la ficha lo indica, y al registrarlo la solicitud queda pendiente de mi jefe de área.

#### RF-09: Pasos de Atencion por Servicio

> Historias que derivan de este requerimiento: HU-13.

##### HU-13: Pasos de Atención por Servicio en las Solicitudes
- **Identificador:** `HU-13` · **Requerimiento de origen:** RF-09 (Pasos de Atencion por Servicio)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador (configura), Supervisor y Administrador (avanzan), Solicitante (consulta)
- **Reglas de negocio:** RN-11, RN-30
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Ver en qué paso de su servicio está cada solicitud y avanzarla al siguiente.
  - **Para:** Atender los servicios siguiendo siempre las mismas etapas.
- **Criterios de Aceptación:**
  - **Escenario 1: Solicitud en el primer paso**
    - **Dado que** ingreso al sistema como *Solicitante institucional* registrando una solicitud de un servicio con pasos definidos.
    - **Cuando** envío la solicitud.
    - **Entonces** la solicitud nace en el primer paso del servicio y su ficha muestra la lista de pasos con el actual resaltado.
  - **Escenario 2: Avance al siguiente paso**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en la ficha de una solicitud aprobada y en atención.
    - **Cuando** pulso «Avanzar al siguiente paso».
    - **Entonces** la solicitud pasa al paso siguiente y la bitácora lo registra; si espera la aprobación del jefe o ya terminó, el botón no aparece y el servidor rechaza el cambio.

---

### Dominio 4: Departamentos Técnicos y Capacidad Operativa

#### RF-10: Estructura Departamental de TI y de Negocio

> Historias que derivan de este requerimiento: HU-14, HU-15.

##### HU-14: Estructura de Departamentos Empresariales
- **Identificador:** `HU-14` · **Requerimiento de origen:** RF-10 (Estructura Departamental de TI y de Negocio)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-14
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Gestionar las áreas de negocio de la empresa con su código, nombre y responsable.
  - **Para:** Vincular a los colaboradores con su área y saber qué Gestor de Área aprueba sus pedidos.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de un departamento**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Departamentos empresariales.
    - **Cuando** registro un departamento con código y nombre únicos.
    - **Entonces** queda disponible para asignar usuarios.
  - **Escenario 2: Inactivación bloqueada con personal activo**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Departamentos empresariales.
    - **Cuando** intento inactivar un departamento con usuarios activos.
    - **Entonces** el sistema lo impide y pide reasignarlos primero.

##### HU-15: Configuración de Grupos Resolutores de TI
- **Identificador:** `HU-15` · **Requerimiento de origen:** RF-10 (Estructura Departamental de TI y de Negocio)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Supervisor
- **Reglas de negocio:** RN-14, RN-15
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Organizar a los técnicos en grupos resolutores y ver quién supervisa cada grupo.
  - **Para:** Que cada ticket llegue al equipo capacitado para atenderlo.
- **Criterios de Aceptación:**
  - **Escenario 1: Incorporación de un técnico a un grupo**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en Grupos y técnicos de TI.
    - **Cuando** asigno un técnico a un grupo con su nivel de soporte.
    - **Entonces** el técnico ve en su bandeja los tickets de ese grupo y puede tomarlos.
  - **Escenario 2: Supervisor responsable por grupo**
    - **Dado que** ingreso al sistema como *Administrador institucional* en la pestaña Supervisores.
    - **Cuando** designo al supervisor de un grupo.
    - **Entonces** ese supervisor pasa a ver y asignar los tickets del grupo en su Centro de asignación.

#### RF-11: Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad

> Historias que derivan de este requerimiento: HU-16.

##### HU-16: Ficha del Técnico con Nivel, Tope de Carga y Disponibilidad
- **Identificador:** `HU-16` · **Requerimiento de origen:** RF-11 (Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Supervisor; Técnico (su disponibilidad)
- **Reglas de negocio:** RN-15, RN-16, RN-17
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Registrar el nivel de soporte, el tope de tickets activos y la disponibilidad de cada técnico.
  - **Para:** Repartir el trabajo según la capacidad real de cada uno.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro del técnico**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en Grupos y técnicos de TI.
    - **Cuando** registro a un técnico en mi grupo con su nivel (N1, N2 o N3) y su tope de tickets activos.
    - **Entonces** el técnico queda en el listado con su nivel, su tope y su carga actual.
  - **Escenario 2: Respeto del tope y la disponibilidad**
    - **Dado que** ingreso al sistema como *Técnico de soporte* con tantos tickets activos como su tope, o marcado de vacaciones.
    - **Cuando** intento tomar otro ticket.
    - **Entonces** el sistema lo rechaza e indica el motivo; cuando libero casos o vuelvo a estar disponible, puedo tomarlo.

#### RF-12: Centro de Asignacion con Control de Carga

> Historias que derivan de este requerimiento: HU-17.

##### HU-17: Centro de Asignación con Control de Carga
- **Identificador:** `HU-17` · **Requerimiento de origen:** RF-12 (Centro de Asignacion con Control de Carga)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Media
- **Perfiles:** Supervisor (y Administrador desde el detalle)
- **Reglas de negocio:** RN-16, RN-17
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Asignar y reasignar los tickets de mis grupos viendo la carga de cada técnico.
  - **Para:** Repartir el trabajo sin saturar a nadie.
- **Criterios de Aceptación:**
  - **Escenario 1: Asignación dentro del tope de carga**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en el Centro de asignación.
    - **Cuando** asigno un ticket por asignar a un técnico disponible que está por debajo de su tope de tickets activos.
    - **Entonces** el ticket pasa a Asignado y aparece en la bandeja del técnico.
  - **Escenario 2: Técnico sin capacidad o ausente**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en el Centro de asignación.
    - **Cuando** intento asignar un ticket a un técnico que alcanzó su tope, está de vacaciones o tiene una ausencia registrada para hoy.
    - **Entonces** el sistema rechaza la asignación y me indica el motivo.

#### RF-13: Ausencias de Tecnicos con Reemplazo

> Historias que derivan de este requerimiento: HU-18.

##### HU-18: Control de Ausencias en Mesa de Ayuda
- **Identificador:** `HU-18` · **Requerimiento de origen:** RF-13 (Ausencias de Tecnicos con Reemplazo)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Supervisor
- **Reglas de negocio:** RN-17, RN-18
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Registrar las ausencias de mis técnicos (vacaciones, licencias, capacitaciones) con su técnico de reemplazo.
  - **Para:** Que la atención no se detenga mientras alguien falta.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de ausencia con reemplazo**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en la ficha de un técnico de mis grupos.
    - **Cuando** registro una ausencia con fechas, motivo y un reemplazo disponible.
    - **Entonces** el sistema guarda la ausencia, la muestra en el listado del técnico y, mientras dure, no se le pueden asignar tickets.
  - **Escenario 2: Validaciones de la ausencia**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* registrando una ausencia.
    - **Cuando** las fechas se cruzan con otra ausencia del técnico, el reemplazo es el mismo técnico o el reemplazo también está ausente.
    - **Entonces** el sistema rechaza el registro e indica el motivo.

---

### Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre

#### RF-14: Registro Integral de Incidentes y Solicitudes con Evidencias

> Historias que derivan de este requerimiento: HU-19, HU-20.

##### HU-19: Reporte Asistido de Incidente Operativo
- **Identificador:** `HU-19` · **Requerimiento de origen:** RF-14 (Registro Integral de Incidentes y Solicitudes con Evidencias)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Crítica
- **Perfiles:** Solicitante, Técnico
- **Reglas de negocio:** RN-02, RN-19, RN-20, RN-28
- **Definición:**
  - **Como:** Colaborador que sufre una interrupción en sus herramientas de trabajo.
  - **Deseo:** Registrar un incidente eligiendo el servicio afectado, describiendo la falla y adjuntando evidencias.
  - **Para:** Que la mesa de TI lo atienda a tiempo.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro con código correlativo**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en Registrar incidente.
    - **Cuando** elijo el servicio, describo la falla (título de 5 a 150 caracteres y descripción de 15 a 5 000) y envío.
    - **Entonces** el sistema crea el incidente con código INC-AAAA-NNNN, calcula su prioridad y lo envía al grupo resolutor del servicio.
  - **Escenario 2: Adjuntos seguros**
    - **Dado que** ingreso al sistema como *Solicitante institucional* adjuntando una evidencia.
    - **Cuando** subo un archivo de hasta 5 MB.
    - **Entonces** el sistema lo acepta; si es ejecutable (.exe, .bat, .js, etc.) o supera el tamaño, lo rechaza.

##### HU-20: Captura de Solicitud con Formulario del Servicio
- **Identificador:** `HU-20` · **Requerimiento de origen:** RF-14 (Registro Integral de Incidentes y Solicitudes con Evidencias)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Solicitante, Técnico
- **Reglas de negocio:** RN-02, RN-12, RN-19, RN-20
- **Definición:**
  - **Como:** Colaborador que necesita un recurso de TI.
  - **Deseo:** Completar el formulario propio del servicio, incluidos sus campos obligatorios.
  - **Para:** Dar a TI y a mi jefe la información necesaria para decidir y atender.
- **Criterios de Aceptación:**
  - **Escenario 1: Envío exitoso**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en Registrar solicitud.
    - **Cuando** completo los campos y envío una solicitud de un servicio con aprobación.
    - **Entonces** se crea la solicitud REQ-AAAA-NNNN pendiente de aprobación, en el primer paso del flujo del servicio.
  - **Escenario 2: Campos obligatorios**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en el formulario.
    - **Cuando** dejo vacío un campo obligatorio del servicio.
    - **Entonces** el sistema no envía la solicitud y señala el campo.

#### RF-15: Priorizacion Automatizada por Matriz de Impacto y Urgencia

> Historias que derivan de este requerimiento: HU-21.

##### HU-21: Priorización ITIL según Matriz Impacto-Urgencia
- **Identificador:** `HU-21` · **Requerimiento de origen:** RF-15 (Priorizacion Automatizada por Matriz de Impacto y Urgencia)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Administrador (configura); quien registra el ticket
- **Reglas de negocio:** RN-21
- **Definición:**
  - **Como:** Administrador del sistema y colaborador que registra un ticket.
  - **Deseo:** Que la prioridad se calcule con la matriz Impacto × Urgencia que configura la institución.
  - **Para:** Atender primero lo que más afecta al negocio, sin prioridades a criterio de cada persona.
- **Criterios de Aceptación:**
  - **Escenario 1: Cálculo automático**
    - **Dado que** ingreso al sistema como *Técnico de soporte* registrando un incidente.
    - **Cuando** elijo impacto alto y urgencia alta.
    - **Entonces** el ticket nace con prioridad P1 Crítica.
  - **Escenario 2: Matriz institucional configurable**
    - **Dado que** ingreso al sistema como *Administrador institucional* en la pestaña Matriz.
    - **Cuando** cambio la celda Impacto medio × Urgencia alta.
    - **Entonces** los tickets nuevos con esa combinación toman la prioridad configurada; el usuario no puede elegir la prioridad a mano.

#### RF-16: Flujo de Aprobacion de Requerimientos Criticos

> Historias que derivan de este requerimiento: HU-22, HU-23.

##### HU-22: Bandeja Jurisdiccional de Aprobaciones de Área
- **Identificador:** `HU-22` · **Requerimiento de origen:** RF-16 (Flujo de Aprobacion de Requerimientos Criticos)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Administrador, Gestor de Área
- **Reglas de negocio:** RN-12, RN-22, RN-33
- **Definición:**
  - **Como:** Gestor de Área.
  - **Deseo:** Aprobar o rechazar con motivo las solicitudes de mi área desde un centro de aprobaciones.
  - **Para:** Controlar el gasto y la pertinencia de los pedidos.
- **Criterios de Aceptación:**
  - **Escenario 1: Aprobación**
    - **Dado que** ingreso al sistema como *Gestor de Área* en Centro de aprobaciones de solicitudes.
    - **Cuando** apruebo una solicitud pendiente de mi área.
    - **Entonces** la solicitud pasa a Asignado (lista para TI), la decisión queda en ticket_aprobacion y en la bitácora.
  - **Escenario 2: Rechazo fundamentado**
    - **Dado que** ingreso al sistema como *Gestor de Área* ante una solicitud no pertinente.
    - **Cuando** la rechazo con un motivo de al menos 5 caracteres.
    - **Entonces** la solicitud pasa a Cancelado con el motivo visible para el solicitante.

##### HU-23: Blindaje de Segregación de Funciones en Aprobaciones
- **Identificador:** `HU-23` · **Requerimiento de origen:** RF-16 (Flujo de Aprobacion de Requerimientos Criticos)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Gestor de Área, Auditor
- **Reglas de negocio:** RN-04
- **Definición:**
  - **Como:** Auditor de cumplimiento normativo.
  - **Deseo:** Que nadie apruebe su propia solicitud y que el Gestor de Área solo apruebe las de su área.
  - **Para:** Evitar conflictos de interés.
- **Criterios de Aceptación:**
  - **Escenario 1: Bloqueo de autoaprobación**
    - **Dado que** ingreso al sistema como *Gestor de Área* con una solicitud propia pendiente.
    - **Cuando** intento aprobarla.
    - **Entonces** el sistema rechaza la decisión por segregación de funciones.
  - **Escenario 2: Aprobación fuera de mi área**
    - **Dado que** ingreso al sistema como *Gestor de Área* ante una solicitud de otro departamento.
    - **Cuando** intento aprobarla.
    - **Entonces** el sistema la rechaza porque no pertenece a mi área.

#### RF-17: Asignacion y Autoasignacion de Casos

> Historias que derivan de este requerimiento: HU-24.

##### HU-24: Autoasignación de Incidentes en Mesa
- **Identificador:** `HU-24` · **Requerimiento de origen:** RF-17 (Asignacion y Autoasignacion de Casos)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Técnico
- **Reglas de negocio:** RN-16
- **Definición:**
  - **Como:** Técnico de soporte de mesa de ayuda.
  - **Deseo:** Tomar con un clic un ticket sin asignar de mi grupo.
  - **Para:** Empezar a atenderlo sin esperar al supervisor.
- **Criterios de Aceptación:**
  - **Escenario 1: Toma de un ticket**
    - **Dado que** ingreso al sistema como *Técnico de soporte* viendo un ticket por asignar de mi grupo.
    - **Cuando** pulso Tomar.
    - **Entonces** quedo como responsable, el ticket pasa a Asignado y la bitácora lo registra.
  - **Escenario 2: Toma simultánea**
    - **Dado que** ingreso al sistema como *Técnico de soporte* intentando tomar un ticket.
    - **Cuando** otro técnico lo tomó un instante antes.
    - **Entonces** la operación atómica solo la gana uno y a mí se me informa que ya fue asignado.

#### RF-18: Suspension Operativa del Tiempo de SLA

> Historias que derivan de este requerimiento: HU-25.

##### HU-25: Pausa del SLA por Espera
- **Identificador:** `HU-25` · **Requerimiento de origen:** RF-18 (Suspension Operativa del Tiempo de SLA)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Técnico, Supervisor
- **Reglas de negocio:** RN-23
- **Definición:**
  - **Como:** Técnico de soporte asignado a un ticket.
  - **Deseo:** Poner el ticket En espera cuando depende del solicitante, de un proveedor, de un repuesto o de una autorización.
  - **Para:** Que el tiempo que no depende de TI no cuente contra el SLA.
- **Criterios de Aceptación:**
  - **Escenario 1: Pausa con motivo**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en un ticket En proceso.
    - **Cuando** lo paso a En espera eligiendo el motivo.
    - **Entonces** el reloj del SLA se detiene y la bitácora registra la pausa.
  - **Escenario 2: Reanudación**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en un ticket En espera.
    - **Cuando** lo vuelvo a En proceso.
    - **Entonces** el tiempo pausado se suma al límite del SLA; sin motivo de espera el sistema no acepta la pausa.

#### RF-19: Comunicacion Publica y Notas Tecnicas Privadas

> Historias que derivan de este requerimiento: HU-26.

##### HU-26: Bitácora Técnica de Comentarios Operativos
- **Identificador:** `HU-26` · **Requerimiento de origen:** RF-19 (Comunicacion Publica y Notas Tecnicas Privadas)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Técnico, Supervisor, Solicitante (públicos)
- **Reglas de negocio:** RN-24
- **Definición:**
  - **Como:** Técnico de soporte asignado a un ticket.
  - **Deseo:** Publicar notas internas para el equipo y comentarios públicos para el solicitante.
  - **Para:** Documentar el diagnóstico y mantener informado al usuario.
- **Criterios de Aceptación:**
  - **Escenario 1: Nota interna**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en la bitácora de un ticket.
    - **Cuando** publico una nota marcada como interna.
    - **Entonces** la ven técnicos y supervisores; el solicitante no la ve.
  - **Escenario 2: Comentario público**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en la bitácora de un ticket.
    - **Cuando** publico una respuesta pública.
    - **Entonces** aparece en la línea de tiempo que ve el solicitante en Mis incidentes o Mis solicitudes.

#### RF-20: Documentacion Obligatoria de Solucion

> Historias que derivan de este requerimiento: HU-27.

##### HU-27: Resolución Documentada del Ticket
- **Identificador:** `HU-27` · **Requerimiento de origen:** RF-20 (Documentacion Obligatoria de Solucion)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Técnico, Supervisor
- **Reglas de negocio:** RN-25
- **Definición:**
  - **Como:** Técnico de soporte asignado a un ticket.
  - **Deseo:** Registrar la solución aplicada y su categoría al resolver.
  - **Para:** Dejar sustento verificable del trabajo.
- **Criterios de Aceptación:**
  - **Escenario 1: Resolución completa**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en un ticket en atención.
    - **Cuando** lo marco Resuelto con la solución y la categoría de resolución.
    - **Entonces** pasa a Resuelto, se calcula si cumplió el SLA y la bitácora lo registra.
  - **Escenario 2: Resolución sin sustento**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en un ticket en atención.
    - **Cuando** intento resolverlo sin escribir la solución o sin categoría.
    - **Entonces** el sistema lo rechaza.

#### RF-21: Evaluacion de Satisfaccion del Servicio

> Historias que derivan de este requerimiento: HU-28.

##### HU-28: Calificación de Satisfacción del Servicio
- **Identificador:** `HU-28` · **Requerimiento de origen:** RF-21 (Evaluacion de Satisfaccion del Servicio)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Solicitante
- **Reglas de negocio:** RN-26
- **Definición:**
  - **Como:** Solicitante de un ticket resuelto.
  - **Deseo:** Calificar la atención de 1 a 5 estrellas con un comentario.
  - **Para:** Que la mesa de ayuda mida la percepción del usuario.
- **Criterios de Aceptación:**
  - **Escenario 1: Calificación del titular**
    - **Dado que** ingreso al sistema como *Solicitante institucional* titular de un ticket resuelto.
    - **Cuando** lo califico con estrellas y un comentario.
    - **Entonces** la calificación se guarda una sola vez y alimenta los indicadores de satisfacción.
  - **Escenario 2: Calificación de un tercero**
    - **Dado que** ingreso al sistema como *Usuario que no es el solicitante* del ticket.
    - **Cuando** abro el ticket resuelto.
    - **Entonces** no veo la encuesta y el servidor rechaza una calificación.

#### RF-22: Cierre Formal y Tacito de Tickets

> Historias que derivan de este requerimiento: HU-29.

##### HU-29: Cierre Formal y Tácito del Ticket
- **Identificador:** `HU-29` · **Requerimiento de origen:** RF-22 (Cierre Formal y Tacito de Tickets)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Solicitante; Administrador (configura el plazo)
- **Reglas de negocio:** RN-27
- **Definición:**
  - **Como:** Solicitante de un ticket resuelto.
  - **Deseo:** Confirmar el cierre después de calificar la atención, o que se cierre solo si no respondo dentro del plazo.
  - **Para:** Que ningún caso quede indefinidamente pendiente de cierre.
- **Criterios de Aceptación:**
  - **Escenario 1: Cierre confirmado**
    - **Dado que** ingreso al sistema como *Solicitante institucional* titular de un ticket Resuelto.
    - **Cuando**, después de calificar la atención, pulso «Confirmar cierre del ticket».
    - **Entonces** el ticket pasa a Cerrado con fecha de cierre.
  - **Escenario 2: Cierre tácito**
    - **Dado que** ingreso al sistema como *Solicitante institucional* que no confirmó ni reabrió un ticket Resuelto.
    - **Cuando** pasa el plazo configurado (48 h por defecto).
    - **Entonces** el sistema cierra el ticket y anota en la bitácora que fue por aceptación tácita.

#### RF-23: Alerta Preventiva por Riesgo de SLA

> Historias que derivan de este requerimiento: HU-30, HU-31.

##### HU-30: Consola Técnica de Incidentes con Indicadores SLA
- **Identificador:** `HU-30` · **Requerimiento de origen:** RF-23 (Alerta Preventiva por Riesgo de SLA)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Área, Auditor
- **Reglas de negocio:** RN-10, RN-29
- **Definición:**
  - **Como:** Técnico de soporte de mesa de ayuda.
  - **Deseo:** Trabajar con una bandeja por pestañas (asignados, por asignar, departamento, en atención, resueltos, todos) con el semáforo de SLA.
  - **Para:** Ver de un vistazo los casos más urgentes.
- **Criterios de Aceptación:**
  - **Escenario 1: Semáforo de vencimiento**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en la Bandeja de incidentes.
    - **Cuando** a un ticket le queda menos del 25 % de su tiempo.
    - **Entonces** se marca como por vencer; si superó su límite (más el tiempo en pausa), como vencido.
  - **Escenario 2: Pestaña En atención**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en la Bandeja de incidentes.
    - **Cuando** abro la pestaña En atención.
    - **Entonces** veo los tickets abiertos, asignados, en proceso o en espera de mi área técnica, de cualquier técnico.

##### HU-31: Escalamiento Funcional y Jerárquico por Riesgo de SLA
- **Identificador:** `HU-31` · **Requerimiento de origen:** RF-23 (Alerta Preventiva por Riesgo de SLA)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico (mi cola), Supervisor, Gestor de Problemas
- **Reglas de negocio:** RN-29
- **Definición:**
  - **Como:** Supervisor de operaciones de TI.
  - **Deseo:** Ver los tickets vencidos o por vencer de mis grupos y moverlos al grupo o técnico adecuado.
  - **Para:** Intervenir antes de incumplir el SLA.
- **Criterios de Aceptación:**
  - **Escenario 1: Panel de riesgo e incumplimientos**
    - **Dado que** ingreso al sistema como *Supervisor de operaciones* en el Monitor de SLA.
    - **Cuando** abro las pestañas En riesgo e Incumplimientos.
    - **Entonces** veo los tickets por vencer y vencidos, por servicio y por técnico.
  - **Escenario 2: Escalamiento funcional**
    - **Dado que** ingreso al sistema como *Supervisor de operaciones* en el detalle de un ticket.
    - **Cuando** lo cambio a otro grupo resolutor (por ejemplo, de N1 a Redes).
    - **Entonces** el ticket pasa a la cola de ese grupo y la bitácora registra el cambio.

#### RF-24: Reportes Gerenciales por Proceso

> Historias que derivan de este requerimiento: HU-32, HU-33, HU-34, HU-35.

##### HU-32: Tablero de Indicadores Operativos y de Cumplimiento SLA
- **Identificador:** `HU-32` · **Requerimiento de origen:** RF-24 (Reportes Gerenciales por Proceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Supervisor, Gestor de Área, Auditor
- **Reglas de negocio:** RN-31, RN-51
- **Definición:**
  - **Como:** Supervisor, Gestor de Área o Administrador.
  - **Deseo:** Consultar los indicadores de volumen y cumplimiento del SLA según mi alcance y exportarlos.
  - **Para:** Decidir con datos.
- **Criterios de Aceptación:**
  - **Escenario 1: Indicadores por alcance**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en Indicadores operativos y SLA.
    - **Cuando** abro la pestaña Supervisión.
    - **Entonces** veo el cumplimiento del SLA y el volumen de mis grupos; el Gestor de Área ve los de su área.
  - **Escenario 2: Exportación**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Indicadores operativos y SLA.
    - **Cuando** pulso Exportar CSV.
    - **Entonces** descargo los indicadores en un archivo CSV.

##### HU-33: Reportes de Cambios y Problemas
- **Identificador:** `HU-33` · **Requerimiento de origen:** RF-24 (Reportes Gerenciales por Proceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Cambios, Gestor de Problemas
- **Reglas de negocio:** RN-31
- **Definición:**
  - **Como:** Gestor de Cambios o Gestor de Problemas.
  - **Deseo:** Ver los reportes de mi proceso.
  - **Para:** Medir la tasa de éxito de los cambios y la recurrencia de los problemas.
- **Criterios de Aceptación:**
  - **Escenario 1: Reporte de cambios**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en Reportes de cambios y problemas.
    - **Cuando** abro la pestaña Cambios.
    - **Entonces** veo la tasa de éxito, las emergencias, el tiempo de ciclo, los incidentes inducidos y el cumplimiento de la ventana.
  - **Escenario 2: Reporte de problemas**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en la pestaña Problemas.
    - **Cuando** consulto el reporte.
    - **Entonces** veo el volumen por estado y prioridad, el tiempo medio de cierre, los errores conocidos y la recurrencia por servicio.

##### HU-34: Reportes de Activos
- **Identificador:** `HU-34` · **Requerimiento de origen:** RF-24 (Reportes Gerenciales por Proceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-31
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Consultar los reportes del inventario, la CMDB y las licencias.
  - **Para:** Planificar compras, renovaciones y auditorías de inventario.
- **Criterios de Aceptación:**
  - **Escenario 1: Reporte de inventario**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Reportes de activos.
    - **Cuando** abro el reporte.
    - **Entonces** veo la distribución por estado y tipo, la antigüedad, los costos y las garantías.
  - **Escenario 2: Exactitud de la CMDB**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Reportes de activos.
    - **Cuando** reviso la sección de la CMDB.
    - **Entonces** veo el indicador de exactitud de la CMDB: CI totales, CI incompletos, CI sin relaciones y porcentaje de cumplimiento.

##### HU-35: Productividad Individual de Técnicos
- **Identificador:** `HU-35` · **Requerimiento de origen:** RF-24 (Reportes Gerenciales por Proceso)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Media
- **Perfiles:** Administrador, Supervisor
- **Reglas de negocio:** RN-31
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Ver la productividad de cada técnico de mis grupos.
  - **Para:** Reconocer el buen desempeño y detectar sobrecargas.
- **Criterios de Aceptación:**
  - **Escenario 1: Productividad por técnico**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en Productividad individual.
    - **Cuando** abro el reporte.
    - **Entonces** veo por técnico los resueltos, los tiempos, el cumplimiento del SLA y la satisfacción.
  - **Escenario 2: Alcance del supervisor**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en el reporte.
    - **Cuando** busco técnicos de otros grupos.
    - **Entonces** solo veo los de los grupos que supervisa.

#### RF-25: Reclamacion y Reapertura Justificada de Tickets

> Historias que derivan de este requerimiento: HU-36.

##### HU-36: Reapertura Acotada del Ticket
- **Identificador:** `HU-36` · **Requerimiento de origen:** RF-25 (Reclamacion y Reapertura Justificada de Tickets)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Solicitante
- **Reglas de negocio:** RN-34
- **Definición:**
  - **Como:** Solicitante de un ticket resuelto.
  - **Deseo:** Reabrirlo con un motivo si la falla vuelve poco después de resolverse.
  - **Para:** Obtener una solución definitiva sin duplicar el registro.
- **Criterios de Aceptación:**
  - **Escenario 1: Reapertura dentro del plazo**
    - **Dado que** ingreso al sistema como *Solicitante institucional* titular de un ticket Resuelto hace menos de 48 horas.
    - **Cuando** lo reabro con un motivo de al menos 8 caracteres.
    - **Entonces** vuelve a En proceso, suma una reapertura y la bitácora registra el motivo.
  - **Escenario 2: Reapertura fuera del plazo**
    - **Dado que** ingreso al sistema como *Solicitante institucional* con un ticket Cerrado o resuelto hace más de 48 horas.
    - **Cuando** intento reabrirlo.
    - **Entonces** el sistema lo rechaza y me indica registrar un ticket nuevo.

#### RF-26: Incidentes Mayores y Sala de Crisis

> Historias que derivan de este requerimiento: HU-37.

##### HU-37: Protocolo de Gestión de Incidentes Mayores
- **Identificador:** `HU-37` · **Requerimiento de origen:** RF-26 (Incidentes Mayores y Sala de Crisis)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Crítica
- **Perfiles:** Administrador, Técnico (comunicados), Supervisor
- **Reglas de negocio:** RN-03
- **Definición:**
  - **Como:** Supervisor de operaciones de TI.
  - **Deseo:** Declarar un incidente mayor, coordinarlo en una sala de crisis y publicar comunicados.
  - **Para:** Concentrar esfuerzos cuando una falla detiene la operación.
- **Criterios de Aceptación:**
  - **Escenario 1: Declaración de incidente mayor**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en el detalle de un incidente en atención.
    - **Cuando** pulso Declarar incidente mayor con severidad P1 o P2.
    - **Entonces** se crea el expediente IM-AAAA-NNNN en estado Abierto, el incidente de origen queda marcado y su bitácora lo registra.
  - **Escenario 2: Comunicados y estados**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en la sala de crisis.
    - **Cuando** publico un comunicado y paso el incidente a Mitigado.
    - **Entonces** el comunicado queda con fecha y autor; desde Mitigado puedo cerrarlo o volver a Abierto, y uno Cerrado ya no se modifica.

#### RF-27: Registro de Tickets a Nombre de Otra Persona

> Historias que derivan de este requerimiento: HU-38.

##### HU-38: Registro de Tickets a Nombre de Otra Persona
- **Identificador:** `HU-38` · **Requerimiento de origen:** RF-27 (Registro de Tickets a Nombre de Otra Persona)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Cambios; Solicitante (niveles 1 a 4)
- **Reglas de negocio:** RN-01, RN-32
- **Definición:**
  - **Como:** Personal de soporte o colaborador con nivel de prioridad Operativa o superior.
  - **Deseo:** Registrar un incidente o una solicitud a nombre de otro colaborador.
  - **Para:** Atender pedidos recibidos por teléfono o en persona, o los de mi equipo.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro por personal de soporte**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en Registrar incidente.
    - **Cuando** elijo al solicitante real y completo el formulario.
    - **Entonces** el ticket queda a nombre de ese colaborador y yo figuro como quien lo registró.
  - **Escenario 2: Restricción por nivel de prioridad**
    - **Dado que** ingreso al sistema como *Solicitante con nivel Estándar (5)* en el formulario.
    - **Cuando** busco la opción de registrar a nombre de otro.
    - **Entonces** la opción no se muestra y el servidor rechaza el dato si se envía; los niveles VIP a Operativa (1 a 4) sí la tienen.

#### RF-28: Plantillas de Servicio y Activo Afectado

> Historias que derivan de este requerimiento: HU-39.

##### HU-39: Plantillas de Servicio y Activo Afectado en el Formulario
- **Identificador:** `HU-39` · **Requerimiento de origen:** RF-28 (Plantillas de Servicio y Activo Afectado)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Solicitante, Técnico; Administrador (edita la plantilla)
- **Reglas de negocio:** RN-09
- **Definición:**
  - **Como:** Colaborador que registra un ticket.
  - **Deseo:** Que al elegir un servicio el formulario se complete con su plantilla y poder indicar el equipo afectado.
  - **Para:** Registrar más rápido y con datos que el técnico pueda usar.
- **Criterios de Aceptación:**
  - **Escenario 1: Formulario completado por la plantilla**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en Registrar incidente.
    - **Cuando** elijo un servicio con plantilla.
    - **Entonces** el formulario se llena con la descripción guía, el impacto, la urgencia y el CI por defecto, que puedo corregir.
  - **Escenario 2: Indicación del activo afectado**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en el formulario.
    - **Cuando** abro la lista de activos afectados.
    - **Entonces** veo solo mis equipos asignados y los compartidos (como impresoras) de los tipos que admite el servicio.

#### RF-29: Centros de Aprobaciones

> Historias que derivan de este requerimiento: HU-40.

##### HU-40: Centro de Aprobaciones de Cambios
- **Identificador:** `HU-40` · **Requerimiento de origen:** RF-29 (Centros de Aprobaciones)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Área, Aprobador, Gestor de Cambios
- **Reglas de negocio:** RN-04, RN-36
- **Definición:**
  - **Como:** Aprobador o Gestor de Área afectado.
  - **Deseo:** Decidir las RFC que me corresponden: aprobar, aprobar con condiciones, observar o rechazar.
  - **Para:** Que cada cambio tenga la autorización técnica y de negocio que necesita.
- **Criterios de Aceptación:**
  - **Escenario 1: Decisión con comentario**
    - **Dado que** ingreso al sistema como *Aprobador* en el Centro de aprobaciones de cambios.
    - **Cuando** apruebo con condiciones escribiendo el comentario obligatorio.
    - **Entonces** la RFC pasa a Aprobado y la decisión queda en el historial.
  - **Escenario 2: Aprobación de negocio**
    - **Dado que** ingreso al sistema como *Gestor de Área* cuya área se ve afectada por un cambio.
    - **Cuando** rechazo la RFC.
    - **Entonces** la RFC pasa a Cancelado; quien la solicitó o es responsable no puede aprobarla.

---

### Dominio 6: Gestión de Cambios

#### RF-30: Registro y Formulacion de Solicitudes RFC

> Historias que derivan de este requerimiento: HU-41.

##### HU-41: Registro de Solicitud de Cambio (RFC)
- **Identificador:** `HU-41` · **Requerimiento de origen:** RF-30 (Registro y Formulacion de Solicitudes RFC)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Gestor de Área, Gestor de Cambios
- **Reglas de negocio:** RN-37, RN-38, RN-39
- **Definición:**
  - **Como:** Gestor de Cambios.
  - **Deseo:** Registrar una RFC Estándar, Normal o de Emergencia con su CI afectado, ventana y planes de implementación, pruebas y reversa.
  - **Para:** Controlar los cambios en producción.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de cambio normal**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en Solicitar cambio.
    - **Cuando** completo justificación, planes, criterios de éxito, ventana y el CI afectado.
    - **Entonces** la RFC queda como RFC-AAAA-NNNN en Evaluación CAB.
  - **Escenario 2: Validaciones de la ventana y el CI**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* registrando una RFC.
    - **Cuando** la ventana empieza en el pasado, supera la duración máxima, el CI no está activo en la CMDB o se cruza con otro cambio activo sobre el mismo CI.
    - **Entonces** el sistema rechaza el registro (el cruce con código 409).

#### RF-31: Mesa de Evaluacion y Votacion Colegiada CAB

> Historias que derivan de este requerimiento: HU-42.

##### HU-42: Evaluación de Impacto por Comité de Cambios (CAB)
- **Identificador:** `HU-42` · **Requerimiento de origen:** RF-31 (Mesa de Evaluacion y Votacion Colegiada CAB)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Aprobador, Gestor de Cambios
- **Reglas de negocio:** RN-35, RN-36
- **Definición:**
  - **Como:** Miembro del Comité de Cambios (Aprobador).
  - **Deseo:** Votar las RFC convocadas con quórum verificable.
  - **Para:** Autorizar solo los cambios con riesgo aceptable.
- **Criterios de Aceptación:**
  - **Escenario 1: Votación con quórum**
    - **Dado que** ingreso al sistema como *Miembro del CAB* en la agenda del CAB.
    - **Cuando** registro mi voto y se alcanza el quórum (mitad más uno de los miembros activos).
    - **Entonces** la mayoría aprobatoria pasa la RFC a Aprobado y la mayoría de rechazo a Cancelado.
  - **Escenario 2: Segregación en la votación**
    - **Dado que** ingreso al sistema como *Miembro del CAB* que es solicitante o responsable de la RFC.
    - **Cuando** intento votar.
    - **Entonces** el sistema lo impide; además cada miembro vota una sola vez.

#### RF-32: Calendario de Cambios y Deteccion de Cruces

> Historias que derivan de este requerimiento: HU-43.

##### HU-43: Calendario de Cambios con Detección de Cruces
- **Identificador:** `HU-43` · **Requerimiento de origen:** RF-32 (Calendario de Cambios y Deteccion de Cruces)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Área, Aprobador, Gestor de Cambios
- **Reglas de negocio:** RN-39
- **Definición:**
  - **Como:** Gestor de Cambios.
  - **Deseo:** Ver en un calendario los cambios aprobados, programados y en ejecución, y programar cada uno.
  - **Para:** Evitar intervenciones simultáneas sobre lo mismo.
- **Criterios de Aceptación:**
  - **Escenario 1: Programación**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en la pestaña Programación.
    - **Cuando** programo un cambio aprobado con su ventana y responsable.
    - **Entonces** pasa a En planificación y aparece en el calendario.
  - **Escenario 2: Aviso de cruce**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* programando un cambio.
    - **Cuando** su ventana se solapa con otro cambio sobre el mismo CI o de alto impacto.
    - **Entonces** el calendario marca el cruce para que lo resuelva antes de programar.

#### RF-33: Historial Consolidado y Evaluacion Post-Implementacion (PIR)

> Historias que derivan de este requerimiento: HU-44.

##### HU-44: Ejecución y Revisión Post-Implementación (PIR)
- **Identificador:** `HU-44` · **Requerimiento de origen:** RF-33 (Historial Consolidado y Evaluacion Post-Implementacion (PIR))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Cambios
- **Reglas de negocio:** RN-37
- **Definición:**
  - **Como:** Gestor de Cambios.
  - **Deseo:** Ejecutar el cambio, registrar su resultado y completar la revisión post-implementación.
  - **Para:** Aprender de cada cambio y medir los incidentes que provoca.
- **Criterios de Aceptación:**
  - **Escenario 1: Resultado de la ejecución**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* con un cambio En ejecución.
    - **Cuando** registro el resultado Exitoso, Fallido o Rollback.
    - **Entonces** el cambio pasa a Exitoso o Fallido y la auditoría registra el resultado; si necesito más tiempo, extiendo la ventana con motivo.
  - **Escenario 2: Registro de la PIR**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en Revisión post-implementación.
    - **Cuando** registro la revisión (mínimo 10 caracteres) y los incidentes inducidos.
    - **Entonces** la PIR queda cerrada; las que superan 5 días se muestran vencidas.

#### RF-34: Origen de la RFC: Incidente, Problema o Solicitud

> Historias que derivan de este requerimiento: HU-45.

##### HU-45: Solicitud de Cambio desde una Solicitud de Servicio
- **Identificador:** `HU-45` · **Requerimiento de origen:** RF-34 (Origen de la RFC: Incidente, Problema o Solicitud)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Gestor de Cambios
- **Reglas de negocio:** RN-33
- **Definición:**
  - **Como:** Técnico de soporte.
  - **Deseo:** Registrar una RFC desde una solicitud cuando cumplirla exige modificar producción.
  - **Para:** Que el cambio pase por su control sin perder el vínculo con el pedido original.
- **Criterios de Aceptación:**
  - **Escenario 1: Cambio con solicitud de origen**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en el detalle de una solicitud en atención y ya aprobada.
    - **Cuando** pulso Solicitar cambio y registro la RFC.
    - **Entonces** la RFC guarda la solicitud de origen, la bitácora de la solicitud lo anota y ambos detalles muestran el vínculo.
  - **Escenario 2: Solicitud no apta**
    - **Dado que** ingreso al sistema como *Técnico de soporte* con una solicitud pendiente de aprobación o rechazada.
    - **Cuando** intento registrar un cambio desde ella.
    - **Entonces** el sistema lo impide.

#### RF-35: Modelos de Cambio Estandar

> Historias que derivan de este requerimiento: HU-46.

##### HU-46: Cambio Estándar desde Modelo Preautorizado
- **Identificador:** `HU-46` · **Requerimiento de origen:** RF-35 (Modelos de Cambio Estandar)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Área, Aprobador, Gestor de Cambios
- **Reglas de negocio:** RN-35
- **Definición:**
  - **Como:** Técnico de soporte.
  - **Deseo:** Registrar un cambio estándar eligiendo un modelo preautorizado y confirmando su lista de elegibilidad.
  - **Para:** Hacer cambios repetitivos y de bajo riesgo sin pasar por el CAB.
- **Criterios de Aceptación:**
  - **Escenario 1: Cambio estándar**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en Solicitar cambio.
    - **Cuando** elijo el tipo Estándar, un modelo aprobado y confirmo toda su elegibilidad.
    - **Entonces** la RFC nace directamente en Aprobado con los datos del modelo.
  - **Escenario 2: Gestión de modelos**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en Modelos de cambio estándar.
    - **Cuando** creo un modelo con criterios de éxito, duración y CI por defecto.
    - **Entonces** el modelo queda disponible tras su aprobación.

#### RF-36: Cambios de Emergencia y ECAB

> Historias que derivan de este requerimiento: HU-47.

##### HU-47: Cambio de Emergencia Evaluado por el ECAB
- **Identificador:** `HU-47` · **Requerimiento de origen:** RF-36 (Cambios de Emergencia y ECAB)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Aprobador, Gestor de Cambios
- **Reglas de negocio:** RN-35
- **Definición:**
  - **Como:** Gestor de Cambios.
  - **Deseo:** Registrar una RFC de emergencia ligada al incidente que la origina y obtener un dictamen del ECAB.
  - **Para:** Restablecer el servicio de inmediato con control.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de emergencia**
    - **Dado que** ingreso al sistema como *Gestor de Cambios* en Solicitar cambio.
    - **Cuando** elijo Emergencia sin indicar el incidente de origen.
    - **Entonces** el sistema exige el incidente, quién autorizó y por qué medio.
  - **Escenario 2: Dictamen del ECAB**
    - **Dado que** ingreso al sistema como *Aprobador* en la pestaña Emergencia del CAB.
    - **Cuando** emito el dictamen con condiciones y plazo.
    - **Entonces** la RFC pasa a Aprobado o Cancelado y la documentación se regulariza después.

---

### Dominio 7: Gestión de Activos y Configuración

#### RF-37: Inventario y Ciclo de Vida de Activos (HAM)

> Historias que derivan de este requerimiento: HU-48.

##### HU-48: Inventario de Activos con Ciclo de Vida
- **Identificador:** `HU-48` · **Requerimiento de origen:** RF-37 (Inventario y Ciclo de Vida de Activos (HAM))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Área (su área), Auditor, Gestor de Activos
- **Reglas de negocio:** RN-42
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Registrar los activos con tipo, modelo, serie, ubicación, custodio y estado, respetando las transiciones permitidas.
  - **Para:** Tener el control patrimonial de los equipos.
- **Criterios de Aceptación:**
  - **Escenario 1: Alta de activo**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Inventario de activos.
    - **Cuando** registro un activo con su modelo y ubicación.
    - **Entonces** el activo queda en el inventario y su historial registra el alta.
  - **Escenario 2: Transición no permitida**
    - **Dado que** ingreso al sistema como *Gestor de Activos* cambiando el estado de un activo.
    - **Cuando** elijo un estado que la matriz de transiciones no permite.
    - **Entonces** el sistema lo rechaza; las transiciones permitidas exigen motivo y quedan en el historial.

#### RF-38: Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB)

> Historias que derivan de este requerimiento: HU-49.

##### HU-49: Inventario Maestro de Elementos de Configuración en CMDB
- **Identificador:** `HU-49` · **Requerimiento de origen:** RF-38 (Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Auditor, Gestor de Activos
- **Reglas de negocio:** RN-38, RN-40
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Administrar los CI y sus relaciones, ver la topología y analizar el impacto de una falla o un cambio.
  - **Para:** Saber qué servicios se afectan si falla o cambia un componente.
- **Criterios de Aceptación:**
  - **Escenario 1: Relación entre CI**
    - **Dado que** ingreso al sistema como *Gestor de configuración* en la ficha de un servidor.
    - **Cuando** creo una relación de dependencia con un servicio.
    - **Entonces** la relación se guarda y la topología la dibuja.
  - **Escenario 2: Análisis de impacto**
    - **Dado que** ingreso al sistema como *Gestor de configuración* en Análisis de impacto.
    - **Cuando** elijo un CI.
    - **Entonces** el sistema muestra los CI y servicios que dependen de él, su historial y sus líneas base.

#### RF-39: Control de Licencias de Software (SAM)

> Historias que derivan de este requerimiento: HU-50.

##### HU-50: Licencias de Software y Cumplimiento SAM
- **Identificador:** `HU-50` · **Requerimiento de origen:** RF-39 (Control de Licencias de Software (SAM))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Supervisor, Auditor, Gestor de Activos
- **Reglas de negocio:** RN-41, RN-43
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Gestionar el catálogo de software autorizado, las licencias y sus asignaciones con un semáforo de uso.
  - **Para:** No exceder lo adquirido ni pagar licencias ociosas.
- **Criterios de Aceptación:**
  - **Escenario 1: Asignación de licencia**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Licencias de software.
    - **Cuando** asigno una licencia a un usuario o equipo.
    - **Entonces** el uso de la licencia se recalcula.
  - **Escenario 2: Semáforo de cumplimiento**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* en la pestaña Consulta.
    - **Cuando** reviso las licencias.
    - **Entonces** cada una muestra Superávit (< 80 %), Límite (80–99 %) o Déficit (≥ 100 %).

#### RF-40: Bajas de Activos y Renovaciones por Monto

> Historias que derivan de este requerimiento: HU-51, HU-52.

##### HU-51: Baja de Activos con Aprobación por Monto
- **Identificador:** `HU-51` · **Requerimiento de origen:** RF-40 (Bajas de Activos y Renovaciones por Monto)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Área, Auditor (consulta), Aprobador, Gestor de Activos
- **Reglas de negocio:** RN-42, RN-44
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Solicitar la baja de un activo con motivo y que la decida quien corresponda según su valor.
  - **Para:** Retirar equipos sin pérdidas patrimoniales.
- **Criterios de Aceptación:**
  - **Escenario 1: Baja de bajo valor**
    - **Dado que** ingreso al sistema como *Gestor de Área* en el Centro de aprobaciones de activos.
    - **Cuando** apruebo la baja de un activo de valor menor a 2 000 que no solicité.
    - **Entonces** el activo pasa a Baja, pierde su custodio y sus actas pendientes se anulan.
  - **Escenario 2: Baja de alto valor**
    - **Dado que** ingreso al sistema como *Gestor de Activos* solicitando la baja de un activo de 2 000 o más.
    - **Cuando** envío la solicitud.
    - **Entonces** la decide el Aprobador; nunca la decide quien la solicitó.

##### HU-52: Renovación de Licencias Aprobada por Monto
- **Identificador:** `HU-52` · **Requerimiento de origen:** RF-40 (Bajas de Activos y Renovaciones por Monto)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Media
- **Perfiles:** Administrador, Aprobador
- **Reglas de negocio:** RN-44
- **Definición:**
  - **Como:** Aprobador.
  - **Deseo:** Aprobar o rechazar la renovación de las licencias de alto costo que vencen en los próximos 90 días.
  - **Para:** Decidir el gasto en software antes de que venza.
- **Criterios de Aceptación:**
  - **Escenario 1: Aprobación de renovación**
    - **Dado que** ingreso al sistema como *Aprobador* en la pestaña Renovaciones del Centro de aprobaciones de activos.
    - **Cuando** apruebo una renovación.
    - **Entonces** la vigencia de la licencia se extiende un año.
  - **Escenario 2: Rechazo**
    - **Dado que** ingreso al sistema como *Aprobador* ante una licencia que ya no se usa.
    - **Cuando** rechazo la renovación.
    - **Entonces** la licencia vence en su fecha y la decisión queda en el historial.

#### RF-41: Contratos de Proveedores y Renovaciones

> Historias que derivan de este requerimiento: HU-53.

##### HU-53: Contratos de Proveedores y Renovaciones
- **Identificador:** `HU-53` · **Requerimiento de origen:** RF-41 (Contratos de Proveedores y Renovaciones)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Área (su área), Gestor de Activos
- **Reglas de negocio:** RN-55
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Registrar proveedores y contratos de TI y gestionar sus renovaciones.
  - **Para:** No quedarme sin soporte por un contrato vencido.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de contrato**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Contratos y proveedores.
    - **Cuando** registro un contrato con su proveedor y vigencia.
    - **Entonces** el contrato queda vigente y visible para el área usuaria.
  - **Escenario 2: Renovación**
    - **Dado que** ingreso al sistema como *Gestor de Activos* ante un contrato por vencer.
    - **Cuando** registro la solicitud de renovación.
    - **Entonces** queda pendiente de resolución en la pestaña Renovaciones.

#### RF-42: Importacion Masiva de Activos

> Historias que derivan de este requerimiento: HU-54.

##### HU-54: Importación Masiva de Activos
- **Identificador:** `HU-54` · **Requerimiento de origen:** RF-42 (Importacion Masiva de Activos)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-42
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Cargar un lote de activos, validarlo antes de aplicarlo y poder revertirlo.
  - **Para:** Registrar inventarios grandes sin errores.
- **Criterios de Aceptación:**
  - **Escenario 1: Validar y aplicar**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en la pestaña Importar.
    - **Cuando** subo un lote de hasta 2 000 filas y lo valido.
    - **Entonces** veo las filas válidas y con error, y solo puedo aplicar una importación validada.
  - **Escenario 2: Revertir**
    - **Dado que** ingreso al sistema como *Gestor de Activos* ante una importación aplicada por error.
    - **Cuando** la revierto.
    - **Entonces** los activos de ese lote se retiran y la importación queda como revertida.

#### RF-43: Asignacion de Custodia y Actas de Entrega

> Historias que derivan de este requerimiento: HU-55.

##### HU-55: Asignación de Custodia con Acta de Entrega
- **Identificador:** `HU-55` · **Requerimiento de origen:** RF-43 (Asignacion de Custodia y Actas de Entrega)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-42
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Asignar un activo a un colaborador y registrar el acta de entrega firmada.
  - **Para:** Saber siempre quién responde por cada equipo.
- **Criterios de Aceptación:**
  - **Escenario 1: Asignación con acta**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Asignación, custodia y actas.
    - **Cuando** asigno un activo a un colaborador.
    - **Entonces** se genera el acta de entrega pendiente y el historial registra el nuevo custodio.
  - **Escenario 2: Acta firmada**
    - **Dado que** ingreso al sistema como *Gestor de Activos* con el acta firmada.
    - **Cuando** registro la firma.
    - **Entonces** el acta queda firmada; si el activo no tiene acta pendiente, el sistema lo indica.

#### RF-44: Mantenimiento y Garantias

> Historias que derivan de este requerimiento: HU-56.

##### HU-56: Mantenimiento y Garantías de Activos
- **Identificador:** `HU-56` · **Requerimiento de origen:** RF-44 (Mantenimiento y Garantias)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Gestor de Activos
- **Reglas de negocio:** RN-42
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Registrar las reparaciones de los activos y consultar sus garantías.
  - **Para:** Controlar la disponibilidad y el costo de los equipos.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro de reparación**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Mantenimiento y garantías.
    - **Cuando** registro una reparación de un activo.
    - **Entonces** la reparación queda en el historial del activo con su estado.
  - **Escenario 2: Consulta de garantías**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en la pestaña Garantías.
    - **Cuando** busco un equipo.
    - **Entonces** veo si su garantía sigue vigente antes de enviarlo a reparar.

---

### Dominio 8: Configuración de la Plataforma

#### RF-45: Configurador de Formularios, Campos y Plantillas

> Historias que derivan de este requerimiento: HU-57.

##### HU-57: Campos Personalizados en los Formularios
- **Identificador:** `HU-57` · **Requerimiento de origen:** RF-45 (Configurador de Formularios, Campos y Plantillas)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador; Gestor de Cambios y Gestor de Problemas en sus formularios
- **Reglas de negocio:** RN-45
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Crear, habilitar, deshabilitar y eliminar campos personalizados en los formularios de incidentes, solicitudes, cambios y problemas.
  - **Para:** Pedir los datos que la institución necesita sin modificar el código.
- **Criterios de Aceptación:**
  - **Escenario 1: Alta de campo**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Configuración del formulario de cambios.
    - **Cuando** creo un campo de lista obligatorio.
    - **Entonces** el formulario de RFC lo muestra y lo exige.
  - **Escenario 2: Deshabilitar un campo**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en Configuración del formulario de problemas.
    - **Cuando** deshabilito un campo personalizado.
    - **Entonces** deja de mostrarse en el formulario sin borrar lo ya guardado.

#### RF-46: Consulta de la Matriz de Menu y Permisos por Perfil

> Historias que derivan de este requerimiento: HU-58.

##### HU-58: Consulta de la Matriz de Opciones de Menú por Perfil
- **Identificador:** `HU-58` · **Requerimiento de origen:** RF-46 (Consulta de la Matriz de Menu y Permisos por Perfil)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Auditor
- **Reglas de negocio:** RN-07, RN-46
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Consultar qué opciones de menú, pestañas y capacidades tiene cada perfil.
  - **Para:** Verificar que cada perfil vea exactamente lo que le corresponde.
- **Criterios de Aceptación:**
  - **Escenario 1: Consulta de permisos de un perfil**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Perfiles y permisos.
    - **Cuando** elijo el perfil Gestor de Cambios.
    - **Entonces** el sistema muestra sus opciones de menú con sus pestañas y la descripción del perfil.
  - **Escenario 2: Consulta del Auditor en solo lectura**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* en Perfiles y permisos.
    - **Cuando** reviso la matriz de un perfil.
    - **Entonces** veo la misma información sin controles de edición.

#### RF-47: Monitoreo de Logs de Seguridad e Intentos Fallidos

> Historias que derivan de este requerimiento: HU-59.

##### HU-59: Auditoría Forense de Sesiones de Usuario
- **Identificador:** `HU-59` · **Requerimiento de origen:** RF-47 (Monitoreo de Logs de Seguridad e Intentos Fallidos)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Auditor
- **Reglas de negocio:** RN-03, RN-46
- **Definición:**
  - **Como:** Auditor de seguridad de la información.
  - **Deseo:** Consultar el registro de accesos con usuario, fecha, IP y resultado, y la auditoría de cambios de configuración.
  - **Para:** Investigar accesos no autorizados y cambios sensibles.
- **Criterios de Aceptación:**
  - **Escenario 1: Búsqueda de accesos**
    - **Dado que** ingreso al sistema como *Auditor de seguridad* en Auditoría y accesos.
    - **Cuando** abro la pestaña Accesos y filtro por usuario o resultado.
    - **Entonces** el sistema lista los inicios de sesión exitosos, fallidos y bloqueados con su IP y fecha.
  - **Escenario 2: Consulta de cambios de configuración**
    - **Dado que** ingreso al sistema como *Auditor de seguridad* en Auditoría y accesos.
    - **Cuando** abro la pestaña de configuración y filtro por tipo de acción.
    - **Entonces** veo quién cambió qué configuración y cuándo, sin poder modificar el registro.

#### RF-48: Formularios Dinamicos y Enrutamiento por Servicio

> Historias que derivan de este requerimiento: HU-60.

##### HU-60: Ficha Técnica de Servicios Corporativos
- **Identificador:** `HU-60` · **Requerimiento de origen:** RF-48 (Formularios Dinamicos y Enrutamiento por Servicio)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico
- **Reglas de negocio:** RN-09, RN-12
- **Definición:**
  - **Como:** Administrador del catálogo de servicios.
  - **Deseo:** Gestionar cada servicio con su descripción, grupo resolutor, SLA propio, flujo de pasos, formulario y si requiere aprobación.
  - **Para:** Ofrecer a los colaboradores servicios claros y predecibles.
- **Criterios de Aceptación:**
  - **Escenario 1: Alta de un servicio**
    - **Dado que** ingreso al sistema como *Administrador del catálogo* en Servicios del catálogo.
    - **Cuando** registro un servicio con tipo, categoría, grupo resolutor y SLA.
    - **Entonces** el servicio aparece en el catálogo para los perfiles autorizados.
  - **Escenario 2: Servicio con aprobación obligatoria**
    - **Dado que** ingreso al sistema como *Administrador del catálogo* editando un servicio de solicitudes.
    - **Cuando** marco que requiere aprobación y guardo.
    - **Entonces** las nuevas solicitudes de ese servicio nacen pendientes de aprobación del jefe de área.

---

### Dominio 9: Gestión de Problemas y KEDB

#### RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)

> Historias que derivan de este requerimiento: HU-61, HU-62, HU-63, HU-64, HU-65.

##### HU-61: Formalización de Expediente de Problema Operativo
- **Identificador:** `HU-61` · **Requerimiento de origen:** RF-49 (Gestion de Problemas y Base de Errores Conocidos (KEDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Gestor de Problemas (registran); Supervisor (consulta)
- **Reglas de negocio:** RN-19
- **Definición:**
  - **Como:** Gestor de Problemas.
  - **Deseo:** Registrar un problema con su grupo resolutor, responsable, impacto y urgencia, o escalarlo desde un incidente.
  - **Para:** Investigar la causa de fondo de las interrupciones.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro directo**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en Registrar problema.
    - **Cuando** registro título, descripción, grupo e impacto.
    - **Entonces** el sistema genera PRB-AAAA-NNNN en estado Registrado.
  - **Escenario 2: Escalamiento desde un incidente**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en el detalle de un incidente no cerrado.
    - **Cuando** pulso Escalar a Problema.
    - **Entonces** se crea el problema en el mismo grupo resolutor, vinculado al incidente, y el incidente muestra el enlace al PRB.

##### HU-62: Vinculación de Incidentes Recurrentes a un Problema
- **Identificador:** `HU-62` · **Requerimiento de origen:** RF-49 (Gestion de Problemas y Base de Errores Conocidos (KEDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Técnico, Gestor de Problemas
- **Reglas de negocio:** RN-19
- **Definición:**
  - **Como:** Gestor de Problemas.
  - **Deseo:** Vincular a un problema varios incidentes del mismo grupo resolutor.
  - **Para:** Medir el impacto acumulado de una misma falla.
- **Criterios de Aceptación:**
  - **Escenario 1: Vinculación**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en la pestaña Incidentes del problema.
    - **Cuando** vinculo cuatro incidentes del mismo grupo.
    - **Entonces** quedan enlazados y cada incidente muestra el enlace al problema.
  - **Escenario 2: Incidente de otro grupo**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* vinculando incidentes.
    - **Cuando** elijo un incidente de otro grupo resolutor.
    - **Entonces** el sistema lo rechaza.

##### HU-63: Repositorio de Errores Conocidos (KEDB)
- **Identificador:** `HU-63` · **Requerimiento de origen:** RF-49 (Gestion de Problemas y Base de Errores Conocidos (KEDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Crítica
- **Perfiles:** Administrador, Técnico, Supervisor, Gestor de Problemas
- **Reglas de negocio:** RN-19
- **Definición:**
  - **Como:** Técnico de soporte de mesa de ayuda.
  - **Deseo:** Consultar los errores conocidos por síntoma y aplicar su workaround.
  - **Para:** Resolver sin volver a investigar fallas conocidas.
- **Criterios de Aceptación:**
  - **Escenario 1: Consulta del workaround**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en Errores conocidos.
    - **Cuando** busco por el síntoma.
    - **Entonces** veo el error conocido KEDB-NNN con síntomas, workaround y solución definitiva.
  - **Escenario 2: Publicación desde un problema**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* con causa y workaround documentados.
    - **Cuando** publico el problema en la KEDB.
    - **Entonces** el problema pasa a Error conocido y queda visible para los técnicos.

##### HU-64: Análisis Estructurado de Causa Raíz (RCA)
- **Identificador:** `HU-64` · **Requerimiento de origen:** RF-49 (Gestion de Problemas y Base de Errores Conocidos (KEDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Gestor de Problemas
- **Reglas de negocio:** RN-19
- **Definición:**
  - **Como:** Gestor de Problemas.
  - **Deseo:** Registrar el análisis de causa raíz con el método elegido (5 porqués, Ishikawa, línea de tiempo o combinado) y la categoría de la causa.
  - **Para:** Llegar al origen de la falla con método.
- **Criterios de Aceptación:**
  - **Escenario 1: Análisis de 5 porqués**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en la pestaña Análisis del problema.
    - **Cuando** registro los porqués y la conclusión.
    - **Entonces** la conclusión queda como causa raíz y el problema avanza a Causa raíz identificada.
  - **Escenario 2: Categoría obligatoria**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* registrando la causa raíz.
    - **Cuando** no elijo la categoría de la causa.
    - **Entonces** el sistema no guarda; una categoría en uso no puede borrarse.

##### HU-65: Cambio y Artículo Derivados de un Problema
- **Identificador:** `HU-65` · **Requerimiento de origen:** RF-49 (Gestion de Problemas y Base de Errores Conocidos (KEDB))
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Problemas
- **Reglas de negocio:** RN-19
- **Definición:**
  - **Como:** Gestor de Problemas.
  - **Deseo:** Crear desde un problema la RFC de la solución definitiva y un artículo de conocimiento.
  - **Para:** Eliminar la causa raíz y compartir la solución.
- **Criterios de Aceptación:**
  - **Escenario 1: RFC derivada**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en un problema sin RFC.
    - **Cuando** creo el cambio derivado.
    - **Entonces** se crea una RFC Normal en estado Registrado con el problema de origen.
  - **Escenario 2: Artículo derivado**
    - **Dado que** ingreso al sistema como *Gestor de Problemas* en un problema que ya es error conocido, resuelto o cerrado.
    - **Cuando** creo el artículo derivado.
    - **Entonces** se crea un artículo KB-AAAA-NNNN en borrador con el problema de origen.

#### RF-50: Cierre de Problemas Mayores con Riesgo Residual

> Historias que derivan de este requerimiento: HU-66.

##### HU-66: Cierre de Problema Mayor con Aceptación de Riesgo Residual
- **Identificador:** `HU-66` · **Requerimiento de origen:** RF-50 (Cierre de Problemas Mayores con Riesgo Residual)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Aprobador
- **Reglas de negocio:** RN-49
- **Definición:**
  - **Como:** Aprobador.
  - **Deseo:** Autorizar o devolver el cierre de los problemas mayores que el Gestor de Problemas dejó resueltos.
  - **Para:** Que el cierre de las fallas graves tenga una decisión formal.
- **Criterios de Aceptación:**
  - **Escenario 1: Autorización del cierre**
    - **Dado que** ingreso al sistema como *Aprobador* en Cierre de problemas mayores.
    - **Cuando** apruebo describiendo el riesgo residual aceptado.
    - **Entonces** el problema pasa a su estado final y la decisión queda en problema_cierre_aprobacion.
  - **Escenario 2: Devolución**
    - **Dado que** ingreso al sistema como *Aprobador* ante un cierre incompleto.
    - **Cuando** lo devuelvo con una observación obligatoria.
    - **Entonces** el problema vuelve a investigación.

---

### Dominio 10: Conocimiento, Paneles y Reportes

#### RF-51: Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion

> Historias que derivan de este requerimiento: HU-67, HU-68, HU-69.

##### HU-67: Redacción de Artículos de Conocimiento
- **Identificador:** `HU-67` · **Requerimiento de origen:** RF-51 (Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico
- **Reglas de negocio:** RN-50
- **Definición:**
  - **Como:** Técnico de soporte.
  - **Deseo:** Redactar artículos con título, categoría y contenido, y seguir su estado en Mis artículos.
  - **Para:** Compartir soluciones con el equipo y los usuarios.
- **Criterios de Aceptación:**
  - **Escenario 1: Envío a revisión**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en Crear artículo.
    - **Cuando** completo título y contenido y envío.
    - **Entonces** el artículo queda en revisión y aparece en Mis artículos.
  - **Escenario 2: Datos obligatorios**
    - **Dado que** ingreso al sistema como *Técnico de soporte* en Crear artículo.
    - **Cuando** dejo vacío el título o el contenido.
    - **Entonces** el sistema no lo guarda.

##### HU-68: Revisión y Publicación de Artículos
- **Identificador:** `HU-68` · **Requerimiento de origen:** RF-51 (Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Supervisor
- **Reglas de negocio:** RN-50
- **Definición:**
  - **Como:** Supervisor de mesa de ayuda.
  - **Deseo:** Revisar los artículos pendientes y publicarlos para su audiencia.
  - **Para:** Que solo se publique conocimiento verificado.
- **Criterios de Aceptación:**
  - **Escenario 1: Publicación**
    - **Dado que** ingreso al sistema como *Supervisor de mesa de ayuda* en Revisión y publicación.
    - **Cuando** apruebo un artículo pendiente.
    - **Entonces** el artículo pasa a Publicado y lo ven los perfiles de su audiencia.
  - **Escenario 2: Audiencia restringida**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en la base de conocimiento.
    - **Cuando** busco un artículo cuya audiencia es solo técnica.
    - **Entonces** no lo veo ni puedo abrirlo por su URL.

##### HU-69: Consulta y Valoración de la Base de Conocimiento
- **Identificador:** `HU-69` · **Requerimiento de origen:** RF-51 (Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Media
- **Perfiles:** Administrador, Técnico, Solicitante, Supervisor, Gestor de Área
- **Reglas de negocio:** RN-13, RN-50
- **Definición:**
  - **Como:** Colaborador de la organización.
  - **Deseo:** Buscar artículos publicados, leerlos y valorar si me sirvieron.
  - **Para:** Resolver dudas comunes sin abrir un ticket.
- **Criterios de Aceptación:**
  - **Escenario 1: Búsqueda y lectura**
    - **Dado que** ingreso al sistema como *Solicitante institucional* en Base de conocimiento.
    - **Cuando** busco por palabras clave.
    - **Entonces** veo los artículos publicados para mi perfil y abro su contenido.
  - **Escenario 2: Valoración**
    - **Dado que** ingreso al sistema como *Solicitante institucional* leyendo un artículo publicado.
    - **Cuando** lo marco como útil o no útil.
    - **Entonces** el voto se registra; los artículos no publicados no se pueden valorar.

#### RF-52: Paneles de Inicio por Perfil

> Historias que derivan de este requerimiento: HU-70.

##### HU-70: Panel de Inicio según el Perfil
- **Identificador:** `HU-70` · **Requerimiento de origen:** RF-52 (Paneles de Inicio por Perfil)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Todos (10 paneles)
- **Reglas de negocio:** RN-07
- **Definición:**
  - **Como:** Colaborador con un perfil activo.
  - **Deseo:** Ver al entrar un panel con los indicadores y pendientes de mi perfil.
  - **Para:** Saber qué atender primero.
- **Criterios de Aceptación:**
  - **Escenario 1: Panel del Técnico**
    - **Dado que** ingreso al sistema como *Técnico de soporte*.
    - **Cuando** entro a Inicio.
    - **Entonces** veo mis tickets asignados, los por vencer y mis recordatorios.
  - **Escenario 2: Panel del Aprobador**
    - **Dado que** ingreso al sistema como *Aprobador*.
    - **Cuando** entro a Inicio.
    - **Entonces** veo las RFC, bajas, renovaciones y cierres de problemas mayores que esperan mi decisión.

---

### Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10)

#### RF-53: Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact

> Historias que derivan de este requerimiento: HU-71, HU-72.

##### HU-71: Registro de Comprobantes Electrónicos de Proveedores
- **Identificador:** `HU-71` · **Requerimiento de origen:** RF-53 (Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-53
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Registrar la factura o boleta de un proveedor con sus ítems.
  - **Para:** Preparar su emisión electrónica ante la SUNAT.
- **Criterios de Aceptación:**
  - **Escenario 1: Registro en borrador**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Comprobantes electrónicos.
    - **Cuando** registro un comprobante (01 factura o 03 boleta) con proveedor, fechas e ítems.
    - **Entonces** el sistema calcula subtotal, IGV del 18 % (o exonerado) y total, genera el código CPE-AAAA-NNNN y lo deja en Borrador.
  - **Escenario 2: Anulación de borrador**
    - **Dado que** ingreso al sistema como *Gestor de Activos* ante un borrador con datos equivocados.
    - **Cuando** lo anulo.
    - **Entonces** queda Anulado y ya no se puede emitir.

##### HU-72: Emisión de Comprobantes ante SUNAT mediante Nubefact
- **Identificador:** `HU-72` · **Requerimiento de origen:** RF-53 (Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-52, RN-53
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Emitir el comprobante a través de Nubefact, proveedor autorizado por la SUNAT, y consultar su estado.
  - **Para:** Contar con el comprobante válido y su constancia de recepción (CDR).
- **Criterios de Aceptación:**
  - **Escenario 1: Emisión aceptada**
    - **Dado que** ingreso al sistema como *Gestor de Activos* con un comprobante en Borrador.
    - **Cuando** pulso Emitir.
    - **Entonces** Nubefact firma y envía el XML; si la SUNAT lo acepta, el comprobante queda Aceptado con su XML, PDF y CDR.
  - **Escenario 2: Pendiente o error**
    - **Dado que** ingreso al sistema como *Gestor de Activos* emitiendo una boleta o sin conexión.
    - **Cuando** la SUNAT aún no responde o Nubefact no está disponible.
    - **Entonces** queda Registrado (pendiente) o Error con su número; Consultar estado o Reintentar primero consultan para no duplicar el número.

#### RF-54: Custodia Integra de XML, PDF y CDR

> Historias que derivan de este requerimiento: HU-73.

##### HU-73: Custodia Íntegra de XML, PDF y CDR
- **Identificador:** `HU-73` · **Requerimiento de origen:** RF-54 (Custodia Integra de XML, PDF y CDR)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador, Auditor, Gestor de Activos; Gestor de Área (su área)
- **Reglas de negocio:** RN-03, RN-60
- **Definición:**
  - **Como:** Auditor de sistemas.
  - **Deseo:** Descargar el XML, el PDF y el CDR de cada comprobante con la garantía de que no se alteraron.
  - **Para:** Contar con evidencia tributaria confiable.
- **Criterios de Aceptación:**
  - **Escenario 1: Descarga verificada**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* en el detalle de un comprobante aceptado.
    - **Cuando** descargo el PDF.
    - **Entonces** el sistema recalcula su huella SHA-256 y lo entrega si coincide con la guardada.
  - **Escenario 2: Integridad fallida o CDR pendiente**
    - **Dado que** ingreso al sistema como *Auditor de sistemas* descargando un archivo.
    - **Cuando** la huella no coincide o el CDR aún no existe.
    - **Entonces** el sistema no entrega el archivo y registra INTEGRIDAD_FALLIDA, o responde que el CDR está pendiente.

#### RF-55: Conformidad del Area Usuaria sobre Comprobantes

> Historias que derivan de este requerimiento: HU-74.

##### HU-74: Conformidad del Área Usuaria sobre Comprobantes
- **Identificador:** `HU-74` · **Requerimiento de origen:** RF-55 (Conformidad del Area Usuaria sobre Comprobantes)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Media
- **Perfiles:** Administrador, Gestor de Área (su área)
- **Reglas de negocio:** RN-54
- **Definición:**
  - **Como:** Gestor de Área.
  - **Deseo:** Dar mi conformidad u observar los comprobantes aceptados de mi área.
  - **Para:** Confirmar que lo facturado coincide con lo recibido.
- **Criterios de Aceptación:**
  - **Escenario 1: Conformidad**
    - **Dado que** ingreso al sistema como *Gestor de Área* en la pestaña Conformidad.
    - **Cuando** doy conformidad a un comprobante aceptado de mi área.
    - **Entonces** queda Conforme y, si la opción está activa, actualiza el costo de compra (con IGV) y la fecha de adquisición de los activos vinculados.
  - **Escenario 2: Observación**
    - **Dado que** ingreso al sistema como *Gestor de Área* ante un comprobante con diferencias.
    - **Cuando** lo observo.
    - **Entonces** el sistema exige el motivo y lo deja registrado.

#### RF-56: Configuracion de la Facturacion Electronica

> Historias que derivan de este requerimiento: HU-75.

##### HU-75: Configuración de la Facturación Electrónica
- **Identificador:** `HU-75` · **Requerimiento de origen:** RF-56 (Configuracion de la Facturacion Electronica)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-52
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Configurar la ruta de Nubefact, las series y los datos de la institución, y probar la conexión antes de guardar.
  - **Para:** Dejar operativa la emisión sin exponer el token.
- **Criterios de Aceptación:**
  - **Escenario 1: Prueba de conexión**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Configuración de activos → Facturación electrónica.
    - **Cuando** pulso Probar conexión.
    - **Entonces** el sistema verifica que exista NUBEFACT_TOKEN, valida la ruta y consulta un comprobante inexistente: si Nubefact responde «documento no existe», la conexión es correcta.
  - **Escenario 2: Token fuera de la pantalla**
    - **Dado que** ingreso al sistema como *Administrador institucional* en la configuración.
    - **Cuando** reviso los datos guardados.
    - **Entonces** veo la ruta y las series; el token nunca se muestra porque vive solo en la variable de entorno del servidor.

#### RF-57: Registro de Proveedores con RUC Validado

> Historias que derivan de este requerimiento: HU-76.

##### HU-76: Registro de Proveedores con RUC Validado
- **Identificador:** `HU-76` · **Requerimiento de origen:** RF-57 (Registro de Proveedores con RUC Validado)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Baja (S) · **Prioridad:** Alta
- **Perfiles:** Administrador, Gestor de Activos
- **Reglas de negocio:** RN-55
- **Definición:**
  - **Como:** Gestor de Activos y Configuración.
  - **Deseo:** Registrar proveedores con un RUC válido según la SUNAT.
  - **Para:** Emitir comprobantes sin rechazos por datos del proveedor.
- **Criterios de Aceptación:**
  - **Escenario 1: RUC válido**
    - **Dado que** ingreso al sistema como *Gestor de Activos* en Contratos y proveedores.
    - **Cuando** registro un proveedor con RUC de 11 dígitos, prefijo 10, 15, 17 o 20 y dígito verificador correcto.
    - **Entonces** el proveedor queda registrado.
  - **Escenario 2: RUC inválido o repetido**
    - **Dado que** ingreso al sistema como *Gestor de Activos* registrando un proveedor.
    - **Cuando** el RUC falla el dígito verificador o ya lo usa otro proveedor activo.
    - **Entonces** el sistema lo rechaza (el repetido con código 409).

#### RF-58: Consulta y Descarga de Clientes del Equipo 10

> Historias que derivan de este requerimiento: HU-77.

##### HU-77: Consulta de Clientes del Equipo 10
- **Identificador:** `HU-77` · **Requerimiento de origen:** RF-58 (Consulta y Descarga de Clientes del Equipo 10)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-52, RN-60
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Ver y descargar la lista de clientes que expone la API del Equipo 10.
  - **Para:** Conocer a esos clientes antes de decidir si se registran en FlowDesk.
- **Criterios de Aceptación:**
  - **Escenario 1: Vista previa y descarga**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Integraciones API → Clientes de empresa externa.
    - **Cuando** pido la vista previa y descargo en Excel, CSV o PDF.
    - **Entonces** el servidor consulta la API con la clave del entorno, no guarda nada en FlowDesk y registra la extracción en la bitácora.
  - **Escenario 2: API dormida o caída**
    - **Dado que** ingreso al sistema como *Administrador institucional* consultando la lista.
    - **Cuando** el servidor del Equipo 10 no responde a tiempo.
    - **Entonces** el sistema reintenta una vez y luego avisa con un error 504 que pide intentar en un minuto.

#### RF-59: Importacion de Clientes del Equipo 10 como Solicitantes

> Historias que derivan de este requerimiento: HU-78.

##### HU-78: Importación de Clientes del Equipo 10 como Solicitantes
- **Identificador:** `HU-78` · **Requerimiento de origen:** RF-59 (Importacion de Clientes del Equipo 10 como Solicitantes)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-08, RN-56
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Registrar a los clientes del Equipo 10 como Solicitantes de FlowDesk.
  - **Para:** Que puedan pedir soporte con su propia cuenta.
- **Criterios de Aceptación:**
  - **Escenario 1: Importación sin duplicados**
    - **Dado que** ingreso al sistema como *Administrador institucional* en Clientes de empresa externa.
    - **Cuando** pulso «Agregar todos a FlowDesk».
    - **Entonces** cada fila queda como Ingresado, Ya existe, Duplicado en el lote o Inválido, y las contraseñas temporales se muestran una sola vez para descargarlas.
  - **Escenario 2: Todo o nada**
    - **Dado que** ingreso al sistema como *Administrador institucional* importando un lote.
    - **Cuando** ocurre un error al registrar una fila.
    - **Entonces** la transacción se revierte y no se registra a nadie.

#### RF-60: Emision, Rotacion y Revocacion de Credenciales de API

> Historias que derivan de este requerimiento: HU-79.

##### HU-79: Credenciales de API para Otros Equipos
- **Identificador:** `HU-79` · **Requerimiento de origen:** RF-60 (Emision, Rotacion y Revocacion de Credenciales de API)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-52, RN-58
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Emitir, rotar y revocar credenciales (client_id y client_secret) para que otros equipos consulten nuestra API.
  - **Para:** Dar acceso controlado, con vencimiento y revocable.
- **Criterios de Aceptación:**
  - **Escenario 1: Emisión**
    - **Dado que** ingreso al sistema como *Administrador institucional* en la pestaña Credenciales.
    - **Cuando** emito una credencial con equipo, vigencia (1 a 180 días), límite por minuto e IPs permitidas.
    - **Entonces** el secreto se muestra una sola vez y la base guarda solo su HMAC-SHA256.
  - **Escenario 2: Revocación**
    - **Dado que** ingreso al sistema como *Administrador institucional* ante un equipo que ya no debe acceder.
    - **Cuando** revoco su credencial.
    - **Entonces** la credencial y todos sus tokens activos quedan anulados en la misma transacción.

#### RF-61: API de Consulta de Solicitantes con Token Temporal

> Historias que derivan de este requerimiento: HU-80.

##### HU-80: Consulta de Solicitantes por API con Token Temporal
- **Identificador:** `HU-80` · **Requerimiento de origen:** RF-61 (API de Consulta de Solicitantes con Token Temporal)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Alta (L) · **Prioridad:** Alta
- **Perfiles:** Sistemas externos con credencial
- **Reglas de negocio:** RN-57, RN-58, RN-59
- **Definición:**
  - **Como:** Sistema de otro equipo con una credencial vigente.
  - **Deseo:** Canjear mi credencial por un token de 15 minutos y consultar los solicitantes activos de FlowDesk.
  - **Para:** Integrar sus datos en mi sistema sin acceso de escritura.
- **Criterios de Aceptación:**
  - **Escenario 1: Consulta autorizada**
    - **Dado que** ingreso al sistema como *Sistema externo con credencial vigente*.
    - **Cuando** pido un token en POST /api/v1/auth/token y consulto GET /api/v1/solicitantes.
    - **Entonces** recibo solo solicitantes activos y no bloqueados, con datos mínimos, el DNI enmascarado y paginación; nunca los importados del Equipo 10.
  - **Escenario 2: Abuso o credencial inválida**
    - **Dado que** ingreso al sistema como *Sistema externo* con un secreto incorrecto o demasiadas peticiones.
    - **Cuando** fallo 5 veces por client_id (o 10 por IP) en 15 minutos, o supero mi límite por minuto.
    - **Entonces** el sistema responde 401 o 429 y registra el intento; un intento de escritura responde 405.

#### RF-62: Bitacora Inmutable de Integraciones y Reporte por Registro

> Historias que derivan de este requerimiento: HU-81.

##### HU-81: Bitácora Inmutable de Integraciones
- **Identificador:** `HU-81` · **Requerimiento de origen:** RF-62 (Bitacora Inmutable de Integraciones y Reporte por Registro)
- **Equipo Responsable:** Equipo Scrum FlowDesk (Junior: DB, Nain: API, Lourdes: UI, Alexis: QA, Miguel: Tech Lead)
- **Estado:** **HECHO** · **Complejidad:** Media (M) · **Prioridad:** Alta
- **Perfiles:** Administrador
- **Reglas de negocio:** RN-03, RN-60
- **Definición:**
  - **Como:** Administrador del sistema.
  - **Deseo:** Consultar cada acceso a la API, extracción e importación, y descargar el reporte de un registro.
  - **Para:** Rendir cuentas de qué datos salieron o entraron y quién lo hizo.
- **Criterios de Aceptación:**
  - **Escenario 1: Consulta y reporte**
    - **Dado que** ingreso al sistema como *Administrador institucional* en la pestaña Bitácora.
    - **Cuando** abro un registro y descargo su reporte.
    - **Entonces** obtengo un PDF con el detalle; en una importación, el resultado de cada fila.
  - **Escenario 2: Registro inalterable**
    - **Dado que** ingreso al sistema como *Administrador institucional* o cualquier usuario de la base.
    - **Cuando** se intenta modificar o borrar un registro de la bitácora o de una importación.
    - **Entonces** un trigger de la base lo impide.

---
