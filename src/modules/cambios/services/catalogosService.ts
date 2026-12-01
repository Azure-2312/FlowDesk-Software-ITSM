import { llamarFuncion, llamarFuncionFila, llamarProcedimiento, llamarProcedimientoFila } from "@/shared/lib/db";
import { ErrorDominio } from "@/shared/lib/errores";

export async function listarCatalogosCambio(catalogo: string | null) {
  if (catalogo) {
    const items = await llamarFuncion<any>("fn_cambio_catalogo_elemento_listar_catalogos_cambio", [catalogo]);
    return { ok: true, catalogo, items };
  }

  // Traer todos los catálogos agrupados
  const items = await llamarFuncion<any>("fn_cambio_catalogo_elemento_con_padre");

  const agrupados: Record<string, any[]> = {};
  for (const item of items) {
    if (!agrupados[item.catalogo]) agrupados[item.catalogo] = [];
    agrupados[item.catalogo].push(item);
  }

  return { ok: true, catalogos: agrupados };
}

export async function crearCatalogoCambio(sesion: any, body: any) {
  const { accion } = body;

  // Fusión de elementos de catálogo
  if (accion === "fusionar") {
    const { id_origen, id_destino } = body;
    if (!id_origen || !id_destino) {
      throw new ErrorDominio("id_origen e id_destino son requeridos para la fusión.");
    }

    const origen = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear", [id_origen]);
    const destino = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear", [id_destino]);

    if (!origen || !destino) {
      throw new ErrorDominio("Elementos no encontrados", 404);
    }

    if (origen.es_sistema) {
      throw new ErrorDominio("No se puede fusionar un valor protegido del sistema.");
    }

    // Reasignar subcategorías hijas si existen
    await llamarProcedimiento("sp_cambio_catalogo_elemento_actualizar_catalogo_cambio_crear", [id_destino, id_origen]);

    // Sumar usos
    await llamarProcedimiento("sp_cambio_catalogo_elemento_sumar_usos", [origen.cantidad_usos, id_destino]);

    // Desactivar el origen
    await llamarProcedimiento("sp_cambio_catalogo_elemento_desactivar_catalogo_cambio_crear", [destino.nombre, id_origen]);

    return {
      ok: true,
      mensaje: `Elemento '${origen.nombre}' fusionado exitosamente en '${destino.nombre}'.`,
    };
  }

  // Crear nuevo elemento
  const { catalogo, codigo, nombre, descripcion, color = "#475569", orden = 1, id_padre = null, atributos = {} } = body;

  if (!catalogo || !codigo || !nombre) {
    throw new ErrorDominio("Catálogo, código y nombre son obligatorios");
  }

  const codigoNormalizado = codigo.trim().toLowerCase().replace(/[^a-z0-9_]/g, "_");

  const existe = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_por_codigo", [catalogo, codigoNormalizado]);

  if (existe) {
    throw new ErrorDominio(`El código '${codigoNormalizado}' ya existe en el catálogo '${catalogo}'.`);
  }

  const nuevo = await llamarProcedimientoFila<any>("sp_cambio_catalogo_elemento_crear", [
    catalogo,
    id_padre || null,
    codigoNormalizado,
    nombre.trim(),
    descripcion || null,
    color,
    orden,
    JSON.stringify(atributos),
    sesion.id_usuario,
  ], 16);

  return { ok: true, mensaje: "Valor agregado exitosamente", item: nuevo };
}

export async function actualizarCatalogoCambio(sesion: any, body: any) {
  const { id_elemento, nombre, descripcion, color, orden, activo, atributos, id_padre } = body;

  if (!id_elemento) {
    throw new ErrorDominio("id_elemento es obligatorio");
  }

  const actual = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear", [id_elemento]);
  if (!actual) {
    throw new ErrorDominio("Elemento no encontrado", 404);
  }

  if (actual.es_sistema && activo === false) {
    throw new ErrorDominio("No es posible desactivar un elemento bloqueado del sistema.");
  }

  const itemActualizado = await llamarProcedimientoFila<any>("sp_cambio_catalogo_elemento_actualizar_catalogo_cambio", [
    nombre ? nombre.trim() : null,
    descripcion !== undefined ? descripcion : null,
    color || null,
    orden !== undefined ? orden : null,
    activo !== undefined ? activo : null,
    atributos ? JSON.stringify(atributos) : null,
    id_padre !== undefined ? id_padre : null,
    sesion.id_usuario,
    id_elemento,
  ], 16);

  return { ok: true, mensaje: "Catálogo actualizado", item: itemActualizado };
}

export async function eliminarCatalogoCambio(idItem: string) {
  if (!idItem) {
    throw new ErrorDominio("id_elemento es requerido");
  }

  const item = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_obtener_catalogo_cambio_crear", [idItem]);
  if (!item) {
    throw new ErrorDominio("Elemento no encontrado", 404);
  }

  if (item.es_sistema) {
    throw new ErrorDominio("Los elementos del sistema están bloqueados y no pueden eliminarse.");
  }

  if (item.cantidad_usos > 0) {
    await llamarProcedimiento("sp_cambio_catalogo_elemento_desactivar_catalogo_cambio", [idItem]);
    return {
      ok: true,
      mensaje: "El elemento está en uso en registros históricos; se ha desactivado para proteger la trazabilidad.",
      desactivado: true,
    };
  }

  // Verificar si tiene subcategorías hijas
  const tieneHijos = await llamarFuncionFila<any>("fn_cambio_catalogo_elemento_obtener_catalogo_cambio_eliminar", [idItem]);
  if (tieneHijos) {
    throw new ErrorDominio("No se puede eliminar una categoría que contiene subcategorías. Elimine o reasigne primero las subcategorías.");
  }

  await llamarProcedimiento("sp_cambio_catalogo_elemento_eliminar", [idItem]);

  return { ok: true, mensaje: "Elemento eliminado exitosamente." };
}
