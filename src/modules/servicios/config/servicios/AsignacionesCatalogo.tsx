"use client";

import { useEffect, useMemo, useState } from "react";

// Asignaciones del catálogo:
//  - "categorias-tipo": a qué tipo de ticket pertenece cada categoría (incidente o solicitud).
//  - "servicios-categoria": en qué categoría está cada servicio. Solo se ofrecen
//    categorías activas del mismo tipo que el servicio; al moverlo, su código se renumera.

type Vista = "categorias-tipo" | "servicios-categoria";

interface CategoriaFila {
  id_categoria: number;
  id_tipo_ticket: number;
  nombre: string;
  codigo_corto: string;
  estado_registro: boolean;
  total_servicios: number;
}

interface ServicioFila {
  id_servicio: number;
  codigo_servicio: string;
  nombre: string;
  id_tipo_ticket: number;
  id_categoria: number | null;
  estado_registro: boolean;
}

const TIPOS = [
  { id: 1, nombre: "Incidente" },
  { id: 2, nombre: "Solicitud" },
];

export default function AsignacionesCatalogo({ vista }: { vista: Vista }) {
  const [categorias, setCategorias] = useState<CategoriaFila[]>([]);
  const [servicios, setServicios] = useState<ServicioFila[]>([]);
  const [cargando, setCargando] = useState(true);
  const [guardandoId, setGuardandoId] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [mensaje, setMensaje] = useState<string | null>(null);
  const [filtroTipo, setFiltroTipo] = useState<string>("todos");
  const [busqueda, setBusqueda] = useState("");

  async function cargar() {
    setCargando(true);
    setError(null);
    try {
      const [rc, rs] = await Promise.all([
        fetch("/api/servicios/categorias"),
        vista === "servicios-categoria" ? fetch("/api/servicios?estado=todos") : Promise.resolve(null),
      ]);
      const dc = await rc.json();
      if (!rc.ok) throw new Error(dc.error || "No se pudieron cargar las categorías.");
      setCategorias(dc.categorias || []);
      if (rs) {
        const ds = await rs.json();
        if (!rs.ok) throw new Error(ds.error || "No se pudieron cargar los servicios.");
        setServicios(Array.isArray(ds) ? ds : ds.servicios || []);
      }
    } catch (e: any) {
      setError(e?.message || "Error de conexión.");
    } finally {
      setCargando(false);
    }
  }

  useEffect(() => {
    setMensaje(null);
    cargar();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [vista]);

  async function guardar(url: string, cuerpo: object, clave: string, exito: string) {
    setGuardandoId(clave);
    setError(null);
    setMensaje(null);
    try {
      const res = await fetch(url, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(cuerpo),
      });
      const datos = await res.json().catch(() => ({}));
      if (!res.ok) {
        setError(datos.error || "No se pudo guardar el cambio.");
        return;
      }
      setMensaje(exito);
      await cargar();
    } catch {
      setError("Error de conexión al guardar.");
    } finally {
      setGuardandoId(null);
    }
  }

  const nombreCategoria = useMemo(() => {
    const m = new Map<number, string>();
    categorias.forEach((c) => m.set(c.id_categoria, c.nombre));
    return m;
  }, [categorias]);

  const texto = busqueda.trim().toLowerCase();
  const categoriasVisibles = categorias.filter(
    (c) =>
      (filtroTipo === "todos" || String(c.id_tipo_ticket) === filtroTipo) &&
      (!texto || c.nombre.toLowerCase().includes(texto) || (c.codigo_corto || "").toLowerCase().includes(texto))
  );
  const serviciosVisibles = servicios.filter(
    (s) =>
      (filtroTipo === "todos" || String(s.id_tipo_ticket) === filtroTipo) &&
      (!texto || s.nombre.toLowerCase().includes(texto) || s.codigo_servicio.toLowerCase().includes(texto))
  );

  return (
    <div className="vista-contenedor">
      <div className="cabecera-pagina">
        <h1 className="titulo-pagina">
          {vista === "categorias-tipo" ? "Categorías por tipo de ticket" : "Servicios por categoría"}
        </h1>
        <p className="descripcion-pagina">
          {vista === "categorias-tipo"
            ? "Indica si cada categoría agrupa servicios de incidentes o de solicitudes. Solo se puede cambiar mientras la categoría no tenga servicios ni tickets."
            : "Mueve cada servicio a una categoría de su mismo tipo de ticket. Al moverlo, su código se renumera con la categoría nueva."}
        </p>
      </div>

      {error && <div className="mensaje-error">{error}</div>}
      {mensaje && <div className="mensaje-exito">{mensaje}</div>}

      <div style={{ display: "flex", gap: 12, flexWrap: "wrap", marginBottom: 16 }}>
        <select className="input-base" style={{ width: "auto" }} value={filtroTipo} onChange={(e) => setFiltroTipo(e.target.value)}>
          <option value="todos">Incidentes y solicitudes</option>
          <option value="1">Solo incidentes</option>
          <option value="2">Solo solicitudes</option>
        </select>
        <input
          className="input-base"
          style={{ maxWidth: 320 }}
          placeholder={vista === "categorias-tipo" ? "Buscar categoría o código..." : "Buscar servicio o código..."}
          value={busqueda}
          onChange={(e) => setBusqueda(e.target.value)}
        />
      </div>

      {cargando ? (
        <div className="estado-vacio">Cargando...</div>
      ) : vista === "categorias-tipo" ? (
        <div className="contenedor-tabla">
          <table className="tabla" style={{ width: "100%" }}>
            <thead>
              <tr>
                <th>Código</th>
                <th>Categoría</th>
                <th style={{ textAlign: "center" }}>Servicios</th>
                <th>Estado</th>
                <th style={{ width: 200 }}>Tipo de ticket</th>
              </tr>
            </thead>
            <tbody>
              {categoriasVisibles.length === 0 && (
                <tr>
                  <td colSpan={5} className="estado-vacio">No hay categorías con este filtro.</td>
                </tr>
              )}
              {categoriasVisibles.map((c) => {
                const clave = `c${c.id_categoria}`;
                const conServicios = c.total_servicios > 0;
                return (
                  <tr key={c.id_categoria}>
                    <td>{c.codigo_corto}</td>
                    <td>{c.nombre}</td>
                    <td style={{ textAlign: "center" }}>{c.total_servicios}</td>
                    <td>{c.estado_registro ? "Activa" : "Inactiva"}</td>
                    <td>
                      <select
                        className="input-base"
                        value={c.id_tipo_ticket}
                        disabled={conServicios || guardandoId !== null}
                        title={conServicios ? "Tiene servicios: muévalos primero a otra categoría" : undefined}
                        onChange={(e) =>
                          guardar(
                            `/api/servicios/categorias/${c.id_categoria}`,
                            { id_tipo_ticket: Number(e.target.value) },
                            clave,
                            `La categoría "${c.nombre}" ahora es de ${e.target.value === "1" ? "incidentes" : "solicitudes"}.`
                          )
                        }
                      >
                        {TIPOS.map((t) => (
                          <option key={t.id} value={t.id}>{t.nombre}</option>
                        ))}
                      </select>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      ) : (
        <div className="contenedor-tabla">
          <table className="tabla" style={{ width: "100%" }}>
            <thead>
              <tr>
                <th>Código</th>
                <th>Servicio</th>
                <th>Tipo</th>
                <th>Estado</th>
                <th style={{ width: 280 }}>Categoría</th>
              </tr>
            </thead>
            <tbody>
              {serviciosVisibles.length === 0 && (
                <tr>
                  <td colSpan={5} className="estado-vacio">No hay servicios con este filtro.</td>
                </tr>
              )}
              {serviciosVisibles.map((s) => {
                const opciones = categorias.filter(
                  (c) => c.id_tipo_ticket === s.id_tipo_ticket && (c.estado_registro || c.id_categoria === s.id_categoria)
                );
                return (
                  <tr key={s.id_servicio}>
                    <td>{s.codigo_servicio}</td>
                    <td>{s.nombre}</td>
                    <td>{s.id_tipo_ticket === 1 ? "Incidente" : "Solicitud"}</td>
                    <td>{s.estado_registro ? "Activo" : "Inactivo"}</td>
                    <td>
                      <select
                        className="input-base"
                        value={s.id_categoria ?? ""}
                        disabled={guardandoId !== null}
                        onChange={(e) =>
                          guardar(
                            `/api/servicios/${s.id_servicio}`,
                            { id_categoria: Number(e.target.value) },
                            `s${s.id_servicio}`,
                            `"${s.nombre}" se movió a la categoría "${nombreCategoria.get(Number(e.target.value)) || ""}".`
                          )
                        }
                      >
                        {!s.id_categoria && <option value="">Sin categoría</option>}
                        {opciones.map((c) => (
                          <option key={c.id_categoria} value={c.id_categoria}>
                            {c.nombre}{c.estado_registro ? "" : " (inactiva)"}
                          </option>
                        ))}
                      </select>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
