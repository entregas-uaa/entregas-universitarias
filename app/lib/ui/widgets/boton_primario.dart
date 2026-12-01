import 'package:flutter/material.dart';

/// Botón principal de cada pantalla. Con [cargando] muestra un indicador y
/// no deja volver a presionarlo (evita enviar el formulario dos veces).
class BotonPrimario extends StatelessWidget {
  const BotonPrimario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cargando = false,
  });

  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;

  @override
  Widget build(BuildContext context) {
    final colorIndicador = Theme.of(context).colorScheme.onPrimary;

    final Widget contenido = cargando
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: colorIndicador),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icono != null) ...[Icon(icono, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(texto, overflow: TextOverflow.ellipsis)),
            ],
          );

    return Semantics(
      button: true,
      label: cargando ? '$texto, cargando' : texto,
      excludeSemantics: true,
      child: FilledButton(
        onPressed: cargando ? null : onPressed,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: KeyedSubtree(key: ValueKey(cargando), child: contenido),
        ),
      ),
    );
  }
}
