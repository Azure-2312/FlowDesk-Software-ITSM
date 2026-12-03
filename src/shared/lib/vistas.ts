// ============================================================================
// INFRAESTRUCTURA DE VISTAS (N1): REGISTRO ESTÁTICO Y GUARDS DE SERVIDOR
// ============================================================================
// Gestiona las pestañas con permiso propio de las pantallas fusionadas (ITIL 4).
// Permite fusionar opciones de menú en una sola pantalla sin escalar privilegios (R5).
// ============================================================================

import { redirect } from "next/navigation";
import { llamarFuncion } from "@/shared/lib/db";
import { exigirMenuPagina } from "@/shared/lib/page-auth";

export interface DefinicionVista {
  codigo: string;
  etiqueta: string;
}

export interface PantallaConVistas {
  idOpcion: number;
  urlBase: string;
  nombre: string;
  vistaPorDefecto: string;
  vistas: DefinicionVista[];
}

// ----------------------------------------------------------------------------
// 1. REGISTRO ESTÁTICO DE VISTAS (ANEXO C: 32 PANTALLAS / 107 VISTAS)
// ----------------------------------------------------------------------------
export const REGISTRO_VISTAS: Record<string, PantallaConVistas> = {
  // 1. #21022 Inicio
  "/plataforma/inicio": {
    idOpcion: 21022,
    urlBase: "/plataforma/inicio",
    nombre: "Inicio",
    vistaPorDefecto: "solicitante",
    vistas: [
      { codigo: "solicitante", etiqueta: "Solicitante" },
      { codigo: "tecnico", etiqueta: "Técnico" },
      { codigo: "supervisor", etiqueta: "Supervisor" },
      { codigo: "aprobador", etiqueta: "Aprobador" },
      { codigo: "area", etiqueta: "Área" },
      { codigo: "gestion-activos", etiqueta: "Gestión de Activos" },
      { codigo: "gestion-cambios", etiqueta: "Gestión de Cambios" },
      { codigo: "gestion-problemas", etiqueta: "Gestión de Problemas" },
      { codigo: "auditor", etiqueta: "Auditor" },
      { codigo: "administrador", etiqueta: "Administrador" },
    ],
  },

  // 3. #21233 Bandeja de incidentes
  "/plataforma/incidentes/bandeja": {
    idOpcion: 21233,
    urlBase: "/plataforma/incidentes/bandeja",
    nombre: "Bandeja de incidentes",
    vistaPorDefecto: "bandeja",
    vistas: [
      { codigo: "bandeja", etiqueta: "Sin asignar" },
      { codigo: "en_atencion", etiqueta: "En atención" },
      { codigo: "asignados", etiqueta: "Asignados a mí" },
      { codigo: "departamento", etiqueta: "De mi departamento" },
      { codigo: "resueltos", etiqueta: "Resueltos" },
      { codigo: "todos", etiqueta: "Todos" },
    ],
  },

  // 4. #21244 Bandeja de solicitudes
  "/plataforma/solicitudes/bandeja": {
    idOpcion: 21244,
    urlBase: "/plataforma/solicitudes/bandeja",
    nombre: "Bandeja de solicitudes",
    vistaPorDefecto: "bandeja",
    vistas: [
      { codigo: "bandeja", etiqueta: "Sin asignar" },
      { codigo: "en_atencion", etiqueta: "En atención" },
      { codigo: "asignados", etiqueta: "Asignadas a mí" },
      { codigo: "departamento", etiqueta: "De mi departamento" },
      { codigo: "resueltos", etiqueta: "Resueltas" },
      { codigo: "todos", etiqueta: "Todas" },
    ],
  },

  // #21273 Centro de aprobaciones (Solicitudes de servicio)
  "/plataforma/solicitudes/aprobaciones": {
    idOpcion: 21273,
    urlBase: "/plataforma/solicitudes/aprobaciones",
    nombre: "Centro de aprobaciones",
    vistaPorDefecto: "pendientes",
    vistas: [
      { codigo: "pendientes", etiqueta: "Pendientes" },
      { codigo: "historial", etiqueta: "Historial" },
    ],
  },

  // 5. #21238 Incidentes mayores
  "/plataforma/incidentes/mayores": {
    idOpcion: 21238,
    urlBase: "/plataforma/incidentes/mayores",
    nombre: "Incidentes mayores",
    vistaPorDefecto: "listado",
    vistas: [
      { codigo: "listado", etiqueta: "Bandeja de incidentes" },
      { codigo: "declarar", etiqueta: "Declarar incidente" },
      { codigo: "sala-crisis", etiqueta: "Sala de crisis" },
    ],
  },

  // 6. #21240 Configuración del formulario (incidentes)
  "/plataforma/incidentes/configuracion": {
    idOpcion: 21240,
    urlBase: "/plataforma/incidentes/configuracion",
    nombre: "Configuración del formulario",
    vistaPorDefecto: "campos",
    vistas: [
      { codigo: "campos", etiqueta: "Campos del formulario" },
      { codigo: "reglas", etiqueta: "Reglas operativas y parámetros" },
    ],
  },

  // 7. #21250 Configuración del formulario (solicitudes)
  "/plataforma/solicitudes/configuracion": {
    idOpcion: 21250,
    urlBase: "/plataforma/solicitudes/configuracion",
    nombre: "Configuración del formulario",
    vistaPorDefecto: "campos",
    vistas: [
      { codigo: "campos", etiqueta: "Campos del formulario" },
      { codigo: "reglas", etiqueta: "Reglas operativas y parámetros" },
    ],
  },

  // 8. #21045 Monitor de SLA
  "/plataforma/servicios/sla": {
    idOpcion: 21045,
    urlBase: "/plataforma/servicios/sla",
    nombre: "Monitor de SLA",
    vistaPorDefecto: "mi-cola",
    vistas: [
      { codigo: "mi-cola", etiqueta: "Mi cola" },
      { codigo: "objetivos", etiqueta: "Objetivos de SLA" },
      { codigo: "riesgo", etiqueta: "En riesgo" },
      { codigo: "incumplimientos", etiqueta: "Incumplimientos" },
      { codigo: "grupo", etiqueta: "Grupo" },
      { codigo: "problemas", etiqueta: "Problemas" },
    ],
  },

  // 9. #21068 Mis cambios
  "/plataforma/cambios/mis-cambios": {
    idOpcion: 21068,
    urlBase: "/plataforma/cambios/mis-cambios",
    nombre: "Mis cambios",
    vistaPorDefecto: "en-tramite",
    vistas: [
      { codigo: "en-tramite", etiqueta: "En trámite" },
      { codigo: "por-implementar", etiqueta: "Por implementar" },
      { codigo: "afectan-area", etiqueta: "Afectan mi área" },
      { codigo: "afectan-equipo", etiqueta: "Afectan mi equipo" },
      { codigo: "afectan-servicios", etiqueta: "Afectan mis servicios" },
      { codigo: "historial", etiqueta: "Historial" },
    ],
  },

  // 10. #21071 Calendario de cambios
  "/plataforma/cambios/gestion/calendario": {
    idOpcion: 21071,
    urlBase: "/plataforma/cambios/gestion/calendario",
    nombre: "Calendario de cambios",
    vistaPorDefecto: "calendario",
    vistas: [
      { codigo: "calendario", etiqueta: "Calendario" },
      { codigo: "programacion", etiqueta: "Programación" },
    ],
  },

  // 11. #21073 Gestión de cambios
  "/plataforma/cambios/gestion": {
    idOpcion: 21073,
    urlBase: "/plataforma/cambios/gestion",
    nombre: "Gestión de cambios",
    vistaPorDefecto: "por-evaluar",
    vistas: [
      { codigo: "por-evaluar", etiqueta: "Por evaluar" },
      { codigo: "aprobacion", etiqueta: "En aprobación" },
      { codigo: "ejecucion", etiqueta: "En ejecución" },
      { codigo: "historial", etiqueta: "Historial" },
    ],
  },

  // 12. #21082 CAB y ECAB
  "/plataforma/cambios/cab": {
    idOpcion: 21082,
    urlBase: "/plataforma/cambios/cab",
    nombre: "CAB y ECAB",
    vistaPorDefecto: "agenda",
    vistas: [
      { codigo: "agenda", etiqueta: "Agenda y actas" },
      { codigo: "emergencia", etiqueta: "Comité de emergencia (ECAB)" },
      { codigo: "dictamen", etiqueta: "Dictamen colegiado" },
      { codigo: "miembros", etiqueta: "Miembros y quórum" },
    ],
  },

  // #21274 Centro de aprobaciones (Cambios: evaluación técnica y V°B° de área)
  "/plataforma/cambios/aprobaciones": {
    idOpcion: 21274,
    urlBase: "/plataforma/cambios/aprobaciones",
    nombre: "Centro de aprobaciones",
    vistaPorDefecto: "pendientes",
    vistas: [
      { codigo: "pendientes", etiqueta: "Pendientes" },
      { codigo: "historial", etiqueta: "Historial" },
    ],
  },

  // 13. #21191 Configuración del formulario (cambios)
  "/plataforma/cambios/configuracion": {
    idOpcion: 21191,
    urlBase: "/plataforma/cambios/configuracion",
    nombre: "Configuración del formulario",
    vistaPorDefecto: "campos",
    vistas: [
      { codigo: "campos", etiqueta: "Campos del formulario" },
      { codigo: "personalizados", etiqueta: "Campos personalizados" },
      { codigo: "listas", etiqueta: "Listas y catálogos" },
      { codigo: "riesgo", etiqueta: "Cuestionario de riesgo" },
      { codigo: "autoridad", etiqueta: "Matriz de autoridad" },
    ],
  },



  // 16. #21095 Candidatos a problema
  "/plataforma/problemas/candidatos": {
    idOpcion: 21095,
    urlBase: "/plataforma/problemas/candidatos",
    nombre: "Candidatos a problema",
    vistaPorDefecto: "propuestos",
    vistas: [
      { codigo: "propuestos", etiqueta: "Candidatos a problema" },
    ],
  },

  // 17. #21199 Configuración del formulario (problemas)
  "/plataforma/problemas/configuracion": {
    idOpcion: 21199,
    urlBase: "/plataforma/problemas/configuracion",
    nombre: "Configuración del formulario",
    vistaPorDefecto: "campos",
    vistas: [
      { codigo: "campos", etiqueta: "Campos del formulario" },
      { codigo: "personalizados", etiqueta: "Campos personalizados" },
      { codigo: "listas", etiqueta: "Listas auxiliares" },
    ],
  },

  // 18. #21114 Inventario de activos
  "/plataforma/activos/inventario": {
    idOpcion: 21114,
    urlBase: "/plataforma/activos/inventario",
    nombre: "Inventario de activos",
    vistaPorDefecto: "todos",
    vistas: [
      { codigo: "operativo", etiqueta: "Inventario operativo" },
      { codigo: "asignaciones", etiqueta: "Asignaciones y custodia" },
      { codigo: "todos", etiqueta: "Todos" },
      { codigo: "mi-area", etiqueta: "Activos de mi área" },
      { codigo: "importar", etiqueta: "Importación masiva" },
    ],
  },

  // 19. #21126 Mantenimiento y garantías
  "/plataforma/activos/mantenimiento": {
    idOpcion: 21126,
    urlBase: "/plataforma/activos/mantenimiento",
    nombre: "Mantenimiento y garantías",
    vistaPorDefecto: "garantias",
    vistas: [
      { codigo: "garantias", etiqueta: "Garantías" },
      { codigo: "reparaciones", etiqueta: "Reparaciones" },
    ],
  },

  // 20. #21132 Licencias de software
  "/plataforma/activos/licencias": {
    idOpcion: 21132,
    urlBase: "/plataforma/activos/licencias",
    nombre: "Licencias de software",
    vistaPorDefecto: "licencias",
    vistas: [
      { codigo: "licencias", etiqueta: "Licencias" },
      { codigo: "consulta", etiqueta: "Consulta" },
      { codigo: "catalogo-software", etiqueta: "Catálogo de software" },
    ],
  },

  // 21. #21144 Contratos y proveedores
  "/plataforma/activos/contratos": {
    idOpcion: 21144,
    urlBase: "/plataforma/activos/contratos",
    nombre: "Contratos y proveedores",
    vistaPorDefecto: "contratos",
    vistas: [
      { codigo: "contratos", etiqueta: "Contratos" },
      { codigo: "mi-area", etiqueta: "De mi departamento" },
      { codigo: "renovaciones", etiqueta: "Renovaciones" },
      { codigo: "proveedores", etiqueta: "Proveedores" },
    ],
  },

  // #21276 Comprobantes electrónicos de proveedores (SUNAT vía Nubefact).
  // Misma base de información; cada perfil ve su pestaña:
  // Gestor de Activos registra/emite, Gestor de Área da conformidad, Auditor consulta.
  "/plataforma/activos/comprobantes": {
    idOpcion: 21276,
    urlBase: "/plataforma/activos/comprobantes",
    nombre: "Comprobantes electrónicos",
    vistaPorDefecto: "registro",
    vistas: [
      { codigo: "registro", etiqueta: "Registro y emisión" },
      { codigo: "conformidad", etiqueta: "Conformidad de mi área" },
      { codigo: "consulta", etiqueta: "Consulta y trazabilidad" },
    ],
  },

  // 22. #21123 Bajas de activos
  "/plataforma/activos/bajas": {
    idOpcion: 21123,
    urlBase: "/plataforma/activos/bajas",
    nombre: "Bajas de activos",
    vistaPorDefecto: "gestion",
    vistas: [
      { codigo: "gestion", etiqueta: "Gestión" },
      { codigo: "consulta", etiqueta: "Consulta" },
    ],
  },

  // #21275 Centro de aprobaciones (Activos: bajas y renovaciones por monto)
  "/plataforma/activos/aprobaciones": {
    idOpcion: 21275,
    urlBase: "/plataforma/activos/aprobaciones",
    nombre: "Centro de aprobaciones",
    vistaPorDefecto: "pendientes",
    vistas: [
      { codigo: "pendientes", etiqueta: "Bajas pendientes" },
      { codigo: "historial", etiqueta: "Historial de bajas" },
      // Solo el Aprobador (y el Administrador): renovaciones de licencias que superan el umbral
      { codigo: "renovaciones", etiqueta: "Renovaciones de licencias" },
    ],
  },

  // 23. #21154 Configuración de activos
  "/plataforma/activos/configuracion": {
    idOpcion: 21154,
    urlBase: "/plataforma/activos/configuracion",
    nombre: "Configuración de activos",
    vistaPorDefecto: "tipos-atributos",
    vistas: [
      { codigo: "tipos-atributos", etiqueta: "Tipos y atributos" },
      { codigo: "fabricantes-modelos", etiqueta: "Fabricantes y modelos" },
      { codigo: "ubicaciones", etiqueta: "Ubicaciones" },
      { codigo: "listas", etiqueta: "Listas auxiliares" },
      { codigo: "facturacion", etiqueta: "Facturación electrónica (SUNAT)" },
    ],
  },

  // 24. #21141 Configuración de CMDB
  "/plataforma/cmdb/configuracion": {
    idOpcion: 21141,
    urlBase: "/plataforma/cmdb/configuracion",
    nombre: "Configuración de CMDB",
    vistaPorDefecto: "clases",
    vistas: [
      { codigo: "clases", etiqueta: "Clases de CI" },
      { codigo: "relaciones", etiqueta: "Tipos de relación" },
    ],
  },

  // 25. #21161 Revisión y publicación
  "/plataforma/conocimiento/publicacion": {
    idOpcion: 21161,
    urlBase: "/plataforma/conocimiento/publicacion",
    nombre: "Revisión y publicación",
    vistaPorDefecto: "pendientes",
    vistas: [
      { codigo: "pendientes", etiqueta: "Revisiones pendientes" },
      { codigo: "publicacion", etiqueta: "Publicación" },
    ],
  },

  // 26. #21202 Configuración de conocimiento
  "/plataforma/conocimiento/configuracion": {
    idOpcion: 21202,
    urlBase: "/plataforma/conocimiento/configuracion",
    nombre: "Configuración de conocimiento",
    vistaPorDefecto: "articulos",
    vistas: [
      { codigo: "articulos", etiqueta: "Inventario maestro" },
      { codigo: "politicas", etiqueta: "Políticas y categorías" },
    ],
  },

  // 27. #21164 Catálogo de servicios
  "/plataforma/servicios/catalogo": {
    idOpcion: 21164,
    urlBase: "/plataforma/servicios/catalogo",
    nombre: "Catálogo de servicios",
    vistaPorDefecto: "explorar",
    vistas: [
      { codigo: "explorar", etiqueta: "Explorar catálogo" },
    ],
  },

  // #21279 Servicios del catálogo (crear y editar servicios)
  "/plataforma/servicios/configuracion/servicios": {
    idOpcion: 21279,
    urlBase: "/plataforma/servicios/configuracion/servicios",
    nombre: "Servicios del catálogo",
    vistaPorDefecto: "incidentes",
    vistas: [
      { codigo: "incidentes", etiqueta: "Servicios de incidentes" },
      { codigo: "solicitudes", etiqueta: "Servicios de solicitudes" },
      { codigo: "nuevo", etiqueta: "Crear servicio" },
    ],
  },

  // #21280 Categorías del catálogo
  "/plataforma/servicios/configuracion/categorias": {
    idOpcion: 21280,
    urlBase: "/plataforma/servicios/configuracion/categorias",
    nombre: "Categorías del catálogo",
    vistaPorDefecto: "categorias",
    vistas: [{ codigo: "categorias", etiqueta: "Categorías" }],
  },

  // #21281 Asignaciones del catálogo
  "/plataforma/servicios/configuracion/asignaciones": {
    idOpcion: 21281,
    urlBase: "/plataforma/servicios/configuracion/asignaciones",
    nombre: "Asignaciones",
    vistaPorDefecto: "categorias-tipo",
    vistas: [
      { codigo: "categorias-tipo", etiqueta: "Categorías por tipo de ticket" },
      { codigo: "servicios-categoria", etiqueta: "Servicios por categoría" },
    ],
  },

  // 28. #21167 Objetivos SLA y matriz de prioridad
  "/plataforma/servicios/configuracion/sla": {
    idOpcion: 21167,
    urlBase: "/plataforma/servicios/configuracion/sla",
    nombre: "Objetivos SLA y matriz de prioridad",
    vistaPorDefecto: "tiempos",
    vistas: [
      { codigo: "tiempos", etiqueta: "Objetivos de tiempo" },
      { codigo: "matriz", etiqueta: "Matriz de prioridad" },
    ],
  },

  // 29. #21175 Indicadores operativos y SLA
  "/plataforma/reportes/operativos": {
    idOpcion: 21175,
    urlBase: "/plataforma/reportes/operativos",
    nombre: "Indicadores operativos y SLA",
    vistaPorDefecto: "operativo",
    vistas: [
      { codigo: "operativo", etiqueta: "Operativos institucionales" },
      { codigo: "area", etiqueta: "Reportes del área" },
      { codigo: "supervision", etiqueta: "Informe de Supervisión TI" },
    ],
  },

  // 30. #21179 Reportes de cambios y problemas
  "/plataforma/reportes/cambios": {
    idOpcion: 21179,
    urlBase: "/plataforma/reportes/cambios",
    nombre: "Reportes de cambios y problemas",
    vistaPorDefecto: "cambios",
    vistas: [
      { codigo: "cambios", etiqueta: "Cambios" },
      { codigo: "problemas", etiqueta: "Problemas" },
    ],
  },

  // 31. #21205 Grupos y técnicos de TI
  "/plataforma/organizacion/grupos-ti": {
    idOpcion: 21205,
    urlBase: "/plataforma/organizacion/grupos-ti",
    nombre: "Grupos y técnicos de TI",
    vistaPorDefecto: "grupos",
    vistas: [
      { codigo: "grupos", etiqueta: "Grupos resolutores" },
      { codigo: "tecnicos", etiqueta: "Técnicos y niveles" },
      { codigo: "supervisores", etiqueta: "Supervisores" },
    ],
  },

  // 32. #21220 Auditoría y accesos
  "/plataforma/seguridad/auditoria-sistema": {
    idOpcion: 21220,
    urlBase: "/plataforma/seguridad/auditoria-sistema",
    nombre: "Auditoría y accesos",
    vistaPorDefecto: "configuracion",
    vistas: [
      { codigo: "configuracion", etiqueta: "Auditoría de configuración" },
      { codigo: "accesos", etiqueta: "Registros de accesos" },
    ],
  },

  // #21277 Integraciones API (solo Administrador)
  "/plataforma/seguridad/integraciones-api": {
    idOpcion: 21277,
    urlBase: "/plataforma/seguridad/integraciones-api",
    nombre: "Integraciones API",
    vistaPorDefecto: "credenciales",
    vistas: [
      { codigo: "credenciales", etiqueta: "Credenciales de acceso" },
      { codigo: "bitacora", etiqueta: "Bitácora de la API" },
      { codigo: "externos", etiqueta: "Clientes de empresa externa" },
    ],
  },
};

