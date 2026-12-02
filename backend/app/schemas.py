"""Forma de los datos que entran y salen de la API.

FastAPI rechaza con 422 todo lo que no cumpla estas reglas.
"""
from datetime import datetime, timezone
from typing import Annotated, Literal

from pydantic import AfterValidator, BaseModel, Field, StringConstraints, model_validator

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


# --- Entregas ---

Id = Annotated[int, Field(ge=1, le=2_147_483_647)]
Estado = Literal["pendiente", "aceptada", "en_traslado", "entregada"]
Descripcion = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=500)]
Lugar = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=200)]
Latitud = Annotated[float, Field(ge=-90, le=90, allow_inf_nan=False)]
Longitud = Annotated[float, Field(ge=-180, le=180, allow_inf_nan=False)]
# Todas las fechas salen en UTC (terminan en "Z").
FechaUTC = Annotated[datetime, AfterValidator(lambda fecha: fecha.astimezone(timezone.utc))]


class EntregaEntrada(BaseModel):
    categoria_id: Id
    descripcion: Descripcion
    es_fragil: bool
    origen_descripcion: Lugar
    origen_lat: Latitud | None = None
    origen_lng: Longitud | None = None
    destino_descripcion: Lugar

    @model_validator(mode="after")
    def coordenadas_juntas(self):
        if (self.origen_lat is None) != (self.origen_lng is None):
            raise ValueError("Envía las dos coordenadas o ninguna.")
        return self


class EntregaCambios(BaseModel):
    """Para editar: solo se envía lo que cambia."""

    categoria_id: Id | None = None
    descripcion: Descripcion | None = None
    es_fragil: bool | None = None
    origen_descripcion: Lugar | None = None
    origen_lat: Latitud | None = None
    origen_lng: Longitud | None = None
    destino_descripcion: Lugar | None = None


class Referencia(BaseModel):
    id: int
    nombre: str


class ResumenEntrega(BaseModel):
    id: int
    descripcion: str
    estado: Estado
    es_fragil: bool
    cancelada: bool
    categoria: Referencia
    origen_descripcion: str
    destino_descripcion: str
    solicitante: Referencia
    operador: Referencia | None
    creada_en: FechaUTC
    actualizada_en: FechaUTC


class EvidenciaSalida(BaseModel):
    id: int
    tipo_mime: str
    creada_en: FechaUTC


class Evento(BaseModel):
    id: int
    tipo_evento: str
    estado_anterior: Estado | None
    estado_nuevo: Estado | None
    usuario: Referencia
    intensidad: float | None
    detalle: str | None
    creado_en: FechaUTC


class DetalleEntrega(ResumenEntrega):
    origen_lat: float | None
    origen_lng: float | None
    receptor_nombre: str | None
    evidencias: list[EvidenciaSalida]
    historial: list[Evento]


# --- Cambios de estado ---


class NotaEntrada(BaseModel):
    nota: Annotated[str, StringConstraints(strip_whitespace=True, max_length=500)] | None = None


class ReceptorEntrada(BaseModel):
    # Obligatorio y no puede ser solo espacios.
    receptor_nombre: Nombre


class ImpactoEntrada(BaseModel):
    intensidad: Annotated[float, Field(gt=0, le=1000, allow_inf_nan=False)]
