import { exigirVistaPagina } from "@/shared/lib/vistas";
import PestanasVista from "@/shared/components/ui/PestanasVista";
import { PestanaCamposPersonalizadosMesa } from "@/modules/tickets/config/formulario/components/PestanaCamposPersonalizadosMesa";
import VistaFormularioProblemas from "@/modules/problemas/config/formulario/VistaFormularioProblemas";

interface PageProps {
  searchParams?: Promise<{ vista?: string }> | { vista?: string };
}

export default async function PaginaProblemasConfiguracion({ searchParams }: PageProps) {
  const resolvedParams = searchParams ? await searchParams : undefined;
  const { vistaActiva, vistasPermitidas } = await exigirVistaPagina(
    "/plataforma/problemas/configuracion",
    resolvedParams?.vista
  );

  return (
    <div className="space-y-4">
      {vistasPermitidas.length > 1 && (
        <PestanasVista
            vistas={vistasPermitidas}
            vistaActiva={vistaActiva}
            urlBase="/plataforma/problemas/configuracion"
          />
      )}
      {vistaActiva === "campos" && <VistaFormularioProblemas pestanaFija="campos" />}
      {vistaActiva === "personalizados" && (
        <div className="vista-contenedor">
          <PestanaCamposPersonalizadosMesa tipo="problema" />
        </div>
      )}
      {vistaActiva === "listas" && <VistaFormularioProblemas pestanaFija="listas_catalogos" />}
    </div>
  );
}
