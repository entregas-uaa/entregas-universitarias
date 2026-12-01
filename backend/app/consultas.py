"""Consultas y comprobaciones de entregas que usan varios endpoints."""
from fastapi import HTTPException

from app.db import Conexion

SELECT_ENTREGA = """
SELECT e.id, e.descripcion, e.estado, e.es_fragil,
       e.cancelada_en IS NOT NULL AS cancelada,
       e.categoria_id, c.nombre AS categoria_nombre,
       e.origen_descripcion, e.origen_lat, e.origen_lng,
       e.destino_descripcion, e.receptor_nombre,
       e.solicitante_id, s.nombre AS solicitante_nombre,
       e.operador_id, o.nombre AS operador_nombre,
       e.creada_en, e.actualizada_en
FROM entregas e
JOIN categorias c ON c.id = e.categoria_id
JOIN usuarios s ON s.id = e.solicitante_id
LEFT JOIN usuarios o ON o.id = e.operador_id
"""

SELECT_EVENTO = """
SELECT h.id, h.tipo_evento, h.estado_anterior, h.estado_nuevo,
       h.usuario_id, u.nombre AS usuario_nombre,
       h.intensidad, h.detalle, h.creado_en
FROM historial h
JOIN usuarios u ON u.id = h.usuario_id
"""


def armar_resumen(fila: dict) -> dict:
    """Convierte una fila plana en el objeto que describe el contrato."""
    operador = None
    if fila["operador_id"] is not None:
        operador = {"id": fila["operador_id"], "nombre": fila["operador_nombre"]}
    return fila | {
        "categoria": {"id": fila["categoria_id"], "nombre": fila["categoria_nombre"]},
        "solicitante": {"id": fila["solicitante_id"], "nombre": fila["solicitante_nombre"]},
        "operador": operador,
    }


def armar_evento(fila: dict) -> dict:
    return fila | {"usuario": {"id": fila["usuario_id"], "nombre": fila["usuario_nombre"]}}


def armar_detalle(conn: Conexion, entrega_id: int) -> dict:
    """La entrega completa, con sus evidencias y su historial."""
    fila = conn.execute(SELECT_ENTREGA + " WHERE e.id = %s", (entrega_id,)).fetchone()
    evidencias = conn.execute(
        "SELECT id, tipo_mime, creada_en FROM evidencias WHERE entrega_id = %s ORDER BY id",
        (entrega_id,),
    ).fetchall()
    eventos = conn.execute(
        SELECT_EVENTO + " WHERE h.entrega_id = %s ORDER BY h.id", (entrega_id,)
    ).fetchall()
    return armar_resumen(fila) | {
        "evidencias": evidencias,
        "historial": [armar_evento(evento) for evento in eventos],
    }


def buscar_entrega(conn: Conexion, entrega_id: int, bloquear: bool = False) -> dict:
    """La fila de la entrega, o 404.

    Con bloquear=True nadie más puede modificarla hasta que termine esta petición
    (así dos operadores no pueden aceptar la misma entrega a la vez).
    """
    consulta = "SELECT * FROM entregas WHERE id = %s"
    if bloquear:
        consulta += " FOR UPDATE"
    entrega = conn.execute(consulta, (entrega_id,)).fetchone()
    if entrega is None:
        raise HTTPException(status_code=404, detail="La entrega no existe.")
    return entrega


def exigir_lectura(entrega: dict, usuario: dict) -> None:
    """El operador ve todas; el usuario general, solo las suyas."""
    if usuario["rol"] != "operador" and entrega["solicitante_id"] != usuario["id"]:
        raise HTTPException(status_code=403, detail="No tienes permiso para ver esta entrega.")


def exigir_operador_asignado(entrega: dict, operador: dict) -> None:
    """Si ya tiene operador, solo ese puede avanzarla. Sin operador no ha sido aceptada."""
    if entrega["operador_id"] is None:
        raise HTTPException(status_code=409, detail="La entrega no ha sido aceptada.")
    if entrega["operador_id"] != operador["id"]:
        raise HTTPException(status_code=403, detail="La entrega está asignada a otro operador.")


def exigir_categoria(conn: Conexion, categoria_id: int) -> None:
    if conn.execute("SELECT 1 FROM categorias WHERE id = %s", (categoria_id,)).fetchone() is None:
        raise HTTPException(status_code=422, detail="La categoría no existe.")


def registrar_evento(
    conn: Conexion,
    entrega_id: int,
    usuario_id: int,
    tipo_evento: str,
    estado_anterior: str | None = None,
    estado_nuevo: str | None = None,
    intensidad: float | None = None,
    detalle: str | None = None,
) -> int:
    """Escribe un renglón de historial. Se guarda en la misma transacción que el cambio."""
    fila = conn.execute(
        """
        INSERT INTO historial (entrega_id, usuario_id, tipo_evento,
                               estado_anterior, estado_nuevo, intensidad, detalle)
        VALUES (%s, %s, %s, %s, %s, %s, %s)
        RETURNING id
        """,
        (entrega_id, usuario_id, tipo_evento, estado_anterior, estado_nuevo, intensidad, detalle),
    ).fetchone()
    return fila["id"]
