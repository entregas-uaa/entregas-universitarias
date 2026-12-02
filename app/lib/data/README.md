# Capa de datos

Aquí vive todo lo que habla con la API. `ui/` y `state/` nunca arman peticiones HTTP: piden datos a un repositorio y reciben objetos de Dart.

```
api/            ApiClient (HTTP, token y errores), ApiConfig y las excepciones
models/         Clases que representan el JSON: Usuario, Entrega, Evidencia...
repositories/   AuthRepository, CategoriasRepository y EntregasRepository
data.dart       Un solo import para todo lo anterior
```

## Cómo se usa

Se crea **un solo** `ApiClient` y se comparte entre los repositorios, porque ahí se guarda el token de la sesión.

```dart
import 'package:entregas_app/data/data.dart';

final api = ApiClient();
final auth = AuthRepository(api);
final entregas = EntregasRepository(api);

try {
  final sesion = await auth.login(correo: correo, password: password);
  // sesion.accessToken se puede guardar en el teléfono para no pedir la contraseña otra vez.
  final lista = await entregas.listar(estado: EstadoEntrega.pendiente);
} on ApiException catch (e) {
  mostrar(e.mensaje); // el servidor respondió con un error
} on SinConexionException catch (e) {
  mostrar(e.mensaje); // no hay conexión: mostrar lo que haya guardado en el teléfono
}
```

## Errores

| Excepción | Cuándo | Qué hacer |
| --- | --- | --- |
| `SinConexionException` | Sin internet, servidor apagado o más de 60 s sin respuesta | Avisar sin cerrar la app y mostrar los datos guardados |
| `ApiException` con `sesionInvalida` (401) | El token venció o no es válido | Volver al inicio de sesión |
| `ApiException` con `sinPermiso` (403) | La cuenta no puede hacer esa acción | Mostrar `mensaje` |
| `ApiException` con `noExiste` (404) | La entrega o la foto ya no existe | Mostrar `mensaje` |
| `ApiException` con `conflicto` (409) | La acción no es válida para el estado actual | Mostrar `mensaje` y volver a pedir la entrega |
| `ApiException` 413 y 422 | Foto muy grande o datos inválidos | Mostrar `mensaje` |

`mensaje` viene del servidor y se puede mostrar tal cual.

## Cosas que conviene saber

- **Fechas:** llegan en UTC. Para mostrarlas, usa `fecha.toLocal()`.
- **Estados:** son textos (`pendiente`, `aceptada`, `en_traslado`, `entregada`), igual que los widgets de `ui/`. Están en `EstadoEntrega`. Una entrega cancelada sigue en `pendiente`: mira `cancelada`.
- **Sesión:** `AuthRepository.restaurarSesion(token)` vuelve a usar un token guardado antes; `cerrarSesion()` lo olvida. Guardarlo en el teléfono le toca a `state/` o `services/`.
- **Fotos:** el servidor acepta JPEG o PNG de hasta 2 MB. Hay que reducirlas antes de llamar a `subirEvidencia`. Para mostrar una, usa `Image.memory(await entregas.descargarEvidencia(id))`.
- **Servidor dormido:** el servidor gratuito puede tardar cerca de un minuto en despertar. Por eso el tiempo de espera es de 60 segundos.

## Dirección de la API

Por omisión usa el servidor publicado. Para usar otro:

```bash
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

En el emulador de Android, tu computadora es `10.0.2.2`, no `127.0.0.1`. La app compilada para Android necesita el permiso `INTERNET`, que ya se declara en `android/app/src/main/AndroidManifest.xml`.

## Pruebas

```bash
flutter test test/data
```

Las pruebas unitarias no necesitan servidor. `test/data/integracion_test.dart` prueba contra un servidor real y se omite si no defines `PRUEBA_API` y `PRUEBA_CLAVE` (instrucciones al inicio del archivo).
