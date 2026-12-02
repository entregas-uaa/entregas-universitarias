// DEV: flutter run -d chrome -t lib/ui/dev/demo_listado.dart
import 'package:flutter/material.dart';

import '../modelos/vistas.dart';
import '../pantallas/listado/pantalla_listado.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';
import 'datos_falsos.dart';

void main() => correrDemo((context, oscuro, cambiarTema) => const _DemoListado());

/// Botones arriba para ver cada estado de la pantalla: con datos, vacío, error y cargando.
class _DemoListado extends StatefulWidget {
  const _DemoListado();

  @override
  State<_DemoListado> createState() => _DemoListadoState();
}

enum _Caso { datos, vacio, error, cargando }

class _DemoListadoState extends State<_DemoListado> {
  _Caso _caso = _Caso.datos;

  @override
  Widget build(BuildContext context) {
    final List<EntregaVista>? entregas = switch (_caso) {
      _Caso.datos => entregasFalsas,
      _Caso.vacio => const [],
      _ => null,
    };

    return Column(
      children: [
        Material(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: SegmentedButton<_Caso>(
                segments: const [
                  ButtonSegment(value: _Caso.datos, label: Text('Datos')),
                  ButtonSegment(value: _Caso.vacio, label: Text('Vacío')),
                  ButtonSegment(value: _Caso.error, label: Text('Error')),
                  ButtonSegment(value: _Caso.cargando, label: Text('Cargando')),
                ],
                selected: {_caso},
                onSelectionChanged: (s) => setState(() => _caso = s.first),
              ),
            ),
          ),
        ),
        Expanded(
          child: PantallaListado(
            entregas: entregas,
            categorias: categoriasFalsas,
            error: _caso == _Caso.error ? 'No pudimos conectar con el servidor.' : null,
            onActualizar: () async {
              await esperaServidor();
              if (mounted) setState(() => _caso = _Caso.datos);
            },
            onAbrir: (e) => avisar(context, 'Abrir detalle de la entrega #${e.id}'),
            onNueva: () => avisar(context, 'Abrir «Nueva solicitud»'),
          ),
        ),
      ],
    );
  }
}
