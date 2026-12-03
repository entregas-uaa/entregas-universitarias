# entregas_app

App Flutter de Entregas universitarias (Android, web y Windows).

## Requisitos
- Flutter 3.47.4 (stable), Dart 3.13.3

## Cómo ejecutar
    cd app
    flutter pub get
    flutter run -d chrome     # web
    flutter run -d windows    # escritorio (requiere Visual Studio con C++)

## Carpetas de lib/
- ui/ — Rodrigo: pantallas, widgets y tema
- state/ — Santiago: estado (Provider)
- routing/ — Santiago: rutas (go_router)
- services/ — Santiago: cámara, ubicación, sensor y almacenamiento local
- data/ — Ramiro: modelos y cliente HTTP

## Manejo de estado

Usamos `provider` con `ChangeNotifier`.

- **Por qué:** es la opción que recomienda la documentación de Flutter para empezar, tiene poco código y cada integrante puede explicarla. Riverpod y Bloc resuelven lo mismo con más conceptos que no necesitamos.
- **`SesionProvider`:** usuario, token, iniciar sesión, registrarse y cerrar sesión.
- **`EntregasProvider`:** lista, categorías, conteos, detalle con fotos, si está cargando, el error y las acciones (crear, editar, cancelar, aceptar, recolección, entregar).
- **Cómo se conectan:** `EntregasProvider` es un `ChangeNotifierProxyProvider` de la sesión: si cambia el usuario se limpia y si la API responde 401 cierra la sesión.
- **Regla de capas:** las pantallas no importan `data/`. `state/mapeo.dart` convierte los modelos de `data/` en las vistas de `ui/modelos/vistas.dart`, y las acciones regresan `null` o el mensaje de error, que es lo que piden los botones de las pantallas.