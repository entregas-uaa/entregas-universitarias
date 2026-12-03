import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/widgets.dart';

/// «Modo traslado»: lo ve el operador mientras lleva una entrega frágil.
///
/// No lee el sensor: `services/` (Santiago) le pasa [nivel] (la fuerza actual,
/// en m/s²) e [impactos] (cuántos se han registrado). En web y escritorio no
/// hay acelerómetro: [sensorDisponible] en `false` muestra solo el botón
/// «Reportar incidente».
class PantallaModoTraslado extends StatelessWidget {
  const PantallaModoTraslado({
    super.key,
    required this.descripcion,
    required this.nivel,
    required this.impactos,
    required this.onReportarIncidente,
    this.umbral = 15,
    this.nivelMaximo = 30,
    this.sensorDisponible = true,
    this.conectado = true,
  });

  final String descripcion;
  final double nivel;
  final int impactos;

  /// A partir de este nivel se considera un golpe.
  final double umbral;
  final double nivelMaximo;
  final bool sensorDisponible;
  final bool conectado;
  final VoidCallback onReportarIncidente;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Modo traslado')),
      body: Column(
        children: [
          BannerSinConexion(visible: !conectado),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Chip(
                        avatar: Icon(Icons.wine_bar_rounded, size: 16, color: tema.colorScheme.error),
                        label: const Text('Entrega frágil'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(descripcion, textAlign: TextAlign.center, style: tema.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xl),
                      if (sensorDisponible)
                        _Medidor(nivel: nivel, umbral: umbral, maximo: nivelMaximo)
                      else
                        const EstadoVacio(
                          icono: Icons.sensors_off_rounded,
                          titulo: 'Sin acelerómetro',
                          mensaje: 'En este dispositivo reporta los golpes con el botón.',
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      _ContadorImpactos(impactos: impactos),
                      const SizedBox(height: AppSpacing.xl),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tema.colorScheme.error,
                          side: BorderSide(color: tema.colorScheme.error),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: onReportarIncidente,
                        icon: const Icon(Icons.report_rounded),
                        label: const Text('Reportar incidente'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Arco que se llena según la fuerza. Pasa a color de error al superar el umbral.
class _Medidor extends StatelessWidget {
  const _Medidor({required this.nivel, required this.umbral, required this.maximo});

  final double nivel;
  final double umbral;
  final double maximo;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final golpe = nivel >= umbral;
    final sinAnimacion = MediaQuery.of(context).disableAnimations;
    final color = golpe ? esquema.error : esquema.secondary;

    return Semantics(
      label: 'Nivel de movimiento ${nivel.toStringAsFixed(1)} metros por segundo al cuadrado',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: (nivel / maximo).clamp(0, 1)),
        duration: sinAnimacion ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        builder: (context, v, _) => SizedBox.square(
          dimension: 220,
          child: CustomPaint(
            painter: _ArcoPainter(valor: v, umbral: umbral / maximo, color: color, fondo: esquema.outlineVariant),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(golpe ? Icons.warning_rounded : Icons.sensors_rounded, color: color, size: 32),
                  Text(
                    nivel.toStringAsFixed(1),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text('m/s²', style: TextStyle(color: esquema.onSurfaceVariant)),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    golpe ? 'Golpe detectado' : 'Movimiento normal',
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcoPainter extends CustomPainter {
  _ArcoPainter({required this.valor, required this.umbral, required this.color, required this.fondo});

  final double valor;
  final double umbral;
  final Color color;
  final Color fondo;

  static const _inicio = math.pi * 0.75;
  static const _barrido = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arco = rect.deflate(12);
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(arco, _inicio, _barrido, false, pincel..color = fondo);
    canvas.drawArc(arco, _inicio, _barrido * valor, false, pincel..color = color);

    // Marca del umbral.
    final angulo = _inicio + _barrido * umbral;
    final centro = rect.center;
    final r = arco.width / 2;
    final marca = Paint()
      ..color = color
      ..strokeWidth = 3;
    canvas.drawLine(
      centro + Offset(math.cos(angulo), math.sin(angulo)) * (r - 14),
      centro + Offset(math.cos(angulo), math.sin(angulo)) * (r + 14),
      marca,
    );
  }

  @override
  bool shouldRepaint(_ArcoPainter old) =>
      old.valor != valor || old.color != color || old.umbral != umbral || old.fondo != fondo;
}

/// Contador que «salta» cada vez que se registra un impacto.
class _ContadorImpactos extends StatelessWidget {
  const _ContadorImpactos({required this.impactos});
  final int impactos;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final sinAnimacion = MediaQuery.of(context).disableAnimations;

    return Semantics(
      liveRegion: true,
      label: '$impactos impactos registrados',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bolt_rounded, color: impactos > 0 ? esquema.error : esquema.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          AnimatedSwitcher(
            duration: sinAnimacion ? Duration.zero : const Duration(milliseconds: 400),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: Tween(begin: 1.8, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.elasticOut)),
              child: FadeTransition(opacity: a, child: child),
            ),
            child: Text(
              '$impactos',
              key: ValueKey(impactos),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(impactos == 1 ? 'impacto registrado' : 'impactos registrados'),
        ],
      ),
    );
  }
}
