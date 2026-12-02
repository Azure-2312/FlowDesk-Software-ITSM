"use client";

import React, { useState, useEffect } from "react";
import TablaDobleScroll from "@/shared/components/ui/TablaDobleScroll";

export interface CampoPersonalizadoMesa {
  id_campo: number;
  entidad: string;
  codigo: string;
  etiqueta: string;
  descripcion?: string;
  tipo: string;
  activo: boolean;
  seccion?: string;
  obligatorio?: string;
  propiedades?: any;
  fecha_creacion?: string;
}

export type EntidadCamposPersonalizados = "incidente" | "solicitud" | "cambio" | "problema";

// Por entidad: la ruta de la API, el nombre en plural y las secciones de su formulario.
const CONFIG_ENTIDAD: Record<EntidadCamposPersonalizados, {
  api: string;
  plural: string;
  secciones: { id: string; label: string }[];
  seccionPorDefecto: string;
}> = {
  incidente: {
    api: "/api/tickets/configuracion/campos-personalizados",
    plural: "Incidentes",
    seccionPorDefecto: "sec_detalle",
    secciones: [
      { id: "sec_identificacion", label: "Sección A — Identificación" },
      { id: "sec_detalle", label: "Sección B — Detalle del Incidente" },
      { id: "sec_severidad", label: "Sección C — Severidad ITIL" },
      { id: "sec_adjuntos", label: "Sección D — Elementos CMDB y Evidencias" },
    ],
  },
  solicitud: {
    api: "/api/tickets/configuracion/campos-personalizados",
    plural: "Solicitudes",
    seccionPorDefecto: "sec_justificacion",
    secciones: [
      { id: "sec_identificacion", label: "Sección A — Identificación del Requerimiento" },
      { id: "sec_justificacion", label: "Sección B — Justificación y Destino" },
      { id: "sec_adjuntos", label: "Sección C — Elemento CMDB y Evidencias" },
    ],
  },
  cambio: {
    api: "/api/cambios/configuracion/campos-personalizados",
    plural: "Cambios",
    seccionPorDefecto: "sec_b",
    secciones: [
      { id: "sec_a", label: "Sección A — Identificación del Cambio" },
      { id: "sec_b", label: "Sección B — Justificación y Descripción Técnica" },
      { id: "sec_c", label: "Sección C — Alcance y Elementos CI (CMDB)" },
      { id: "sec_d", label: "Sección D — Evaluación de Prioridad y Riesgo" },
      { id: "sec_e", label: "Sección E — Programación y Ventana de Mantenimiento" },
      { id: "sec_f", label: "Sección F — Planes Técnicos y Gobernanza CAB" },
      { id: "sec_g", label: "Sección G — Justificación de Emergencia (ECAB)" },
      { id: "sec_h", label: "Sección H — Evidencias y Documentación Técnica" },
    ],
  },
  problema: {
    api: "/api/problemas/configuracion/campos-personalizados",
    plural: "Problemas",
    seccionPorDefecto: "sec_alcance",
    secciones: [
      { id: "sec_identificacion", label: "Sección A — Identificación" },
      { id: "sec_alcance", label: "Sección B — Alcance del Problema" },
      { id: "sec_clasificacion", label: "Sección C — Clasificación y Priorización" },
      { id: "sec_asignacion", label: "Sección D — Asignación Resolutora" },
      { id: "sec_mitigacion", label: "Sección E — Mitigación y Workaround" },
      { id: "sec_adjuntos", label: "Sección F — Evidencias y Adjuntos" },
    ],
  },
};

interface PestanaCamposPersonalizadosMesaProps {
  tipo: EntidadCamposPersonalizados;
  onCampoCreado?: () => void;
}

