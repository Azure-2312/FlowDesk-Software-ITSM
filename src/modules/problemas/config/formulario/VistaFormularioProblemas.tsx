"use client";

import { useEffect, useState, useCallback } from "react";
import { PestanaCampos } from "./components/PestanaCampos";
import { PestanaListasCatalogos } from "./components/PestanaListasCatalogos";

type TabId = "campos" | "listas_catalogos";

interface VistaFormularioProblemasProps {
  pestanaFija: TabId;
}

const TITULOS_PESTANA: Record<TabId, string> = {
  campos: "Campos del formulario de problemas",
  listas_catalogos: "Listas y catálogos de problemas",
};

export default function ConfiguracionFormularioPage({ pestanaFija }: VistaFormularioProblemasProps) {
  const tabActiva = pestanaFija;
  const [cargando, setCargando] = useState(true);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);

  // Estados de control de versiones y autoría
  const [guardando, setGuardando] = useState<boolean>(false);
  const [puedeEditar, setPuedeEditar] = useState<boolean>(true);

  // Datos de las pestañas
  const [seccionesFormulario, setSeccionesFormulario] = useState<any[]>([]);
  const [camposPersonalizados, setCamposPersonalizados] = useState<any[]>([]);
  const [catalogosData, setCatalogosData] = useState<any>({
    categorias: [],
    origenes: [],
    causas_raiz: [],
    codigos_cierre: [],
    metodos_analisis: [],
  });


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
      }

      // 2. Cargar datos específicos adicionales en paralelo
      const [resCampos, resCat] = await Promise.all([
        fetch("/api/problemas/configuracion/campos-personalizados?entidad=problema"),
        fetch("/api/problemas/configuracion/catalogos"),
      ]);

      const [dataCampos, dataCat] = await Promise.all([resCampos.json(), resCat.json()]);

      if (dataCampos.ok) {
        setCamposPersonalizados(dataCampos.campos || []);
      }

      if (dataCat.ok) {
        setCatalogosData(dataCat.catalogos || {});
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

      const respuesta = await fetch("/api/problemas/configuracion/configuracion", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          accion: "guardar_borrador",
          pestana: "campos",
          instantanea: { secciones: seccionesFormulario },
          motivo: "Actualización de campos de formulario de problemas",
        }),
      });
      if (!respuesta.ok) {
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
            Definición de campos del formulario y catálogos ITIL 4 de problemas.
          </p>
        </div>

        {/* Indicador de estado y Acción Primaria */}
        {tabActiva === "campos" && (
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
        )}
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
                                puedeEditar={puedeEditar}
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

          </div>
        )}
      
      </div>
    </div>
  );
}
