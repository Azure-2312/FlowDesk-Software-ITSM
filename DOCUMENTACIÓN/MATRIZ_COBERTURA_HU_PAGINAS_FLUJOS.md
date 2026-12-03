# Matriz de Cobertura: Historias de Usuario vs. Páginas y Flujos del Software

> **Versión:** 4.0 · **Fecha:** 2026-12-03  
> **Proyecto:** FlowDesk ITSM — Sistema de Gestión de Tickets y Servicios de TI  
> **Ámbito:** cobertura de las **81 historias de usuario** sobre las **80 páginas** reales de `src/app` (y 153 rutas de API), con su flujo ITIL v4, su flujo en el software y sus criterios de aceptación.

---

## 1. Resumen de Cobertura

1. **Historias de usuario:** 81 historias, todas **HECHO**, derivadas de 62 requerimientos funcionales.
2. **Páginas del sistema:** 80 archivos `page.tsx` verificados en disco.
3. **Páginas cubiertas por al menos una historia:** 77. **De navegación o diseño:** 3. **Sin historia:** 0.
4. **Por qué una historia no es una página:** una historia es una capacidad de negocio completa; suele combinar una bandeja, un formulario, una ficha de detalle y pestañas internas. Una página también puede servir a varias historias (por ejemplo, la ficha del ticket).

---

## 2. Matriz por Requerimiento e Historia de Usuario

### Dominio 1: Gobernanza y Acceso al Servicio

#### HU-01: Autenticación Segura de Usuarios

> Deriva de **RF-01: Acceso e Identificacion en el Portal**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/login` |
| **APIs y componentes** | `/api/auth/login`<br>`/api/auth/captcha`<br>`/api/auth/seleccionar-perfil`<br>`/api/auth/logout` |
| **Perfiles** | Todos |
| **Flujo de negocio ITIL v4** | Gestión de identidades y accesos: cada acción queda firmada por una identidad corporativa única. |
| **Flujo en el software** | Raíz del sitio → /login → correo, contraseña y CAPTCHA → POST /api/auth/login → cookie HttpOnly → selección de perfil (si tiene más de uno) → /plataforma/inicio. |
| **Criterios de aceptación** | **Escenario 1: Autenticación exitosa con credenciales válidas**<br>Dado que ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.<br>Cuando ingreso mi correo corporativo activo, mi contraseña correcta y el código CAPTCHA mostrado.<br>Entonces el sistema valida mis credenciales, crea una cookie de sesión HttpOnly firmada y me lleva al inicio de mi perfil (si tengo varios perfiles, primero me pide elegir con cuál trabajar).<br><br>**Escenario 2: Rechazo y bloqueo por intentos fallidos**<br>Dado que ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.<br>Cuando ingreso una contraseña incorrecta por tercera vez consecutiva.<br>Entonces el sistema deniega el acceso con un mensaje genérico, bloquea la cuenta y deja el intento en el registro de accesos y en la auditoría. |
| **Trazabilidad** | RF-01 · RN-01, RN-08 |

#### HU-02: Bloqueo Preventivo de Cuentas Comprometidas

> Deriva de **RF-01: Acceso e Identificacion en el Portal**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/login`<br>`/plataforma/seguridad/usuarios`<br>`/plataforma/seguridad/auditoria-sistema` |
| **APIs y componentes** | `/api/usuarios/[id]/desbloquear` |
| **Perfiles** | Administrador; todos (bloqueo) |
| **Flujo de negocio ITIL v4** | Seguridad de la información (ISO 27001 A.9.4): protección del inicio de sesión. |
| **Flujo en el software** | 3 fallos → cuenta bloqueada → Administrador → Gestión de usuarios → Desbloquear → auditoría. |
| **Criterios de aceptación** | **Escenario 1: Bloqueo automático al tercer intento fallido**<br>Dado que ingreso al sistema como *Colaborador institucional* en el inicio de sesión.<br>Cuando fallo la contraseña por tercera vez.<br>Entonces la cuenta queda bloqueada, se me indica acudir a soporte y el evento queda en el registro de accesos.<br><br>**Escenario 2: Desbloqueo verificado por el Administrador**<br>Dado que ingreso al sistema como *Administrador institucional* en Gestión de usuarios.<br>Cuando desbloqueo una cuenta bloqueada.<br>Entonces el sistema reinicia el contador de intentos, reactiva el acceso y registra quién hizo el desbloqueo en la auditoría. |
| **Trazabilidad** | RF-01 · RN-03, RN-46 |

#### HU-03: Restablecimiento Asistido de Contraseña

> Deriva de **RF-02: Restablecimiento Asistido de Acceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Alta |
| **Páginas** | `/login`<br>`/plataforma/mi-cuenta/perfil`<br>`/plataforma/seguridad/usuarios` |
| **APIs y componentes** | `/api/mi-cuenta` |
| **Perfiles** | Todos (consulta); Administrador (emite la temporal) |
| **Flujo de negocio ITIL v4** | Service Desk: recuperación de acceso controlada por el personal autorizado. |
| **Flujo en el software** | /login → «¿Olvidaste tu contraseña?» → aviso → Administrador genera clave temporal en Gestión de usuarios → usuario inicia sesión → Mi cuenta → cambia la contraseña. |
| **Criterios de aceptación** | **Escenario 1: Orientación desde el inicio de sesión**<br>Dado que ingreso al sistema como *Colaborador institucional* en el formulario de inicio de sesión.<br>Cuando pulso «¿Olvidaste tu contraseña?».<br>Entonces el sistema me explica que las contraseñas no se envían por correo externo y que debo pedir al Administrador o a la Mesa de Ayuda una contraseña temporal.<br><br>**Escenario 2: Cambio de la contraseña temporal por una propia**<br>Dado que ingreso al sistema como *Colaborador institucional* que inició sesión con una contraseña temporal.<br>Cuando ingreso en Mi cuenta la contraseña actual y una nueva que cumple la política de fortaleza.<br>Entonces el sistema guarda la nueva contraseña cifrada; si la actual no coincide o la nueva es igual a la anterior, rechaza el cambio. |
| **Trazabilidad** | RF-02 · RN-01 |

#### HU-04: Provisión Segura de Credenciales Temporales

> Deriva de **RF-02: Restablecimiento Asistido de Acceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/usuarios` |
| **APIs y componentes** | `/api/usuarios` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Gestión de accesos: entrega controlada de credenciales iniciales. |
| **Flujo en el software** | Gestión de usuarios → usuario → Generar contraseña → Copiar → entrega por canal privado. |
| **Criterios de aceptación** | **Escenario 1: Generación de contraseña temporal**<br>Dado que ingreso al sistema como *Administrador institucional* al crear o editar una cuenta.<br>Cuando pulso generar contraseña.<br>Entonces el sistema propone una contraseña que cumple la política de fortaleza y la guarda solo como hash.<br><br>**Escenario 2: Copiado seguro al portapapeles**<br>Dado que ingreso al sistema como *Administrador institucional* en el diálogo de la cuenta.<br>Cuando pulso copiar.<br>Entonces el sistema copia la contraseña y me confirma la acción en pantalla; la contraseña no vuelve a mostrarse después. |
| **Trazabilidad** | RF-02 · RN-01 |

#### HU-05: Actualización de Perfil de Usuario

> Deriva de **RF-03: Gestion de Perfil y Preferencias**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Media |
| **Páginas** | `/plataforma/mi-cuenta/perfil` |
| **APIs y componentes** | `/api/mi-cuenta` |
| **Perfiles** | Todos |
| **Flujo de negocio ITIL v4** | Gestión de identidades: el usuario mantiene lo que le corresponde y la identidad oficial la controla la organización. |
| **Flujo en el software** | Menú de usuario → Mi cuenta → datos personales y empresariales → foto o contraseña → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Cambio de foto de perfil**<br>Dado que ingreso al sistema como *Colaborador institucional* en Mi cuenta.<br>Cuando subo una imagen de hasta 5 MB y guardo.<br>Entonces el sistema actualiza mi foto y la muestra en el encabezado.<br><br>**Escenario 2: Datos de identidad en solo lectura**<br>Dado que ingreso al sistema como *Colaborador institucional* en Mi cuenta.<br>Cuando reviso mis nombres, apellidos, DNI, departamento y, según mi perfil activo, mi nivel de prioridad (Solicitante) o mi nivel de soporte N1/N2/N3 (Técnico).<br>Entonces esos campos se muestran en modo de solo lectura porque solo el Administrador puede corregirlos. |
| **Trazabilidad** | RF-03 · RN-08 |

#### HU-06: Auditoría Forense de Segregación de Funciones (SoD)

> Deriva de **RF-04: Trazabilidad y Consulta de Auditoria Operativa**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/inicio`<br>`/plataforma/seguridad/auditoria-sistema` |
| **APIs y componentes** | `/api/operacion/paneles/auditor` |
| **Perfiles** | Auditor, Administrador |
| **Flujo de negocio ITIL v4** | Cumplimiento y control interno. |
| **Flujo en el software** | Inicio del Auditor → hallazgos SoD e indicadores → expediente en solo lectura. |
| **Criterios de aceptación** | **Escenario 1: Hallazgos SoD**<br>Dado que ingreso al sistema como *Auditor de sistemas* en mi Inicio.<br>Cuando reviso los hallazgos.<br>Entonces el panel lista las autoaprobaciones detectadas con su código de ticket; si no hay, lo indica.<br><br>**Escenario 2: Consulta en solo lectura**<br>Dado que ingreso al sistema como *Auditor de sistemas* en bandejas, cambios y bajas.<br>Cuando abro cualquier expediente.<br>Entonces puedo consultarlo pero no tengo acciones de modificación. |
| **Trazabilidad** | RF-04 · RN-04, RN-30 |

---

### Dominio 2: Usuarios y Roles Organizacionales

#### HU-07: Administración Centralizada de Cuentas de Usuario

> Deriva de **RF-05: Administracion de Personal y Colaboradores**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/usuarios` |
| **APIs y componentes** | `/api/usuarios`<br>`/api/usuarios/[id]` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Gestión de identidades: altas, cambios y bajas de cuentas en un único registro. |
| **Flujo en el software** | Plataforma → Gestión de usuarios → Nuevo usuario → datos y perfiles → Guardar → cuenta activa. |
| **Criterios de aceptación** | **Escenario 1: Alta de un colaborador con datos únicos**<br>Dado que ingreso al sistema como *Administrador institucional* en Gestión de usuarios.<br>Cuando registro nombres, apellidos, DNI, correo personal, departamento y perfiles.<br>Entonces el sistema genera el correo corporativo, crea la cuenta activa y la muestra en el listado.<br><br>**Escenario 2: Control de duplicidad**<br>Dado que ingreso al sistema como *Administrador institucional* en el formulario de usuario.<br>Cuando intento registrar un DNI o un correo que ya pertenece a otra cuenta.<br>Entonces el sistema no guarda y señala el campo en conflicto. |
| **Trazabilidad** | RF-05 · RN-05, RN-08, RN-47 |

#### HU-08: Asignación de Perfiles RBAC Institucionales

> Deriva de **RF-05: Administracion de Personal y Colaboradores**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/seguridad/usuarios` |
| **APIs y componentes** | `/api/usuarios/[id]` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Control de acceso basado en roles con mínimo privilegio. |
| **Flujo en el software** | Gestión de usuarios → editar → perfiles → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Concesión de un perfil**<br>Dado que ingreso al sistema como *Administrador institucional* editando un usuario.<br>Cuando marco el perfil Técnico y guardo.<br>Entonces la cuenta recibe ese perfil y en su próxima sesión ve el menú del Técnico.<br><br>**Escenario 2: Protección del último Administrador**<br>Dado que ingreso al sistema como *Administrador institucional* editando el único administrador activo.<br>Cuando intento quitarle el perfil de Administrador o desactivarlo.<br>Entonces el sistema rechaza la operación para que la plataforma nunca quede sin administradores. |
| **Trazabilidad** | RF-05 · RN-05, RN-07, RN-47, RN-48 |

#### HU-09: Navegación Segura y Cambio de Perfil Activo

> Deriva de **RF-06: Vistas por Perfil y Cambio de Perfil Activo**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Crítica |
| **Páginas** | `/plataforma/inicio`<br>`/403` |
| **APIs y componentes** | `/api/menu`<br>`/api/auth/cambiar-perfil` |
| **Perfiles** | Todos |
| **Flujo de negocio ITIL v4** | Mínimo privilegio: la interfaz y el servidor aplican la misma matriz de permisos. |
| **Flujo en el software** | Inicio de sesión → menú según opciones_menu_perfiles → cada página exige su opción y vista → acciones según capacidades del perfil. |
| **Criterios de aceptación** | **Escenario 1: Menú filtrado para el Solicitante**<br>Dado que ingreso al sistema como *Solicitante de autoservicio*.<br>Cuando se carga el menú lateral.<br>Entonces veo Inicio, Registrar incidente, Registrar solicitud, Mis incidentes, Mis solicitudes, Catálogo de servicios y Base de conocimiento, y no veo opciones de configuración ni auditoría.<br><br>**Escenario 2: Cambio de perfil sin cerrar sesión**<br>Dado que ingreso al sistema como *Usuario con los perfiles Técnico y Supervisor*.<br>Cuando elijo otro perfil en el selector del encabezado.<br>Entonces el menú y el inicio se reconstruyen con las opciones del perfil elegido, y una URL de otro perfil me lleva a la página 403. |
| **Trazabilidad** | RF-06 · RN-06, RN-07 |

---

### Dominio 3: Catálogo de Servicios y SLA

#### HU-10: Clasificación de Categorías de Servicio

