import { llamarFuncion, llamarFuncionFila, llamarProcedimiento } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";
import { TecnicoConCarga } from "@/types";
import { validarNumeroPositivo, validarTexto } from "@/shared/lib/validaciones";

export interface FiltrosTecnicos {
  idDepartamento?: string | null;
  nivel?: string | null;
  estado?: string | null;
}

export async function listarTecnicos(sesion: any, filtros: FiltrosTecnicos) {
  const { idDepartamento, nivel: nivelSoporte, estado: estadoOperativo } = filtros;

  // La capacidad de un Supervisor se limita a los grupos que tiene asignados.
  const rawTecnicos = await llamarFuncion<any>("fn_tecnico_listar", [
    idDepartamento ? parseInt(idDepartamento, 10) : null,
    nivelSoporte ? parseInt(nivelSoporte, 10) : null,
    sesion.perfilActivo?.id_perfil === 4 ? sesion.id_usuario : null,
  ]);

  type TecnicoConDisponibilidad = TecnicoConCarga & {
    disponible: boolean;
    motivo_ausencia: string | null;
    ausencia_vigente: boolean;
  };

  const tecnicosBase: TecnicoConDisponibilidad[] = rawTecnicos.map((tec) => {
    const capacidad = tec.capacidad_maxima_tickets || 8;
    const activos = tec.tickets_activos || 0;
    const porcentaje = Math.min(100, Math.round((activos / capacidad) * 100));
    const ausenciaVigente = Boolean(tec.ausencia_vigente);
    const estadoOperativoEfectivo = ausenciaVigente
      ? "VACACIONES"
      : tec.estado_operativo;

    return {
      ...tec,
      estado_operativo: estadoOperativoEfectivo,
      disponible:
        !ausenciaVigente && estadoOperativoEfectivo === "DISPONIBLE",
      motivo_ausencia: tec.motivo_ausencia ?? null,
      ausencia_vigente: ausenciaVigente,
      porcentaje_ocupacion: porcentaje,
    };
  });

  const tecnicos = estadoOperativo
    ? tecnicosBase.filter(
        (tec) => tec.estado_operativo === estadoOperativo.toUpperCase()
      )
    : tecnicosBase;

  return { tecnicos };
}

export async function guardarTecnico(body: any, sesion: any) {
  const {
    id_usuario,
    id_departamento,
    nivel_soporte,
    capacidad_maxima_tickets,
    estado_operativo,
    especialidad_principal,
  } = body;

  if (!id_usuario || !id_departamento) {
    throw new ErrorDominio("Faltan datos requeridos (usuario y departamento)");
  }

  if (capacidad_maxima_tickets !== undefined && capacidad_maxima_tickets !== null) {
    const vCap = validarNumeroPositivo(capacidad_maxima_tickets, "La capacidad máxima de tickets", 1, 100);
    if (!vCap.valido) throw new ErrorDominio(vCap.mensaje!);
  }

  if (especialidad_principal) {
    const vEsp = validarTexto(especialidad_principal, 2, 100, "La especialidad técnica", false);
    if (!vEsp.valido) throw new ErrorDominio(vEsp.mensaje!);
  }

  if (sesion.perfilActivo.id_perfil === 4) {
    const gestionaGrupo = await llamarFuncionFila<{ existe: boolean }>("fn_supervisor_tiene_departamento", [id_departamento, sesion.id_usuario]);
    if (!gestionaGrupo?.existe) {
      throw new ErrorDominio("Solo puedes administrar técnicos de tus grupos de TI.", 403);
    }
  }

  // Le da el perfil Técnico (2) y guarda sus datos en una sola operación.
  await llamarProcedimiento("sp_tecnico_guardar", [
    id_usuario,
    id_departamento,
    nivel_soporte || 1,
    capacidad_maxima_tickets || 8,
    estado_operativo || "DISPONIBLE",
    especialidad_principal || null,
  ]);
  const guardado = await llamarFuncionFila("fn_tecnico_fila", [id_usuario]);

  return { tecnico: guardado };
}
