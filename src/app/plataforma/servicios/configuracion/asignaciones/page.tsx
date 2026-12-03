import { exigirVistaPagina } from "@/shared/lib/vistas";
import PestanasVista from "@/shared/components/ui/PestanasVista";
import AsignacionesCatalogo from "@/modules/servicios/config/servicios/AsignacionesCatalogo";

const URL_BASE = "/plataforma/servicios/configuracion/asignaciones";

interface PageProps {
  searchParams?: Promise<{ vista?: string }> | { vista?: string };
}

// Asignar cada categoría a incidentes o solicitudes, y cada servicio a una categoría.
export default async function PaginaAsignacionesDelCatalogo({ searchParams }: PageProps) {
  const resolvedParams = searchParams ? await searchParams : undefined;
  const { vistaActiva, vistasPermitidas } = await exigirVistaPagina(URL_BASE, resolvedParams?.vista);

  return (
    <div className="space-y-4">
      {vistasPermitidas.length > 1 && (
        <PestanasVista vistas={vistasPermitidas} vistaActiva={vistaActiva} urlBase={URL_BASE} />
      )}
      <AsignacionesCatalogo vista={vistaActiva as "categorias-tipo" | "servicios-categoria"} />
    </div>
  );
}