> Deriva de **RF-07: Lista Oficial de Servicios**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/servicios/configuracion/categorias`<br>`/plataforma/servicios/configuracion/asignaciones` |
| **APIs y componentes** | `/api/servicios/categorias`<br>`/api/servicios/categorias/[id]` |
| **Perfiles** | Administrador, Técnico |
| **Flujo de negocio ITIL v4** | Gestión del catálogo de servicios. |
| **Flujo en el software** | Catálogo de Servicios → Categorías del catálogo / Asignaciones (categoría → tipo, servicio → categoría). |
| **Criterios de aceptación** | **Escenario 1: Creación de categoría con tipo y SLA**<br>Dado que ingreso al sistema como *Administrador del catálogo* en Categorías del catálogo.<br>Cuando creo una categoría eligiendo el tipo de ticket y sus horas de respuesta y resolución.<br>Entonces la categoría queda creada con ese tipo y ese SLA.<br><br>**Escenario 2: Asignación de servicios a una categoría**<br>Dado que ingreso al sistema como *Administrador del catálogo* en Asignaciones.<br>Cuando asigno un servicio a una categoría del mismo tipo.<br>Entonces el servicio se muestra en esa categoría del catálogo. |
| **Trazabilidad** | RF-07 · RN-09 |

#### HU-11: Parametrización de Acuerdos de Nivel de Servicio (SLA)

> Deriva de **RF-07: Lista Oficial de Servicios**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Crítica |
| **Páginas** | `/plataforma/servicios/configuracion/sla` |
| **APIs y componentes** | `/api/servicios/sla` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Gestión de niveles de servicio (SLA y OLA). |
| **Flujo en el software** | Catálogo de Servicios → Objetivos SLA y matriz de prioridad → pestaña Tiempos → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Registro de tiempos por prioridad**<br>Dado que ingreso al sistema como *Administrador institucional* en Objetivos SLA y matriz de prioridad.<br>Cuando fijo P1 en 1 h de respuesta y 4 h de resolución.<br>Entonces los tickets nuevos P1 toman esos límites, salvo que su servicio tenga SLA propio.<br><br>**Escenario 2: Coherencia entre respuesta y resolución**<br>Dado que ingreso al sistema como *Administrador institucional* en los tiempos de una prioridad.<br>Cuando ingreso una primera respuesta mayor que la resolución.<br>Entonces el sistema rechaza el valor. |
| **Trazabilidad** | RF-07 · RN-10, RN-29 |

#### HU-12: Catálogo de Autoservicio de Solicitudes Institucionales

> Deriva de **RF-08: Portal de Solicitudes Asistido**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/servicios/catalogo` |
| **APIs y componentes** | `/api/servicios` |
| **Perfiles** | Administrador, Técnico, Solicitante |
| **Flujo de negocio ITIL v4** | Gestión de solicitudes de servicio: portal de autoservicio. |
| **Flujo en el software** | Catálogo de Servicios → Catálogo de servicios → buscar → servicio → Registrar. |
| **Criterios de aceptación** | **Escenario 1: Búsqueda de servicio**<br>Dado que ingreso al sistema como *Solicitante institucional* en Catálogo de servicios.<br>Cuando escribo «laptop» en el buscador.<br>Entonces se muestran los servicios que coinciden, con su descripción y tiempos.<br><br>**Escenario 2: Servicio con aprobación**<br>Dado que ingreso al sistema como *Solicitante institucional* explorando el catálogo.<br>Cuando veo un servicio que requiere aprobación.<br>Entonces la ficha lo indica, y al registrarlo la solicitud queda pendiente de mi jefe de área. |
| **Trazabilidad** | RF-08 · RN-09, RN-12 |

#### HU-13: Pasos de Atención por Servicio en las Solicitudes

> Deriva de **RF-09: Pasos de Atencion por Servicio**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/servicios/configuracion/servicios`<br>`/plataforma/solicitudes/[id]` |
| **APIs y componentes** | `/api/servicios/[id]/workflow`<br>`/api/tickets/[id]` |
| **Perfiles** | Administrador (configura), Supervisor y Administrador (avanzan), Solicitante (consulta) |
| **Flujo de negocio ITIL v4** | Cumplimiento de solicitudes con un modelo de solicitud por servicio. |
| **Flujo en el software** | Configurar pasos del servicio → solicitud nace en el paso 1 → ficha: Pasos del servicio → Avanzar al siguiente paso → bitácora. |
| **Criterios de aceptación** | **Escenario 1: Solicitud en el primer paso**<br>Dado que ingreso al sistema como *Solicitante institucional* registrando una solicitud de un servicio con pasos definidos.<br>Cuando envío la solicitud.<br>Entonces la solicitud nace en el primer paso del servicio y su ficha muestra la lista de pasos con el actual resaltado.<br><br>**Escenario 2: Avance al siguiente paso**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en la ficha de una solicitud aprobada y en atención.<br>Cuando pulso «Avanzar al siguiente paso».<br>Entonces la solicitud pasa al paso siguiente y la bitácora lo registra; si espera la aprobación del jefe o ya terminó, el botón no aparece y el servidor rechaza el cambio. |
| **Trazabilidad** | RF-09 · RN-11, RN-30 |

---

### Dominio 4: Departamentos Técnicos y Capacidad Operativa

#### HU-14: Estructura de Departamentos Empresariales

> Deriva de **RF-10: Estructura Departamental de TI y de Negocio**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/organizacion/departamentos-empresa` |
| **APIs y componentes** | `/api/departamentos-empresa`<br>`/api/departamentos-empresa/[id]` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Estructura organizacional que sostiene aprobaciones y alcance por área. |
| **Flujo en el software** | Organización → Departamentos empresariales → Nuevo / Editar / Inactivar. |
| **Criterios de aceptación** | **Escenario 1: Registro de un departamento**<br>Dado que ingreso al sistema como *Administrador institucional* en Departamentos empresariales.<br>Cuando registro un departamento con código y nombre únicos.<br>Entonces queda disponible para asignar usuarios.<br><br>**Escenario 2: Inactivación bloqueada con personal activo**<br>Dado que ingreso al sistema como *Administrador institucional* en Departamentos empresariales.<br>Cuando intento inactivar un departamento con usuarios activos.<br>Entonces el sistema lo impide y pide reasignarlos primero. |
| **Trazabilidad** | RF-10 · RN-14 |

#### HU-15: Configuración de Grupos Resolutores de TI

> Deriva de **RF-10: Estructura Departamental de TI y de Negocio**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/organizacion/grupos-ti` |
| **APIs y componentes** | `/api/departamentos-ti`<br>`/api/tecnicos`<br>`/api/identidades/tecnicos` |
| **Perfiles** | Administrador, Supervisor |
| **Flujo de negocio ITIL v4** | Grupos resolutores y escalamiento funcional por especialidad. |
| **Flujo en el software** | Organización → Grupos y técnicos de TI → pestañas Grupos / Supervisores / Técnicos. |
| **Criterios de aceptación** | **Escenario 1: Incorporación de un técnico a un grupo**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en Grupos y técnicos de TI.<br>Cuando asigno un técnico a un grupo con su nivel de soporte.<br>Entonces el técnico ve en su bandeja los tickets de ese grupo y puede tomarlos.<br><br>**Escenario 2: Supervisor responsable por grupo**<br>Dado que ingreso al sistema como *Administrador institucional* en la pestaña Supervisores.<br>Cuando designo al supervisor de un grupo.<br>Entonces ese supervisor pasa a ver y asignar los tickets del grupo en su Centro de asignación. |
| **Trazabilidad** | RF-10 · RN-14, RN-15 |

#### HU-16: Ficha del Técnico con Nivel, Tope de Carga y Disponibilidad

> Deriva de **RF-11: Ficha del Tecnico: Nivel, Tope de Carga y Disponibilidad**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/organizacion/grupos-ti` |
| **APIs y componentes** | `/api/tecnicos`<br>`/api/tecnicos/[id]` |
| **Perfiles** | Administrador, Supervisor; Técnico (su disponibilidad) |
| **Flujo de negocio ITIL v4** | Gestión de la capacidad del equipo de soporte. |
| **Flujo en el software** | Grupos y técnicos de TI → Técnicos → ficha: nivel, tope y disponibilidad → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Registro del técnico**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en Grupos y técnicos de TI.<br>Cuando registro a un técnico en mi grupo con su nivel (N1, N2 o N3) y su tope de tickets activos.<br>Entonces el técnico queda en el listado con su nivel, su tope y su carga actual.<br><br>**Escenario 2: Respeto del tope y la disponibilidad**<br>Dado que ingreso al sistema como *Técnico de soporte* con tantos tickets activos como su tope, o marcado de vacaciones.<br>Cuando intento tomar otro ticket.<br>Entonces el sistema lo rechaza e indica el motivo; cuando libero casos o vuelvo a estar disponible, puedo tomarlo. |
| **Trazabilidad** | RF-11 · RN-15, RN-16, RN-17 |

#### HU-17: Centro de Asignación con Control de Carga

> Deriva de **RF-12: Centro de Asignacion con Control de Carga**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Media |
| **Páginas** | `/plataforma/tickets/gestion/asignar` |
| **APIs y componentes** | `/api/tickets/[id]` |
| **Perfiles** | Supervisor (y Administrador desde el detalle) |
| **Flujo de negocio ITIL v4** | Gestión de la carga de trabajo (WIP) de la mesa de servicio. |
| **Flujo en el software** | Mesa de Servicio → Centro de asignación → ticket por asignar → técnico → Asignar. |
| **Criterios de aceptación** | **Escenario 1: Asignación dentro del tope de carga**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en el Centro de asignación.<br>Cuando asigno un ticket por asignar a un técnico disponible que está por debajo de su tope de tickets activos.<br>Entonces el ticket pasa a Asignado y aparece en la bandeja del técnico.<br><br>**Escenario 2: Técnico sin capacidad o ausente**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en el Centro de asignación.<br>Cuando intento asignar un ticket a un técnico que alcanzó su tope, está de vacaciones o tiene una ausencia registrada para hoy.<br>Entonces el sistema rechaza la asignación y me indica el motivo. |
| **Trazabilidad** | RF-12 · RN-16, RN-17 |

#### HU-18: Control de Ausencias en Mesa de Ayuda

> Deriva de **RF-13: Ausencias de Tecnicos con Reemplazo**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/organizacion/grupos-ti` |
| **APIs y componentes** | `/api/organizacion/tecnicos/ausencias` |
| **Perfiles** | Administrador, Supervisor |
| **Flujo de negocio ITIL v4** | Continuidad de la atención ante ausencias planificadas. |
| **Flujo en el software** | Grupos y técnicos de TI → Técnicos → Ausencias → Nueva → fechas, motivo y reemplazo → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Registro de ausencia con reemplazo**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en la ficha de un técnico de mis grupos.<br>Cuando registro una ausencia con fechas, motivo y un reemplazo disponible.<br>Entonces el sistema guarda la ausencia, la muestra en el listado del técnico y, mientras dure, no se le pueden asignar tickets.<br><br>**Escenario 2: Validaciones de la ausencia**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* registrando una ausencia.<br>Cuando las fechas se cruzan con otra ausencia del técnico, el reemplazo es el mismo técnico o el reemplazo también está ausente.<br>Entonces el sistema rechaza el registro e indica el motivo. |
| **Trazabilidad** | RF-13 · RN-17, RN-18 |

---

### Dominio 5: Ciclo de Vida de Tickets, Calidad y Cierre

#### HU-19: Reporte Asistido de Incidente Operativo

> Deriva de **RF-14: Registro Integral de Incidentes y Solicitudes con Evidencias**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Crítica |
| **Páginas** | `/plataforma/incidentes/crear`<br>`/plataforma/incidentes/mios` |
| **APIs y componentes** | `/api/tickets`<br>`/api/tickets/catalogos` |
| **Perfiles** | Solicitante, Técnico |
| **Flujo de negocio ITIL v4** | Gestión de incidentes: registro y clasificación. |
| **Flujo en el software** | Mesa de Servicio → Incidentes → Registrar incidente → servicio → datos → adjuntos → Enviar → INC-AAAA-NNNN. |
| **Criterios de aceptación** | **Escenario 1: Registro con código correlativo**<br>Dado que ingreso al sistema como *Solicitante institucional* en Registrar incidente.<br>Cuando elijo el servicio, describo la falla (título de 5 a 150 caracteres y descripción de 15 a 5 000) y envío.<br>Entonces el sistema crea el incidente con código INC-AAAA-NNNN, calcula su prioridad y lo envía al grupo resolutor del servicio.<br><br>**Escenario 2: Adjuntos seguros**<br>Dado que ingreso al sistema como *Solicitante institucional* adjuntando una evidencia.<br>Cuando subo un archivo de hasta 5 MB.<br>Entonces el sistema lo acepta; si es ejecutable (.exe, .bat, .js, etc.) o supera el tamaño, lo rechaza. |
| **Trazabilidad** | RF-14 · RN-02, RN-19, RN-20, RN-28 |

#### HU-20: Captura de Solicitud con Formulario del Servicio

> Deriva de **RF-14: Registro Integral de Incidentes y Solicitudes con Evidencias**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/solicitudes/crear`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | `/api/tickets` |
| **Perfiles** | Solicitante, Técnico |
| **Flujo de negocio ITIL v4** | Gestión de solicitudes: registro con los datos del catálogo. |
| **Flujo en el software** | Registrar solicitud → servicio → campos → Enviar → REQ-AAAA-NNNN. |
| **Criterios de aceptación** | **Escenario 1: Envío exitoso**<br>Dado que ingreso al sistema como *Solicitante institucional* en Registrar solicitud.<br>Cuando completo los campos y envío una solicitud de un servicio con aprobación.<br>Entonces se crea la solicitud REQ-AAAA-NNNN pendiente de aprobación, en el primer paso del flujo del servicio.<br><br>**Escenario 2: Campos obligatorios**<br>Dado que ingreso al sistema como *Solicitante institucional* en el formulario.<br>Cuando dejo vacío un campo obligatorio del servicio.<br>Entonces el sistema no envía la solicitud y señala el campo. |
| **Trazabilidad** | RF-14 · RN-02, RN-12, RN-19, RN-20 |

