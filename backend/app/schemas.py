"""Forma de los datos que entran y salen de la API.

FastAPI rechaza con 422 todo lo que no cumpla estas reglas.
"""
from typing import Annotated

from pydantic import BaseModel, StringConstraints

Nombre = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=120)]
Correo = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        to_lower=True,
        max_length=254,
        pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$",
    ),
]
Password = Annotated[str, StringConstraints(min_length=8, max_length=128)]


class RegistroEntrada(BaseModel):
    # No hay campo "rol": nadie puede registrarse como operador.
    nombre: Nombre
    correo: Correo
    password: Password


class LoginEntrada(BaseModel):
    correo: Correo
    password: Annotated[str, StringConstraints(min_length=1, max_length=128)]


class PerfilEntrada(BaseModel):
    nombre: Nombre | None = None
    password: Password | None = None


class UsuarioSalida(BaseModel):
    # Solo estos campos salen de la API; el hash de la contraseña nunca.
    id: int
    nombre: str
    correo: str
    rol: str


class SesionSalida(BaseModel):
    access_token: str
    token_type: str = "bearer"
    usuario: UsuarioSalida


class Categoria(BaseModel):
    id: int
    nombre: str
