// DEV: flutter run -d chrome -t lib/ui/dev/demo_operador.dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../pantallas/operador/pantalla_modo_traslado.dart';
import '../pantallas/operador/pantalla_operador.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';
import 'datos_falsos.dart';

void main() => correrDemo((context, oscuro, cambiarTema) => const _DemoOperador());

class _DemoOperador extends StatelessWidget {
  const _DemoOperador();

  Future<String?> _ok() async {
    await esperaServidor();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PantallaOperador(
        porAtender: entregasFalsas.where((e) => e.esPendiente).toList(),
        asignadas: entregasFalsas.where((e) => e.operador == 'Luis Mora' && e.estado != 'entregada').toList(),
        onActualizar: esperaServidor,
        onAbrir: (e) => avisar(context, 'Abrir detalle de la entrega #${e.id}'),
        onAceptar: (_) => _ok(),
        onRecoger: (_) => _ok(),
        onEntregar: (_, _) => _ok(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _DemoModoTraslado())),
        icon: const Icon(Icons.sensors_rounded),
        label: const Text('Modo traslado'),
      ),
    );
  }
}

/// Simula el acelerómetro: cada 300 ms un valor al azar, y a veces un golpe.
class _DemoModoTraslado extends StatefulWidget {
  const _DemoModoTraslado();

  @override
  State<_DemoModoTraslado> createState() => _DemoModoTrasladoState();
}

class _DemoModoTrasladoState extends State<_DemoModoTraslado> {
  final _azar = Random();
  late final Timer _timer;
  double _nivel = 2;
  int _impactos = 1;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 300), (_) {
      final golpe = _azar.nextDouble() < 0.06;
      setState(() {
        _nivel = golpe ? 16 + _azar.nextDouble() * 12 : 1 + _azar.nextDouble() * 5;
        if (golpe) _impactos++;
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PantallaModoTraslado(
      descripcion: 'Microscopio para el laboratorio de biología',
      nivel: _nivel,
      impactos: _impactos,
      onReportarIncidente: () {
        setState(() => _impactos++);
        avisar(context, 'Incidente reportado');
      },
    );
  }
}