export const PestanaCamposPersonalizadosMesa: React.FC<PestanaCamposPersonalizadosMesaProps> = ({
  tipo,
  onCampoCreado,
}) => {
  const [campos, setCampos] = useState<CampoPersonalizadoMesa[]>([]);
  const [cargando, setCargando] = useState(true);
  const [modalAbierto, setModalAbierto] = useState(false);
  const [guardando, setGuardando] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [mensajeExito, setMensajeExito] = useState<string | null>(null);

  // Formulario del nuevo campo
  const [nuevoTipo, setNuevoTipo] = useState<string>("texto_corto");
  const [nuevaEtiqueta, setNuevaEtiqueta] = useState<string>("");
  const [nuevoCodigo, setNuevoCodigo] = useState<string>("");
  const [nuevaAyuda, setNuevaAyuda] = useState<string>("");
  const [nuevasOpciones, setNuevasOpciones] = useState<string>("");
  const { api, plural, secciones: seccionesDisponibles, seccionPorDefecto } = CONFIG_ENTIDAD[tipo];
  const [nuevaSeccion, setNuevaSeccion] = useState<string>(seccionPorDefecto);
  const [nuevoObligatorio, setNuevoObligatorio] = useState<string>("no");

  const cargarCampos = async () => {
    setCargando(true);
    try {
      const res = await fetch(`${api}?entidad=${tipo}`);
      const data = await res.json();
      if (data.ok && data.campos) {
        setCampos(data.campos);
      }
    } catch {
      setError("Error al cargar los campos personalizados.");
    } finally {
      setCargando(false);
    }
  };

  useEffect(() => {
    cargarCampos();
  }, [tipo]);

  // Generar código slug a partir de la etiqueta
  const handleEtiquetaChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const val = e.target.value;
    setNuevaEtiqueta(val);
    const slug = val
      .toLowerCase()
      .trim()
      .normalize("NFD")
      .replace(/[\u0300-\u036f]/g, "")
      .replace(/[^a-z0-9_]/g, "_")
      .replace(/_+/g, "_");
    setNuevoCodigo(`cf_${slug}`);
  };

  const handleCrearCampo = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!nuevaEtiqueta.trim() || !nuevoCodigo.trim()) {
      setError("La etiqueta y el código del campo son obligatorios.");
      return;
    }

    setGuardando(true);
    setError(null);

    const opcionesArray = nuevoTipo === "lista_seleccion"
      ? nuevasOpciones
          .split("\n")
          .map((o) => o.trim())
          .filter(Boolean)
      : [];

    try {
      const res = await fetch(api, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          entidad: tipo,
          codigo: nuevoCodigo,
          etiqueta: nuevaEtiqueta,
          descripcion: nuevaAyuda,
          tipo: nuevoTipo,
          seccion: nuevaSeccion,
          obligatorio: nuevoObligatorio,
          propiedades: {
            opciones: opcionesArray,
          },
        }),
      });

      const data = await res.json();
      if (!res.ok) {
        setError(data.error || "No se pudo registrar el campo.");
        return;
      }

      setMensajeExito(`Campo personalizado "${nuevaEtiqueta}" creado exitosamente.`);
      setTimeout(() => setMensajeExito(null), 3500);
      setModalAbierto(false);

      // Limpiar
      setNuevaEtiqueta("");
      setNuevoCodigo("");
      setNuevaAyuda("");
      setNuevasOpciones("");

      await cargarCampos();
      if (onCampoCreado) onCampoCreado();
    } catch {
      setError("Error de red al crear el campo.");
    } finally {
      setGuardando(false);
    }
  };

  const handleToggleActivo = async (idCampo: number, activoActual: boolean, etiqueta: string) => {
    try {
      const res = await fetch(api, {
        method: "PUT",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          id_campo: idCampo,
          activo: !activoActual,
        }),
      });
      const data = await res.json();
      if (!res.ok) {
        alert(data.error || "No se pudo actualizar el estado del campo.");
        return;
      }
      setMensajeExito(`Campo "${etiqueta}" ${!activoActual ? "habilitado" : "deshabilitado"} exitosamente.`);
      setTimeout(() => setMensajeExito(null), 3000);
      await cargarCampos();
      if (onCampoCreado) onCampoCreado();
    } catch {
      alert("Error al actualizar el estado del campo.");
    }
  };

  const handleEliminarCampo = async (idCampo: number, etiqueta: string) => {
    if (!window.confirm(`¿Está seguro de eliminar el campo personalizado "${etiqueta}"?`)) {
      return;
    }

    try {
      const res = await fetch(`${api}?id=${idCampo}`, {
        method: "DELETE",
      });
      const data = await res.json();
      if (!res.ok) {
        alert(data.error || "No se pudo eliminar el campo.");
        return;
      }
      setMensajeExito(`Campo "${etiqueta}" eliminado.`);
      setTimeout(() => setMensajeExito(null), 3500);
      await cargarCampos();
      if (onCampoCreado) onCampoCreado();
    } catch {
      alert("Error al eliminar el campo.");
    }
  };

  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
      {/* Notificaciones */}
      {mensajeExito && (
        <div style={{ backgroundColor: "#f0fdf4", border: "1px solid #bbf7d0", color: "#166534", padding: "10px 14px", borderRadius: 8, fontSize: 13, fontWeight: 500 }}>
          {mensajeExito}
        </div>
      )}
      {error && <div className="mensaje-error">{error}</div>}

      {/* Cabecera de la Pestaña */}
      <div
        className="tarjeta"
        style={{
          padding: "16px 20px",
          backgroundColor: "#ffffff",
          border: "1px solid #e2e8f0",
          borderRadius: 8,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          flexWrap: "wrap",
          gap: 12,
        }}
      >
        <div>
          <h2 style={{ fontSize: 16, fontWeight: 700, margin: "0 0 4px 0", color: "#0f172a" }}>
            Biblioteca de Campos Personalizados ({plural})
          </h2>
          <p style={{ margin: 0, fontSize: 12.5, color: "#64748b" }}>
            Defina atributos institucionales propios para complementar los campos normativos ITIL. Los campos creados aquí se integran automáticamente en la pestaña de Campos para ordenarlos a gusto.
          </p>
        </div>

        <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
          <span style={{ fontSize: 12, color: "#64748b", fontWeight: 600 }}>
            {campos.length} / 30 campos creados
          </span>
          <button
            type="button"
            className="boton-primario"
            onClick={() => setModalAbierto(true)}
          >
            Nuevo Campo Personalizado
          </button>
        </div>
      </div>

      {/* Tabla de Campos Personalizados */}
      <div className="contenedor-tabla" style={{ backgroundColor: "#ffffff", padding: 8 }}>
        <TablaDobleScroll>
          <table className="tabla-datos" style={{ minWidth: 850 }}>
          <thead>
            <tr>
              <th>Etiqueta Visible</th>
              <th>Código Interno</th>
              <th>Tipo de Control</th>
              <th>Sección Asignada</th>
              <th>Obligatoriedad</th>
              <th>Estado</th>
              <th style={{ textAlign: "right" }}>Acciones</th>
            </tr>
          </thead>
          <tbody>
            {cargando ? (
              <tr>
                <td colSpan={7} style={{ textAlign: "center", padding: 30, color: "#64748b" }}>
                  Cargando campos personalizados...
                </td>
              </tr>
            ) : campos.length === 0 ? (
              <tr>
                <td colSpan={7} className="celda-vacia">
                  <div style={{ fontSize: 13, fontWeight: 600, color: "#334155", marginBottom: 4 }}>
                    No hay campos personalizados registrados para {plural.toLowerCase()}.
                  </div>
                  <div style={{ fontSize: 12, color: "#94a3b8" }}>
                    Haga clic en "Nuevo Campo Personalizado" para añadir campos específicos a su organización.
                  </div>
                </td>
              </tr>
            ) : (
              campos.map((c) => (
                <tr key={c.id_campo}>
                  <td style={{ fontWeight: 600, color: "#0f172a" }}>{c.etiqueta}</td>
                  <td><code style={{ fontSize: 11.5, color: "#2563eb" }}>{c.codigo}</code></td>
                  <td>
                    <span style={{ fontSize: 12, textTransform: "capitalize" }}>
                      {c.tipo.replace("_", " ")}
                    </span>
                  </td>
                  <td style={{ fontSize: 12, color: "#475569" }}>
                    {seccionesDisponibles.find((s) => s.id === c.seccion)?.label || c.seccion || "Detalle"}
                  </td>
                  <td>
                    <span
                      style={{
                        padding: "2px 8px",
                        borderRadius: 4,
                        fontSize: 11,
                        fontWeight: 600,
                        backgroundColor: c.obligatorio === "si" ? "#fef2f2" : "#f1f5f9",
                        color: c.obligatorio === "si" ? "#b91c1c" : "#475569",
                        border: `1px solid ${c.obligatorio === "si" ? "#fca5a5" : "#cbd5e1"}`,
                      }}
                    >
                      {c.obligatorio === "si" ? "Obligatorio" : "Opcional"}
                    </span>
                  </td>
                  <td>
                    <span
                      style={{
                        padding: "2px 8px",
                        borderRadius: 4,
                        fontSize: 11,
                        fontWeight: 600,
                        backgroundColor: c.activo ? "#f0fdf4" : "#f8fafc",
                        color: c.activo ? "#166534" : "#94a3b8",
                      }}
                    >
                      {c.activo ? "Activo" : "Inactivo"}
                    </span>
                  </td>
                  <td style={{ textAlign: "right" }}>
                    <div style={{ display: "inline-flex", gap: 6, alignItems: "center" }}>
                      <button
                        type="button"
                        onClick={() => handleToggleActivo(c.id_campo, c.activo, c.etiqueta)}
                        className="boton-secundario boton-sm"
                        title={c.activo ? "Deshabilitar campo" : "Habilitar campo"}
                      >
                        {c.activo ? "Deshabilitar" : "Habilitar"}
                      </button>
                      <button className="boton-peligro boton-sm"
                        type="button"
                        onClick={() => handleEliminarCampo(c.id_campo, c.etiqueta)}
                        title="Eliminar campo personalizado"
                      >
                        Eliminar
                      </button>
                    </div>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
        </TablaDobleScroll>
      </div>

      {/* Modal para Crear Nuevo Campo */}
      {modalAbierto && (
        <div
          style={{
            position: "fixed",
            inset: 0,
            backgroundColor: "rgba(15, 23, 42, 0.65)",
            backdropFilter: "blur(4px)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            zIndex: 9999,
            padding: 16,
          }}
          onClick={() => setModalAbierto(false)}
        >
          <div
            style={{
              backgroundColor: "#ffffff",
              borderRadius: 12,
              border: "1px solid #cbd5e1",
              boxShadow: "0 20px 25px -5px rgba(0, 0, 0, 0.2)",
              width: "100%",
              maxWidth: 540,
              overflow: "hidden",
            }}
            onClick={(e) => e.stopPropagation()}
          >
            <div
              style={{
                padding: "16px 20px",
                borderBottom: "1px solid #e2e8f0",
                backgroundColor: "#f8fafc",
                display: "flex",
                justifyContent: "space-between",
                alignItems: "center",
              }}
            >
              <div>
                <h3 style={{ margin: 0, fontSize: 16, fontWeight: 700, color: "#0f172a" }}>
                  Crear Campo Personalizado para {plural}
                </h3>
                <p style={{ margin: "2px 0 0 0", fontSize: 12, color: "#64748b" }}>
                  Defina las propiedades y la sección del formulario donde se incorporará.
                </p>
              </div>
              <button className="boton-icono boton-sm"
                type="button"
                onClick={() => setModalAbierto(false)}
              >
                ×
              </button>
            </div>

            <form onSubmit={handleCrearCampo} style={{ padding: 20, display: "flex", flexDirection: "column", gap: 13 }}>
              <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12 }}>
                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                    Etiqueta Visible *
                  </label>
                  <input
                    type="text"
                    className="input-base"
                    placeholder="Ej. Sede de Atención"
                    value={nuevaEtiqueta}
                    onChange={handleEtiquetaChange}
                    required
                  />
                </div>

                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                    Código Interno (Slug)
                  </label>
                  <input
                    type="text"
                    className="input-base"
                    value={nuevoCodigo}
                    onChange={(e) => setNuevoCodigo(e.target.value.toLowerCase())}
                    required
                  />
                </div>
              </div>

              <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 12 }}>
                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                    Tipo de Dato / Control *
                  </label>
                  <select
                    className="input-base"
                    value={nuevoTipo}
                    onChange={(e) => setNuevoTipo(e.target.value)}
                  >
                    <option value="texto_corto">Texto Corto</option>
                    <option value="texto_largo">Texto Multilínea (Área)</option>
                    <option value="numero">Numérico</option>
                    <option value="fecha">Fecha</option>
                    <option value="lista_seleccion">Lista Desplegable</option>
                    <option value="casilla">Casilla (Sí/No)</option>
                  </select>
                </div>

                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                    Sección de Destino *
                  </label>
                  <select
                    className="input-base"
                    value={nuevaSeccion}
                    onChange={(e) => setNuevaSeccion(e.target.value)}
                  >
                    {seccionesDisponibles.map((s) => (
                      <option key={s.id} value={s.id}>{s.label}</option>
                    ))}
                  </select>
                </div>
              </div>

              {nuevoTipo === "lista_seleccion" && (
                <div>
                  <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                    Opciones de la Lista (una por línea) *
                  </label>
                  <textarea
                    className="input-base"
                    rows={3}
                    placeholder={"Opción 1\nOpción 2\nOpción 3"}
                    value={nuevasOpciones}
                    onChange={(e) => setNuevasOpciones(e.target.value)}
                    required
                  />
                </div>
              )}

              <div>
                <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                  Instrucción de Ayuda / Tooltip
                </label>
                <input
                  type="text"
                  className="input-base"
                  placeholder="Texto explicativo para orientar al usuario al llenar el campo..."
                  value={nuevaAyuda}
                  onChange={(e) => setNuevaAyuda(e.target.value)}
                />
              </div>

              <div>
                <label style={{ fontSize: 12.5, fontWeight: 700, color: "#1e293b", display: "block", marginBottom: 4 }}>
                  Obligatoriedad Inicial
                </label>
                <select
                  className="input-base"
                  value={nuevoObligatorio}
                  onChange={(e) => setNuevoObligatorio(e.target.value)}
                >
                  <option value="no">Opcional</option>
                  <option value="si">Obligatorio al registrar</option>
                  <option value="condicional">Condicional</option>
                </select>
              </div>

              <div style={{ display: "flex", justifyContent: "flex-end", gap: 10, borderTop: "1px solid #e2e8f0", paddingTop: 14 }}>
                <button
                  type="button"
                  className="boton-secundario"
                  onClick={() => setModalAbierto(false)}
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  className="boton-primario"
                  disabled={guardando}
                >
                  {guardando ? "Creando..." : "Crear Campo"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};