#### HU-21: Priorización ITIL según Matriz Impacto-Urgencia

> Deriva de **RF-15: Priorizacion Automatizada por Matriz de Impacto y Urgencia**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/servicios/configuracion/sla`<br>`/plataforma/incidentes/crear`<br>`/plataforma/solicitudes/crear` |
| **APIs y componentes** | `/api/servicios/sla/matriz` |
| **Perfiles** | Administrador (configura); quien registra el ticket |
| **Flujo de negocio ITIL v4** | Priorización objetiva de incidentes y solicitudes. |
| **Flujo en el software** | Formulario de ticket → impacto y urgencia → fn_calcular_prioridad_itil usa la matriz institucional (db/04_funciones.sql). |
| **Criterios de aceptación** | **Escenario 1: Cálculo automático**<br>Dado que ingreso al sistema como *Técnico de soporte* registrando un incidente.<br>Cuando elijo impacto alto y urgencia alta.<br>Entonces el ticket nace con prioridad P1 Crítica.<br><br>**Escenario 2: Matriz institucional configurable**<br>Dado que ingreso al sistema como *Administrador institucional* en la pestaña Matriz.<br>Cuando cambio la celda Impacto medio × Urgencia alta.<br>Entonces los tickets nuevos con esa combinación toman la prioridad configurada; el usuario no puede elegir la prioridad a mano. |
| **Trazabilidad** | RF-15 · RN-21 |

#### HU-22: Bandeja Jurisdiccional de Aprobaciones de Área

> Deriva de **RF-16: Flujo de Aprobacion de Requerimientos Criticos**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/solicitudes/aprobaciones`<br>`/plataforma/solicitudes/[id]` |
| **APIs y componentes** | `/api/aprobaciones`<br>`/api/solicitudes/historial` |
| **Perfiles** | Administrador, Gestor de Área |
| **Flujo de negocio ITIL v4** | Aprobación de negocio en solicitudes de servicio. |
| **Flujo en el software** | Mesa de Servicio → Solicitudes → Centro de aprobaciones → Pendientes → Aprobar / Rechazar → Historial. |
| **Criterios de aceptación** | **Escenario 1: Aprobación**<br>Dado que ingreso al sistema como *Gestor de Área* en Centro de aprobaciones de solicitudes.<br>Cuando apruebo una solicitud pendiente de mi área.<br>Entonces la solicitud pasa a Asignado (lista para TI), la decisión queda en ticket_aprobacion y en la bitácora.<br><br>**Escenario 2: Rechazo fundamentado**<br>Dado que ingreso al sistema como *Gestor de Área* ante una solicitud no pertinente.<br>Cuando la rechazo con un motivo de al menos 5 caracteres.<br>Entonces la solicitud pasa a Cancelado con el motivo visible para el solicitante. |
| **Trazabilidad** | RF-16 · RN-12, RN-22, RN-33 |

#### HU-23: Blindaje de Segregación de Funciones en Aprobaciones

> Deriva de **RF-16: Flujo de Aprobacion de Requerimientos Criticos**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/solicitudes/aprobaciones` |
| **APIs y componentes** | `/api/tickets/[id]` |
| **Perfiles** | Gestor de Área, Auditor |
| **Flujo de negocio ITIL v4** | Segregación de funciones (SoD). |
| **Flujo en el software** | Centro de aprobaciones → decisión → validación SoD en el servidor. |
| **Criterios de aceptación** | **Escenario 1: Bloqueo de autoaprobación**<br>Dado que ingreso al sistema como *Gestor de Área* con una solicitud propia pendiente.<br>Cuando intento aprobarla.<br>Entonces el sistema rechaza la decisión por segregación de funciones.<br><br>**Escenario 2: Aprobación fuera de mi área**<br>Dado que ingreso al sistema como *Gestor de Área* ante una solicitud de otro departamento.<br>Cuando intento aprobarla.<br>Entonces el sistema la rechaza porque no pertenece a mi área. |
| **Trazabilidad** | RF-16 · RN-04 |

#### HU-24: Autoasignación de Incidentes en Mesa

> Deriva de **RF-17: Asignacion y Autoasignacion de Casos**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/bandeja`<br>`/plataforma/incidentes/[id]` |
| **APIs y componentes** | `/api/tickets/[id]` |
| **Perfiles** | Técnico |
| **Flujo de negocio ITIL v4** | Gestión de incidentes: asignación ágil. |
| **Flujo en el software** | Bandeja → Por asignar → Tomar → Asignado. |
| **Criterios de aceptación** | **Escenario 1: Toma de un ticket**<br>Dado que ingreso al sistema como *Técnico de soporte* viendo un ticket por asignar de mi grupo.<br>Cuando pulso Tomar.<br>Entonces quedo como responsable, el ticket pasa a Asignado y la bitácora lo registra.<br><br>**Escenario 2: Toma simultánea**<br>Dado que ingreso al sistema como *Técnico de soporte* intentando tomar un ticket.<br>Cuando otro técnico lo tomó un instante antes.<br>Entonces la operación atómica solo la gana uno y a mí se me informa que ya fue asignado. |
| **Trazabilidad** | RF-17 · RN-16 |

#### HU-25: Pausa del SLA por Espera

> Deriva de **RF-18: Suspension Operativa del Tiempo de SLA**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | — |
| **Perfiles** | Técnico, Supervisor |
| **Flujo de negocio ITIL v4** | Gestión de incidentes y solicitudes: espera justificada. |
| **Flujo en el software** | En proceso → En espera (motivo) → En proceso. |
| **Criterios de aceptación** | **Escenario 1: Pausa con motivo**<br>Dado que ingreso al sistema como *Técnico de soporte* en un ticket En proceso.<br>Cuando lo paso a En espera eligiendo el motivo.<br>Entonces el reloj del SLA se detiene y la bitácora registra la pausa.<br><br>**Escenario 2: Reanudación**<br>Dado que ingreso al sistema como *Técnico de soporte* en un ticket En espera.<br>Cuando lo vuelvo a En proceso.<br>Entonces el tiempo pausado se suma al límite del SLA; sin motivo de espera el sistema no acepta la pausa. |
| **Trazabilidad** | RF-18 · RN-23 |

#### HU-26: Bitácora Técnica de Comentarios Operativos

> Deriva de **RF-19: Comunicacion Publica y Notas Tecnicas Privadas**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]` |
| **APIs y componentes** | `/api/tickets/[id]/comentarios` |
| **Perfiles** | Técnico, Supervisor, Solicitante (públicos) |
| **Flujo de negocio ITIL v4** | Comunicación del incidente con el usuario y el equipo. |
| **Flujo en el software** | Detalle del ticket → Bitácora → texto → ¿interna? → Publicar. |
| **Criterios de aceptación** | **Escenario 1: Nota interna**<br>Dado que ingreso al sistema como *Técnico de soporte* en la bitácora de un ticket.<br>Cuando publico una nota marcada como interna.<br>Entonces la ven técnicos y supervisores; el solicitante no la ve.<br><br>**Escenario 2: Comentario público**<br>Dado que ingreso al sistema como *Técnico de soporte* en la bitácora de un ticket.<br>Cuando publico una respuesta pública.<br>Entonces aparece en la línea de tiempo que ve el solicitante en Mis incidentes o Mis solicitudes. |
| **Trazabilidad** | RF-19 · RN-24 |

#### HU-27: Resolución Documentada del Ticket

> Deriva de **RF-20: Documentacion Obligatoria de Solucion**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | — |
| **Perfiles** | Técnico, Supervisor |
| **Flujo de negocio ITIL v4** | Resolución y recuperación. |
| **Flujo en el software** | En proceso → Resolver (solución + categoría) → Resuelto. |
| **Criterios de aceptación** | **Escenario 1: Resolución completa**<br>Dado que ingreso al sistema como *Técnico de soporte* en un ticket en atención.<br>Cuando lo marco Resuelto con la solución y la categoría de resolución.<br>Entonces pasa a Resuelto, se calcula si cumplió el SLA y la bitácora lo registra.<br><br>**Escenario 2: Resolución sin sustento**<br>Dado que ingreso al sistema como *Técnico de soporte* en un ticket en atención.<br>Cuando intento resolverlo sin escribir la solución o sin categoría.<br>Entonces el sistema lo rechaza. |
| **Trazabilidad** | RF-20 · RN-25 |

#### HU-28: Calificación de Satisfacción del Servicio

> Deriva de **RF-21: Evaluacion de Satisfaccion del Servicio**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | — |
| **Perfiles** | Solicitante |
| **Flujo de negocio ITIL v4** | Medición de la satisfacción. |
| **Flujo en el software** | Resuelto → Encuesta (1 a 5 estrellas + comentario) → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Calificación del titular**<br>Dado que ingreso al sistema como *Solicitante institucional* titular de un ticket resuelto.<br>Cuando lo califico con estrellas y un comentario.<br>Entonces la calificación se guarda una sola vez y alimenta los indicadores de satisfacción.<br><br>**Escenario 2: Calificación de un tercero**<br>Dado que ingreso al sistema como *Usuario que no es el solicitante* del ticket.<br>Cuando abro el ticket resuelto.<br>Entonces no veo la encuesta y el servidor rechaza una calificación. |
| **Trazabilidad** | RF-21 · RN-26 |

#### HU-29: Cierre Formal y Tácito del Ticket

> Deriva de **RF-22: Cierre Formal y Tacito de Tickets**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | — |
| **Perfiles** | Solicitante; Administrador (configura el plazo) |
| **Flujo de negocio ITIL v4** | Cierre del incidente o de la solicitud. |
| **Flujo en el software** | Resuelto → Calificar atención → Confirmar cierre del ticket | plazo vencido → Cerrado (tácito). |
| **Criterios de aceptación** | **Escenario 1: Cierre confirmado**<br>Dado que ingreso al sistema como *Solicitante institucional* titular de un ticket Resuelto.<br>Cuando, después de calificar la atención, pulso «Confirmar cierre del ticket».<br>Entonces el ticket pasa a Cerrado con fecha de cierre.<br><br>**Escenario 2: Cierre tácito**<br>Dado que ingreso al sistema como *Solicitante institucional* que no confirmó ni reabrió un ticket Resuelto.<br>Cuando pasa el plazo configurado (48 h por defecto).<br>Entonces el sistema cierra el ticket y anota en la bitácora que fue por aceptación tácita. |
| **Trazabilidad** | RF-22 · RN-27 |

#### HU-30: Consola Técnica de Incidentes con Indicadores SLA

> Deriva de **RF-23: Alerta Preventiva por Riesgo de SLA**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/bandeja`<br>`/plataforma/solicitudes/bandeja`<br>`/plataforma/incidentes/[id]` |
| **APIs y componentes** | `/api/tickets` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Área, Auditor |
| **Flujo de negocio ITIL v4** | Gestión de incidentes: seguimiento del cumplimiento del SLA. |
| **Flujo en el software** | Bandeja de incidentes → pestaña → ticket → detalle. |
| **Criterios de aceptación** | **Escenario 1: Semáforo de vencimiento**<br>Dado que ingreso al sistema como *Técnico de soporte* en la Bandeja de incidentes.<br>Cuando a un ticket le queda menos del 25 % de su tiempo.<br>Entonces se marca como por vencer; si superó su límite (más el tiempo en pausa), como vencido.<br><br>**Escenario 2: Pestaña En atención**<br>Dado que ingreso al sistema como *Técnico de soporte* en la Bandeja de incidentes.<br>Cuando abro la pestaña En atención.<br>Entonces veo los tickets abiertos, asignados, en proceso o en espera de mi área técnica, de cualquier técnico. |
| **Trazabilidad** | RF-23 · RN-10, RN-29 |

#### HU-31: Escalamiento Funcional y Jerárquico por Riesgo de SLA

