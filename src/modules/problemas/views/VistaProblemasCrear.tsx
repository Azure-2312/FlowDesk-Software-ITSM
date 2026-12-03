"use client";

import { useState, useEffect, Suspense } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { useMetodosAnalisis, METODO_POR_DEFECTO } from "../components/useMetodosAnalisis";

interface ErrorConocidoItem {
  id_problema: number;
  codigo_problema: string;
  titulo: string;
  descripcion: string;
  id_impacto: number;
  id_urgencia: number;
  metodo_analisis: string | null;
  causa_raiz: string | null;
  solucion_temporal: string | null;
  id_ci_afectado: number | null;
  id_categoria: number | null;
  origen: string | null;
}

interface CategoriaProblema {
  id_categoria: number;
  id_padre: number | null;
  nombre: string;
  activo: boolean;
}

interface OrigenProblema {
  codigo: string;
  nombre: string;
  activo: boolean;
}

interface CiOpcion {
  id_ci: number;
  codigo_ci: string;
  nombre: string;
}

const estiloSelect = {
  width: "100%",
  padding: "8px 12px",
  borderRadius: 6,
  border: "1px solid #cbd5e1",
  fontSize: 13,
} as const;

function FormularioProblemasCrear() {
  const router = useRouter();
  const searchParams = useSearchParams();

  const [titulo, setTitulo] = useState(searchParams.get("titulo") || "");
  const [descripcion, setDescripcion] = useState(searchParams.get("descripcion") || "");
  const [idImpacto, setIdImpacto] = useState<number>(Number(searchParams.get("impacto")) || 2);
  const [idUrgencia, setIdUrgencia] = useState<number>(Number(searchParams.get("urgencia")) || 2);
  const [metodoAnalisis, setMetodoAnalisis] = useState(searchParams.get("metodo") || METODO_POR_DEFECTO);
  const { activos: metodosConfigurados } = useMetodosAnalisis();

  const [idCategoria, setIdCategoria] = useState<string>(searchParams.get("categoria") || "");
  const [origen, setOrigen] = useState<string>(searchParams.get("origen") || "");
  const [idCi, setIdCi] = useState<string>(searchParams.get("ci") || "");
  const [categorias, setCategorias] = useState<CategoriaProblema[]>([]);
  const [origenes, setOrigenes] = useState<OrigenProblema[]>([]);
  const [cis, setCis] = useState<CiOpcion[]>([]);

  const [listaKedb, setListaKedb] = useState<ErrorConocidoItem[]>([]);
  const [cargandoKedb, setCargandoKedb] = useState(false);
  const [idKedbSeleccionado, setIdKedbSeleccionado] = useState<string>("");

  const [guardando, setGuardando] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Cargar errores conocidos para permitir prellenado directo en el formulario
  useEffect(() => {
    async function cargarKedb() {
      setCargandoKedb(true);
      try {
        const res = await fetch("/api/problemas?kedb=true");
        if (res.ok) {
          const data = await res.json();
          if (Array.isArray(data)) setListaKedb(data);
        }
      } catch (err) {
        console.error("Error al cargar KEDB:", err);
      } finally {
        setCargandoKedb(false);
      }
    }
    cargarKedb();

    // Catálogos de clasificación (Problemas → Configuración) y CMDB
    Promise.all([
      fetch("/api/problemas/configuracion/catalogos").then((r) => r.json()).catch(() => ({})),
      fetch("/api/tickets/catalogos").then((r) => r.json()).catch(() => ({})),
    ]).then(([dc, dt]) => {
      setCategorias((dc?.catalogos?.categorias || []).filter((c: CategoriaProblema) => c.activo !== false));
      setOrigenes((dc?.catalogos?.origenes || []).filter((o: OrigenProblema) => o.activo !== false));
      setCis(Array.isArray(dt?.cis) ? dt.cis : []);
    });
  }, []);

  // Categorías agrupadas: cada principal seguida de sus subcategorías
  const categoriasOrdenadas = categorias
    .filter((c) => !c.id_padre)
    .flatMap((padre) => [
      { ...padre, etiqueta: padre.nombre },
      ...categorias
        .filter((h) => h.id_padre === padre.id_categoria)
        .map((h) => ({ ...h, etiqueta: `${padre.nombre} › ${h.nombre}` })),
    ]);

  function aplicarPlantillaKedb(idStr: string) {
    setIdKedbSeleccionado(idStr);
    if (!idStr) return;

    const encontrado = listaKedb.find((k) => String(k.id_problema) === idStr);
    if (!encontrado) return;

    setTitulo(encontrado.titulo);
    setDescripcion(
      `${encontrado.descripcion}\n\n[Causa Raíz Documentada]: ${encontrado.causa_raiz || "N/A"}\n[Solución Temporal (Workaround)]: ${encontrado.solucion_temporal || "N/A"}`
    );
    setIdImpacto(encontrado.id_impacto || 2);
    setIdUrgencia(encontrado.id_urgencia || 2);
    setMetodoAnalisis(encontrado.metodo_analisis || METODO_POR_DEFECTO);
    setIdCategoria(encontrado.id_categoria ? String(encontrado.id_categoria) : "");
    setOrigen(encontrado.origen || "");
    setIdCi(encontrado.id_ci_afectado ? String(encontrado.id_ci_afectado) : "");
  }

  async function registrarProblema(e: React.FormEvent) {
    e.preventDefault();
    if (!titulo.trim() || titulo.trim().length < 5) {
      setError("El título debe tener al menos 5 caracteres.");
      return;
    }
    if (!descripcion.trim() || descripcion.trim().length < 15) {
      setError("La descripción debe tener al menos 15 caracteres.");
      return;
    }
    if (!idCategoria) {
      setError("Selecciona la categoría del problema.");
      return;
    }
    if (!origen) {
      setError("Selecciona el origen del problema.");
      return;
    }

    setGuardando(true);
    setError(null);
    try {
      const res = await fetch("/api/problemas", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          titulo: titulo.trim(),
          descripcion: descripcion.trim(),
          id_impacto: idImpacto,
          id_urgencia: idUrgencia,
          metodo_analisis: metodoAnalisis,
          id_categoria: Number(idCategoria),
          origen,
          id_ci_afectado: idCi ? Number(idCi) : null,
        }),
      });

      const data = await res.json();
      if (!res.ok || data.error) {
        setError(data.error || "No fue posible registrar el problema.");
        return;
      }

      router.push("/plataforma/problemas/mios");
    } catch {
      setError("Error de conexión al registrar el problema.");
    } finally {
      setGuardando(false);
    }
  }

  return (
    <div style={{ padding: "24px 32px", maxWidth: 900, margin: "0 auto" }}>
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-start", marginBottom: 20 }}>
        <div>
          <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 4 }}>
            <span style={{ fontSize: 11, fontWeight: 700, backgroundColor: "#eff6ff", color: "#1d4ed8", border: "1px solid #bfdbfe", padding: "2px 8px", borderRadius: 4 }}>
              Investigación de Problemas (ITIL v4)
            </span>
          </div>
          <h1 className="titulo-pagina">
            Registrar problema
          </h1>
          <p className="descripcion-pagina">
            Iniciación formal de investigación de causa raíz según el proceso ITIL Problem Management.
          </p>
        </div>
        <button
          type="button"
          onClick={() => {
            if (typeof window !== "undefined" && window.history.length > 1) {
              router.back();
            } else {
              router.push("/plataforma/problemas/mios");
            }
          }}
          className="boton-secundario"
        >
          Volver a Mis problemas
        </button>
      </div>

      {/* Banner / Selector de Prellenado desde KEDB */}
      <div
        style={{
          backgroundColor: "#eff6ff",
          border: "1px solid #bfdbfe",
          borderRadius: 8,
          padding: "14px 18px",
          marginBottom: 20,
          display: "flex",
          justifyContent: "space-between",
          alignItems: "center",
          gap: 16,
          flexWrap: "wrap",
        }}
      >
        <div style={{ display: "flex", alignItems: "center", gap: 10 }}>

          <div>
            <div style={{ fontSize: 13, fontWeight: 700, color: "#1e40af" }}>
              Prellenar formulario desde Error Conocido (KEDB)
            </div>
            <div style={{ fontSize: 12, color: "#3b82f6" }}>
              Selecciona un artículo documentado para autocompletar síntomas, severidad y causas.
            </div>
          </div>
        </div>

        <select
          value={idKedbSeleccionado}
          onChange={(e) => aplicarPlantillaKedb(e.target.value)}
          disabled={cargandoKedb || listaKedb.length === 0}
          style={{
            padding: "8px 12px",
            border: "1px solid #93c5fd",
            borderRadius: 6,
            fontSize: 12.5,
            backgroundColor: "#ffffff",
            color: "#1e3a8a",
            fontWeight: 600,
            maxWidth: 340,
          }}
        >
          <option value="">-- Seleccionar Error Conocido --</option>
          {listaKedb.map((k) => (
            <option key={k.id_problema} value={k.id_problema}>
              {k.codigo_problema} - {k.titulo.substring(0, 45)}...
            </option>
          ))}
        </select>
      </div>

      {error && (
        <div style={{ padding: 14, backgroundColor: "#fef2f2", color: "#991b1b", borderRadius: 6, marginBottom: 20 }}>
          {error}
        </div>
      )}

      <form onSubmit={registrarProblema} style={{ backgroundColor: "#ffffff", borderRadius: 8, border: "1px solid #e2e8f0", padding: 24, boxShadow: "0 1px 3px rgba(0,0,0,0.03)" }}>
        <div style={{ marginBottom: 16 }}>
          <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
            Título del problema *
          </label>
          <input
            type="text"
            placeholder="Ej. Caídas recurrentes del servicio de correo corporativo..."
            value={titulo}
            onChange={(e) => setTitulo(e.target.value)}
            style={{
              width: "100%",
              padding: "9px 12px",
              borderRadius: 6,
              border: "1px solid #cbd5e1",
              fontSize: 13.5,
              boxSizing: "border-box",
            }}
            required
          />
        </div>

        <div style={{ marginBottom: 16 }}>
          <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
            Descripción y síntomas observados *
          </label>
          <textarea
            placeholder="Describe detalladamente los síntomas, alcance y condiciones en las que se manifiesta el problema..."
            value={descripcion}
            onChange={(e) => setDescripcion(e.target.value)}
            rows={6}
            style={{
              width: "100%",
              padding: "9px 12px",
              borderRadius: 6,
              border: "1px solid #cbd5e1",
              fontSize: 13.5,
              boxSizing: "border-box",
            }}
            required
          />
        </div>

        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 16, marginBottom: 16 }}>
          <div>
            <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
              Categoría *
            </label>
            <select value={idCategoria} onChange={(e) => setIdCategoria(e.target.value)} style={estiloSelect} required>
              <option value="">Seleccione la categoría...</option>
              {categoriasOrdenadas.map((c) => (
                <option key={c.id_categoria} value={c.id_categoria}>{c.etiqueta}</option>
              ))}
            </select>
          </div>
          <div>
            <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
              Origen *
            </label>
            <select value={origen} onChange={(e) => setOrigen(e.target.value)} style={estiloSelect} required>
              <option value="">Seleccione el origen...</option>
              {origenes.map((o) => (
                <option key={o.codigo} value={o.codigo}>{o.nombre}</option>
              ))}
            </select>
          </div>
        </div>

        <div style={{ marginBottom: 16 }}>
          <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
            Elemento de configuración afectado
          </label>
          <select value={idCi} onChange={(e) => setIdCi(e.target.value)} style={estiloSelect}>
            <option value="">Sin CI (o aún no identificado)</option>
            {cis.map((ci) => (
              <option key={ci.id_ci} value={ci.id_ci}>[{ci.codigo_ci}] {ci.nombre}</option>
            ))}
          </select>
        </div>

        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr", gap: 16, marginBottom: 24 }}>
          <div>
            <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
              Impacto
            </label>
            <select
              value={idImpacto}
              onChange={(e) => setIdImpacto(Number(e.target.value))}
              style={{
                width: "100%",
                padding: "8px 12px",
                borderRadius: 6,
                border: "1px solid #cbd5e1",
                fontSize: 13,
              }}
            >
              <option value={3}>Alto</option>
              <option value={2}>Medio</option>
              <option value={1}>Bajo</option>
            </select>
          </div>

          <div>
            <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
              Urgencia
            </label>
            <select
              value={idUrgencia}
              onChange={(e) => setIdUrgencia(Number(e.target.value))}
              style={{
                width: "100%",
                padding: "8px 12px",
                borderRadius: 6,
                border: "1px solid #cbd5e1",
                fontSize: 13,
              }}
            >
              <option value={3}>Alta</option>
              <option value={2}>Media</option>
              <option value={1}>Baja</option>
            </select>
          </div>

          <div>
            <label style={{ display: "block", fontSize: 12.5, fontWeight: 600, color: "#475569", marginBottom: 6 }}>
              Método de análisis
            </label>
            <select
              value={metodoAnalisis}
              onChange={(e) => setMetodoAnalisis(e.target.value)}
              style={{
                width: "100%",
                padding: "8px 12px",
                borderRadius: 6,
                border: "1px solid #cbd5e1",
                fontSize: 13,
              }}
            >
              {metodosConfigurados.map((m) => (
                <option key={m.codigo} value={m.codigo}>{m.nombre}</option>
              ))}
            </select>
          </div>
        </div>

        <div style={{ display: "flex", justifyContent: "flex-end", gap: 12 }}>
          <button
            type="button"
            onClick={() => {
              if (typeof window !== "undefined" && window.history.length > 1) {
                router.back();
              } else {
                router.push("/plataforma/problemas/mios");
              }
            }}
            className="boton-secundario"
          >
            Cancelar
          </button>
          <button
            type="submit"
            disabled={guardando}
            className="boton-primario"
          >
            {guardando ? "Registrando..." : "Registrar problema"}
          </button>
        </div>
      </form>
    </div>
  );
}

export default function VistaProblemasCrear() {
  return (
    <Suspense fallback={<div style={{ padding: 40, textAlign: "center" }}>Cargando formulario...</div>}>
      <FormularioProblemasCrear />
    </Suspense>
  );
}
