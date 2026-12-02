"""Impactos detectados por el acelerómetro mientras se traslada un paquete frágil."""
from fastapi import APIRouter, HTTPException

from app.consultas import (
    SELECT_EVENTO,
    armar_evento,
    buscar_entrega,
    exigir_operador_asignado,
    registrar_evento,
)
from app.db import Conexion
from app.routers.entregas import IdEntrega
from app.schemas import Evento, ImpactoEntrada
from app.security import SoloOperador

router = APIRouter(prefix="/entregas", tags=["impactos"])


@router.post("/{entrega_id}/impactos", response_model=Evento, status_code=201)
def reportar_impacto(
    entrega_id: IdEntrega, datos: ImpactoEntrada, operador: SoloOperador, conn: Conexion
):
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_operador_asignado(entrega, operador)
    if not entrega["es_fragil"]:
        raise HTTPException(status_code=409, detail="La entrega no es frágil.")
    if entrega["estado"] != "en_traslado":
        raise HTTPException(status_code=409, detail="La entrega no está en traslado.")

    evento_id = registrar_evento(
        conn, entrega_id, operador["id"], "impacto", intensidad=datos.intensidad
    )
    conn.execute("UPDATE entregas SET actualizada_en = now() WHERE id = %s", (entrega_id,))
    return armar_evento(conn.execute(SELECT_EVENTO + " WHERE h.id = %s", (evento_id,)).fetchone())