> Deriva de **RF-23: Alerta Preventiva por Riesgo de SLA**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/servicios/sla`<br>`/plataforma/tickets/gestion/asignar` |
| **APIs y componentes** | `/api/servicios/sla/escalamientos`<br>`/api/servicios/sla/incumplimientos` |
| **Perfiles** | Administrador, Técnico (mi cola), Supervisor, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Escalamiento funcional y jerárquico. |
| **Flujo en el software** | Mesa de Servicio → Monitor de SLA → En riesgo / Incumplimientos → ticket → reasignar grupo o técnico. |
| **Criterios de aceptación** | **Escenario 1: Panel de riesgo e incumplimientos**<br>Dado que ingreso al sistema como *Supervisor de operaciones* en el Monitor de SLA.<br>Cuando abro las pestañas En riesgo e Incumplimientos.<br>Entonces veo los tickets por vencer y vencidos, por servicio y por técnico.<br><br>**Escenario 2: Escalamiento funcional**<br>Dado que ingreso al sistema como *Supervisor de operaciones* en el detalle de un ticket.<br>Cuando lo cambio a otro grupo resolutor (por ejemplo, de N1 a Redes).<br>Entonces el ticket pasa a la cola de ese grupo y la bitácora registra el cambio. |
| **Trazabilidad** | RF-23 · RN-29 |

#### HU-32: Tablero de Indicadores Operativos y de Cumplimiento SLA

> Deriva de **RF-24: Reportes Gerenciales por Proceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/reportes/operativos` |
| **APIs y componentes** | `/api/reportes/indicadores`<br>`/api/reportes/area`<br>`/api/reportes/supervision` |
| **Perfiles** | Administrador, Supervisor, Gestor de Área, Auditor |
| **Flujo de negocio ITIL v4** | Mejora continua: medición del servicio. |
| **Flujo en el software** | Reportes → Indicadores operativos y SLA → Área / Operativo / Supervisión → Exportar CSV. |
| **Criterios de aceptación** | **Escenario 1: Indicadores por alcance**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en Indicadores operativos y SLA.<br>Cuando abro la pestaña Supervisión.<br>Entonces veo el cumplimiento del SLA y el volumen de mis grupos; el Gestor de Área ve los de su área.<br><br>**Escenario 2: Exportación**<br>Dado que ingreso al sistema como *Administrador institucional* en Indicadores operativos y SLA.<br>Cuando pulso Exportar CSV.<br>Entonces descargo los indicadores en un archivo CSV. |
| **Trazabilidad** | RF-24 · RN-31, RN-51 |

#### HU-33: Reportes de Cambios y Problemas

> Deriva de **RF-24: Reportes Gerenciales por Proceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/reportes/cambios` |
| **APIs y componentes** | `/api/reportes/cambios`<br>`/api/problemas/gestion/reportes` |
| **Perfiles** | Administrador, Gestor de Cambios, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Mejora continua de cambios y problemas. |
| **Flujo en el software** | Reportes → Reportes de cambios y problemas → Cambios / Problemas. |
| **Criterios de aceptación** | **Escenario 1: Reporte de cambios**<br>Dado que ingreso al sistema como *Gestor de Cambios* en Reportes de cambios y problemas.<br>Cuando abro la pestaña Cambios.<br>Entonces veo la tasa de éxito, las emergencias, el tiempo de ciclo, los incidentes inducidos y el cumplimiento de la ventana.<br><br>**Escenario 2: Reporte de problemas**<br>Dado que ingreso al sistema como *Gestor de Problemas* en la pestaña Problemas.<br>Cuando consulto el reporte.<br>Entonces veo el volumen por estado y prioridad, el tiempo medio de cierre, los errores conocidos y la recurrencia por servicio. |
| **Trazabilidad** | RF-24 · RN-31 |

#### HU-34: Reportes de Activos

> Deriva de **RF-24: Reportes Gerenciales por Proceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Media |
| **Páginas** | `/plataforma/reportes/activos` |
| **APIs y componentes** | `/api/activos/reportes` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | ITAM: reportes. |
| **Flujo en el software** | Reportes → Reportes de activos. |
| **Criterios de aceptación** | **Escenario 1: Reporte de inventario**<br>Dado que ingreso al sistema como *Gestor de Activos* en Reportes de activos.<br>Cuando abro el reporte.<br>Entonces veo la distribución por estado y tipo, la antigüedad, los costos y las garantías.<br><br>**Escenario 2: Exactitud de la CMDB**<br>Dado que ingreso al sistema como *Gestor de Activos* en Reportes de activos.<br>Cuando reviso la sección de la CMDB.<br>Entonces veo el indicador de exactitud de la CMDB: CI totales, CI incompletos, CI sin relaciones y porcentaje de cumplimiento. |
| **Trazabilidad** | RF-24 · RN-31 |

#### HU-35: Productividad Individual de Técnicos

> Deriva de **RF-24: Reportes Gerenciales por Proceso**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Media |
| **Páginas** | `/plataforma/reportes/productividad` |
| **APIs y componentes** | `/api/reportes/productividad` |
| **Perfiles** | Administrador, Supervisor |
| **Flujo de negocio ITIL v4** | Gestión del desempeño del equipo. |
| **Flujo en el software** | Reportes → Productividad individual. |
| **Criterios de aceptación** | **Escenario 1: Productividad por técnico**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en Productividad individual.<br>Cuando abro el reporte.<br>Entonces veo por técnico los resueltos, los tiempos, el cumplimiento del SLA y la satisfacción.<br><br>**Escenario 2: Alcance del supervisor**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en el reporte.<br>Cuando busco técnicos de otros grupos.<br>Entonces solo veo los de los grupos que supervisa. |
| **Trazabilidad** | RF-24 · RN-31 |

#### HU-36: Reapertura Acotada del Ticket

> Deriva de **RF-25: Reclamacion y Reapertura Justificada de Tickets**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/[id]`<br>`/plataforma/solicitudes/[id]`<br>`/plataforma/incidentes/mios`<br>`/plataforma/solicitudes/mios` |
| **APIs y componentes** | — |
| **Perfiles** | Solicitante |
| **Flujo de negocio ITIL v4** | Reapertura controlada. |
| **Flujo en el software** | Resuelto → Reabrir (motivo ≥ 8) → En proceso. |
| **Criterios de aceptación** | **Escenario 1: Reapertura dentro del plazo**<br>Dado que ingreso al sistema como *Solicitante institucional* titular de un ticket Resuelto hace menos de 48 horas.<br>Cuando lo reabro con un motivo de al menos 8 caracteres.<br>Entonces vuelve a En proceso, suma una reapertura y la bitácora registra el motivo.<br><br>**Escenario 2: Reapertura fuera del plazo**<br>Dado que ingreso al sistema como *Solicitante institucional* con un ticket Cerrado o resuelto hace más de 48 horas.<br>Cuando intento reabrirlo.<br>Entonces el sistema lo rechaza y me indica registrar un ticket nuevo. |
| **Trazabilidad** | RF-25 · RN-34 |

#### HU-37: Protocolo de Gestión de Incidentes Mayores

> Deriva de **RF-26: Incidentes Mayores y Sala de Crisis**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Crítica |
| **Páginas** | `/plataforma/incidentes/mayores`<br>`/plataforma/incidentes/[id]` |
| **APIs y componentes** | `/api/tickets/incidentes-mayores` |
| **Perfiles** | Administrador, Técnico (comunicados), Supervisor |
| **Flujo de negocio ITIL v4** | Gestión de incidentes mayores. |
| **Flujo en el software** | Incidentes mayores → Declarar → severidad, origen, problema vinculado → sala de crisis → comunicados → Mitigado → Cerrado. |
| **Criterios de aceptación** | **Escenario 1: Declaración de incidente mayor**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en el detalle de un incidente en atención.<br>Cuando pulso Declarar incidente mayor con severidad P1 o P2.<br>Entonces se crea el expediente IM-AAAA-NNNN en estado Abierto, el incidente de origen queda marcado y su bitácora lo registra.<br><br>**Escenario 2: Comunicados y estados**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en la sala de crisis.<br>Cuando publico un comunicado y paso el incidente a Mitigado.<br>Entonces el comunicado queda con fecha y autor; desde Mitigado puedo cerrarlo o volver a Abierto, y uno Cerrado ya no se modifica. |
| **Trazabilidad** | RF-26 · RN-03 |

#### HU-38: Registro de Tickets a Nombre de Otra Persona

> Deriva de **RF-27: Registro de Tickets a Nombre de Otra Persona**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/incidentes/crear`<br>`/plataforma/solicitudes/crear` |
| **APIs y componentes** | `/api/tickets` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Cambios; Solicitante (niveles 1 a 4) |
| **Flujo de negocio ITIL v4** | Service Desk: registro asistido sin perder la identidad del solicitante. |
| **Flujo en el software** | Registrar incidente o solicitud → «En nombre de otro» → solicitante → datos → Enviar. |
| **Criterios de aceptación** | **Escenario 1: Registro por personal de soporte**<br>Dado que ingreso al sistema como *Técnico de soporte* en Registrar incidente.<br>Cuando elijo al solicitante real y completo el formulario.<br>Entonces el ticket queda a nombre de ese colaborador y yo figuro como quien lo registró.<br><br>**Escenario 2: Restricción por nivel de prioridad**<br>Dado que ingreso al sistema como *Solicitante con nivel Estándar (5)* en el formulario.<br>Cuando busco la opción de registrar a nombre de otro.<br>Entonces la opción no se muestra y el servidor rechaza el dato si se envía; los niveles VIP a Operativa (1 a 4) sí la tienen. |
| **Trazabilidad** | RF-27 · RN-01, RN-32 |

#### HU-39: Plantillas de Servicio y Activo Afectado en el Formulario

> Deriva de **RF-28: Plantillas de Servicio y Activo Afectado**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/incidentes/crear`<br>`/plataforma/solicitudes/crear`<br>`/plataforma/servicios/configuracion/[id]/formulario` |
| **APIs y componentes** | `/api/tickets/activos` |
| **Perfiles** | Solicitante, Técnico; Administrador (edita la plantilla) |
| **Flujo de negocio ITIL v4** | Registro de calidad: datos completos desde el primer contacto. |
| **Flujo en el software** | Formulario → servicio → plantilla aplicada → activo afectado → Enviar. |
| **Criterios de aceptación** | **Escenario 1: Formulario completado por la plantilla**<br>Dado que ingreso al sistema como *Solicitante institucional* en Registrar incidente.<br>Cuando elijo un servicio con plantilla.<br>Entonces el formulario se llena con la descripción guía, el impacto, la urgencia y el CI por defecto, que puedo corregir.<br><br>**Escenario 2: Indicación del activo afectado**<br>Dado que ingreso al sistema como *Solicitante institucional* en el formulario.<br>Cuando abro la lista de activos afectados.<br>Entonces veo solo mis equipos asignados y los compartidos (como impresoras) de los tipos que admite el servicio. |
| **Trazabilidad** | RF-28 · RN-09 |

#### HU-40: Centro de Aprobaciones de Cambios

> Deriva de **RF-29: Centros de Aprobaciones**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/cambios/aprobaciones` |
| **APIs y componentes** | `/api/cambios/aprobaciones`<br>`/api/cambios/area/aprobaciones` |
| **Perfiles** | Administrador, Gestor de Área, Aprobador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Autorización del cambio. |
| **Flujo en el software** | Cambios → Centro de aprobaciones → Pendientes → decisión → Historial. |
| **Criterios de aceptación** | **Escenario 1: Decisión con comentario**<br>Dado que ingreso al sistema como *Aprobador* en el Centro de aprobaciones de cambios.<br>Cuando apruebo con condiciones escribiendo el comentario obligatorio.<br>Entonces la RFC pasa a Aprobado y la decisión queda en el historial.<br><br>**Escenario 2: Aprobación de negocio**<br>Dado que ingreso al sistema como *Gestor de Área* cuya área se ve afectada por un cambio.<br>Cuando rechazo la RFC.<br>Entonces la RFC pasa a Cancelado; quien la solicitó o es responsable no puede aprobarla. |
| **Trazabilidad** | RF-29 · RN-04, RN-36 |

---

### Dominio 6: Gestión de Cambios

#### HU-41: Registro de Solicitud de Cambio (RFC)

> Deriva de **RF-30: Registro y Formulacion de Solicitudes RFC**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/cambios/nuevo`<br>`/plataforma/cambios/mis-cambios`<br>`/plataforma/cambios/gestion`<br>`/plataforma/cambios/gestion/[id]` |
| **APIs y componentes** | `/api/cambios` |
| **Perfiles** | Administrador, Técnico, Gestor de Área, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Habilitación del cambio: registro de la RFC. |
| **Flujo en el software** | Cambios → Solicitar cambio → tipo → datos, CI, ventana, planes → Enviar. |
| **Criterios de aceptación** | **Escenario 1: Registro de cambio normal**<br>Dado que ingreso al sistema como *Gestor de Cambios* en Solicitar cambio.<br>Cuando completo justificación, planes, criterios de éxito, ventana y el CI afectado.<br>Entonces la RFC queda como RFC-AAAA-NNNN en Evaluación CAB.<br><br>**Escenario 2: Validaciones de la ventana y el CI**<br>Dado que ingreso al sistema como *Gestor de Cambios* registrando una RFC.<br>Cuando la ventana empieza en el pasado, supera la duración máxima, el CI no está activo en la CMDB o se cruza con otro cambio activo sobre el mismo CI.<br>Entonces el sistema rechaza el registro (el cruce con código 409). |
| **Trazabilidad** | RF-30 · RN-37, RN-38, RN-39 |

#### HU-42: Evaluación de Impacto por Comité de Cambios (CAB)

> Deriva de **RF-31: Mesa de Evaluacion y Votacion Colegiada CAB**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/cambios/cab`<br>`/plataforma/cambios/gestion/[id]` |
| **APIs y componentes** | `/api/cambios/cab/agenda` |
| **Perfiles** | Administrador, Aprobador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Autoridad de cambio colegiada (CAB). |
| **Flujo en el software** | Cambios → CAB y ECAB → Agenda → RFC → Votar → Dictamen. |
| **Criterios de aceptación** | **Escenario 1: Votación con quórum**<br>Dado que ingreso al sistema como *Miembro del CAB* en la agenda del CAB.<br>Cuando registro mi voto y se alcanza el quórum (mitad más uno de los miembros activos).<br>Entonces la mayoría aprobatoria pasa la RFC a Aprobado y la mayoría de rechazo a Cancelado.<br><br>**Escenario 2: Segregación en la votación**<br>Dado que ingreso al sistema como *Miembro del CAB* que es solicitante o responsable de la RFC.<br>Cuando intento votar.<br>Entonces el sistema lo impide; además cada miembro vota una sola vez. |
| **Trazabilidad** | RF-31 · RN-35, RN-36 |

#### HU-43: Calendario de Cambios con Detección de Cruces

> Deriva de **RF-32: Calendario de Cambios y Deteccion de Cruces**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/cambios/gestion/calendario` |
| **APIs y componentes** | `/api/cambios/gestion/programacion` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Área, Aprobador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Programación de cambios. |
| **Flujo en el software** | Cambios → Calendario de cambios → Calendario / Programación. |
| **Criterios de aceptación** | **Escenario 1: Programación**<br>Dado que ingreso al sistema como *Gestor de Cambios* en la pestaña Programación.<br>Cuando programo un cambio aprobado con su ventana y responsable.<br>Entonces pasa a En planificación y aparece en el calendario.<br><br>**Escenario 2: Aviso de cruce**<br>Dado que ingreso al sistema como *Gestor de Cambios* programando un cambio.<br>Cuando su ventana se solapa con otro cambio sobre el mismo CI o de alto impacto.<br>Entonces el calendario marca el cruce para que lo resuelva antes de programar. |
| **Trazabilidad** | RF-32 · RN-39 |

