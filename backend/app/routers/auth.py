"""Registro, inicio de sesión y perfil."""
from fastapi import APIRouter, HTTPException

from app.db import Conexion
from app.schemas import (
    LoginEntrada,
    PerfilEntrada,
    RegistroEntrada,
    SesionSalida,
    UsuarioSalida,
)
from app.security import (
    HASH_DE_RELLENO,
    UsuarioActual,
    crear_hash,
    crear_token,
    no_autorizado,
    verificar_password,
)

router = APIRouter(prefix="/auth", tags=["autenticación"])


@router.post("/registro", response_model=UsuarioSalida, status_code=201)
def registro(datos: RegistroEntrada, conn: Conexion):
    # El rol no se envía: la base pone 'usuario' por defecto.
    usuario = conn.execute(
        """
        INSERT INTO usuarios (nombre, correo, password_hash)
        VALUES (%s, %s, %s)
        ON CONFLICT (correo) DO NOTHING
        RETURNING id, nombre, correo, rol
        """,
        (datos.nombre, datos.correo, crear_hash(datos.password)),
    ).fetchone()
    if usuario is None:
        raise HTTPException(status_code=409, detail="Ya existe una cuenta con ese correo.")
    return usuario


@router.post("/login", response_model=SesionSalida)
def login(datos: LoginEntrada, conn: Conexion):
    usuario = conn.execute(
        "SELECT id, nombre, correo, rol, password_hash FROM usuarios WHERE correo = %s",
        (datos.correo,),
    ).fetchone()
    password_hash = usuario["password_hash"] if usuario else HASH_DE_RELLENO
    correcta = verificar_password(datos.password, password_hash)
    if usuario is None or not correcta:
        # El mismo mensaje en los dos casos, para no revelar qué correos existen.
        raise no_autorizado("Correo o contraseña incorrectos.")
    return {"access_token": crear_token(usuario["id"]), "usuario": usuario}


@router.get("/me", response_model=UsuarioSalida)
def ver_perfil(usuario: UsuarioActual):
    return usuario


@router.patch("/me", response_model=UsuarioSalida)
def editar_perfil(datos: PerfilEntrada, usuario: UsuarioActual, conn: Conexion):
    nuevo_hash = crear_hash(datos.password) if datos.password else None
    # COALESCE conserva el valor actual cuando el campo no se envió.
    return conn.execute(
        """
        UPDATE usuarios
        SET nombre = COALESCE(%s, nombre),
            password_hash = COALESCE(%s, password_hash)
        WHERE id = %s
        RETURNING id, nombre, correo, rol
        """,
        (datos.nombre, nuevo_hash, usuario["id"]),
    ).fetchone()
