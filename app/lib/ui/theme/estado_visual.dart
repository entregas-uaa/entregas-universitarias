import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Cómo se ve cada estado de una entrega: palabra, icono y color.
///
/// Recibe el texto que manda la API (`pendiente`, `aceptada`, `en_traslado`,
/// `entregada`) para no depender de los modelos de `data/`.
enum EstadoVisual {
  pendiente('Pendiente', Icons.schedule_rounded, AppColors.pendienteClaro, AppColors.pendienteOscuro),
  aceptada('Aceptada', Icons.how_to_reg_rounded, AppColors.aceptadaClaro, AppColors.aceptadaOscuro),
  enTraslado('En traslado', Icons.local_shipping_rounded, AppColors.enTrasladoClaro, AppColors.enTrasladoOscuro),
  entregada('Entregada', Icons.check_circle_rounded, AppColors.entregadaClaro, AppColors.entregadaOscuro),
  cancelada('Cancelada', Icons.cancel_rounded, AppColors.canceladaClaro, AppColors.canceladaOscuro);

  const EstadoVisual(this.etiqueta, this.icono, this._claro, this._oscuro);

  final String etiqueta;
  final IconData icono;
  final Color _claro;
  final Color _oscuro;

  /// Color del estado según el tema activo.
  Color color(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _oscuro : _claro;

  /// Convierte el estado de la API. Si la entrega está cancelada, gana
  /// «Cancelada» aunque siga en `pendiente`.
  static EstadoVisual desdeApi(String estado, {bool cancelada = false}) {
    if (cancelada) return EstadoVisual.cancelada;
    return switch (estado) {
      'pendiente' => EstadoVisual.pendiente,
      'aceptada' => EstadoVisual.aceptada,
      'en_traslado' => EstadoVisual.enTraslado,
      'entregada' => EstadoVisual.entregada,
      _ => EstadoVisual.pendiente,
    };
  }
}
