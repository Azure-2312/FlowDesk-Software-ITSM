// ============================================================================
// GESTIÓN DE CAMBIOS: CONFIGURACIÓN DEL FORMULARIO RFC (ITIL v4)
// ============================================================================
// Vista de administración para parametrizar campos, catálogos, cuestionario
// de riesgo ponderado, plantillas y ciclo de vida de Solicitudes de Cambio.
// ============================================================================

"use client";

import { useEffect, useState, useCallback } from "react";

import { PestanaCampos } from "./components/PestanaCampos";
import { PestanaCatalogos } from "./components/PestanaCatalogos";
import { PestanaCuestionarioRiesgo } from "./components/PestanaCuestionarioRiesgo";

// ----------------------------------------------------------------------------
// 1. TAXONOMÍA ITIL: Metadatos y definición de pestañas de configuración
// ----------------------------------------------------------------------------
type TabId = "campos" | "catalogos" | "cuestionario_riesgo";

const PESTANAS_INFO: Record<TabId, { numero: string; titulo: string; descripcion: string }> = {
  campos: {
    numero: "1.3.3.1.1",
    titulo: "Campos",
    descripcion: "Estructura, obligatoriedad y orden de los campos del formulario de registro y edición de RFC.",
  },
  catalogos: {
    numero: "1.3.3.1.3",
    titulo: "Listas y catálogos",
    descripcion: "Valores predefinidos de categorías, orígenes, entornos, motivos y estados de cierre.",
  },
  cuestionario_riesgo: {
    numero: "1.3.3.1.4",
    titulo: "Cuestionario de riesgo",
    descripcion: "Ponderación multicriterio para el cálculo del nivel de riesgo y autoridad de cambio requerida.",
  },
};

interface VistaFormularioCambioProps {
  pestanaFija: TabId;
}

