"use client";

import { useEffect, useState, useCallback } from "react";

import { PestanaMatrizAutoridad } from "./components/PestanaMatrizAutoridad";

const PESTANA = "matriz_autoridad";
const TITULO = "Matriz de autoridad";

interface VistaTiposRequisitosProps {
  pestanaFija: typeof PESTANA;
}

export default function ConfiguracionTiposRequisitosPage({ pestanaFija }: VistaTiposRequisitosProps) {
  const [cargando, setCargando] = useState(true);
  const [errorCarga, setErrorCarga] = useState<string | null>(null);
  const [guardando, setGuardando] = useState<boolean>(false);
  const [configSnapshot, setConfigSnapshot] = useState<any>({});

  const cargarDatos = useCallback(async () => {
    try {
      setCargando(true);
      setErrorCarga(null);

      const res = await fetch(`/api/cambios/configuracion/tipos-requisitos/configuracion?pestana=${pestanaFija}`);
      if (!res.ok) throw new Error("Error al obtener la configuración del servidor");
      const data = await res.json();

      setConfigSnapshot(data.borrador?.instantanea || data.version_publicada?.instantanea || {});
    } catch (err: any) {
      setErrorCarga(err.message || "Error al cargar configuración");
    } finally {
      setCargando(false);
    }
  }, [pestanaFija]);

  useEffect(() => {
    cargarDatos();
  }, [cargarDatos]);

  // Guarda el borrador y lo publica en el mismo paso.
  const handleGuardarConfiguracion = async () => {
    try {
      setGuardando(true);

      const resBorrador = await fetch("/api/cambios/configuracion/tipos-requisitos/configuracion", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          accion: "guardar_borrador",
          pestana: pestanaFija,
          instantanea: configSnapshot,
          motivo: "Guardado directo de la matriz de autoridad",
        }),
      });
      if (!resBorrador.ok) throw new Error("Error al guardar la matriz de autoridad");

      await fetch("/api/cambios/configuracion/tipos-requisitos/configuracion", {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          pestana: pestanaFija,
          motivo: "Actualización de la matriz de autoridad",
          impacto_resumen: `Publicación en Submódulo 1.3.3.2 (${TITULO})`,
        }),
      });

      alert("Matriz de autoridad guardada exitosamente.");
      await cargarDatos();
    } catch (err: any) {
      alert("Error: " + err.message);
    } finally {
      setGuardando(false);
    }
  };

  return (
    <div style={{ backgroundColor: "#f8fafc", minHeight: "100vh", display: "flex", flexDirection: "column", flex: 1, width: "100%" }}>
      <div style={{ width: "100%", maxWidth: 1400, margin: "0 auto 0 0", padding: "28px 32px 32px 32px", flex: 1, boxSizing: "border-box" }}>
        <div style={{
          display: "flex",
          justifyContent: "space-between",
          alignItems: "flex-start",
          gap: 16,
          marginBottom: 16
        }}>
          <div>
            <h1 className="titulo-pagina">{TITULO}</h1>
            <p className="descripcion-pagina">
              Asignación jerárquica de etapas de aprobación según riesgo, criticidad y condiciones técnicas.
            </p>
          </div>

          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <button
              type="button"
              onClick={handleGuardarConfiguracion}
              disabled={guardando}
              className="boton-primario"
              style={{ flexShrink: 0 }}
            >
              {guardando ? "Guardando..." : "Guardar Configuración"}
            </button>
          </div>
        </div>

        {cargando ? (
          <div style={{ padding: 48, textAlign: "center", color: "#64748b", backgroundColor: "#ffffff", borderRadius: 8, border: "1px solid #cbd5e1" }}>
            Cargando configuración de {TITULO}...
          </div>
        ) : errorCarga ? (
          <div style={{ padding: 24, backgroundColor: "#fee2e2", color: "#991b1b", borderRadius: 8, border: "1px solid #fecaca" }}>
            <strong>Error al cargar pestaña:</strong> {errorCarga}
          </div>
        ) : (
          <PestanaMatrizAutoridad config={configSnapshot} onChange={setConfigSnapshot} />
        )}
      </div>
    </div>
  );
}
