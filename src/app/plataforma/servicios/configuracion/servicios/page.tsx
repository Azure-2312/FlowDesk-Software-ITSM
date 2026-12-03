import { Suspense } from "react";
import { exigirVistaPagina } from "@/shared/lib/vistas";
import PestanasVista from "@/shared/components/ui/PestanasVista";
import { VistaCatalogoServicios } from "@/modules/servicios/config/servicios/page";

const URL_BASE = "/plataforma/servicios/configuracion/servicios";

interface PageProps {
  searchParams?: Promise<{ vista?: string }> | { vista?: string };
}

// Crear y editar los servicios del catálogo (de incidentes y de solicitudes).
export default async function PaginaServiciosDelCatalogo({ searchParams }: PageProps) {
  const resolvedParams = searchParams ? await searchParams : undefined;
  const { vistaActiva, vistasPermitidas } = await exigirVistaPagina(URL_BASE, resolvedParams?.vista);

  return (
    <div className="space-y-4">
      {vistasPermitidas.length > 1 && (
        <PestanasVista vistas={vistasPermitidas} vistaActiva={vistaActiva} urlBase={URL_BASE} />
      )}
      <Suspense fallback={<div className="p-8 text-center text-slate-500">Cargando servicios...</div>}>
        {vistaActiva === "incidentes" && <VistaCatalogoServicios key="incidentes" tipoForzado={1} />}
        {vistaActiva === "solicitudes" && <VistaCatalogoServicios key="solicitudes" tipoForzado={2} />}
        {vistaActiva === "nuevo" && <VistaCatalogoServicios key="nuevo" vistaForzada="nuevo" />}
      </Suspense>
    </div>
  );
}
