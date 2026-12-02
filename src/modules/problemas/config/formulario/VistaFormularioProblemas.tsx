"use client";

import { useEffect, useState, useCallback } from "react";
import { PestanaCampos } from "./components/PestanaCampos";
import { PestanaCamposPersonalizados } from "./components/PestanaCamposPersonalizados";
import { PestanaListasCatalogos } from "./components/PestanaListasCatalogos";
import { PestanaPrioridad } from "./components/PestanaPrioridad";
import { PestanaPlantillas } from "./components/PestanaPlantillas";
import { PestanaVistaTicket } from "./components/PestanaVistaTicket";

type TabId =
  | "campos"
  | "campos_personalizados"
  | "listas_catalogos"
  | "matriz_prioridad"
  | "plantillas"
  | "vista_ticket";

interface VistaFormularioProblemasProps {
  pestanaFija?: "campos" | "listas_catalogos";
}

const TITULOS_PESTANA: Record<string, string> = {
  campos: "Campos del formulario de problemas",
  campos_personalizados: "Campos personalizados de problemas",
  listas_catalogos: "Listas y catálogos de problemas",
  matriz_prioridad: "Matriz de prioridad de problemas",
  plantillas: "Plantillas de problema",
  vista_ticket: "Diseño de la ficha del problema",
};

