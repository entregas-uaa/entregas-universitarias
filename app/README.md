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