// DEV: punto de entrada para abrir la galería sin tocar main.dart.
// flutter run -d chrome -t lib/ui/dev/main_galeria.dart
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'galeria_widgets.dart';

void main() => runApp(const _AppGaleria());

class _AppGaleria extends StatefulWidget {
  const _AppGaleria();

  @override
  State<_AppGaleria> createState() => _AppGaleriaState();
}

class _AppGaleriaState extends State<_AppGaleria> {
  bool _oscuro = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Galería de widgets',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      darkTheme: AppTheme.oscuro,
      themeMode: _oscuro ? ThemeMode.dark : ThemeMode.light,
      home: GaleriaWidgets(oscuro: _oscuro, onCambiarTema: (v) => setState(() => _oscuro = v)),
    );
  }
}
