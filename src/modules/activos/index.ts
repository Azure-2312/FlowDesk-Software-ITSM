

// --- Aprobaciones por monto (bajas y renovaciones), movidas desde
// src/modules/perfiles/aprobador para que el rol solo conserve su UI. ---
export {
  listarBajasPorMonto,
  listarRenovaciones,
  resolverRenovacion,
} from "./services/aprobacionesMontoService";

// --- Disposición de activos dados de baja (lectura), movida desde
// src/modules/perfiles/auditor para que el rol solo conserve su UI. ---
export { listarBajasDisposicion } from "./services/bajasDisposicionService";
