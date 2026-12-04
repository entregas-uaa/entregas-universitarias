# Reporte: secciones 13, 14 y 15

Autor: Santiago Rentería Hernández (lógica de Flutter: `state/`, `routing/`, `services/` y `main.dart`).

---

## 13. Manejo de estado

### 13.1 Solución elegida

Usamos **`provider` con `ChangeNotifier`**. Es la opción que recomienda la documentación de Flutter para empezar, necesita poco código y cualquier integrante puede explicarla. Riverpod y Bloc resuelven lo mismo, pero agregan conceptos (proveedores globales, eventos, estados inmutables) que este proyecto no necesita. La decisión quedó registrada en el Issue #53 y en el `README` de `app/`.

### 13.2 Los providers

| Provider | Qué guarda | Qué hace |
|---|---|---|
| `SesionProvider` | token, usuario y rol | iniciar sesión, registrarse, cambiar contraseña, cerrar sesión; recupera la sesión guardada al abrir la app y la verifica con `/auth/me` |
| `EntregasProvider` | lista, categorías, conteos por estado, detalle abierto con fotos, si está cargando, el error y si no hay conexión | crear, editar, cancelar, aceptar, registrar recolección, entregar, reportar impactos y reintentar |
| `PreferenciasProvider` | tema claro u oscuro | cambiar el tema y recordarlo |

Se registran en `main.dart` con un `MultiProvider`. `EntregasProvider` es un `ChangeNotifierProxyProvider` de la sesión: cuando cambia el usuario se limpian los datos del anterior, y si la API responde **401** (token vencido) se cierra la sesión sola.

### 13.3 Cómo viaja un dato

```
Pantalla (ui/)  ──botón──▶  función que recibe por parámetro
                                   │
                    routing/pantallas_conectadas.dart
                                   │
                                   ▼
                    Provider (state/) ──▶ Repositorio (data/) ──▶ API
                                   │
                    state/mapeo.dart: modelo de data/ → vista de ui/
                                   │
                    notifyListeners() ──▶ context.watch ──▶ la pantalla se redibuja
```

**Regla de capas:** las pantallas de Rodrigo no importan `data/` ni conocen los providers; reciben datos (`EntregaVista`, `CategoriaVista`) y funciones. La unión se hace en `routing/pantallas_conectadas.dart`. Así cada quien trabajó en su carpeta sin pisarse y las pantallas se pudieron probar con datos falsos antes de que existiera el backend.

**Forma de las acciones:** cada acción regresa `Future<String?>`: `null` si salió bien o el mensaje de error del servidor. Es justo lo que piden los botones de las pantallas para mostrar «cargando» y el error.

### 13.4 Errores y casos especiales

| Situación | Qué hace el estado |
|---|---|
| 401 (token vencido) | cierra la sesión; el router manda a la pantalla de acceso |
| 409 (el estado cambió en otro dispositivo) | muestra el mensaje y recarga esa entrega para ver el estado real |
| Sin conexión o servidor dormido | `sinConexion = true`, se muestra el banner y se sigue con la caché (sección 15) |
| Error de validación (422) | se muestra el mensaje del servidor en el formulario |

### 13.5 Navegación ligada al estado

