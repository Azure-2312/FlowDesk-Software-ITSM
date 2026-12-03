import { exigirVistaPagina } from "@/shared/lib/vistas";
import GestionCategorias from "@/modules/servicios/config/servicios/GestionCategorias";

// Crear y editar las categorías del catálogo de servicios.
export default async function PaginaCategoriasDelCatalogo() {
  await exigirVistaPagina("/plataforma/servicios/configuracion/categorias");

  return (
    <div className="vista-contenedor">
      <GestionCategorias />
    </div>
  );
}
