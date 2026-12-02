"""Fotos de evidencia: se guardan dentro de PostgreSQL."""
from typing import Annotated

from fastapi import APIRouter, HTTPException, Path, Response, UploadFile

from app.consultas import buscar_entrega, exigir_lectura
from app.db import Conexion
from app.routers.entregas import IdEntrega
from app.schemas import EvidenciaSalida
from app.security import UsuarioActual

router = APIRouter(tags=["evidencias"])

TAMANO_MAXIMO = 2 * 1024 * 1024  # 2 MB, el mismo límite que tiene la base


def tipo_de_imagen(contenido: bytes) -> str | None:
    """Mira los primeros bytes del archivo; el nombre o la extensión se pueden falsear."""
    if contenido.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if contenido.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    return None


@router.post("/entregas/{entrega_id}/evidencias", response_model=EvidenciaSalida, status_code=201)
def subir(entrega_id: IdEntrega, archivo: UploadFile, usuario: UsuarioActual, conn: Conexion):
    entrega = buscar_entrega(conn, entrega_id)
    if usuario["id"] not in (entrega["solicitante_id"], entrega["operador_id"]):
        raise HTTPException(
            status_code=403, detail="Solo quien la pidió o su operador pueden subir fotos."
        )
    # Se lee como máximo un byte de más: basta para saber si se pasó del límite.
    contenido = archivo.file.read(TAMANO_MAXIMO + 1)
    if len(contenido) > TAMANO_MAXIMO:
        raise HTTPException(status_code=413, detail="La imagen pesa más de 2 MB.")
    tipo = tipo_de_imagen(contenido)
    if tipo is None:
        raise HTTPException(status_code=422, detail="Solo se aceptan imágenes JPEG o PNG.")

    evidencia = conn.execute(
        """
        INSERT INTO evidencias (entrega_id, subida_por, imagen, tipo_mime)
        VALUES (%s, %s, %s, %s)
        RETURNING id, tipo_mime, creada_en
        """,
        (entrega_id, usuario["id"], contenido, tipo),
    ).fetchone()
    # Así los demás dispositivos saben que la entrega cambió.
    conn.execute("UPDATE entregas SET actualizada_en = now() WHERE id = %s", (entrega_id,))
    return evidencia


@router.get("/evidencias/{evidencia_id}")
def descargar(
    evidencia_id: Annotated[int, Path(ge=1, le=2_147_483_647)],
    usuario: UsuarioActual,
    conn: Conexion,
):
    fila = conn.execute(
        """
        SELECT ev.imagen, ev.tipo_mime, e.solicitante_id
        FROM evidencias ev
        JOIN entregas e ON e.id = ev.entrega_id
        WHERE ev.id = %s
        """,
        (evidencia_id,),
    ).fetchone()
    if fila is None:
        raise HTTPException(status_code=404, detail="La evidencia no existe.")
    exigir_lectura(fila, usuario)
    return Response(content=bytes(fila["imagen"]), media_type=fila["tipo_mime"])
