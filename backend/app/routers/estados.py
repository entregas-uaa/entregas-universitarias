"""Cambios de estado: pendiente → aceptada → en_traslado → entregada.

Hay un endpoint por paso. Cualquier otro salto responde 409 y no cambia nada.
"""
from fastapi import APIRouter, HTTPException

from app.consultas import armar_detalle, buscar_entrega, exigir_operador_asignado, registrar_evento
from app.db import Conexion
from app.routers.entregas import IdEntrega
from app.schemas import DetalleEntrega, NotaEntrada, ReceptorEntrada
from app.security import SoloOperador

router = APIRouter(prefix="/entregas", tags=["estados"])


def exigir_estado(entrega: dict, esperado: str) -> None:
    if entrega["cancelada_en"] is not None:
        raise HTTPException(status_code=409, detail="La entrega está cancelada.")
    if entrega["estado"] != esperado:
        raise HTTPException(
            status_code=409,
            detail=f"La entrega está en estado '{entrega['estado']}' y debe estar en '{esperado}'.",
        )


@router.post("/{entrega_id}/aceptar", response_model=DetalleEntrega)
def aceptar(entrega_id: IdEntrega, operador: SoloOperador, conn: Conexion):
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_estado(entrega, "pendiente")
    # Quien la acepta queda como operador asignado.
    conn.execute(
        "UPDATE entregas SET estado = 'aceptada', operador_id = %s, actualizada_en = now()"
        " WHERE id = %s",
        (operador["id"], entrega_id),
    )
    registrar_evento(conn, entrega_id, operador["id"], "cambio_estado", "pendiente", "aceptada")
    return armar_detalle(conn, entrega_id)


@router.post("/{entrega_id}/recoleccion", response_model=DetalleEntrega)
def recoleccion(
    entrega_id: IdEntrega,
    operador: SoloOperador,
    conn: Conexion,
    datos: NotaEntrada | None = None,
):
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_operador_asignado(entrega, operador)
    exigir_estado(entrega, "aceptada")
    conn.execute(
        "UPDATE entregas SET estado = 'en_traslado', actualizada_en = now() WHERE id = %s",
        (entrega_id,),
    )
    registrar_evento(
        conn, entrega_id, operador["id"], "cambio_estado", "aceptada", "en_traslado",
        detalle=datos.nota if datos else None,
    )
    return armar_detalle(conn, entrega_id)


@router.post("/{entrega_id}/entrega", response_model=DetalleEntrega)
def entregar(
    entrega_id: IdEntrega, datos: ReceptorEntrada, operador: SoloOperador, conn: Conexion
):
    # Regla específica del sistema: sin nombre de quien recibe, ReceptorEntrada
    # responde 422 antes de llegar aquí. La base tiene la misma regla de respaldo.
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_operador_asignado(entrega, operador)
    exigir_estado(entrega, "en_traslado")
    conn.execute(
        "UPDATE entregas SET estado = 'entregada', receptor_nombre = %s, actualizada_en = now()"
        " WHERE id = %s",
        (datos.receptor_nombre, entrega_id),
    )
    registrar_evento(conn, entrega_id, operador["id"], "cambio_estado", "en_traslado", "entregada")
    return armar_detalle(conn, entrega_id)
