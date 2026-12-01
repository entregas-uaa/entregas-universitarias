import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/estado_visual.dart';

/// Pastilla con icono, palabra y color del estado de una entrega.
class ChipEstado extends StatelessWidget {
  const ChipEstado({super.key, required this.estado, this.compacto = false});

  /// Atajo para crear el chip con el texto que manda la API.
  factory ChipEstado.desdeApi(String estado, {bool cancelada = false, bool compacto = false}) =>
      ChipEstado(estado: EstadoVisual.desdeApi(estado, cancelada: cancelada), compacto: compacto);

  final EstadoVisual estado;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final color = estado.color(context);

    return Semantics(
      label: 'Estado: ${estado.etiqueta}',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
          horizontal: compacto ? AppSpacing.sm : 10,
          vertical: compacto ? 2 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pastilla),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(estado.icono, size: compacto ? 14 : 16, color: color),
            const SizedBox(width: 6),
            Text(
              estado.etiqueta,
              style: TextStyle(
                color: color,
                fontSize: compacto ? 12 : 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
