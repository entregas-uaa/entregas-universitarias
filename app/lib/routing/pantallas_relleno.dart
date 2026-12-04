// Pantalla de relleno para las rutas que no existen (errorBuilder del router).

import 'package:flutter/material.dart';

class PantallaRelleno extends StatelessWidget {
  const PantallaRelleno({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: const Center(child: Text('Pantalla en construcción')),
    );
  }
}
