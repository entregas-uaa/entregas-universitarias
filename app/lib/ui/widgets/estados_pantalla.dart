import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Mensaje centrado cuando no hay nada que mostrar (por ejemplo, un listado
/// vacío o una búsqueda sin resultados).
class EstadoVacio extends StatelessWidget {
  const EstadoVacio({
    super.key,
    required this.titulo,
    this.mensaje,
    this.icono = Icons.inbox_rounded,
    this.accion,
  });

  final String titulo;
  final String? mensaje;
  final IconData icono;

  /// Botón opcional, por ejemplo «Crear entrega».
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return _MensajeCentrado(
      icono: icono,
      colorIcono: Theme.of(context).colorScheme.onSurfaceVariant,
      titulo: titulo,
      mensaje: mensaje,
      accion: accion,
    );
  }
}

/// Mensaje de error con botón para reintentar.
class EstadoError extends StatelessWidget {
  const EstadoError({
    super.key,
    this.titulo = 'Algo salió mal',
    required this.mensaje,
    required this.onReintentar,
  });

  final String titulo;
  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return _MensajeCentrado(
      icono: Icons.error_outline_rounded,
      colorIcono: Theme.of(context).colorScheme.error,
      titulo: titulo,
      mensaje: mensaje,
      accion: OutlinedButton.icon(
        onPressed: onReintentar,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reintentar'),
      ),
    );
  }
}

/// Indicador de carga con un texto opcional.
class IndicadorCarga extends StatelessWidget {
  const IndicadorCarga({super.key, this.mensaje = 'Cargando…'});

  final String? mensaje;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Semantics(
        liveRegion: true,
        label: mensaje ?? 'Cargando',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (mensaje != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                mensaje!,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MensajeCentrado extends StatelessWidget {
  const _MensajeCentrado({
    required this.icono,
    required this.colorIcono,
    required this.titulo,
    this.mensaje,
    this.accion,
  });

  final IconData icono;
  final Color colorIcono;
  final String titulo;
  final String? mensaje;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 56, color: colorIcono),
            const SizedBox(height: AppSpacing.md),
            Text(titulo, textAlign: TextAlign.center, style: tema.textTheme.titleMedium),
            if (mensaje != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                mensaje!,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
              ),
            ],
            if (accion != null) ...[const SizedBox(height: AppSpacing.lg), accion!],
          ],
        ),
      ),
    );
  }
}