#### HU-44: Ejecución y Revisión Post-Implementación (PIR)

> Deriva de **RF-33: Historial Consolidado y Evaluacion Post-Implementacion (PIR)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/cambios/gestion`<br>`/plataforma/cambios/gestion/pir`<br>`/plataforma/cambios/equipo`<br>`/plataforma/cambios/equipos` |
| **APIs y componentes** | `/api/cambios/gestion/ejecucion`<br>`/api/cambios/gestion/pir` |
| **Perfiles** | Administrador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Revisión post-implementación. |
| **Flujo en el software** | Todos los cambios → Ejecución → resultado → Revisión post-implementación. |
| **Criterios de aceptación** | **Escenario 1: Resultado de la ejecución**<br>Dado que ingreso al sistema como *Gestor de Cambios* con un cambio En ejecución.<br>Cuando registro el resultado Exitoso, Fallido o Rollback.<br>Entonces el cambio pasa a Exitoso o Fallido y la auditoría registra el resultado; si necesito más tiempo, extiendo la ventana con motivo.<br><br>**Escenario 2: Registro de la PIR**<br>Dado que ingreso al sistema como *Gestor de Cambios* en Revisión post-implementación.<br>Cuando registro la revisión (mínimo 10 caracteres) y los incidentes inducidos.<br>Entonces la PIR queda cerrada; las que superan 5 días se muestran vencidas. |
| **Trazabilidad** | RF-33 · RN-37 |

#### HU-45: Solicitud de Cambio desde una Solicitud de Servicio

> Deriva de **RF-34: Origen de la RFC: Incidente, Problema o Solicitud**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/solicitudes/[id]`<br>`/plataforma/cambios/nuevo` |
| **APIs y componentes** | `/api/cambios` |
| **Perfiles** | Administrador, Técnico, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Relación entre solicitudes de servicio y habilitación del cambio. |
| **Flujo en el software** | Detalle de la solicitud → Solicitar cambio → formulario RFC con origen → Enviar. |
| **Criterios de aceptación** | **Escenario 1: Cambio con solicitud de origen**<br>Dado que ingreso al sistema como *Técnico de soporte* en el detalle de una solicitud en atención y ya aprobada.<br>Cuando pulso Solicitar cambio y registro la RFC.<br>Entonces la RFC guarda la solicitud de origen, la bitácora de la solicitud lo anota y ambos detalles muestran el vínculo.<br><br>**Escenario 2: Solicitud no apta**<br>Dado que ingreso al sistema como *Técnico de soporte* con una solicitud pendiente de aprobación o rechazada.<br>Cuando intento registrar un cambio desde ella.<br>Entonces el sistema lo impide. |
| **Trazabilidad** | RF-34 · RN-33 |

#### HU-46: Cambio Estándar desde Modelo Preautorizado

> Deriva de **RF-35: Modelos de Cambio Estandar**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/cambios/modelos`<br>`/plataforma/cambios/nuevo` |
| **APIs y componentes** | `/api/cambios/gestion/modelos` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Área, Aprobador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Cambios estándar preautorizados. |
| **Flujo en el software** | Cambios → Modelos de cambio estándar → Crear / Aprobar / Plantillas → Solicitar cambio (Estándar). |
| **Criterios de aceptación** | **Escenario 1: Cambio estándar**<br>Dado que ingreso al sistema como *Técnico de soporte* en Solicitar cambio.<br>Cuando elijo el tipo Estándar, un modelo aprobado y confirmo toda su elegibilidad.<br>Entonces la RFC nace directamente en Aprobado con los datos del modelo.<br><br>**Escenario 2: Gestión de modelos**<br>Dado que ingreso al sistema como *Gestor de Cambios* en Modelos de cambio estándar.<br>Cuando creo un modelo con criterios de éxito, duración y CI por defecto.<br>Entonces el modelo queda disponible tras su aprobación. |
| **Trazabilidad** | RF-35 · RN-35 |

#### HU-47: Cambio de Emergencia Evaluado por el ECAB

> Deriva de **RF-36: Cambios de Emergencia y ECAB**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/cambios/nuevo`<br>`/plataforma/cambios/cab` |
| **APIs y componentes** | `/api/cambios/cab/emergencia`<br>`/api/cambios/aprobadores-emergencia` |
| **Perfiles** | Administrador, Aprobador, Gestor de Cambios |
| **Flujo de negocio ITIL v4** | Cambios de emergencia (ECAB). |
| **Flujo en el software** | Incidente → RFC de emergencia → ECAB → dictamen → ejecución → regularización. |
| **Criterios de aceptación** | **Escenario 1: Registro de emergencia**<br>Dado que ingreso al sistema como *Gestor de Cambios* en Solicitar cambio.<br>Cuando elijo Emergencia sin indicar el incidente de origen.<br>Entonces el sistema exige el incidente, quién autorizó y por qué medio.<br><br>**Escenario 2: Dictamen del ECAB**<br>Dado que ingreso al sistema como *Aprobador* en la pestaña Emergencia del CAB.<br>Cuando emito el dictamen con condiciones y plazo.<br>Entonces la RFC pasa a Aprobado o Cancelado y la documentación se regulariza después. |
| **Trazabilidad** | RF-36 · RN-35 |

---

### Dominio 7: Gestión de Activos y Configuración

#### HU-48: Inventario de Activos con Ciclo de Vida

> Deriva de **RF-37: Inventario y Ciclo de Vida de Activos (HAM)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/inventario`<br>`/plataforma/activos/configuracion` |
| **APIs y componentes** | `/api/activos`<br>`/api/activos/[id]/historial`<br>`/api/activos/modelos`<br>`/api/activos/tipos` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Área (su área), Auditor, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión de activos de TI (ITAM). |
| **Flujo en el software** | Activos y CMDB → Inventario de activos → Nuevo / Editar / Cambiar estado → historial. |
| **Criterios de aceptación** | **Escenario 1: Alta de activo**<br>Dado que ingreso al sistema como *Gestor de Activos* en Inventario de activos.<br>Cuando registro un activo con su modelo y ubicación.<br>Entonces el activo queda en el inventario y su historial registra el alta.<br><br>**Escenario 2: Transición no permitida**<br>Dado que ingreso al sistema como *Gestor de Activos* cambiando el estado de un activo.<br>Cuando elijo un estado que la matriz de transiciones no permite.<br>Entonces el sistema lo rechaza; las transiciones permitidas exigen motivo y quedan en el historial. |
| **Trazabilidad** | RF-37 · RN-42 |

#### HU-49: Inventario Maestro de Elementos de Configuración en CMDB

> Deriva de **RF-38: Topologia de Servicios y Mapa de Elementos de Configuracion (CMDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/cmdb/cis`<br>`/plataforma/cmdb/topologia`<br>`/plataforma/cmdb/analisis`<br>`/plataforma/cmdb/configuracion` |
| **APIs y componentes** | `/api/activos/cmdb`<br>`/api/activos/cmdb/relaciones`<br>`/api/activos/cmdb/analisis` |
| **Perfiles** | Administrador, Técnico, Auditor, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión de la configuración del servicio (SACM). |
| **Flujo en el software** | Activos y CMDB → CIs / Topología y relaciones / Análisis de impacto / Configuración (clases, relaciones). |
| **Criterios de aceptación** | **Escenario 1: Relación entre CI**<br>Dado que ingreso al sistema como *Gestor de configuración* en la ficha de un servidor.<br>Cuando creo una relación de dependencia con un servicio.<br>Entonces la relación se guarda y la topología la dibuja.<br><br>**Escenario 2: Análisis de impacto**<br>Dado que ingreso al sistema como *Gestor de configuración* en Análisis de impacto.<br>Cuando elijo un CI.<br>Entonces el sistema muestra los CI y servicios que dependen de él, su historial y sus líneas base. |
| **Trazabilidad** | RF-38 · RN-38, RN-40 |

#### HU-50: Licencias de Software y Cumplimiento SAM

> Deriva de **RF-39: Control de Licencias de Software (SAM)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/licencias` |
| **APIs y componentes** | `/api/activos/licencias`<br>`/api/activos/licencias/asignaciones`<br>`/api/activos/licencias/catalogo-software` |
| **Perfiles** | Administrador, Técnico, Supervisor, Auditor, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión de activos de software (SAM). |
| **Flujo en el software** | Activos → Licencias de software → Catálogo de software / Licencias / Consulta. |
| **Criterios de aceptación** | **Escenario 1: Asignación de licencia**<br>Dado que ingreso al sistema como *Gestor de Activos* en Licencias de software.<br>Cuando asigno una licencia a un usuario o equipo.<br>Entonces el uso de la licencia se recalcula.<br><br>**Escenario 2: Semáforo de cumplimiento**<br>Dado que ingreso al sistema como *Auditor de sistemas* en la pestaña Consulta.<br>Cuando reviso las licencias.<br>Entonces cada una muestra Superávit (< 80 %), Límite (80–99 %) o Déficit (≥ 100 %). |
| **Trazabilidad** | RF-39 · RN-41, RN-43 |

#### HU-51: Baja de Activos con Aprobación por Monto

> Deriva de **RF-40: Bajas de Activos y Renovaciones por Monto**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/bajas`<br>`/plataforma/activos/aprobaciones` |
| **APIs y componentes** | `/api/activos/bajas`<br>`/api/activos/bajas/aprobaciones` |
| **Perfiles** | Administrador, Gestor de Área, Auditor (consulta), Aprobador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | ITAM: disposición de activos. |
| **Flujo en el software** | Activos → Bajas → Solicitar → Centro de aprobaciones → Aprobar / Rechazar → Disposición. |
| **Criterios de aceptación** | **Escenario 1: Baja de bajo valor**<br>Dado que ingreso al sistema como *Gestor de Área* en el Centro de aprobaciones de activos.<br>Cuando apruebo la baja de un activo de valor menor a 2 000 que no solicité.<br>Entonces el activo pasa a Baja, pierde su custodio y sus actas pendientes se anulan.<br><br>**Escenario 2: Baja de alto valor**<br>Dado que ingreso al sistema como *Gestor de Activos* solicitando la baja de un activo de 2 000 o más.<br>Cuando envío la solicitud.<br>Entonces la decide el Aprobador; nunca la decide quien la solicitó. |
| **Trazabilidad** | RF-40 · RN-42, RN-44 |

#### HU-52: Renovación de Licencias Aprobada por Monto

> Deriva de **RF-40: Bajas de Activos y Renovaciones por Monto**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Media |
| **Páginas** | `/plataforma/activos/aprobaciones` |
| **APIs y componentes** | `/api/activos/aprobaciones` |
| **Perfiles** | Administrador, Aprobador |
| **Flujo de negocio ITIL v4** | SAM: control del gasto. |
| **Flujo en el software** | Activos → Centro de aprobaciones → Renovaciones → Aprobar / Rechazar. |
| **Criterios de aceptación** | **Escenario 1: Aprobación de renovación**<br>Dado que ingreso al sistema como *Aprobador* en la pestaña Renovaciones del Centro de aprobaciones de activos.<br>Cuando apruebo una renovación.<br>Entonces la vigencia de la licencia se extiende un año.<br><br>**Escenario 2: Rechazo**<br>Dado que ingreso al sistema como *Aprobador* ante una licencia que ya no se usa.<br>Cuando rechazo la renovación.<br>Entonces la licencia vence en su fecha y la decisión queda en el historial. |
| **Trazabilidad** | RF-40 · RN-44 |

#### HU-53: Contratos de Proveedores y Renovaciones