// ----------------------------------------------------------------------------
// 2. UTILIDADES DE CONSULTA DE VISTAS REGISTRADAS
// ----------------------------------------------------------------------------

export function obtenerRegistroVistas(urlBase: string): PantallaConVistas | undefined {
  const normalizada = urlBase.split("?")[0].replace(/\/$/, "");
  return REGISTRO_VISTAS[normalizada];
}

/**
 * Resuelve la vista inicial por defecto de una pantalla según el perfil activo (0.10.4).
 */
export function obtenerVistaPorDefecto(urlBase: string, idPerfil?: number): string {
  const pantalla = obtenerRegistroVistas(urlBase);
  if (!pantalla) return "";

  if (pantalla.urlBase === "/plataforma/inicio" && idPerfil) {
    switch (idPerfil) {
      case 1: return "administrador";
      case 2: return "tecnico";
      case 3: return "solicitante";
      case 4: return "supervisor";
      case 5: return "area";
      case 6: return "auditor";
      case 7: return "aprobador";
      case 8: return "gestion-cambios";
      case 9: return "gestion-activos";
      case 10: return "gestion-problemas";
      default: return "solicitante";
    }
  }

  if (pantalla.urlBase === "/plataforma/servicios/sla" && idPerfil === 2) {
    return "mi-cola";
  }

  if (pantalla.urlBase === "/plataforma/activos/inventario" && idPerfil === 2) {
    return "operativo";
  }

  if (pantalla.urlBase === "/plataforma/activos/comprobantes") {
    if (idPerfil === 5) return "conformidad";
    if (idPerfil === 6) return "consulta";
  }

  if (pantalla.urlBase === "/plataforma/reportes/operativos" && idPerfil === 4) {
    return "supervision";
  }

  return pantalla.vistaPorDefecto;
}

