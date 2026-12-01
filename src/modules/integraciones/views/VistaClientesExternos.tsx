"use client";

import { useState } from "react";

interface ClienteExterno {
  id: string;
  dni: string;
  nombres: string;
  apellidos: string;
  correo: string;
  telefono: string;
  direccion: string;
  ubigeo: string;
  fecha_registro: string;
}

interface Extraccion {
  equipo: string;
  total_informado: number;
  truncado: boolean;
  origen: string;
  fecha_extraccion: string;
  clientes: ClienteExterno[];
}

const FORMATOS = [
  { codigo: "xlsx", etiqueta: "Excel" },
  { codigo: "pdf", etiqueta: "PDF" },
  { codigo: "csv", etiqueta: "CSV" },
  { codigo: "json", etiqueta: "JSON" },
] as const;

const URL_API = "/api/integraciones/clientes-externos";

type Resultado = "INSERTADO" | "YA_EXISTE" | "DUPLICADO_LOTE" | "INVALIDO";

interface FilaImportacion {
  fila: number;
  dni: string;
  nombres: string;
  apellidos: string;
  correo_personal: string;
  resultado: Resultado;
  motivo: string | null;
  correo_corporativo: string | null;
}

interface Importacion {
  id_bitacora: number;
  fecha_importacion: string;
  resumen: { recibidos: number; insertados: number; ya_existen: number; duplicados_lote: number; invalidos: number };
  filas: FilaImportacion[];
  credenciales: { fila: number; correo_corporativo: string; clave_temporal: string }[];
}

const RESULTADOS: Record<Resultado, { texto: string; clase: string }> = {
  INSERTADO: { texto: "Ingresado", clase: "insignia-exito" },
  YA_EXISTE: { texto: "Ya existía", clase: "insignia-aviso" },
  DUPLICADO_LOTE: { texto: "Duplicado en el lote", clase: "insignia-aviso" },
  INVALIDO: { texto: "Inválido", clase: "insignia-peligro" },
};

function celdaCsv(valor: string): string {
  const seguro = /^[=+\-@\t\r]/.test(valor) ? `'${valor}` : valor;
  return `"${seguro.replace(/"/g, '""')}"`;
}

function guardarArchivo(blob: Blob, nombre: string) {
  const url = URL.createObjectURL(blob);
  const enlace = document.createElement("a");
  enlace.href = url;
  enlace.download = nombre;
  document.body.appendChild(enlace);
  enlace.click();
  enlace.remove();
  URL.revokeObjectURL(url);
}

