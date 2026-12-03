// DEV: flutter run -d chrome -t lib/ui/dev/demo_detalle.dart
import 'package:flutter/material.dart';

import '../modelos/vistas.dart';
import '../pantallas/detalle/pantalla_detalle.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';
import 'datos_falsos.dart';

void main() => correrDemo((context, oscuro, cambiarTema) => const _DemoDetalle());

/// Elige una entrega de ejemplo y si la ves como su dueño o como operador.
class _DemoDetalle extends StatefulWidget {
  const _DemoDetalle();

  @override
  State<_DemoDetalle> createState() => _DemoDetalleState();
}

class _DemoDetalleState extends State<_DemoDetalle> {
  int _indice = 0;
  bool _operador = false;

  Future<String?> _ok() async {
    await esperaServidor();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final EntregaVista e = entregasFalsas[_indice];

    return Column(
      children: [
        Material(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<int>(
                    value: _indice,
                    items: [
                      for (var i = 0; i < entregasFalsas.length; i++)
                        DropdownMenuItem(value: i, child: Text('#${entregasFalsas[i].id} ${entregasFalsas[i].estado}')),
                    ],
                    onChanged: (v) => setState(() => _indice = v!),
                  ),
                  FilterChip(
                    label: const Text('Ver como operador'),
                    selected: _operador,
                    onSelected: (v) => setState(() => _operador = v),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: PantallaDetalle(
            key: ValueKey('$_indice-$_operador'),
            entrega: e,
            onEditar: _operador ? null : () => avisar(context, 'Abrir el formulario en modo edición'),
            onCancelar: _operador ? null : _ok,
            onAceptar: _operador ? _ok : null,
            onRecoger: _operador ? _ok : null,
            onEntregar: _operador ? (_) => _ok() : null,
            onModoTraslado: _operador ? () => avisar(context, 'Abrir modo traslado') : null,
            onAgregarFoto: () => avisar(context, 'Abrir cámara o galería'),
          ),
        ),
      ],
    );
  }
}
