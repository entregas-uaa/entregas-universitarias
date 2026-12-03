import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/widgets.dart';

/// Perfil y configuración: datos de la persona, cambiar contraseña, tema y
/// cerrar sesión (con confirmación).
class PantallaPerfil extends StatelessWidget {
  const PantallaPerfil({
    super.key,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.oscuro,
    required this.onCambiarTema,
    required this.onCambiarContrasena,
    required this.onCerrarSesion,
  });

  final String nombre;
  final String correo;
  final String rol;
  final bool oscuro;
  final ValueChanged<bool> onCambiarTema;

  /// Regresa `null` si se cambió, o el mensaje de error del servidor.
  final Future<String?> Function(String nueva) onCambiarContrasena;
  final VoidCallback onCerrarSesion;

  String get _iniciales {
    final partes = nombre.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    return (partes.first[0] + (partes.length > 1 ? partes[1][0] : '')).toUpperCase();
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final ok = await confirmar(
      context,
      titulo: '¿Cerrar sesión?',
      mensaje: 'Tendrás que volver a escribir tu correo y contraseña.',
      textoConfirmar: 'Cerrar sesión',
      peligroso: true,
    );
    if (ok) onCerrarSesion();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: tema.colorScheme.primary.withValues(alpha: 0.12),
                        foregroundColor: tema.colorScheme.primary,
                        child: Text(_iniciales, style: tema.textTheme.titleLarge),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nombre, style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                            Text(correo, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
                            const SizedBox(height: AppSpacing.xs),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(rol == 'operador' ? Icons.badge_rounded : Icons.person_rounded, size: 16),
                              label: Text(Formato.rol(rol)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Seguridad', style: tema.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              _CambiarContrasena(onCambiar: onCambiarContrasena),
              const SizedBox(height: AppSpacing.lg),
              Text('Apariencia', style: tema.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Card(
                child: InterruptorTema(oscuro: oscuro, onChanged: onCambiarTema),
              ),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: tema.colorScheme.error,
                  side: BorderSide(color: tema.colorScheme.error),
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => _cerrarSesion(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar sesión'),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _CambiarContrasena extends StatefulWidget {
  const _CambiarContrasena({required this.onCambiar});
  final Future<String?> Function(String nueva) onCambiar;

  @override
  State<_CambiarContrasena> createState() => _CambiarContrasenaState();
}

class _CambiarContrasenaState extends State<_CambiarContrasena> {
  final _formulario = GlobalKey<FormState>();
  final _nueva = TextEditingController();
  final _confirmar = TextEditingController();
  bool _abierto = false;
  bool _cargando = false;

  @override
  void dispose() {
    _nueva.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!(_formulario.currentState?.validate() ?? false)) return;
    setState(() => _cargando = true);
    final error = await widget.onCambiar(_nueva.text);
    if (!mounted) return;
    setState(() => _cargando = false);
    if (error == null) {
      _nueva.clear();
      _confirmar.clear();
      setState(() => _abierto = false);
    }
    avisar(context, error ?? 'Contraseña actualizada', error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.lock_reset_rounded),
            title: const Text('Cambiar contraseña'),
            trailing: AnimatedRotation(
              turns: _abierto ? 0.5 : 0,
              duration: const Duration(milliseconds: 200),
              child: const Icon(Icons.expand_more_rounded),
            ),
            onTap: () => setState(() => _abierto = !_abierto),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_abierto
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                    child: Form(
                      key: _formulario,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          CampoTexto(
                            etiqueta: 'Nueva contraseña',
                            icono: Icons.lock_rounded,
                            controller: _nueva,
                            esContrasena: true,
                            habilitado: !_cargando,
                            ayuda: 'Al menos 8 caracteres',
                            validator: Validadores.contrasena,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          CampoTexto(
                            etiqueta: 'Confirmar contraseña',
                            icono: Icons.lock_rounded,
                            controller: _confirmar,
                            esContrasena: true,
                            habilitado: !_cargando,
                            validator: Validadores.igualA(() => _nueva.text),
                            onSubmitted: (_) => _guardar(),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          BotonPrimario(texto: 'Guardar contraseña', cargando: _cargando, onPressed: _guardar),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
