// DEV: flutter run -d chrome -t lib/ui/dev/demo_principal.dart
import 'package:flutter/material.dart';

import '../pantallas/principal/pantalla_principal.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';

void main() => correrDemo((context, oscuro, cambiarTema) => const _DemoPrincipal());

class _DemoPrincipal extends StatefulWidget {
  const _DemoPrincipal();

  @override
  State<_DemoPrincipal> createState() => _DemoPrincipalState();
}

class _DemoPrincipalState extends State<_DemoPrincipal> {
  bool _operador = false;

  @override
  Widget build(BuildContext context) {
    void toque(String que) => avisar(context, 'Abrir «$que» (lo conecta el enrutador)');

    return Stack(
      children: [
        PantallaPrincipal(
          nombre: _operador ? 'Luis Mora' : 'Ana Pérez',
          rol: _operador ? 'operador' : 'usuario',
          conteos: const {'pendiente': 3, 'aceptada': 1, 'en_traslado': 2, 'entregada': 7}, // DEV
          onNuevaSolicitud: () => toque('Nueva solicitud'),
          onMisEntregas: () => toque('Mis entregas'),
          onPorAtender: () => toque('Por atender'),
          onAsignadas: () => toque('Asignadas a mí'),
          onVerEstado: (e) => toque('Listado filtrado: $e'),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: SafeArea(
            child: FilterChip(
              label: const Text('Ver como operador'),
              selected: _operador,
              onSelected: (v) => setState(() => _operador = v),
            ),
          ),
        ),
      ],
    );
  }
}
