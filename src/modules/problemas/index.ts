

// --- Autorización del cierre de problemas mayores, movida desde
// src/modules/perfiles/aprobador para que el rol solo conserve su UI. ---
export {
  listarProblemasMayores,
  resolverProblema,
} from "./services/cierreProblemaService";