// ----------------------------------------------------------------------------
// 3. CONSULTA DE PERMISOS EN BASE DE DATOS (TABLA N1)
// ----------------------------------------------------------------------------

/**
 * Carga las vistas concedidas para un perfil en una pantalla.
 */
export async function cargarVistasPermitidas(urlBase: string, idPerfil: number): Promise<string[]> {
  const pantalla = obtenerRegistroVistas(urlBase);
  if (!pantalla) return [];

  // Perfil 1 (Administrador) tiene acceso a todas las vistas registradas
  if (idPerfil === 1) {
    return pantalla.vistas.map((v) => v.codigo);
  }

  try {
    const rows = await llamarFuncion<{ vista: string }>("fn_menu_vistas_perfil", [pantalla.urlBase, pantalla.idOpcion, idPerfil]);
    if (rows.length > 0) {
      const permitidasSet = new Set(rows.map((r) => r.vista));
      return pantalla.vistas.map((v) => v.codigo).filter((c) => permitidasSet.has(c));
    }
  } catch {
    // Si la tabla no ha sido creada o está vacía, fallback seguro
  }

  // Fallback seguro: devolver vista por defecto de la pantalla si el usuario tiene acceso a la pantalla
  return [obtenerVistaPorDefecto(pantalla.urlBase, idPerfil)];
}

