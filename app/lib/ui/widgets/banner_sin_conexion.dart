import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Franja que avisa que no hay conexión. Aparece y desaparece con una
/// animación según [visible] (el valor lo da `state/`).
class BannerSinConexion extends StatelessWidget {
  const BannerSinConexion({super.key, required this.visible, this.onReintentar});

  final bool visible;
  final VoidCallback? onReintentar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Material(
              color: esquema.error,
              child: SafeArea(
                bottom: false,
                child: Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_off_rounded, color: esquema.onError, size: 20),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Sin conexión. Mostrando los últimos datos guardados.',
                            style: TextStyle(color: esquema.onError, fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (onReintentar != null)
                          TextButton(
                            onPressed: onReintentar,
                            style: TextButton.styleFrom(foregroundColor: esquema.onError),
                            child: const Text('Reintentar'),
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
