// DEV: flutter run -d chrome -t lib/ui/dev/demo_formulario.dart
import 'package:flutter/material.dart';

import '../pantallas/formulario/pantalla_formulario_entrega.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';
import 'datos_falsos.dart';

void main() => correrDemo((context, oscuro, cambiarTema) => const _DemoFormulario());

class _DemoFormulario extends StatefulWidget {
  const _DemoFormulario();

  @override
  State<_DemoFormulario> createState() => _DemoFormularioState();
}

class _DemoFormularioState extends State<_DemoFormulario> {
  bool _editar = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FilterChip(
                label: const Text('Modo editar (entrega #18)'),
                selected: _editar,
                onSelected: (v) => setState(() => _editar = v),
              ),
            ),
          ),
        ),
        Expanded(
          child: PantallaFormularioEntrega(
            key: ValueKey(_editar),
            categorias: categoriasFalsas,
            inicial: _editar ? entregasFalsas.firstWhere((e) => e.id == 18) : null,
            onUsarUbicacion: () async {
              await esperaServidor();
              return (lat: 21.9157, lng: -102.3187); // DEV
            },
            onTomarFoto: () async => fotoFalsaBytes,
            onElegirFoto: () async => fotoFalsaBytes,
            onGuardar: (d) async {
              await esperaServidor();
              if (!context.mounted) return null;
              avisar(context, 'Se enviaría: ${d.descripcion} (${d.fotosNuevas.length} fotos)');
              return null;
            },
          ),
        ),
      ],
    );
  }
}
