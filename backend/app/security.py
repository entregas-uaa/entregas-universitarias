"""Contraseñas, sesiones (JWT) y permisos."""
from datetime import datetime, timedelta, timezone
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pwdlib import PasswordHash

from app.config import settings
from app.db import Conexion

ALGORITMO = "HS256"
DURACION_SESION = timedelta(days=7)

hasher = PasswordHash.recommended()  # usa Argon2
# Si el correo no existe, la contraseña se compara contra este hash de relleno.
# Así la respuesta tarda parecido y no delata qué correos están registrados.
HASH_DE_RELLENO = hasher.hash("contraseña-que-nadie-usa")

# Lee el encabezado "Authorization: Bearer <token>".
esquema_bearer = HTTPBearer(auto_error=False)


def crear_hash(password: str) -> str:
    return hasher.hash(password)


def verificar_password(password: str, password_hash: str) -> bool:
    return hasher.verify(password, password_hash)


def clave_de_firma() -> str:
    """La clave secreta de las sesiones. Sin una clave larga no se firma nada."""
    if len(settings.jwt_secret) < 32:
        raise HTTPException(status_code=503, detail="La autenticación no está configurada.")
    return settings.jwt_secret


def crear_token(usuario_id: int) -> str:
    ahora = datetime.now(timezone.utc)
    datos = {"sub": str(usuario_id), "iat": ahora, "exp": ahora + DURACION_SESION}
    return jwt.encode(datos, clave_de_firma(), algorithm=ALGORITMO)


def no_autorizado(mensaje: str) -> HTTPException:
    return HTTPException(
        status_code=401, detail=mensaje, headers={"WWW-Authenticate": "Bearer"}
    )


def usuario_actual(
    credenciales: Annotated[HTTPAuthorizationCredentials | None, Depends(esquema_bearer)],
    conn: Conexion,
) -> dict:
    """Comprueba el token y devuelve el usuario. Si algo falla, responde 401."""
    if credenciales is None:
        raise no_autorizado("Falta el token de sesión.")
    try:
        datos = jwt.decode(
            credenciales.credentials,
            clave_de_firma(),
            algorithms=[ALGORITMO],
            options={"require": ["exp", "sub"]},
        )
    except jwt.InvalidTokenError:
        raise no_autorizado("La sesión no es válida o ya expiró.")
    # El rol se lee de la base en cada petición; no se guarda en el token.
    usuario = conn.execute(
        "SELECT id, nombre, correo, rol FROM usuarios WHERE id = %s",
        (int(datos["sub"]),),
    ).fetchone()
    if usuario is None:
        raise no_autorizado("La sesión no es válida o ya expiró.")
    return usuario


# Un endpoint que pide `usuario: UsuarioActual` exige haber iniciado sesión.
UsuarioActual = Annotated[dict, Depends(usuario_actual)]


def solo_usuario(usuario: UsuarioActual) -> dict:
    if usuario["rol"] != "usuario":
        raise HTTPException(status_code=403, detail="Solo un usuario general puede hacer esto.")
    return usuario


# El permiso se comprueba en el servidor, no escondiendo botones en la app.
SoloUsuario = Annotated[dict, Depends(solo_usuario)]


def solo_operador(usuario: UsuarioActual) -> dict:
    if usuario["rol"] != "operador":
        raise HTTPException(status_code=403, detail="Solo un operador puede hacer esto.")
    return usuario


SoloOperador = Annotated[dict, Depends(solo_operador)]
