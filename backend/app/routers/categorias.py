"""Categorías de las entregas."""
from fastapi import APIRouter

from app.db import Conexion
from app.schemas import Categoria
from app.security import UsuarioActual

router = APIRouter(tags=["categorías"])


@router.get("/categorias", response_model=list[Categoria])
def listar_categorias(usuario: UsuarioActual, conn: Conexion):
    return conn.execute("SELECT id, nombre FROM categorias ORDER BY id").fetchall()
