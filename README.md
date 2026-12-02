# Sistema de entregas universitarias

Proyecto final de **Programación de dispositivos móviles** (Universidad Autónoma de Aguascalientes, profesor Ing. Irving Cardona Camacho). Es un sistema para pedir, asignar y dar seguimiento al traslado de documentos y paquetes dentro del campus. Consta de una app de Flutter (Android, web y Windows), un backend propio con API REST y una base de datos PostgreSQL central.

API publicada: https://entregas-universitarias-api.onrender.com/docs

## Qué hace

- Un **usuario** pide una entrega: categoría, descripción, origen, destino, si es frágil y, opcionalmente, coordenadas y fotos.
- Un **operador** la acepta, registra la recolección y la entrega. Para finalizarla debe indicar el nombre de quien recibió.
- Cada entrega pasa por **Pendiente → Aceptada → En traslado → Entregada**. El servidor rechaza cualquier otro salto y guarda cada cambio en un historial.
- La API recibe los impactos que detecta el acelerómetro durante el traslado de un paquete frágil.

## Arquitectura

```mermaid
flowchart LR
  A["App Flutter<br>Android, web y Windows"] -- "HTTPS + JSON" --> B["API REST<br>FastAPI en Render"]
  B --> C[("PostgreSQL 17<br>Neon")]
```

La app nunca se conecta a la base de datos: todas las operaciones pasan por la API, que valida los permisos, los estados y las reglas del sistema.

## Estructura del repositorio

| Carpeta | Contenido |
| --- | --- |
| `app/` | App de Flutter |
| `backend/` | API en Python con FastAPI |
| `db/` | Scripts SQL para crear la base de datos |
| `docs/` | Modelo entidad-relación, contrato de la API y despliegue |
| `.github/` | Plantillas de Issues y Pull Requests |

## Requisitos

| Herramienta | Versión |
| --- | --- |
| Python | 3.14 (el servidor publicado usa 3.14.10) |
| PostgreSQL | 17 (se usa Neon) |
| Flutter | 3.47.4 estable, con Dart 3.13.3 (ver `app/README.md`) |
| Git | Cualquier versión reciente |

## 1. Base de datos

1. Crea un proyecto en [Neon](https://neon.com) con PostgreSQL 17 y una base de datos llamada `entregas`.
2. En su editor SQL, ejecuta `db/schema.sql` y después `db/seed.sql`. Los pasos y la forma de crear un operador están en `db/README.md`.
3. Copia la cadena de conexión con el botón **Connect** (con *Connection pooling* activado).

## 2. Backend

```bash
git clone https://github.com/entregas-uaa/entregas-universitarias.git
cd entregas-universitarias/backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

En Windows, la activación es `.venv\Scripts\activate` y la copia es `copy .env.example .env`.

Abre `backend/.env` y completa los valores:

| Variable | Qué es |
| --- | --- |
| `DATABASE_URL` | La cadena de conexión de Neon. Es un secreto. |
| `JWT_SECRET` | Una clave aleatoria de 32 caracteres o más para firmar las sesiones. Es un secreto. |
| `CORS_ORIGINS` | Orígenes web permitidos, separados por comas. Con `*` se permiten todos. |

Para generar una `JWT_SECRET`:

```bash
python3 -c "import secrets; print(secrets.token_urlsafe(48))"
```

Inicia el servidor:

```bash
uvicorn app.main:app --reload
```

- http://127.0.0.1:8000/health responde `{"status":"ok"}`.
- http://127.0.0.1:8000/health/db responde `{"status":"ok","categorias":3}` si la base está bien configurada.
- http://127.0.0.1:8000/docs es la documentación interactiva.

## 3. Probar la API

1. En `/docs`, crea una cuenta con `POST /auth/registro` e inicia sesión con `POST /auth/login`.
2. Copia el `access_token`, presiona **Authorize** y pégalo.
3. Prueba `GET /auth/me` y `GET /categorias`.

Las cuentas nuevas son de usuario general. Para crear un operador, registra la cuenta y ejecuta en la base de datos la consulta de `db/README.md`. Todas las rutas, permisos y errores están en `docs/contrato-api.md`.

## 4. App de Flutter

```bash
cd app
flutter pub get
flutter run -d chrome
```

Para escritorio se usa `flutter run -d windows` (requiere Visual Studio con la carga de C++). Los detalles de la app están en `app/README.md`.

## Documentación

| Documento | Contenido |
| --- | --- |
| `docs/modelo-er.md` | Diagrama entidad-relación y reglas de integridad |
| `docs/contrato-api.md` | Endpoints, permisos, errores y ejemplos |
| `docs/despliegue.md` | Cómo está publicado el backend |
| `db/README.md` | Cómo crear la base de datos y un operador |

## Equipo y forma de trabajo

| Integrante | Responsabilidad |
| --- | --- |
| Luis Ramiro Vázquez López | Backend, base de datos, despliegue y capa de datos de la app |
| Rodrigo Gómez de Alba | Diseño de la interfaz |
| Santiago Rentería Hernández | Lógica de la app y recursos del teléfono |

- Nadie trabaja directamente en `main`: cada cambio se hace en una rama `feature/...` y se integra con un Pull Request.
- Cada Pull Request enlaza su Issue y lo revisa otro integrante.
- Ningún secreto se sube al repositorio: `backend/.env` está ignorado y solo se publica `backend/.env.example`.
