# Despliegue del backend

La API está publicada en Render (plan gratuito). Es la misma para todos los dispositivos.

| Dato | Valor |
| --- | --- |
| URL base | https://entregas-universitarias-api.onrender.com |
| Comprobación de vida | https://entregas-universitarias-api.onrender.com/health |
| Documentación interactiva | https://entregas-universitarias-api.onrender.com/docs |
| Base de datos | PostgreSQL en Neon, región AWS US East 2 (Ohio). La API todavía no se conecta a ella |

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

## Variables de entorno

| Variable | Valor | Para qué |
| --- | --- | --- |
| `PYTHON_VERSION` | `3.14.10` | Fija la versión de Python |

`CORS_ORIGINS` no está definida, así que la API acepta peticiones de cualquier origen. Se limitará cuando la versión web esté publicada.

Los secretos se escriben solo en el panel de Render y en el archivo `backend/.env` de cada computadora, nunca en el repositorio.

## Actualizaciones

Con Auto-Deploy en On Commit, los cambios dentro de `backend/` que llegan a `main` se despliegan solos.

## Límites del plan gratuito (consultados el 2026-11-27)

- El servicio se duerme tras 15 minutos sin tráfico y tarda cerca de un minuto en despertar. **Antes de la demostración hay que abrir `/health`.**
- Incluye 750 horas de instancia al mes.
- El disco es temporal: se pierde al reiniciar. Por eso los datos y las fotos se guardarán en PostgreSQL.

Fuente: https://render.com/docs/free