export default function VistaClientesExternos() {
  const [datos, setDatos] = useState<Extraccion | null>(null);
  const [cargando, setCargando] = useState(false);
  const [descargando, setDescargando] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [filtro, setFiltro] = useState("");
  const [importando, setImportando] = useState(false);
  const [importacion, setImportacion] = useState<Importacion | null>(null);

  async function importar() {
    if (!window.confirm(
      "Se volverá a consultar la API del Equipo 10 y cada cliente válido se registrará en FlowDesk como Solicitante, " +
      "con correo corporativo y una contraseña temporal. Los que ya existen o vienen repetidos no se registran. ¿Continuar?"
    )) return;
    setImportando(true);
    setError(null);
    try {
      const res = await fetch(`${URL_API}/importar`, { method: "POST", cache: "no-store" });
      const cuerpo = await res.json();
      if (!res.ok) throw new Error(cuerpo.error || "No se pudo importar a los clientes");
      setImportacion(cuerpo);
    } catch (e: any) {
      setError(e.message || "Error de conexión");
    } finally {
      setImportando(false);
    }
  }

  function descargarCredenciales() {
    if (!importacion) return;
    const porFila = new Map(importacion.filas.map((f) => [f.fila, f]));
    const lineas = [
      ["DNI", "Nombres", "Apellidos", "Correo FlowDesk", "Contraseña temporal", "Correo personal"].map(celdaCsv).join(","),
      ...importacion.credenciales.map((c) => {
        const f = porFila.get(c.fila);
        return [f?.dni || "", f?.nombres || "", f?.apellidos || "", c.correo_corporativo, c.clave_temporal, f?.correo_personal || ""]
          .map(celdaCsv)
          .join(",");
      }),
    ];
    guardarArchivo(
      new Blob(["\ufeff" + lineas.join("\r\n")], { type: "text/csv;charset=utf-8" }),
      `credenciales-importacion-${importacion.id_bitacora}.csv`
    );
  }

  async function descargarReporte(idBitacora: number) {
    setError(null);
    try {
      const res = await fetch(`/api/integraciones/bitacora/${idBitacora}/reporte`, { cache: "no-store" });
      if (!res.ok) {
        const cuerpo = await res.json().catch(() => ({}));
        throw new Error(cuerpo.error || "No se pudo generar el reporte");
      }
      guardarArchivo(await res.blob(), `bitacora-${idBitacora}.pdf`);
    } catch (e: any) {
      setError(e.message || "Error de conexión");
    }
  }

  async function consultar() {
    setCargando(true);
    setError(null);
    try {
      const res = await fetch(URL_API, { cache: "no-store" });
      const cuerpo = await res.json();
      if (!res.ok) throw new Error(cuerpo.error || "No se pudo consultar la API externa");
      setDatos(cuerpo);
    } catch (e: any) {
      setError(e.message || "Error de conexión");
    } finally {
      setCargando(false);
    }
  }

  async function descargar(formato: string) {
    setDescargando(formato);
    setError(null);
    try {
      const res = await fetch(`${URL_API}?formato=${formato}`, { cache: "no-store" });
      if (!res.ok) {
        const cuerpo = await res.json().catch(() => ({}));
        throw new Error(cuerpo.error || "No se pudo generar el archivo");
      }
      const nombre = /filename="([^"]+)"/.exec(res.headers.get("content-disposition") || "")?.[1] || `clientes.${formato}`;
      guardarArchivo(await res.blob(), nombre);
    } catch (e: any) {
      setError(e.message || "Error de conexión");
    } finally {
      setDescargando(null);
    }
  }

  const ocupado = cargando || descargando !== null || importando;
  const termino = filtro.trim().toLowerCase();
  const visibles = (datos?.clientes || []).filter(
    (c) => !termino || `${c.dni} ${c.nombres} ${c.apellidos} ${c.correo}`.toLowerCase().includes(termino)
  );

  return (
    <div className="vista-contenedor">
      <div className="cabecera-pagina">
        <h1 className="titulo-pagina">Clientes de empresa externa</h1>
        <p className="descripcion-pagina">
          Lista los clientes de la empresa del Equipo 10 a través de su API. La consulta se hace desde el servidor con una clave
          privada. Consultar o descargar no guarda nada; «Agregar todos a FlowDesk» los registra como Solicitantes, validando
          duplicados. Cada extracción e importación queda en la bitácora.
        </p>
      </div>

      <div className="tarjeta" style={{ padding: 20, marginBottom: 16 }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", gap: 12, flexWrap: "wrap" }}>
          <div style={{ fontSize: 13, color: "#334155", flex: 1, minWidth: 220 }}>
            {datos ? (
              <>
                <strong>{datos.clientes.length}</strong> clientes de <strong>{datos.equipo}</strong> · {datos.origen} · consultado el{" "}
                {new Date(datos.fecha_extraccion).toLocaleString("es-PE")}
              </>
            ) : (
              "La primera consulta puede tardar hasta un minuto si el servidor del otro equipo está inactivo."
            )}
          </div>
          <button type="button" className="boton-primario" onClick={consultar} disabled={ocupado}>
            {cargando ? "Consultando..." : datos ? "Volver a consultar" : "Listar clientes"}
          </button>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: 8, flexWrap: "wrap", marginTop: 14 }}>
          <span style={{ fontSize: 12.5, fontWeight: 600, color: "#475569" }}>Descargar todos:</span>
          {FORMATOS.map((f) => (
            <button key={f.codigo} type="button" className="boton-secundario boton-sm" disabled={ocupado} onClick={() => descargar(f.codigo)}>
              {descargando === f.codigo ? "Generando..." : f.etiqueta}
            </button>
          ))}
          <span style={{ flex: 1 }} />
          <button type="button" className="boton-primario boton-sm" disabled={ocupado} onClick={importar}>
            {importando ? "Agregando..." : "Agregar todos a FlowDesk"}
          </button>
        </div>
      </div>

      {error && <div className="mensaje-error" style={{ marginBottom: 16 }}>{error}</div>}
      {importacion && (
        <div className="tarjeta" style={{ padding: 20, marginBottom: 16 }}>
          <div style={{ display: "flex", justifyContent: "space-between", alignItems: "flex-start", gap: 12, flexWrap: "wrap" }}>
            <div>
              <h2 style={{ margin: 0, fontSize: 15 }}>Resultado de la importación</h2>
              <div style={{ fontSize: 12.5, color: "#64748b", marginTop: 4 }}>
                Registro #{importacion.id_bitacora} de la bitácora · {new Date(importacion.fecha_importacion).toLocaleString("es-PE")}
              </div>
            </div>
            <div style={{ display: "flex", gap: 8, flexWrap: "wrap" }}>
              {importacion.credenciales.length > 0 && (
                <button type="button" className="boton-primario boton-sm" onClick={descargarCredenciales}>
                  Descargar credenciales
                </button>
              )}
              <button type="button" className="boton-secundario boton-sm" onClick={() => descargarReporte(importacion.id_bitacora)}>
                Descargar reporte
              </button>
            </div>
          </div>
          <div style={{ display: "grid", gridTemplateColumns: "repeat(auto-fit, minmax(min(150px, 100%), 1fr))", gap: 10, margin: "14px 0" }}>
            {([
              ["Recibidos", importacion.resumen.recibidos],
              ["Ingresados", importacion.resumen.insertados],
              ["Ya existían", importacion.resumen.ya_existen],
              ["Duplicados en el lote", importacion.resumen.duplicados_lote],
              ["Inválidos", importacion.resumen.invalidos],
            ] as [string, number][]).map(([t, v]) => (
              <div key={t} style={{ border: "1px solid #e2e8f0", borderRadius: 8, padding: "8px 12px" }}>
                <div style={{ fontSize: 11, color: "#64748b", textTransform: "uppercase", fontWeight: 700 }}>{t}</div>
                <div style={{ fontSize: 18, fontWeight: 700 }}>{v}</div>
              </div>
            ))}
          </div>
          {importacion.credenciales.length > 0 && (
            <div className="mensaje-error" style={{ marginBottom: 12, backgroundColor: "#fffbeb", borderColor: "#fcd34d", color: "#92400e" }}>
              Las contraseñas temporales se muestran solo ahora: descargue las credenciales antes de salir de esta pantalla.
              FlowDesk guarda únicamente su hash y cada usuario debe cambiarla en su primer ingreso.
            </div>
          )}
          {importacion.filas.length > 0 && (
            <div className="contenedor-tabla" style={{ overflowX: "auto" }}>
              <table className="tabla-datos" style={{ minWidth: 900 }}>
                <thead>
                  <tr>
                    <th>Fila</th>
                    <th>Resultado</th>
                    <th>DNI</th>
                    <th>Nombre</th>
                    <th>Correo FlowDesk</th>
                    <th>Correo personal</th>
                    <th>Observación</th>
                  </tr>
                </thead>
                <tbody>
                  {importacion.filas.map((f) => (
                    <tr key={f.fila}>
                      <td style={{ fontSize: 12 }}>{f.fila}</td>
                      <td><span className={`insignia ${RESULTADOS[f.resultado].clase}`}>{RESULTADOS[f.resultado].texto}</span></td>
                      <td style={{ fontSize: 12, fontFamily: "monospace" }}>{f.dni || "—"}</td>
                      <td style={{ fontSize: 12.5 }}>{f.nombres} {f.apellidos}</td>
                      <td style={{ fontSize: 12.5 }}>{f.correo_corporativo || "—"}</td>
                      <td style={{ fontSize: 12.5 }}>{f.correo_personal || "—"}</td>
                      <td style={{ fontSize: 12, color: "#475569" }}>{f.motivo || "Registrado como Solicitante"}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      )}

      {datos?.truncado && (
        <div className="mensaje-error" style={{ marginBottom: 16 }}>
          La empresa externa informó {datos.total_informado} clientes; por seguridad se extraen como máximo 5000.
        </div>
      )}

      {datos && (
        datos.clientes.length === 0 ? (
          <div className="estado-vacio">
            <p style={{ margin: 0 }}>La empresa externa no tiene clientes registrados.</p>
          </div>
        ) : (
          <>
            <div className="barra-filtros" style={{ marginBottom: 12 }}>
              <input className="input-base" placeholder="Filtrar por DNI, nombre o correo..." value={filtro}
                onChange={(e) => setFiltro(e.target.value)} style={{ maxWidth: 360 }} aria-label="Filtrar clientes" />
            </div>
            <div className="contenedor-tabla" style={{ overflowX: "auto" }}>
              <table className="tabla-datos" style={{ minWidth: 900 }}>
                <thead>
                  <tr>
                    <th>ID</th>
                    <th>DNI</th>
                    <th>Nombres</th>
                    <th>Apellidos</th>
                    <th>Correo</th>
                    <th>Teléfono</th>
                    <th>Dirección</th>
                    <th>Ubigeo</th>
                    <th>Registro</th>
                  </tr>
                </thead>
                <tbody>
                  {visibles.map((c, i) => (
                    <tr key={`${c.id}-${i}`}>
                      <td style={{ fontSize: 12, fontFamily: "monospace" }}>{c.id}</td>
                      <td style={{ fontSize: 12, fontFamily: "monospace" }}>{c.dni || "—"}</td>
                      <td>{c.nombres}</td>
                      <td>{c.apellidos}</td>
                      <td style={{ fontSize: 12.5 }}>{c.correo}</td>
                      <td style={{ fontSize: 12.5 }}>{c.telefono || "—"}</td>
                      <td style={{ fontSize: 12.5 }}>{c.direccion || "—"}</td>
                      <td style={{ fontSize: 12, fontFamily: "monospace" }}>{c.ubigeo || "—"}</td>
                      <td style={{ fontSize: 12, whiteSpace: "nowrap" }}>
                        {c.fecha_registro ? new Date(c.fecha_registro).toLocaleDateString("es-PE") : "—"}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </>
        )
      )}
    </div>
  );
}
