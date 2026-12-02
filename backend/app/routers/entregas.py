"""Crear, listar, ver, editar y cancelar entregas."""
from typing import Annotated

from fastapi import APIRouter, HTTPException, Path, Query

from app.consultas import (
    SELECT_ENTREGA,
    armar_detalle,
    armar_resumen,
    buscar_entrega,
    exigir_categoria,
    exigir_lectura,
    registrar_evento,
)
from app.db import Conexion
from app.schemas import (
    DetalleEntrega,
    EntregaCambios,
    EntregaEntrada,
    Estado,
    ResumenEntrega,
)
from app.security import SoloUsuario, UsuarioActual

router = APIRouter(prefix="/entregas", tags=["entregas"])

IdEntrega = Annotated[int, Path(ge=1, le=2_147_483_647)]
CAMPOS_EDITABLES = tuple(EntregaCambios.model_fields)


def exigir_dueno_y_pendiente(entrega: dict, usuario: dict) -> None:
    """Editar y cancelar: solo quien la pidió y solo mientras sigue pendiente."""
    if entrega["solicitante_id"] != usuario["id"]:
        raise HTTPException(status_code=403, detail="Solo quien pidió la entrega puede hacer esto.")
    if entrega["cancelada_en"] is not None:
        raise HTTPException(status_code=409, detail="La entrega ya está cancelada.")
    if entrega["estado"] != "pendiente":
        raise HTTPException(status_code=409, detail="La entrega ya no está pendiente.")


@router.post("", response_model=DetalleEntrega, status_code=201)
def crear(datos: EntregaEntrada, usuario: SoloUsuario, conn: Conexion):
    exigir_categoria(conn, datos.categoria_id)
    valores = datos.model_dump() | {"solicitante_id": usuario["id"]}
    # El estado no se envía: la base pone 'pendiente'.
    entrega_id = conn.execute(
        """
        INSERT INTO entregas (solicitante_id, categoria_id, descripcion, es_fragil,
                              origen_descripcion, origen_lat, origen_lng, destino_descripcion)
        VALUES (%(solicitante_id)s, %(categoria_id)s, %(descripcion)s, %(es_fragil)s,
                %(origen_descripcion)s, %(origen_lat)s, %(origen_lng)s, %(destino_descripcion)s)
        RETURNING id
        """,
        valores,
    ).fetchone()["id"]
    registrar_evento(conn, entrega_id, usuario["id"], "creacion", estado_nuevo="pendiente")
    return armar_detalle(conn, entrega_id)


@router.get("", response_model=list[ResumenEntrega])
def listar(
    usuario: UsuarioActual,
    conn: Conexion,
    estado: Estado | None = None,
    categoria_id: Annotated[int | None, Query(ge=1, le=2_147_483_647)] = None,
    q: Annotated[str | None, Query(max_length=100)] = None,
    mias: bool = False,
):
    # Las condiciones son textos fijos; lo que escribe el usuario viaja aparte
    # como parámetro (%s), así no puede inyectar SQL.
    condiciones = []
    parametros = []
    if usuario["rol"] != "operador":
        condiciones.append("e.solicitante_id = %s")
        parametros.append(usuario["id"])
    elif mias:
        condiciones.append("e.operador_id = %s")
        parametros.append(usuario["id"])
    if estado:
        condiciones.append("e.estado = %s")
        parametros.append(estado)
    if categoria_id:
        condiciones.append("e.categoria_id = %s")
        parametros.append(categoria_id)
    if q and q.strip():
        # % y _ se escapan para buscarlos como texto normal.
        texto = q.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
        condiciones.append(
            "(e.descripcion ILIKE %s OR e.origen_descripcion ILIKE %s"
            " OR e.destino_descripcion ILIKE %s)"
        )
        parametros += [f"%{texto}%"] * 3

    consulta = SELECT_ENTREGA
    if condiciones:
        consulta += " WHERE " + " AND ".join(condiciones)
    consulta += " ORDER BY e.creada_en DESC, e.id DESC"
    return [armar_resumen(fila) for fila in conn.execute(consulta, parametros).fetchall()]


@router.get("/{entrega_id}", response_model=DetalleEntrega)
def ver(entrega_id: IdEntrega, usuario: UsuarioActual, conn: Conexion):
    exigir_lectura(buscar_entrega(conn, entrega_id), usuario)
    return armar_detalle(conn, entrega_id)


@router.patch("/{entrega_id}", response_model=DetalleEntrega)
def editar(entrega_id: IdEntrega, datos: EntregaCambios, usuario: UsuarioActual, conn: Conexion):
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_dueno_y_pendiente(entrega, usuario)

    cambios = datos.model_dump(exclude_unset=True)  # solo lo que se envió
    if not cambios:
        return armar_detalle(conn, entrega_id)
    for campo, valor in cambios.items():
        if valor is None and campo not in ("origen_lat", "origen_lng"):
            raise HTTPException(status_code=422, detail=f"El campo {campo} no puede quedar vacío.")

    nuevos = {campo: entrega[campo] for campo in CAMPOS_EDITABLES} | cambios
    if (nuevos["origen_lat"] is None) != (nuevos["origen_lng"] is None):
        raise HTTPException(status_code=422, detail="Envía las dos coordenadas o ninguna.")
    exigir_categoria(conn, nuevos["categoria_id"])

    conn.execute(
        """
        UPDATE entregas
        SET categoria_id = %(categoria_id)s, descripcion = %(descripcion)s,
            es_fragil = %(es_fragil)s, origen_descripcion = %(origen_descripcion)s,
            origen_lat = %(origen_lat)s, origen_lng = %(origen_lng)s,
            destino_descripcion = %(destino_descripcion)s, actualizada_en = now()
        WHERE id = %(id)s
        """,
        nuevos | {"id": entrega_id},
    )
    registrar_evento(conn, entrega_id, usuario["id"], "edicion")
    return armar_detalle(conn, entrega_id)


@router.post("/{entrega_id}/cancelar", response_model=DetalleEntrega)
def cancelar(entrega_id: IdEntrega, usuario: UsuarioActual, conn: Conexion):
    entrega = buscar_entrega(conn, entrega_id, bloquear=True)
    exigir_dueno_y_pendiente(entrega, usuario)
    # No se borra: queda marcada como cancelada.
    conn.execute(
        "UPDATE entregas SET cancelada_en = now(), actualizada_en = now() WHERE id = %s",
        (entrega_id,),
    )
    registrar_evento(conn, entrega_id, usuario["id"], "cancelacion")
    return armar_detalle(conn, entrega_id)