> Deriva de **RF-41: Contratos de Proveedores y Renovaciones**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/activos/contratos` |
| **APIs y componentes** | `/api/activos/contratos`<br>`/api/activos/contratos-area`<br>`/api/activos/renovaciones`<br>`/api/proveedores` |
| **Perfiles** | Administrador, Gestor de Área (su área), Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión de proveedores. |
| **Flujo en el software** | Activos → Contratos y proveedores → Contratos / Proveedores / Renovaciones / Mi área. |
| **Criterios de aceptación** | **Escenario 1: Registro de contrato**<br>Dado que ingreso al sistema como *Gestor de Activos* en Contratos y proveedores.<br>Cuando registro un contrato con su proveedor y vigencia.<br>Entonces el contrato queda vigente y visible para el área usuaria.<br><br>**Escenario 2: Renovación**<br>Dado que ingreso al sistema como *Gestor de Activos* ante un contrato por vencer.<br>Cuando registro la solicitud de renovación.<br>Entonces queda pendiente de resolución en la pestaña Renovaciones. |
| **Trazabilidad** | RF-41 · RN-55 |

#### HU-54: Importación Masiva de Activos

> Deriva de **RF-42: Importacion Masiva de Activos**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/activos/inventario` |
| **APIs y componentes** | `/api/activos/importacion` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | ITAM: carga controlada de inventario. |
| **Flujo en el software** | Inventario de activos → Importar → archivo → Validar → Aplicar / Revertir. |
| **Criterios de aceptación** | **Escenario 1: Validar y aplicar**<br>Dado que ingreso al sistema como *Gestor de Activos* en la pestaña Importar.<br>Cuando subo un lote de hasta 2 000 filas y lo valido.<br>Entonces veo las filas válidas y con error, y solo puedo aplicar una importación validada.<br><br>**Escenario 2: Revertir**<br>Dado que ingreso al sistema como *Gestor de Activos* ante una importación aplicada por error.<br>Cuando la revierto.<br>Entonces los activos de ese lote se retiran y la importación queda como revertida. |
| **Trazabilidad** | RF-42 · RN-42 |

#### HU-55: Asignación de Custodia con Acta de Entrega

> Deriva de **RF-43: Asignacion de Custodia y Actas de Entrega**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/asignaciones` |
| **APIs y componentes** | `/api/activos/asignaciones` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | ITAM: custodia de activos. |
| **Flujo en el software** | Activos → Asignación, custodia y actas → activo → colaborador → acta → firma. |
| **Criterios de aceptación** | **Escenario 1: Asignación con acta**<br>Dado que ingreso al sistema como *Gestor de Activos* en Asignación, custodia y actas.<br>Cuando asigno un activo a un colaborador.<br>Entonces se genera el acta de entrega pendiente y el historial registra el nuevo custodio.<br><br>**Escenario 2: Acta firmada**<br>Dado que ingreso al sistema como *Gestor de Activos* con el acta firmada.<br>Cuando registro la firma.<br>Entonces el acta queda firmada; si el activo no tiene acta pendiente, el sistema lo indica. |
| **Trazabilidad** | RF-43 · RN-42 |

#### HU-56: Mantenimiento y Garantías de Activos

> Deriva de **RF-44: Mantenimiento y Garantias**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/activos/mantenimiento` |
| **APIs y componentes** | `/api/activos/mantenimiento` |
| **Perfiles** | Administrador, Técnico, Gestor de Activos |
| **Flujo de negocio ITIL v4** | ITAM: mantenimiento. |
| **Flujo en el software** | Activos → Mantenimiento y garantías → Reparaciones / Garantías. |
| **Criterios de aceptación** | **Escenario 1: Registro de reparación**<br>Dado que ingreso al sistema como *Gestor de Activos* en Mantenimiento y garantías.<br>Cuando registro una reparación de un activo.<br>Entonces la reparación queda en el historial del activo con su estado.<br><br>**Escenario 2: Consulta de garantías**<br>Dado que ingreso al sistema como *Técnico de soporte* en la pestaña Garantías.<br>Cuando busco un equipo.<br>Entonces veo si su garantía sigue vigente antes de enviarlo a reparar. |
| **Trazabilidad** | RF-44 · RN-42 |

---

### Dominio 8: Configuración de la Plataforma

#### HU-57: Campos Personalizados en los Formularios

> Deriva de **RF-45: Configurador de Formularios, Campos y Plantillas**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/incidentes/configuracion`<br>`/plataforma/solicitudes/configuracion`<br>`/plataforma/cambios/configuracion`<br>`/plataforma/problemas/configuracion` |
| **APIs y componentes** | `/api/tickets/configuracion/campos-personalizados`<br>`/api/cambios/configuracion/campos-personalizados`<br>`/api/problemas/configuracion/campos-personalizados` |
| **Perfiles** | Administrador; Gestor de Cambios y Gestor de Problemas en sus formularios |
| **Flujo de negocio ITIL v4** | Configuración de los procesos sin cambios de código. |
| **Flujo en el software** | Configuración del formulario → Campos personalizados → Nuevo / Habilitar / Eliminar. |
| **Criterios de aceptación** | **Escenario 1: Alta de campo**<br>Dado que ingreso al sistema como *Administrador institucional* en Configuración del formulario de cambios.<br>Cuando creo un campo de lista obligatorio.<br>Entonces el formulario de RFC lo muestra y lo exige.<br><br>**Escenario 2: Deshabilitar un campo**<br>Dado que ingreso al sistema como *Gestor de Problemas* en Configuración del formulario de problemas.<br>Cuando deshabilito un campo personalizado.<br>Entonces deja de mostrarse en el formulario sin borrar lo ya guardado. |
| **Trazabilidad** | RF-45 · RN-45 |

#### HU-58: Consulta de la Matriz de Opciones de Menú por Perfil

> Deriva de **RF-46: Consulta de la Matriz de Menu y Permisos por Perfil**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/perfiles` |
| **APIs y componentes** | `/api/menu/admin`<br>`/api/identidades/perfiles` |
| **Perfiles** | Administrador, Auditor |
| **Flujo de negocio ITIL v4** | Gobierno de accesos: la matriz de permisos es auditable. |
| **Flujo en el software** | Plataforma → Perfiles y permisos → perfil → opciones y pestañas. |
| **Criterios de aceptación** | **Escenario 1: Consulta de permisos de un perfil**<br>Dado que ingreso al sistema como *Administrador institucional* en Perfiles y permisos.<br>Cuando elijo el perfil Gestor de Cambios.<br>Entonces el sistema muestra sus opciones de menú con sus pestañas y la descripción del perfil.<br><br>**Escenario 2: Consulta del Auditor en solo lectura**<br>Dado que ingreso al sistema como *Auditor de sistemas* en Perfiles y permisos.<br>Cuando reviso la matriz de un perfil.<br>Entonces veo la misma información sin controles de edición. |
| **Trazabilidad** | RF-46 · RN-07, RN-46 |

#### HU-59: Auditoría Forense de Sesiones de Usuario

> Deriva de **RF-47: Monitoreo de Logs de Seguridad e Intentos Fallidos**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/seguridad/auditoria-sistema` |
| **APIs y componentes** | `/api/seguridad/logs`<br>`/api/seguridad/auditoria` |
| **Perfiles** | Administrador, Auditor |
| **Flujo de negocio ITIL v4** | ISO 27001 A.12.4: registro y seguimiento de eventos. |
| **Flujo en el software** | Plataforma → Auditoría y accesos → Accesos / Configuración → filtros. |
| **Criterios de aceptación** | **Escenario 1: Búsqueda de accesos**<br>Dado que ingreso al sistema como *Auditor de seguridad* en Auditoría y accesos.<br>Cuando abro la pestaña Accesos y filtro por usuario o resultado.<br>Entonces el sistema lista los inicios de sesión exitosos, fallidos y bloqueados con su IP y fecha.<br><br>**Escenario 2: Consulta de cambios de configuración**<br>Dado que ingreso al sistema como *Auditor de seguridad* en Auditoría y accesos.<br>Cuando abro la pestaña de configuración y filtro por tipo de acción.<br>Entonces veo quién cambió qué configuración y cuándo, sin poder modificar el registro. |
| **Trazabilidad** | RF-47 · RN-03, RN-46 |

#### HU-60: Ficha Técnica de Servicios Corporativos

> Deriva de **RF-48: Formularios Dinamicos y Enrutamiento por Servicio**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/servicios/configuracion/servicios`<br>`/plataforma/servicios/configuracion/[id]/formulario` |
| **APIs y componentes** | `/api/servicios`<br>`/api/servicios/[id]`<br>`/api/servicios/[id]/workflow` |
| **Perfiles** | Administrador, Técnico |
| **Flujo de negocio ITIL v4** | Gestión del catálogo: cada servicio define quién lo atiende, en cuánto tiempo y con qué controles. |
| **Flujo en el software** | Catálogo de Servicios → Servicios del catálogo → Nuevo / Editar → formulario, flujo, SLA → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Alta de un servicio**<br>Dado que ingreso al sistema como *Administrador del catálogo* en Servicios del catálogo.<br>Cuando registro un servicio con tipo, categoría, grupo resolutor y SLA.<br>Entonces el servicio aparece en el catálogo para los perfiles autorizados.<br><br>**Escenario 2: Servicio con aprobación obligatoria**<br>Dado que ingreso al sistema como *Administrador del catálogo* editando un servicio de solicitudes.<br>Cuando marco que requiere aprobación y guardo.<br>Entonces las nuevas solicitudes de ese servicio nacen pendientes de aprobación del jefe de área. |
| **Trazabilidad** | RF-48 · RN-09, RN-12 |

---

### Dominio 9: Gestión de Problemas y KEDB

#### HU-61: Formalización de Expediente de Problema Operativo

> Deriva de **RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/problemas/crear`<br>`/plataforma/problemas/mios`<br>`/plataforma/problemas/todos`<br>`/plataforma/problemas/[id]` |
| **APIs y componentes** | `/api/problemas` |
| **Perfiles** | Administrador, Técnico, Gestor de Problemas (registran); Supervisor (consulta) |
| **Flujo de negocio ITIL v4** | Gestión de problemas: identificación y registro. |
| **Flujo en el software** | Problemas → Registrar problema, o Incidente → Escalar a Problema → PRB-AAAA-NNNN. |
| **Criterios de aceptación** | **Escenario 1: Registro directo**<br>Dado que ingreso al sistema como *Gestor de Problemas* en Registrar problema.<br>Cuando registro título, descripción, grupo e impacto.<br>Entonces el sistema genera PRB-AAAA-NNNN en estado Registrado.<br><br>**Escenario 2: Escalamiento desde un incidente**<br>Dado que ingreso al sistema como *Técnico de soporte* en el detalle de un incidente no cerrado.<br>Cuando pulso Escalar a Problema.<br>Entonces se crea el problema en el mismo grupo resolutor, vinculado al incidente, y el incidente muestra el enlace al PRB. |
| **Trazabilidad** | RF-49 · RN-19 |

#### HU-62: Vinculación de Incidentes Recurrentes a un Problema

> Deriva de **RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/problemas/[id]`<br>`/plataforma/problemas/equipo`<br>`/plataforma/problemas/equipos` |
| **APIs y componentes** | `/api/problemas/[id]` |
| **Perfiles** | Administrador, Técnico, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Gestión de problemas: control de incidentes relacionados. |
| **Flujo en el software** | Detalle del problema → Incidentes → Vincular. |
| **Criterios de aceptación** | **Escenario 1: Vinculación**<br>Dado que ingreso al sistema como *Gestor de Problemas* en la pestaña Incidentes del problema.<br>Cuando vinculo cuatro incidentes del mismo grupo.<br>Entonces quedan enlazados y cada incidente muestra el enlace al problema.<br><br>**Escenario 2: Incidente de otro grupo**<br>Dado que ingreso al sistema como *Gestor de Problemas* vinculando incidentes.<br>Cuando elijo un incidente de otro grupo resolutor.<br>Entonces el sistema lo rechaza. |
| **Trazabilidad** | RF-49 · RN-19 |

#### HU-63: Repositorio de Errores Conocidos (KEDB)

> Deriva de **RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Crítica |
| **Páginas** | `/plataforma/problemas/kedb`<br>`/plataforma/problemas/[id]` |
| **APIs y componentes** | `/api/problemas/[id]` |
| **Perfiles** | Administrador, Técnico, Supervisor, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Gestión de errores conocidos. |
| **Flujo en el software** | Problemas → Errores conocidos → Registrar / Aprobar / Plantillas. |
| **Criterios de aceptación** | **Escenario 1: Consulta del workaround**<br>Dado que ingreso al sistema como *Técnico de soporte* en Errores conocidos.<br>Cuando busco por el síntoma.<br>Entonces veo el error conocido KEDB-NNN con síntomas, workaround y solución definitiva.<br><br>**Escenario 2: Publicación desde un problema**<br>Dado que ingreso al sistema como *Gestor de Problemas* con causa y workaround documentados.<br>Cuando publico el problema en la KEDB.<br>Entonces el problema pasa a Error conocido y queda visible para los técnicos. |
| **Trazabilidad** | RF-49 · RN-19 |

#### HU-64: Análisis Estructurado de Causa Raíz (RCA)

> Deriva de **RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Media |
| **Páginas** | `/plataforma/problemas/[id]`<br>`/plataforma/problemas/configuracion` |
| **APIs y componentes** | `/api/problemas/gestion/analisis` |
| **Perfiles** | Administrador, Técnico, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Gestión de problemas: diagnóstico de causa raíz. |
| **Flujo en el software** | Detalle del problema → Análisis → método → pasos → conclusión y categoría → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Análisis de 5 porqués**<br>Dado que ingreso al sistema como *Gestor de Problemas* en la pestaña Análisis del problema.<br>Cuando registro los porqués y la conclusión.<br>Entonces la conclusión queda como causa raíz y el problema avanza a Causa raíz identificada.<br><br>**Escenario 2: Categoría obligatoria**<br>Dado que ingreso al sistema como *Gestor de Problemas* registrando la causa raíz.<br>Cuando no elijo la categoría de la causa.<br>Entonces el sistema no guarda; una categoría en uso no puede borrarse. |
| **Trazabilidad** | RF-49 · RN-19 |

#### HU-65: Cambio y Artículo Derivados de un Problema