`go_router` usa la sesión como `refreshListenable`: cada vez que `SesionProvider` avisa un cambio, el router vuelve a decidir a dónde ir. Sin sesión, cualquier ruta privada manda a `/acceso`; con sesión, el acceso manda a `/inicio`; y `/admin` solo lo ve un operador. Por eso al iniciar o cerrar sesión no hace falta navegar a mano (Issue #55).

### 13.6 Problemas y cómo se resolvieron

- **Avisar cambios mientras se construye la pantalla** da error en Flutter. Las listas se piden en un `addPostFrameCallback` y `actualizarUsuario` no llama a `notifyListeners`.
- **Respuestas que llegan tarde:** si el operador cambia de «todas» a «mías» mientras carga, la respuesta anterior se descarta para no mostrar la lista equivocada.
- **Pruebas sin servidor:** los providers se probaron con `MockClient` de `package:http`, que simula la API (200, 401, 409, 422 y sin conexión).

---

## 14. Integración de recursos móviles

Los servicios viven en `lib/services/`, no conocen la interfaz (no usan `BuildContext` ni importan `ui/`) y regresan datos o un error con un mensaje que se puede mostrar tal cual.

### 14.1 Resumen

| Recurso | Paquete | Archivo | Dónde se usa |
|---|---|---|---|
| Cámara y galería | `image_picker` | `imagenes.dart` | formulario de nueva solicitud y editar: fotos de evidencia |
| GPS | `geolocator` | `ubicacion.dart` | formulario: botón «Usar mi ubicación» para el origen |
| Acelerómetro | `sensors_plus` | `detector_impactos.dart` | modo traslado del operador para entregas frágiles |

### 14.2 Cámara y galería (Issue #10)

- `tomarFoto()` y `elegirDeGaleria()` regresan los bytes ya comprimidos o `null` si el usuario cancela.
- Se reduce a **1280 px** de ancho y **calidad 70** para que una foto pese pocos cientos de KB; si aun así pasa de **2 MB** se rechaza con un mensaje.
- Se usan bytes (`Uint8List`) y no rutas de archivo para que funcione igual en Android, web y Windows.

### 14.3 GPS (Issue #11)

- `obtenerUbicacion()` revisa en orden: GPS encendido → permiso → posición, con un límite de **15 s**.
- Cada falla tiene su tipo (`permisoNegado`, `permisoNegadoParaSiempre`, `gpsApagado`, `tiempoAgotado`) para que la interfaz pueda decir qué pasó y, si el permiso se negó para siempre, abrir los ajustes de la app.
- La ubicación es opcional: si falla, la solicitud se puede guardar sin coordenadas.
- Las coordenadas se guardan con la entrega en el servidor para que el operador ubique el origen; mostrarlas en un mapa desde el detalle («Ver en el mapa») quedó como mejora futura.

### 14.4 Acelerómetro: detector de impactos (Issue #57)

Es la idea propia del equipo: detectar golpes mientras el operador lleva una entrega frágil.

1. Por cada lectura se calcula la magnitud: **√(x² + y² + z²)**.
2. Si pasa el **umbral de 25 m/s²**, es un golpe y se manda al servidor (`POST /entregas/{id}/impactos`), donde queda en el historial de la entrega.
3. Después de un golpe se ignoran las lecturas por **2 s**, para que una sola sacudida no genere decenas de eventos.

Decisiones:

- **Acelerómetro con gravedad:** el teléfono de pruebas (Samsung Galaxy J6, Android 10) no tiene giroscopio, y el acelerómetro «sin gravedad» lo necesita. Por eso en reposo la magnitud es ~9.8 m/s² y el umbral va bastante por encima.
- **Calibración en el teléfono real** con una pantalla temporal que mostraba la magnitud en vivo (los valores y las capturas están en el Issue #57): en reposo ~9.8 m/s², caminando 7.5 m/s², sacudida fuerte 66.5 m/s². Con 25 m/s² no se cuentan los pasos y sí la sacudida.
- **Solo corre en el modo traslado:** se enciende al abrir esa pantalla y se apaga al salir; no corre en segundo plano, para no gastar batería.
- **Sin sensor** (web, escritorio o si el sensor falla) la app no se cae: se muestra el botón «Reportar incidente», que hace lo mismo a mano.
- El detector recibe el sensor y el reloj por parámetro, así sus 10 pruebas usan lecturas falsas y no necesitan teléfono.

### 14.5 Permisos de Android (Issue #32)

En el manifiesto **principal** (`android/app/src/main/AndroidManifest.xml`):

- `INTERNET`: un proyecto nuevo de Flutter solo lo declara para depuración; sin él, el **APK de producción no conecta** aunque al depurar funcione.
- `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION` para el GPS.
- La cámara y la galería no piden permisos extra en Android con `image_picker`.

### 14.6 Problemas encontrados

- **Versiones de Android Gradle Plugin:** al actualizar Flutter, el build pedía una versión más nueva de AGP, Kotlin y Gradle; se actualizaron en `android/`.
- **Windows bloqueaba el build de producción** (Smart App Control bloqueó `gen_snapshot.exe`): registrado como bug en el Issue #34.
- **La ubicación se bloqueaba sin preguntar:** los permisos estaban en el manifiesto de otro proyecto; se corrigió declarándolos en el manifiesto principal.
- **El APK de producción no compilaba** por la revisión de lint de Android: usa una función de Java 21 (`List.removeLast`) y Flutter compila con Java 17. Solo pasaba en release. Se desactivó esa revisión del build de release (Issue #69).

### 14.7 Prueba 9.4 (recursos móviles)

Ejecutada en el Galaxy J6 con el APK de producción. Evidencia: Issue #68.

| Prueba | Resultado |
|---|---|
| El APK de producción conecta con la API e inicia sesión | ✅ |
| Tomar foto con la cámara y adjuntarla | ✅ |
| Elegir foto de la galería | ✅ |
| «Usar mi ubicación» con permiso concedido | ✅ |
| Ubicación con el permiso negado o el GPS apagado (mensaje, sin cerrarse) | ✅ |
| Acelerómetro: el medidor sigue el movimiento y cada sacudida suma un impacto en el modo traslado | ✅ |
| Los impactos quedan en el historial de la entrega | ✅ |
| «Reportar incidente» (manual) suma un impacto | ✅ |
| Flujo del operador: aceptar, recoger y entregar | ✅ |

---

## 15. Persistencia local

### 15.1 Qué se guarda

Usamos **`hive_ce`** (versión mantenida de Hive) con tres cajas (`lib/services/almacenamiento_local.dart`, Issue #59):

| Caja | Contenido | Para qué |
|---|---|---|
| `sesion` | token y usuario | al volver a abrir la app se entra sin pedir el login |
| `preferencias` | tema claro u oscuro | conservar la elección del usuario |
| `cache_entregas` | última lista (todas y «mías» por separado), cada detalle abierto y las categorías | ver los datos sin conexión |

Cada vez que llega una lista o un detalle del servidor, se guarda una copia. Al **cerrar sesión** se borran la sesión y la caché, para que el siguiente usuario no vea las entregas del anterior; el tema se queda porque es del dispositivo.

### 15.2 Por qué Hive

- Funciona igual en **Android, web (IndexedDB) y Windows** sin cambiar el código.
- Es una base clave-valor muy rápida; no hace falta SQL para guardar una lista y unos cuantos detalles.
- `shared_preferences` sirve para valores sueltos, no para listas de entregas; `sqflite` no funciona en web.

### 15.3 Decisiones

- **Se guarda texto JSON** (con el `toJson()` de cada modelo, Issue #51) en lugar de mapas: Hive regresa los mapas como `Map<dynamic, dynamic>` y los `fromJson` de los modelos esperan `Map<String, dynamic>`. Así tampoco hace falta generar adaptadores de Hive.
- **Datos dañados:** si algo guardado no se puede leer (por ejemplo, de una versión vieja de la app), se borra y se sigue sin él en lugar de cerrar la app.
- **Restaurar la sesión es síncrono:** se lee antes de dibujar la primera pantalla, así el router ya sabe si hay sesión y no aparece el login por un instante.
- **Verificación al abrir:** con la sesión guardada se llama a `/auth/me`. Si el token venció (401) se cierra la sesión; si no hay conexión, se sigue con lo guardado.
- **`hive_ce_flutter` fijo en 2.5.0:** la 2.6.0 compila una librería en C y pide Visual Studio en Windows, lo que rompía `flutter test` en la computadora del equipo.

### 15.4 Modo sin conexión (Issue #63)

- Si el servidor no responde, la app **no se cierra**: muestra la última lista, el detalle y las categorías guardados.
- Arriba de todas las pantallas aparece el banner «Sin conexión. Mostrando los últimos datos guardados.» con el botón **Reintentar**; al volver la conexión, Reintentar actualiza y el banner se quita.
- Mientras el servidor despierta (en Render tarda cerca de un minuto), ya se ven los datos guardados en lugar de una pantalla de carga.
- Una acción sin conexión (por ejemplo, cancelar) muestra el mensaje y no cambia nada.

### 15.5 Prueba 9.3 (conexión)

Ejecutada en el Galaxy J6 con modo avión; resultados y capturas en el Issue #63:

| Prueba | Resultado |
|---|---|
| Abrir la app con modo avión: entra con la sesión guardada y la última lista | ✅ |
| Aparece el banner con Reintentar | ✅ |
| Se abre el detalle guardado (sin fotos) | ✅ |
| Una acción sin conexión muestra el mensaje y no cierra la app | ✅ |
| Al quitar el modo avión, Reintentar actualiza y quita el banner | ✅ |

### 15.6 Limitación conocida

El token se guarda en Hive **sin cifrar**. Para un proyecto escolar es aceptable, pero en producción se usaría `flutter_secure_storage` (Keystore de Android) o una caja de Hive cifrada.

---

### Pruebas automáticas de esta parte

`cd app` → `flutter test`: **128 pruebas pasan** (más una de integración que se omite si no hay servidor configurado). Cubren el estado, las reglas del router, la persistencia, el modo sin conexión, el detector de impactos y las pantallas conectadas.
