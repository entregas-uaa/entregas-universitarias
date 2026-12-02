# Despliegue del backend

La API está publicada en Render (plan gratuito) y guarda sus datos en PostgreSQL, en Neon. Es la misma para todos los dispositivos.

| Dato | Valor |
| --- | --- |
| URL base | https://entregas-universitarias-api.onrender.com |
| Comprobación de vida | https://entregas-universitarias-api.onrender.com/health |
| Comprobación de la base de datos | https://entregas-universitarias-api.onrender.com/health/db |
| Documentación interactiva | https://entregas-universitarias-api.onrender.com/docs |
| Base de datos | PostgreSQL 17 en Neon, región AWS US East 2 (Ohio) |

## Configuración del servicio

| Ajuste | Valor |
| --- | --- |
| Repositorio y rama | `entregas-uaa/entregas-universitarias`, rama `main` |
| Región | Ohio |
| Root Directory | `backend` |
| Build Command | `pip install -r requirements.txt` |
| Start Command | `uvicorn app.main:app --host 0.0.0.0 --port $PORT` |
| Health check | `/health` |
| Auto-Deploy | On Commit |

El health check usa `/health` y no `/health/db` a propósito: así una falla de la base de datos no hace que Render reinicie un servidor que sí funciona.

## Variables de entorno

| Variable | Valor | Secreta |
| --- | --- | --- |
| `PYTHON_VERSION` | `3.14.10` | No |
| `DATABASE_URL` | Cadena de conexión de Neon, con *connection pooling* | **Sí** |
| `JWT_SECRET` | Clave aleatoria de 32 caracteres o más | **Sí** |
| `CORS_ORIGINS` | Sin definir | No |

- **`DATABASE_URL`:** se copia del botón **Connect** de Neon (rama `production`, base `entregas`, con *Connection pooling* activado).
- **`JWT_SECRET`:** firma las sesiones. Se genera con `python3 -c "import secrets; print(secrets.token_urlsafe(48))"`. Es distinta de la que se usa en desarrollo.
- **`CORS_ORIGINS`:** al no estar definida, la API acepta peticiones de cualquier origen. Se limitará cuando la versión web esté publicada.

Los secretos se escriben solo en el panel de Render y en el archivo `backend/.env` de cada computadora, nunca en el repositorio. Si falta `JWT_SECRET`, la API responde 503 en el inicio de sesión; si falta `DATABASE_URL`, responde 503 en las rutas que usan la base.

## Operadores

Las cuentas se registran desde la API con rol `usuario`. Para convertir una en operador se ejecuta una consulta en la base de datos; está descrita en `db/README.md`.

## Actualizaciones

Con Auto-Deploy en On Commit, los cambios dentro de `backend/` que llegan a `main` se despliegan solos. Si la nueva versión no pasa el health check, Render cancela ese despliegue.

## Cómo comprobar que funciona

1. Abrir `/health`: debe responder `{"status":"ok"}`.
2. Abrir `/health/db`: debe responder `{"status":"ok","categorias":3}`.
3. Abrir `/docs`, registrar una cuenta con `POST /auth/registro` e iniciar sesión con `POST /auth/login`.

## Límites del plan gratuito (consultados el 2026-11-27)

- El servicio se duerme tras 15 minutos sin tráfico y tarda cerca de un minuto en despertar. **Antes de la demostración hay que abrir `/health`.**
- Incluye 750 horas de instancia al mes.
- El disco es temporal: se pierde al reiniciar. Por eso los datos y las fotos se guardan en PostgreSQL.

Fuente: https://render.com/docs/free
