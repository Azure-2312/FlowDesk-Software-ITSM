import { exigirMenuPagina } from "@/shared/lib/page-auth";
import VistaProductividad from "@/modules/reportes/views/VistaProductividad";

export default async function PaginaReportesProductividad() {
  await exigirMenuPagina("/plataforma/reportes/productividad");
  return <VistaProductividad />;
}
