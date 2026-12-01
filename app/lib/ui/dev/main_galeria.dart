// DEV: punto de entrada para abrir la galería sin tocar main.dart.
// flutter run -d chrome -t lib/ui/dev/main_galeria.dart
import 'package:flutter/material.dart';

import 'galeria_widgets.dart';

void main() {
  runApp(
    const MaterialApp(
      title: 'Galería de widgets',
      debugShowCheckedModeBanner: false,
      home: GaleriaWidgets(),
    ),
  );
}
