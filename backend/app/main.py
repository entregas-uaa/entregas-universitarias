"""Punto de entrada de la API de entregas universitarias."""
import logging

import psycopg
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import settings
from app.db import Conexion
from app.routers import auth, categorias, entregas, estados, evidencias, impactos

logger = logging.getLogger("uvicorn.error")

app = FastAPI(title="API de entregas universitarias", version="0.1.0")

# Sin esto, el navegador bloquea las peticiones de la versión web de la app.
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Cada router agrupa los endpoints de un tema.
app.include_router(auth.router)
app.include_router(categorias.router)
app.include_router(entregas.router)
app.include_router(estados.router)
app.include_router(evidencias.router)
app.include_router(impactos.router)


@app.exception_handler(psycopg.OperationalError)
def base_no_disponible(request: Request, error: psycopg.OperationalError):
    """Si falla la comunicación con la base, responde 503 con un mensaje claro."""
    # El detalle queda en el registro del servidor; al cliente no se le manda.
    logger.error("Error de la base de datos: %s", error)
    return JSONResponse(
        status_code=503,
        content={"detail": "La base de datos no está disponible. Intenta de nuevo."},
    )


@app.exception_handler(RequestValidationError)
def datos_invalidos(request: Request, error: RequestValidationError):
    """422 con el campo y el motivo, sin repetir lo que envió el cliente."""
    # Por omisión FastAPI devuelve el valor recibido, que puede ser una contraseña.
    detalle = [{"loc": e["loc"], "msg": e["msg"], "type": e["type"]} for e in error.errors()]
    return JSONResponse(status_code=422, content={"detail": detalle})


@app.get("/health", tags=["salud"])
def health():
    """Dice si el servidor está vivo. También sirve para despertar el host."""
    return {"status": "ok"}


@app.get("/health/db", tags=["salud"])
def health_db(conn: Conexion):
    """Comprueba la conexión con la base contando las categorías."""
    fila = conn.execute("SELECT count(*) AS total FROM categorias").fetchone()
    return {"status": "ok", "categorias": fila["total"]}
