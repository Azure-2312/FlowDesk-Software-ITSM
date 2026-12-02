import { exigirVistaPagina } from "@/shared/lib/vistas";
import PestanasVista from "@/shared/components/ui/PestanasVista";
import { PestanaCamposPersonalizadosMesa } from "@/modules/tickets/config/formulario/components/PestanaCamposPersonalizadosMesa";
import VistaFormularioCambio from "@/modules/cambios/config/formulario/VistaFormularioCambio";
import VistaTiposRequisitos from "@/modules/cambios/config/tipos-requisitos/VistaTiposRequisitos";

interface PageProps {
  searchParams?: Promise<{ vista?: string }> | { vista?: string };
}

export default async function PaginaCambiosConfiguracion({ searchParams }: PageProps) {
  const resolvedParams = searchParams ? await searchParams : undefined;
  const { vistaActiva, vistasPermitidas } = await exigirVistaPagina(
    "/plataforma/cambios/configuracion",
    resolvedParams?.vista
  );

  return (
    <div className="space-y-4">
      {vistasPermitidas.length > 1 && (
        <PestanasVista
            vistas={vistasPermitidas}
            vistaActiva={vistaActiva}
            urlBase="/plataforma/cambios/configuracion"
          />
      )}
      {vistaActiva === "campos" && <VistaFormularioCambio pestanaFija="campos" />}
      {vistaActiva === "personalizados" && (
        <div className="vista-contenedor">
          <PestanaCamposPersonalizadosMesa tipo="cambio" />
        </div>
      )}
      {vistaActiva === "listas" && <VistaFormularioCambio pestanaFija="catalogos" />}
      {vistaActiva === "riesgo" && <VistaFormularioCambio pestanaFija="cuestionario_riesgo" />}
      {vistaActiva === "autoridad" && <VistaTiposRequisitos pestanaFija="matriz_autoridad" />}
    </div>
  );
}
