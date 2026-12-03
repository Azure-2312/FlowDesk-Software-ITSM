import { Suspense } from "react";
import { exigirVistaPagina } from "@/shared/lib/vistas";
import PaginaCatalogo from "@/modules/servicios/catalogo/VistaCatalogoServicios";

interface PageProps {
  searchParams?: Promise<{ vista?: string; tipo?: string; [key: string]: any }> | { vista?: string; tipo?: string; [key: string]: any };
}

// Catálogo para consultar los servicios y elegir uno para abrir un ticket.
// La configuración está en "Servicios del catálogo", "Categorías del catálogo" y "Asignaciones".
export default async function PaginaServiciosCatalogo({ searchParams }: PageProps) {
  const resolvedParams = searchParams ? await searchParams : undefined;
  await exigirVistaPagina("/plataforma/servicios/catalogo", resolvedParams?.vista);

  return (
    <Suspense fallback={<div className="p-8 text-center text-slate-500">Cargando catálogo...</div>}>
      <PaginaCatalogo />
    </Suspense>
  );
}
