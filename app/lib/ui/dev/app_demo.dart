// DEV: arranca una pantalla sola, con el tema de la app y un botón para cambiar
// entre claro y oscuro. Lo usan los archivos demo_*.dart. Se borra al final.
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

void correrDemo(Widget Function(BuildContext context, bool oscuro, ValueChanged<bool> cambiarTema) pantalla) {
  runApp(_AppDemo(pantalla: pantalla));
}

class _AppDemo extends StatefulWidget {
  const _AppDemo({required this.pantalla});
  final Widget Function(BuildContext, bool, ValueChanged<bool>) pantalla;

  @override
  State<_AppDemo> createState() => _AppDemoState();
}

class _AppDemoState extends State<_AppDemo> {
  bool _oscuro = false;

  void _cambiar(bool v) => setState(() => _oscuro = v);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      darkTheme: AppTheme.oscuro,
      themeMode: _oscuro ? ThemeMode.dark : ThemeMode.light,
      home: Builder(builder: (context) => widget.pantalla(context, _oscuro, _cambiar)),
      builder: (context, child) => Stack(
        children: [
          child!,
          Positioned(
            left: 12,
            bottom: 12,
            child: SafeArea(
              // Sin tooltip: este botón está fuera del Navigator y no tiene Overlay.
              child: Semantics(
                label: 'Cambiar tema (solo demo)',
                child: FloatingActionButton.small(
                  heroTag: 'tema-demo',
                  onPressed: () => _cambiar(!_oscuro),
                  child: Icon(_oscuro ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