export default function ConfiguracionFormularioPage({ pestanaFija }: VistaFormularioProblemasProps = {}) {
  const [tabActiva, setTabActiva] = useState<TabId>(pestanaFija || "campos");

  useEffect(() => {
    if (pestanaFija) {
      setTabActiva(pestanaFija);
    }
  }, [pestanaFija]);
  const [cargando, setCargando] = useState(true);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);

  // Estados de control de versiones y autoría
  const [guardando, setGuardando] = useState<boolean>(false);
  const [puedeEditar, setPuedeEditar] = useState<boolean>(true);

  // Datos de las pestañas
  const [seccionesFormulario, setSeccionesFormulario] = useState<any[]>([]);
  const [camposPersonalizados, setCamposPersonalizados] = useState<any[]>([]);
  const [limiteCampos, setLimiteCampos] = useState<number>(30);
  const [catalogosData, setCatalogosData] = useState<any>({
    categorias: [],
    origenes: [],
    causas_raiz: [],
    codigos_cierre: [],
    metodos_analisis: [],
    motivos_espera: [],
    motivos_cancelacion: [],
  });
  const [prioridadesData, setPrioridadesData] = useState<any[]>([]);
  const [celdasCompartidas, setCeldasCompartidas] = useState<any[]>([]);
  const [celdasProblemas, setCeldasProblemas] = useState<any[]>([]);
  const [configMatriz, setConfigMatriz] = useState<any>({});
  const [plantillasData, setPlantillasData] = useState<any[]>([]);
  const [elementosCabecera, setElementosCabecera] = useState<any[]>([]);
  const [pestanasTicket, setPestanasTicket] = useState<any[]>([]);


  // Cargar todos los datos iniciales
  const cargarDatos = useCallback(async () => {
    try {
      setCargando(true);
      setErrorCarga(null);

      // 1. Configuración de versión y borrador para la pestaña
      const resConfig = await fetch(`/api/problemas/configuracion/configuracion?ambito=${tabActiva}`);
      const dataConfig = await resConfig.json();

      if (dataConfig.ok) {
        setPuedeEditar(dataConfig.permisos?.editar ?? true);

        // Asignar datos de la instantánea o borrador activo
        const datosActivos = dataConfig.datos_activos || {};
        if (datosActivos.secciones) {
          setSeccionesFormulario(datosActivos.secciones);
        }
        if (datosActivos.cabecera) {
          setElementosCabecera(datosActivos.cabecera);
        }
        if (datosActivos.pestanas) {
          setPestanasTicket(datosActivos.pestanas);
        }
      }

      // 2. Cargar datos específicos adicionales en paralelo
      const [resCampos, resCat, resMatriz, resPlantillas] = await Promise.all([
        fetch("/api/problemas/configuracion/campos-personalizados?entidad=problema"),
        fetch("/api/problemas/configuracion/catalogos"),
        fetch("/api/problemas/configuracion/matriz-prioridad"),
        fetch("/api/problemas/configuracion/plantillas"),
      ]);

      const [dataCampos, dataCat, dataMatriz, dataPlantillas] = await Promise.all([
        resCampos.json(),
        resCat.json(),
        resMatriz.json(),
        resPlantillas.json(),
      ]);

      if (dataCampos.ok) {
        setCamposPersonalizados(dataCampos.campos || []);
        setLimiteCampos(dataCampos.limite || 30);
      }

      if (dataCat.ok) {
        setCatalogosData(dataCat.catalogos || {});
      }

      if (dataMatriz.ok) {
        setPrioridadesData(dataMatriz.prioridades || []);
        setCeldasCompartidas(dataMatriz.celdas_compartidas || []);
        setCeldasProblemas(dataMatriz.celdas_problemas || []);
        setConfigMatriz(dataMatriz.config || {});
      }

      if (dataPlantillas.ok) {
        setPlantillasData(dataPlantillas.plantillas || []);
      }
    } catch (err: any) {
      console.error("Error al cargar configuración de formulario de problemas:", err);
      setErrorCarga(err.message || "Error al conectar con el servidor.");
    } finally {
      setCargando(false);
    }
  }, [tabActiva]);

  useEffect(() => {
    cargarDatos();
  }, [cargarDatos]);


  // Guardar Borrador / Configuración de Todas las Pestañas de Forma Unificada
  const handleGuardarBorrador = async () => {
    try {
      setGuardando(true);

      const peticiones = [
        // 1. Campos
        fetch("/api/problemas/configuracion/configuracion", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            accion: "guardar_borrador",
            pestana: "campos",
            instantanea: { secciones: seccionesFormulario },
            motivo: "Actualización de campos de formulario de problemas",
          }),
        }),
        // 2. Vista Ticket
        fetch("/api/problemas/configuracion/configuracion", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            accion: "guardar_borrador",
            pestana: "vista_ticket",
            instantanea: { cabecera: elementosCabecera, pestanas: pestanasTicket },
            motivo: "Actualización de diseño de ticket de problemas",
          }),
        }),
        // 3. Matriz de Prioridad
        fetch("/api/problemas/configuracion/matriz-prioridad", {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            config: configMatriz,
            celdas_problemas: celdasProblemas,
          }),
        }),
      ];

      const respuestas = await Promise.all(peticiones);
      const fallida = respuestas.some((r) => !r.ok);
      if (fallida) {
        throw new Error("No se pudo guardar la configuración completa.");
      }

      alert("Configuración de formulario de problemas guardada exitosamente.");
    } catch (err: any) {
      alert(err.message || "Error al guardar configuración");
    } finally {
      setGuardando(false);
    }
  };









  return (
    <div style={{ width: "100%", backgroundColor: "#f8fafc", minHeight: "100vh", display: "flex", flexDirection: "column", flex: 1 }}>
      <div style={{ width: "100%", maxWidth: 1400, margin: "0 auto", padding: "24px 32px", flex: 1, boxSizing: "border-box" }}>

      {/* Selector de Pestañas (solo si no es fija) */}
      {!pestanaFija && (
      <div className="pestanas">
        {[
          { id: "campos", label: "Campos" },
          { id: "campos_personalizados", label: "Campos personalizados" },
          { id: "listas_catalogos", label: "Listas y catálogos" },
          { id: "matriz_prioridad", label: "Matriz de prioridad" },
          { id: "plantillas", label: "Plantillas de problema" },
          { id: "vista_ticket", label: "Diseño del ticket" },
        ].map((tab) => {
          const activa = tabActiva === tab.id;
          return (
            <button
              key={tab.id}
              type="button"
              onClick={() => setTabActiva(tab.id as TabId)}
              className={activa ? "pestana pestana-activa" : "pestana"}
            >
              {tab.label}
            </button>
          );
        })}
      </div>
      )}

      {/* Encabezado Principal de la Pantalla */}
      <div style={{
        display: "flex",
        justifyContent: "space-between",
        alignItems: "flex-start",
        gap: 16,
        marginBottom: 16
      }}>
        <div>
          <h1 className="titulo-pagina">
            {TITULOS_PESTANA[tabActiva] ?? "Configuración de formulario de problemas"}
          </h1>
          <p className="descripcion-pagina">
            Definición de campos, formularios de alta y edición, catálogos ITIL 4, matriz institucional y parametrización visual del ticket.
          </p>
        </div>

        {/* Indicador de estado y Acción Primaria */}
        <div style={{ display: "flex", gap: 10, alignItems: "center" }}>
          <button
            type="button"
            onClick={handleGuardarBorrador}
            disabled={guardando}
            className="boton-primario"
            style={{ flexShrink: 0 }}
          >
            {guardando ? "Guardando..." : "Guardar Configuración"}
          </button>
        </div>
      </div>

      {/* Estados de Pantalla: Cargando / Error / Contenido */}
      {cargando ? (
        <div style={{ backgroundColor: "#ffffff", borderRadius: 8, border: "1px solid #e2e8f0", padding: 48, textAlign: "center" }}>
          <p style={{ fontSize: 13, color: "#64748b" }}>Cargando configuración institucional...</p>
        </div>
      ) : errorCarga ? (
        <div style={{ backgroundColor: "#ffffff", borderRadius: 8, border: "1px solid #fecdd3", padding: 32, textAlign: "center" }}>
          <div style={{ color: "#e11d48", fontWeight: 700, fontSize: 16 }}>Error al cargar la pantalla</div>
          <p style={{ fontSize: 13, color: "#475569", margin: "8px 0 16px 0" }}>{errorCarga}</p>
          <button className="boton-primario boton-sm"
            type="button"
            onClick={cargarDatos}
          >
            Reintentar
          </button>
        </div>
      ) : (
          /* Renderizado de la pestaña seleccionada con montaje persistente */
          <div>
            <div style={{ display: tabActiva === "campos" ? "block" : "none" }}>
              <PestanaCampos
                secciones={seccionesFormulario}
                onChangeSecciones={(nuevas) => {
                  setSeccionesFormulario(nuevas);
                }}
                camposPersonalizados={camposPersonalizados}
                onIrACamposPersonalizados={() => setTabActiva("campos_personalizados")}
                                puedeEditar={puedeEditar}
              />
            </div>

            <div style={{ display: tabActiva === "campos_personalizados" ? "block" : "none" }}>
              <PestanaCamposPersonalizados
                campos={camposPersonalizados}
                limite={limiteCampos}
                onRecargar={cargarDatos}
              />
            </div>

            <div style={{ display: tabActiva === "listas_catalogos" ? "block" : "none" }}>
              <PestanaListasCatalogos
                catalogos={catalogosData}
                puedeEditar={puedeEditar}
                onCrearItem={async (cat, datos) => {
                  const res = await fetch("/api/problemas/configuracion/catalogos", {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({ catalogo: cat, ...datos }),
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al crear elemento");
                  cargarDatos();
                }}
                onActualizarItem={async (cat, id, datos) => {
                  const res = await fetch("/api/problemas/configuracion/catalogos", {
                    method: "PUT",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({ catalogo: cat, id, ...datos }),
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al actualizar");
                  cargarDatos();
                }}
                onEliminarItem={async (cat, id) => {
                  const res = await fetch(`/api/problemas/configuracion/catalogos?catalogo=${cat}&id=${id}`, {
                    method: "DELETE",
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al eliminar");
                  cargarDatos();
                }}
                onFusionarItem={async (cat, idOrigen, idDestino) => {
                  const res = await fetch("/api/problemas/configuracion/catalogos", {
                    method: "PUT",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({
                      catalogo: cat,
                      accion: "fusionar",
                      id_origen: idOrigen,
                      id_destino: idDestino,
                    }),
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al fusionar");
                  cargarDatos();
                }}
              />
            </div>

            <div style={{ display: tabActiva === "matriz_prioridad" ? "block" : "none" }}>
              <PestanaPrioridad
                prioridades={prioridadesData}
                celdasCompartidas={celdasCompartidas}
                celdasProblemas={celdasProblemas}
                config={configMatriz}
                puedeEditar={puedeEditar}
                onGuardar={(nuevaConfig, celdasProblemasActualizadas) => {
                  setConfigMatriz(nuevaConfig);
                  setCeldasProblemas(celdasProblemasActualizadas);
                }}
              />
            </div>

            <div style={{ display: tabActiva === "plantillas" ? "block" : "none" }}>
              <PestanaPlantillas
                plantillas={plantillasData}
                puedeEditar={puedeEditar}
                onCrearPlantilla={async (datos) => {
                  const res = await fetch("/api/problemas/configuracion/plantillas", {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify(datos),
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al crear plantilla");
                  cargarDatos();
                }}
                onActualizarPlantilla={async (id, datos) => {
                  const res = await fetch("/api/problemas/configuracion/plantillas", {
                    method: "PUT",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({ id_plantilla: id, ...datos }),
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al actualizar plantilla");
                  cargarDatos();
                }}
                onEliminarPlantilla={async (id) => {
                  const res = await fetch(`/api/problemas/configuracion/plantillas?id=${id}`, {
                    method: "DELETE",
                  });
                  const r = await res.json();
                  if (!r.ok) throw new Error(r.error || "Error al eliminar plantilla");
                  cargarDatos();
                }}
              />
            </div>

            <div style={{ display: tabActiva === "vista_ticket" ? "block" : "none" }}>
              <PestanaVistaTicket
                cabecera={elementosCabecera}
                pestanas={pestanasTicket}
                puedeEditar={puedeEditar}
                onActualizarVista={async (datos) => {
                  setElementosCabecera(datos.cabecera);
                  setPestanasTicket(datos.pestanas);
                }}
              />
            </div>
          </div>
        )}
      
      </div>
    </div>
  );
}