> Deriva de **RF-49: Gestion de Problemas y Base de Errores Conocidos (KEDB)**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/problemas/[id]` |
| **APIs y componentes** | `/api/problemas/[id]`<br>`/api/cambios` |
| **Perfiles** | Administrador, Gestor de Problemas |
| **Flujo de negocio ITIL v4** | Problema → Cambio y Problema → Conocimiento. |
| **Flujo en el software** | Detalle del problema → Cambios derivados / Conocimiento derivado. |
| **Criterios de aceptación** | **Escenario 1: RFC derivada**<br>Dado que ingreso al sistema como *Gestor de Problemas* en un problema sin RFC.<br>Cuando creo el cambio derivado.<br>Entonces se crea una RFC Normal en estado Registrado con el problema de origen.<br><br>**Escenario 2: Artículo derivado**<br>Dado que ingreso al sistema como *Gestor de Problemas* en un problema que ya es error conocido, resuelto o cerrado.<br>Cuando creo el artículo derivado.<br>Entonces se crea un artículo KB-AAAA-NNNN en borrador con el problema de origen. |
| **Trazabilidad** | RF-49 · RN-19 |

#### HU-66: Cierre de Problema Mayor con Aceptación de Riesgo Residual

> Deriva de **RF-50: Cierre de Problemas Mayores con Riesgo Residual**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/problemas/mayores` |
| **APIs y componentes** | `/api/problemas/mayores` |
| **Perfiles** | Administrador, Aprobador |
| **Flujo de negocio ITIL v4** | Gestión de problemas: cierre controlado. |
| **Flujo en el software** | Problemas → Cierre de problemas mayores → problema → Aprobar (riesgo) / Devolver (observación). |
| **Criterios de aceptación** | **Escenario 1: Autorización del cierre**<br>Dado que ingreso al sistema como *Aprobador* en Cierre de problemas mayores.<br>Cuando apruebo describiendo el riesgo residual aceptado.<br>Entonces el problema pasa a su estado final y la decisión queda en problema_cierre_aprobacion.<br><br>**Escenario 2: Devolución**<br>Dado que ingreso al sistema como *Aprobador* ante un cierre incompleto.<br>Cuando lo devuelvo con una observación obligatoria.<br>Entonces el problema vuelve a investigación. |
| **Trazabilidad** | RF-50 · RN-49 |

---

### Dominio 10: Conocimiento, Paneles y Reportes

#### HU-67: Redacción de Artículos de Conocimiento

> Deriva de **RF-51: Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/conocimiento/crear`<br>`/plataforma/conocimiento/mis-articulos` |
| **APIs y componentes** | `/api/conocimiento` |
| **Perfiles** | Administrador, Técnico |
| **Flujo de negocio ITIL v4** | Gestión del conocimiento (KCS): captura. |
| **Flujo en el software** | Conocimiento → Crear artículo → Enviar → Mis artículos. |
| **Criterios de aceptación** | **Escenario 1: Envío a revisión**<br>Dado que ingreso al sistema como *Técnico de soporte* en Crear artículo.<br>Cuando completo título y contenido y envío.<br>Entonces el artículo queda en revisión y aparece en Mis artículos.<br><br>**Escenario 2: Datos obligatorios**<br>Dado que ingreso al sistema como *Técnico de soporte* en Crear artículo.<br>Cuando dejo vacío el título o el contenido.<br>Entonces el sistema no lo guarda. |
| **Trazabilidad** | RF-51 · RN-50 |

#### HU-68: Revisión y Publicación de Artículos

> Deriva de **RF-51: Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/conocimiento/publicacion`<br>`/plataforma/conocimiento/configuracion`<br>`/plataforma/conocimiento/configuracion/articulos/[id]/editar`<br>`/plataforma/conocimiento/configuracion/articulos/[id]/historial` |
| **APIs y componentes** | `/api/conocimiento/publicacion`<br>`/api/conocimiento/politicas` |
| **Perfiles** | Administrador, Supervisor |
| **Flujo de negocio ITIL v4** | KCS: revisión y publicación. |
| **Flujo en el software** | Conocimiento → Revisión y publicación → Pendientes → Aprobar → Publicación. |
| **Criterios de aceptación** | **Escenario 1: Publicación**<br>Dado que ingreso al sistema como *Supervisor de mesa de ayuda* en Revisión y publicación.<br>Cuando apruebo un artículo pendiente.<br>Entonces el artículo pasa a Publicado y lo ven los perfiles de su audiencia.<br><br>**Escenario 2: Audiencia restringida**<br>Dado que ingreso al sistema como *Solicitante institucional* en la base de conocimiento.<br>Cuando busco un artículo cuya audiencia es solo técnica.<br>Entonces no lo veo ni puedo abrirlo por su URL. |
| **Trazabilidad** | RF-51 · RN-50 |

#### HU-69: Consulta y Valoración de la Base de Conocimiento

> Deriva de **RF-51: Base de Conocimiento: Ciclo Editorial, Consulta y Valoracion**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Media |
| **Páginas** | `/plataforma/conocimiento/base`<br>`/plataforma/conocimiento/[id]` |
| **APIs y componentes** | `/api/conocimiento/[id]` |
| **Perfiles** | Administrador, Técnico, Solicitante, Supervisor, Gestor de Área |
| **Flujo de negocio ITIL v4** | KCS: autoservicio. |
| **Flujo en el software** | Conocimiento → Base de conocimiento → buscar → artículo → valorar. |
| **Criterios de aceptación** | **Escenario 1: Búsqueda y lectura**<br>Dado que ingreso al sistema como *Solicitante institucional* en Base de conocimiento.<br>Cuando busco por palabras clave.<br>Entonces veo los artículos publicados para mi perfil y abro su contenido.<br><br>**Escenario 2: Valoración**<br>Dado que ingreso al sistema como *Solicitante institucional* leyendo un artículo publicado.<br>Cuando lo marco como útil o no útil.<br>Entonces el voto se registra; los artículos no publicados no se pueden valorar. |
| **Trazabilidad** | RF-51 · RN-13, RN-50 |

#### HU-70: Panel de Inicio según el Perfil

> Deriva de **RF-52: Paneles de Inicio por Perfil**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/inicio`<br>`/plataforma/tickets/[id]` |
| **APIs y componentes** | `/api/operacion/paneles/administrador`<br>`/api/operacion/paneles/aprobador`<br>`/api/operacion/paneles/area`<br>`/api/operacion/paneles/auditor`<br>`/api/operacion/paneles/cambios`<br>`/api/operacion/paneles/solicitante`<br>`/api/operacion/paneles/supervisor`<br>`/api/operacion/contadores` |
| **Perfiles** | Todos (10 paneles) |
| **Flujo de negocio ITIL v4** | Gestión visual del trabajo. |
| **Flujo en el software** | Inicio de sesión → /plataforma/inicio → panel del perfil activo. |
| **Criterios de aceptación** | **Escenario 1: Panel del Técnico**<br>Dado que ingreso al sistema como *Técnico de soporte*.<br>Cuando entro a Inicio.<br>Entonces veo mis tickets asignados, los por vencer y mis recordatorios.<br><br>**Escenario 2: Panel del Aprobador**<br>Dado que ingreso al sistema como *Aprobador*.<br>Cuando entro a Inicio.<br>Entonces veo las RFC, bajas, renovaciones y cierres de problemas mayores que esperan mi decisión. |
| **Trazabilidad** | RF-52 · RN-07 |

---

### Dominio 11: Integraciones Externas (SUNAT / Nubefact y Equipo 10)

#### HU-71: Registro de Comprobantes Electrónicos de Proveedores

> Deriva de **RF-53: Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/comprobantes` |
| **APIs y componentes** | `/api/facturacion/comprobantes`<br>`/api/facturacion/comprobantes/[id]`<br>`/api/facturacion/catalogos` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión financiera de TI y de proveedores. |
| **Flujo en el software** | Activos → Comprobantes electrónicos → Registro → ítems → Guardar (Borrador). |
| **Criterios de aceptación** | **Escenario 1: Registro en borrador**<br>Dado que ingreso al sistema como *Gestor de Activos* en Comprobantes electrónicos.<br>Cuando registro un comprobante (01 factura o 03 boleta) con proveedor, fechas e ítems.<br>Entonces el sistema calcula subtotal, IGV del 18 % (o exonerado) y total, genera el código CPE-AAAA-NNNN y lo deja en Borrador.<br><br>**Escenario 2: Anulación de borrador**<br>Dado que ingreso al sistema como *Gestor de Activos* ante un borrador con datos equivocados.<br>Cuando lo anulo.<br>Entonces queda Anulado y ya no se puede emitir. |
| **Trazabilidad** | RF-53 · RN-53 |

#### HU-72: Emisión de Comprobantes ante SUNAT mediante Nubefact

> Deriva de **RF-53: Emision de Comprobantes Electronicos ante SUNAT mediante Nubefact**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/comprobantes` |
| **APIs y componentes** | `/api/facturacion/comprobantes/[id]/emitir`<br>`/api/facturacion/comprobantes/[id]/estado` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Integración con un proveedor externo autorizado (OSE/PSE). |
| **Flujo en el software** | Comprobante en Borrador → Emitir → nubefactCliente.ts → Nubefact → SUNAT → estado y archivos. |
| **Criterios de aceptación** | **Escenario 1: Emisión aceptada**<br>Dado que ingreso al sistema como *Gestor de Activos* con un comprobante en Borrador.<br>Cuando pulso Emitir.<br>Entonces Nubefact firma y envía el XML; si la SUNAT lo acepta, el comprobante queda Aceptado con su XML, PDF y CDR.<br><br>**Escenario 2: Pendiente o error**<br>Dado que ingreso al sistema como *Gestor de Activos* emitiendo una boleta o sin conexión.<br>Cuando la SUNAT aún no responde o Nubefact no está disponible.<br>Entonces queda Registrado (pendiente) o Error con su número; Consultar estado o Reintentar primero consultan para no duplicar el número. |
| **Trazabilidad** | RF-53 · RN-52, RN-53 |

#### HU-73: Custodia Íntegra de XML, PDF y CDR

> Deriva de **RF-54: Custodia Integra de XML, PDF y CDR**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/comprobantes` |
| **APIs y componentes** | `/api/facturacion/comprobantes/[id]/archivo` |
| **Perfiles** | Administrador, Auditor, Gestor de Activos; Gestor de Área (su área) |
| **Flujo de negocio ITIL v4** | Conservación de evidencia. |
| **Flujo en el software** | Comprobante → Archivos → PDF / XML / CDR → verificación de huella → descarga. |
| **Criterios de aceptación** | **Escenario 1: Descarga verificada**<br>Dado que ingreso al sistema como *Auditor de sistemas* en el detalle de un comprobante aceptado.<br>Cuando descargo el PDF.<br>Entonces el sistema recalcula su huella SHA-256 y lo entrega si coincide con la guardada.<br><br>**Escenario 2: Integridad fallida o CDR pendiente**<br>Dado que ingreso al sistema como *Auditor de sistemas* descargando un archivo.<br>Cuando la huella no coincide o el CDR aún no existe.<br>Entonces el sistema no entrega el archivo y registra INTEGRIDAD_FALLIDA, o responde que el CDR está pendiente. |
| **Trazabilidad** | RF-54 · RN-03, RN-60 |

#### HU-74: Conformidad del Área Usuaria sobre Comprobantes

> Deriva de **RF-55: Conformidad del Area Usuaria sobre Comprobantes**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Media |
| **Páginas** | `/plataforma/activos/comprobantes` |
| **APIs y componentes** | `/api/facturacion/comprobantes/[id]/conformidad` |
| **Perfiles** | Administrador, Gestor de Área (su área) |
| **Flujo de negocio ITIL v4** | Validación de bienes y servicios recibidos. |
| **Flujo en el software** | Comprobantes electrónicos → Conformidad → Conforme / Observado. |
| **Criterios de aceptación** | **Escenario 1: Conformidad**<br>Dado que ingreso al sistema como *Gestor de Área* en la pestaña Conformidad.<br>Cuando doy conformidad a un comprobante aceptado de mi área.<br>Entonces queda Conforme y, si la opción está activa, actualiza el costo de compra (con IGV) y la fecha de adquisición de los activos vinculados.<br><br>**Escenario 2: Observación**<br>Dado que ingreso al sistema como *Gestor de Área* ante un comprobante con diferencias.<br>Cuando lo observo.<br>Entonces el sistema exige el motivo y lo deja registrado. |
| **Trazabilidad** | RF-55 · RN-54 |

#### HU-75: Configuración de la Facturación Electrónica