// ----------------------------------------------------------------------------
// 4. HELPER DE SERVIDOR PRINCIPAL (RSC GUARD)
// ----------------------------------------------------------------------------

/**
 * Exige acceso a la pantalla y resuelve la vista autorizada para el usuario.
 * Cumple con R5 y R8:
 *  1. Ejecuta guard de pantalla existente (exigirMenuPagina).
 *  2. Carga vistas permitidas del usuario para esta pantalla.
 *  3. Si la vista solicitada es válida y permitida -> la devuelve.
 *  4. Si es inválida o no permitida -> devuelve la primera vista permitida.
 *  5. Si no tiene ninguna permitida -> redirect("/403").
 */
export async function exigirVistaPagina(
  urlBase: string,
  searchParamsVista?: string | Promise<string | undefined> | undefined
): Promise<{
  vistaActiva: string;
  vistasPermitidas: DefinicionVista[];
  idUsuario: number;
  idPerfil: number;
  sesion: any;
}> {
  // 1. Guard de pantalla
  const { idUsuario, idPerfil, sesion } = await exigirMenuPagina(urlBase);

  const pantalla = obtenerRegistroVistas(urlBase);
  if (!pantalla) {
    return {
      vistaActiva: "",
      vistasPermitidas: [],
      idUsuario,
      idPerfil,
      sesion,
    };
  }

  // Resolver searchParams si es Promise (Next.js 14+)
  const paramResuelto = await Promise.resolve(searchParamsVista);
  const vistaSolicitada = typeof paramResuelto === "string" ? paramResuelto : undefined;

  // 2. Cargar vistas permitidas
  const codigosPermitidos = await cargarVistasPermitidas(pantalla.urlBase, idPerfil);
  if (codigosPermitidos.length === 0) {
    redirect("/403");
  }

  const vistasPermitidas = pantalla.vistas.filter((v) => codigosPermitidos.includes(v.codigo));

  // 3 y 4. Determinar vista activa
  let vistaActiva: string;
  if (vistaSolicitada && codigosPermitidos.includes(vistaSolicitada)) {
    vistaActiva = vistaSolicitada;
  } else {
    // Si no solicitó vista o no está permitida, usar la por defecto para su perfil si está permitida, sino la primera permitida
    const defPerfil = obtenerVistaPorDefecto(pantalla.urlBase, idPerfil);
    vistaActiva = codigosPermitidos.includes(defPerfil) ? defPerfil : codigosPermitidos[0];
  }

  return {
    vistaActiva,
    vistasPermitidas,
    idUsuario,
    idPerfil,
    sesion,
  };
}
