"use client";

import { useEffect, useState } from "react";

/** Código del método que se usa si el problema no indica otro (catálogo problema_metodo_analisis). */
export const METODO_POR_DEFECTO = "metodo_5_porques";

export interface MetodoAnalisis {
  codigo: string;
  nombre: string;
  activo: boolean;
}

/**
 * Métodos de análisis configurados en Problemas → Configuración → Listas.
 * `activos` sirve para elegir; `nombreDe` muestra el nombre de cualquier código guardado.
 */
export function useMetodosAnalisis() {
  const [metodos, setMetodos] = useState<MetodoAnalisis[]>([]);

  useEffect(() => {
    fetch("/api/problemas/configuracion/catalogos?catalogo=metodos_analisis")
      .then((r) => (r.ok ? r.json() : null))
      .then((d) => setMetodos((d?.metodos_analisis || []).map((m: any) => ({ codigo: m.codigo, nombre: m.nombre, activo: m.activo !== false }))))
      .catch(() => {});
  }, []);

  const activos = metodos.filter((m) => m.activo);
  const nombreDe = (codigo: string | null | undefined) => (codigo ? metodos.find((m) => m.codigo === codigo)?.nombre ?? codigo : "—");
  return { activos, nombreDe };
}