> Deriva de **RF-56: Configuracion de la Facturacion Electronica**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/configuracion` |
| **APIs y componentes** | `/api/facturacion/configuracion`<br>`/api/facturacion/configuracion/probar` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Configuración segura de una integración. |
| **Flujo en el software** | Activos → Configuración de activos → Facturación electrónica → datos → Probar conexión → Guardar. |
| **Criterios de aceptación** | **Escenario 1: Prueba de conexión**<br>Dado que ingreso al sistema como *Administrador institucional* en Configuración de activos → Facturación electrónica.<br>Cuando pulso Probar conexión.<br>Entonces el sistema verifica que exista NUBEFACT_TOKEN, valida la ruta y consulta un comprobante inexistente: si Nubefact responde «documento no existe», la conexión es correcta.<br><br>**Escenario 2: Token fuera de la pantalla**<br>Dado que ingreso al sistema como *Administrador institucional* en la configuración.<br>Cuando reviso los datos guardados.<br>Entonces veo la ruta y las series; el token nunca se muestra porque vive solo en la variable de entorno del servidor. |
| **Trazabilidad** | RF-56 · RN-52 |

#### HU-76: Registro de Proveedores con RUC Validado

> Deriva de **RF-57: Registro de Proveedores con RUC Validado**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Baja (S) · Prioridad Alta |
| **Páginas** | `/plataforma/activos/contratos` |
| **APIs y componentes** | `/api/proveedores`<br>`/api/proveedores/[id]`<br>`/api/facturacion/proveedores/[id]` |
| **Perfiles** | Administrador, Gestor de Activos |
| **Flujo de negocio ITIL v4** | Gestión de proveedores. |
| **Flujo en el software** | Contratos y proveedores → Proveedores → Nuevo → RUC → validarRuc() → Guardar. |
| **Criterios de aceptación** | **Escenario 1: RUC válido**<br>Dado que ingreso al sistema como *Gestor de Activos* en Contratos y proveedores.<br>Cuando registro un proveedor con RUC de 11 dígitos, prefijo 10, 15, 17 o 20 y dígito verificador correcto.<br>Entonces el proveedor queda registrado.<br><br>**Escenario 2: RUC inválido o repetido**<br>Dado que ingreso al sistema como *Gestor de Activos* registrando un proveedor.<br>Cuando el RUC falla el dígito verificador o ya lo usa otro proveedor activo.<br>Entonces el sistema lo rechaza (el repetido con código 409). |
| **Trazabilidad** | RF-57 · RN-55 |

#### HU-77: Consulta de Clientes del Equipo 10

> Deriva de **RF-58: Consulta y Descarga de Clientes del Equipo 10**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/integraciones-api` |
| **APIs y componentes** | `/api/integraciones/clientes-externos` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Integración con un sistema de otro equipo (consumo saliente). |
| **Flujo en el software** | Plataforma → Integraciones API → Clientes de empresa externa → Vista previa → Descargar. |
| **Criterios de aceptación** | **Escenario 1: Vista previa y descarga**<br>Dado que ingreso al sistema como *Administrador institucional* en Integraciones API → Clientes de empresa externa.<br>Cuando pido la vista previa y descargo en Excel, CSV o PDF.<br>Entonces el servidor consulta la API con la clave del entorno, no guarda nada en FlowDesk y registra la extracción en la bitácora.<br><br>**Escenario 2: API dormida o caída**<br>Dado que ingreso al sistema como *Administrador institucional* consultando la lista.<br>Cuando el servidor del Equipo 10 no responde a tiempo.<br>Entonces el sistema reintenta una vez y luego avisa con un error 504 que pide intentar en un minuto. |
| **Trazabilidad** | RF-58 · RN-52, RN-60 |

#### HU-78: Importación de Clientes del Equipo 10 como Solicitantes

> Deriva de **RF-59: Importacion de Clientes del Equipo 10 como Solicitantes**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/integraciones-api` |
| **APIs y componentes** | `/api/integraciones/clientes-externos/importar` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Alta masiva controlada de identidades. |
| **Flujo en el software** | Clientes de empresa externa → Agregar todos → resultado por fila → Descargar credenciales. |
| **Criterios de aceptación** | **Escenario 1: Importación sin duplicados**<br>Dado que ingreso al sistema como *Administrador institucional* en Clientes de empresa externa.<br>Cuando pulso «Agregar todos a FlowDesk».<br>Entonces cada fila queda como Ingresado, Ya existe, Duplicado en el lote o Inválido, y las contraseñas temporales se muestran una sola vez para descargarlas.<br><br>**Escenario 2: Todo o nada**<br>Dado que ingreso al sistema como *Administrador institucional* importando un lote.<br>Cuando ocurre un error al registrar una fila.<br>Entonces la transacción se revierte y no se registra a nadie. |
| **Trazabilidad** | RF-59 · RN-08, RN-56 |

#### HU-79: Credenciales de API para Otros Equipos

> Deriva de **RF-60: Emision, Rotacion y Revocacion de Credenciales de API**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/integraciones-api` |
| **APIs y componentes** | `/api/integraciones/credenciales`<br>`/api/integraciones/credenciales/[id]` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Gestión de accesos de sistemas externos. |
| **Flujo en el software** | Integraciones API → Credenciales → Emitir / Rotar / Revocar. |
| **Criterios de aceptación** | **Escenario 1: Emisión**<br>Dado que ingreso al sistema como *Administrador institucional* en la pestaña Credenciales.<br>Cuando emito una credencial con equipo, vigencia (1 a 180 días), límite por minuto e IPs permitidas.<br>Entonces el secreto se muestra una sola vez y la base guarda solo su HMAC-SHA256.<br><br>**Escenario 2: Revocación**<br>Dado que ingreso al sistema como *Administrador institucional* ante un equipo que ya no debe acceder.<br>Cuando revoco su credencial.<br>Entonces la credencial y todos sus tokens activos quedan anulados en la misma transacción. |
| **Trazabilidad** | RF-60 · RN-52, RN-58 |

#### HU-80: Consulta de Solicitantes por API con Token Temporal

> Deriva de **RF-61: API de Consulta de Solicitantes con Token Temporal**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Alta (L) · Prioridad Alta |
| **Páginas** | — |
| **APIs y componentes** | `/api/v1/auth/token`<br>`/api/v1/solicitantes`<br>`/api/v1/health`<br>`/api/v1/info` |
| **Perfiles** | Sistemas externos con credencial |
| **Flujo de negocio ITIL v4** | Integración entrante segura (API de solo lectura). |
| **Flujo en el software** | Credencial → POST /api/v1/auth/token → token 15 min → GET /api/v1/solicitantes → bitácora. |
| **Criterios de aceptación** | **Escenario 1: Consulta autorizada**<br>Dado que ingreso al sistema como *Sistema externo con credencial vigente*.<br>Cuando pido un token en POST /api/v1/auth/token y consulto GET /api/v1/solicitantes.<br>Entonces recibo solo solicitantes activos y no bloqueados, con datos mínimos, el DNI enmascarado y paginación; nunca los importados del Equipo 10.<br><br>**Escenario 2: Abuso o credencial inválida**<br>Dado que ingreso al sistema como *Sistema externo* con un secreto incorrecto o demasiadas peticiones.<br>Cuando fallo 5 veces por client_id (o 10 por IP) en 15 minutos, o supero mi límite por minuto.<br>Entonces el sistema responde 401 o 429 y registra el intento; un intento de escritura responde 405. |
| **Trazabilidad** | RF-61 · RN-57, RN-58, RN-59 |

#### HU-81: Bitácora Inmutable de Integraciones

> Deriva de **RF-62: Bitacora Inmutable de Integraciones y Reporte por Registro**.

| Dimensión | Detalle |
| :--- | :--- |
| **Estado** | **HECHO** · Complejidad Media (M) · Prioridad Alta |
| **Páginas** | `/plataforma/seguridad/integraciones-api` |
| **APIs y componentes** | `/api/integraciones/bitacora`<br>`/api/integraciones/bitacora/[id]/reporte` |
| **Perfiles** | Administrador |
| **Flujo de negocio ITIL v4** | Trazabilidad de las integraciones. |
| **Flujo en el software** | Integraciones API → Bitácora → resumen 24 h → registro → Reporte PDF. |
| **Criterios de aceptación** | **Escenario 1: Consulta y reporte**<br>Dado que ingreso al sistema como *Administrador institucional* en la pestaña Bitácora.<br>Cuando abro un registro y descargo su reporte.<br>Entonces obtengo un PDF con el detalle; en una importación, el resultado de cada fila.<br><br>**Escenario 2: Registro inalterable**<br>Dado que ingreso al sistema como *Administrador institucional* o cualquier usuario de la base.<br>Cuando se intenta modificar o borrar un registro de la bitácora o de una importación.<br>Entonces un trigger de la base lo impide. |
| **Trazabilidad** | RF-62 · RN-03, RN-60 |

---

## 3. Páginas del Sistema y sus Historias

| Página | Historias |
| :--- | :--- |
| `/` | _Redirige al inicio de sesión o a la plataforma._ |
| `/403` | HU-09 |
| `/login` | HU-01, HU-02, HU-03 |
| `/plataforma` | _Redirige al panel de inicio del perfil._ |
| `/plataforma/activos/aprobaciones` | HU-51, HU-52 |
| `/plataforma/activos/asignaciones` | HU-55 |
| `/plataforma/activos/bajas` | HU-51 |
| `/plataforma/activos/comprobantes` | HU-71, HU-72, HU-73, HU-74 |
| `/plataforma/activos/configuracion` | HU-48, HU-75 |
| `/plataforma/activos/contratos` | HU-53, HU-76 |
| `/plataforma/activos/inventario` | HU-48, HU-54 |
| `/plataforma/activos/licencias` | HU-50 |
| `/plataforma/activos/mantenimiento` | HU-56 |
| `/plataforma/cambios/aprobaciones` | HU-40 |
| `/plataforma/cambios/cab` | HU-42, HU-47 |
| `/plataforma/cambios/configuracion` | HU-57 |
| `/plataforma/cambios/equipo` | HU-44 |
| `/plataforma/cambios/equipos` | HU-44 |
| `/plataforma/cambios/gestion` | HU-41, HU-44 |
| `/plataforma/cambios/gestion/[id]` | HU-41, HU-42 |
| `/plataforma/cambios/gestion/calendario` | HU-43 |
| `/plataforma/cambios/gestion/pir` | HU-44 |
| `/plataforma/cambios/mis-cambios` | HU-41 |
| `/plataforma/cambios/modelos` | HU-46 |
| `/plataforma/cambios/nuevo` | HU-41, HU-45, HU-46, HU-47 |
| `/plataforma/cmdb/analisis` | HU-49 |
| `/plataforma/cmdb/cis` | HU-49 |
| `/plataforma/cmdb/configuracion` | HU-49 |
| `/plataforma/cmdb/topologia` | HU-49 |
| `/plataforma/conocimiento/[id]` | HU-69 |
| `/plataforma/conocimiento/base` | HU-69 |
| `/plataforma/conocimiento/configuracion` | HU-68 |
| `/plataforma/conocimiento/configuracion/articulos/[id]/editar` | HU-68 |
| `/plataforma/conocimiento/configuracion/articulos/[id]/historial` | HU-68 |
| `/plataforma/conocimiento/crear` | HU-67 |
| `/plataforma/conocimiento/mis-articulos` | HU-67 |
| `/plataforma/conocimiento/publicacion` | HU-68 |
| `/plataforma/guia-estilo` | _Guía del sistema de diseño (RNF-04), sin datos de negocio._ |
| `/plataforma/incidentes/[id]` | HU-24, HU-25, HU-26, HU-27, HU-28, HU-29, HU-30, HU-36, HU-37 |
| `/plataforma/incidentes/bandeja` | HU-24, HU-30 |
| `/plataforma/incidentes/configuracion` | HU-57 |
| `/plataforma/incidentes/crear` | HU-19, HU-21, HU-38, HU-39 |
| `/plataforma/incidentes/mayores` | HU-37 |
| `/plataforma/incidentes/mios` | HU-19, HU-25, HU-27, HU-28, HU-29, HU-36 |
| `/plataforma/inicio` | HU-06, HU-09, HU-70 |
| `/plataforma/mi-cuenta/perfil` | HU-03, HU-05 |
| `/plataforma/organizacion/departamentos-empresa` | HU-14 |
| `/plataforma/organizacion/grupos-ti` | HU-15, HU-16, HU-18 |
| `/plataforma/problemas/[id]` | HU-61, HU-62, HU-63, HU-64, HU-65 |
| `/plataforma/problemas/configuracion` | HU-57, HU-64 |
| `/plataforma/problemas/crear` | HU-61 |
| `/plataforma/problemas/equipo` | HU-62 |
| `/plataforma/problemas/equipos` | HU-62 |
| `/plataforma/problemas/kedb` | HU-63 |
| `/plataforma/problemas/mayores` | HU-66 |
| `/plataforma/problemas/mios` | HU-61 |
| `/plataforma/problemas/todos` | HU-61 |
| `/plataforma/reportes/activos` | HU-34 |
| `/plataforma/reportes/cambios` | HU-33 |
| `/plataforma/reportes/operativos` | HU-32 |
| `/plataforma/reportes/productividad` | HU-35 |
| `/plataforma/seguridad/auditoria-sistema` | HU-02, HU-06, HU-59 |
| `/plataforma/seguridad/integraciones-api` | HU-77, HU-78, HU-79, HU-81 |
| `/plataforma/seguridad/perfiles` | HU-58 |
| `/plataforma/seguridad/usuarios` | HU-02, HU-03, HU-04, HU-07, HU-08 |
| `/plataforma/servicios/catalogo` | HU-12 |
| `/plataforma/servicios/configuracion/[id]/formulario` | HU-39, HU-60 |
| `/plataforma/servicios/configuracion/asignaciones` | HU-10 |
| `/plataforma/servicios/configuracion/categorias` | HU-10 |
| `/plataforma/servicios/configuracion/servicios` | HU-13, HU-60 |
| `/plataforma/servicios/configuracion/sla` | HU-11, HU-21 |
| `/plataforma/servicios/sla` | HU-31 |
| `/plataforma/solicitudes/[id]` | HU-13, HU-22, HU-25, HU-26, HU-27, HU-28, HU-29, HU-36, HU-45 |
| `/plataforma/solicitudes/aprobaciones` | HU-22, HU-23 |
| `/plataforma/solicitudes/bandeja` | HU-30 |
| `/plataforma/solicitudes/configuracion` | HU-57 |
| `/plataforma/solicitudes/crear` | HU-20, HU-21, HU-38, HU-39 |
| `/plataforma/solicitudes/mios` | HU-20, HU-25, HU-27, HU-28, HU-29, HU-36 |
| `/plataforma/tickets/[id]` | HU-70 |
| `/plataforma/tickets/gestion/asignar` | HU-17, HU-31 |