export default function ConfiguracionFormularioCambiosPage({ pestanaFija }: VistaFormularioCambioProps) {
  // --------------------------------------------------------------------------
  // 2. ESTADOS LOCALES: Control de versión, autoría, borrador y modales
  // --------------------------------------------------------------------------
  const tabActiva = pestanaFija;
  const [cargando, setCargando] = useState(true);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);

  // Estados de control de versiones y autoría
  const [guardando, setGuardando] = useState<boolean>(false);
  const [bloqueadoPorOtro, setBloqueadoPorOtro] = useState<string | undefined>(undefined);

  // Datos específicos de pestañas y tracking de modificaciones
  const [configSnapshot, setConfigSnapshot] = useState<any>({});
  const [snapshotsPorTab, setSnapshotsPorTab] = useState<Record<string, any>>({});
  const [tabsModificadas, setTabsModificadas] = useState<Set<string>>(new Set());
  const [camposPersonalizados, setCamposPersonalizados] = useState<any[]>([]);


  // --------------------------------------------------------------------------
  // 3. CONSULTA A LA API REST: Carga de configuración de borrador o publicada
  // --------------------------------------------------------------------------
  const cargarDatos = useCallback(async () => {
    try {
      setCargando(true);
      setErrorCarga(null);

      const [resConfig, resCP] = await Promise.all([
        fetch(`/api/cambios/configuracion/formulario/configuracion?pantalla=1.3.3.1&pestana=${tabActiva}`),
        fetch(`/api/cambios/configuracion/campos-personalizados`),
      ]);

      const dataConfig = await resConfig.json();
      const dataCP = await resCP.json();

      if (dataConfig.ok) {
        const snap = dataConfig.configuracion || {};
        setConfigSnapshot(snap);
        setSnapshotsPorTab((prev) => ({
          ...prev,
          [tabActiva]: prev[tabActiva] !== undefined ? prev[tabActiva] : snap,
        }));

        if (dataConfig.bloqueo?.en_edicion_por_otro) {
          setBloqueadoPorOtro(dataConfig.bloqueo.usuario_bloqueo?.nombre);
        } else {
          setBloqueadoPorOtro(undefined);
        }
      } else {
        setErrorCarga(dataConfig.error || "Error al cargar la configuración");
      }

      if (dataCP.ok) {
        setCamposPersonalizados(dataCP.campos || []);
      }
    } catch (err: any) {
      console.error("Error al cargar configuración:", err);
      setErrorCarga(err.message || "Error al conectar con el servidor.");
    } finally {
      setCargando(false);
    }
  }, [tabActiva]);

  useEffect(() => {
    cargarDatos();
  }, [cargarDatos]);

  const actualizarSnapshotPestana = (nuevaConfig: any, pestanaId: string = tabActiva) => {
    setConfigSnapshot(nuevaConfig);
    setSnapshotsPorTab((prev) => ({ ...prev, [pestanaId]: nuevaConfig }));
    setTabsModificadas((prev) => new Set(prev).add(pestanaId));
  };

  // --------------------------------------------------------------------------
  // 4. ACCIONES DE PERSISTENCIA: Borradores, publicación formal y restauración
  // --------------------------------------------------------------------------
  const handleGuardarBorrador = async () => {
    try {
      setGuardando(true);
      const tabsAGuardar = tabsModificadas.size > 0 ? Array.from(tabsModificadas) : [tabActiva];

      for (const tId of tabsAGuardar) {
        const snap = snapshotsPorTab[tId] || (tId === tabActiva ? configSnapshot : null);
        if (!snap) continue;
        const res = await fetch("/api/cambios/configuracion/formulario/configuracion", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            pantalla: "1.3.3.1",
            pestana: tId,
            instantanea: snap,
            motivo: `Guardado de borrador en pestaña ${tId}`,
          }),
        });
        const data = await res.json();
        if (!res.ok) {
          throw new Error(data.error || `No se pudo guardar el borrador en ${tId}.`);
        }
      }

      setTabsModificadas(new Set());
      alert("Configuración de cambios guardada exitosamente.");
    } catch (err: any) {
      console.error("Error al guardar borrador:", err);
      alert(err.message || "Error al guardar borrador.");
    } finally {
      setGuardando(false);
    }
  };

  const pestanaActualInfo = PESTANAS_INFO[tabActiva];

  // --------------------------------------------------------------------------
  // 5. RENDERIZADO VISUAL: Barra de control, pestañas modulares y modales
  // --------------------------------------------------------------------------
  return (
    <div style={{ width: "100%", maxWidth: "100%", overflowX: "auto", backgroundColor: "#f8fafc", minHeight: "100vh", display: "flex", flexDirection: "column", flex: 1 }}>
      <div style={{ padding: "32px 48px 48px 48px", flex: 1, width: "100%", maxWidth: 1650, margin: "0 auto 0 0", boxSizing: "border-box" }}>


      {/* 2. Encabezado con Indicador de Estado */}
      <div
        style={{
          display: "flex",
          justifyContent: "space-between",
          alignItems: "flex-start",
          marginBottom: 16,
          gap: 16,
        }}
      >
        <div>
          <h1 className="titulo-pagina">
            {pestanaActualInfo.titulo}
          </h1>
          <p className="descripcion-pagina">
            {pestanaActualInfo.descripcion}
          </p>
        </div>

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

      {/* Banner de Bloqueo Concurrente si otro usuario está editando */}
      {bloqueadoPorOtro && (
        <div
          style={{
            backgroundColor: "#fee2e2",
            border: "1px solid #fca5a5",
            borderRadius: 8,
            padding: "10px 16px",
            marginBottom: 16,
            display: "flex",
            alignItems: "center",
            gap: 10,
            color: "#991b1b",
            fontSize: 12.5,
          }}
        >
          <span style={{ fontSize: 16 }}>[Bloqueado]</span>
          <span>
            Esta pestaña está actualmente en edición por <strong>{bloqueadoPorOtro}</strong>. La pantalla se encuentra en modo de <strong>solo lectura</strong> para evitar colisiones concurrentes (el bloqueo expira tras 15 min de inactividad).
          </span>
        </div>
      )}

      {/* Contenido de la Pestaña Activa */}
      {cargando ? (
        <div style={{ padding: 48, textAlign: "center", color: "#2563eb", fontWeight: 600 }}>
          Cargando configuración de {pestanaActualInfo.titulo}...
        </div>
      ) : errorCarga ? (
        <div style={{ padding: 24, backgroundColor: "#fee2e2", borderRadius: 8, color: "#991b1b", textAlign: "center" }}>
          {errorCarga}
        </div>
      ) : (
        <div>
          <div style={{ display: tabActiva === "campos" ? "block" : "none" }}>
            <PestanaCampos
              secciones={snapshotsPorTab["campos"]?.secciones || configSnapshot.secciones || []}
              onChangeSecciones={(nuevas) => {
                const actual = snapshotsPorTab["campos"] || configSnapshot;
                actualizarSnapshotPestana({ ...actual, secciones: nuevas }, "campos");
              }}
              camposPersonalizados={camposPersonalizados}
            />
          </div>

          <div style={{ display: tabActiva === "catalogos" ? "block" : "none" }}>
            <PestanaCatalogos />
          </div>

          <div style={{ display: tabActiva === "cuestionario_riesgo" ? "block" : "none" }}>
            <PestanaCuestionarioRiesgo
              config={snapshotsPorTab["cuestionario_riesgo"] || configSnapshot}
              onChangeConfig={(nueva) => {
                actualizarSnapshotPestana(nueva, "cuestionario_riesgo");
              }}
            />
          </div>

        </div>
      )}
      </div>
    </div>
  );
}
