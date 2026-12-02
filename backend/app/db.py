"""Conexión a la base de datos PostgreSQL."""
from typing import Annotated

import psycopg
from fastapi import Depends, HTTPException
from psycopg.rows import dict_row

from app.config import settings


def get_db():
    """Abre una conexión para atender una sola petición.

    Al salir del bloque `with`: si no hubo errores hace COMMIT, si algo falló
    hace ROLLBACK, y en los dos casos cierra la conexión.
    """
    if not settings.database_url:
        raise HTTPException(status_code=503, detail="La base de datos no está configurada.")
    with psycopg.connect(
        settings.database_url, row_factory=dict_row, connect_timeout=10
    ) as conn:
        yield conn


# Los endpoints piden la conexión escribiendo `conn: Conexion`.
# scope="function" hace que el COMMIT ocurra antes de enviar la respuesta:
# si guardar falla, el cliente recibe un error y no un falso "todo bien".
Conexion = Annotated[psycopg.Connection, Depends(get_db, scope="function")]
