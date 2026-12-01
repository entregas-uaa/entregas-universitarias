import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'chip_estado.dart';

/// Tarjeta de una entrega en el listado. Recibe datos simples (no el modelo
/// de `data/`) para que la UI no dependa de cómo llega la información.
class TarjetaEntrega extends StatelessWidget {
  const TarjetaEntrega({
    super.key,
    required this.descripcion,
    required this.origen,
    required this.destino,
    required this.estado,
    this.categoria,
    this.esFragil = false,
    this.cancelada = false,
    this.fecha,
    this.onTap,
  });

  final String descripcion;
  final String origen;
  final String destino;

  /// Estado tal como lo manda la API: `pendiente`, `aceptada`, `en_traslado` o `entregada`.
  final String estado;
  final String? categoria;
  final bool esFragil;
  final bool cancelada;
  final String? fecha;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final suave = tema.colorScheme.onSurfaceVariant;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChipEstado.desdeApi(estado, cancelada: cancelada, compacto: true),
                  if (esFragil) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Tooltip(
                      message: 'Frágil',
                      child: Icon(Icons.wine_bar_rounded, size: 18, color: tema.colorScheme.error),
                    ),
                  ],
                  const Spacer(),
                  if (categoria != null)
                    Text(categoria!, style: tema.textTheme.labelMedium?.copyWith(color: suave)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tema.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.sm),
              _Ruta(icono: Icons.trip_origin_rounded, texto: origen, color: suave),
              const SizedBox(height: AppSpacing.xs),
              _Ruta(icono: Icons.place_rounded, texto: destino, color: suave),
              if (fecha != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(fecha!, style: tema.textTheme.bodySmall?.copyWith(color: suave)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Ruta extends StatelessWidget {
  const _Ruta({required this.icono, required this.texto, required this.color});

  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color)),
        ),
      ],
    );
  }
}
