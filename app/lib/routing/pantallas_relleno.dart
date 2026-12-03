// Pantallas de relleno para las rutas cuya pantalla todavía no existe en ui/.
// Cuando Rodrigo la termine, se cambia aquí por la real y este archivo se borra.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/preferencias_provider.dart';
import '../state/sesion_provider.dart';
import '../ui/widgets/interruptor_tema.dart';

class PantallaRelleno extends StatelessWidget {
  const PantallaRelleno({super.key, required this.titulo});

  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: const Center(child: Text('Pantalla en construcción')),
    );
  }
}

/// El perfil de relleno ya permite cambiar el tema y cerrar sesión.
class PerfilRelleno extends StatelessWidget {
  const PerfilRelleno({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionProvider>();
    final usuario = sesion.usuario;
    final preferencias = context.watch<PreferenciasProvider>();
    final oscuro =
        preferencias.oscuro ??
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (usuario != null) ...[
              Text(usuario.nombre),
              Text(usuario.correo),
              Text('Rol: ${usuario.rol}'),
              const SizedBox(height: 24),
            ],
            SizedBox(
              width: 320,
              child: InterruptorTema(
                oscuro: oscuro,
                onChanged: preferencias.cambiarTema,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              // Al cerrar sesión, el router manda solo a la pantalla de acceso.
              onPressed: sesion.cerrarSesion,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
