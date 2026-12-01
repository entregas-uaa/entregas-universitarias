import 'package:flutter/material.dart';

/// Interruptor de modo oscuro. No guarda nada: recibe el valor y avisa del
/// cambio con [onChanged]. Santiago lo conecta al estado en `state/`.
class InterruptorTema extends StatelessWidget {
  const InterruptorTema({super.key, required this.oscuro, required this.onChanged});

  final bool oscuro;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: const Text('Modo oscuro'),
      secondary: Icon(oscuro ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
      value: oscuro,
      onChanged: onChanged,
    );
  }
}
