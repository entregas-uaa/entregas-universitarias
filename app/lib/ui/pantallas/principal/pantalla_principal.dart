import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../theme/estado_visual.dart';
import '../../widgets/widgets.dart';

/// Pantalla de inicio: saludo, conteo por estado y accesos según el rol.
///
/// Recibe todo de afuera: los conteos los calcula `state/` y los botones
/// avisan con funciones para que el enrutador (Santiago) navegue.
class PantallaPrincipal extends StatelessWidget {
  const PantallaPrincipal({
    super.key,
    required this.nombre,
    required this.rol,
    required this.conteos,
    this.onNuevaSolicitud,
    this.onMisEntregas,
    this.onPorAtender,
    this.onAsignadas,
    this.onVerEstado,
    this.onPerfil,
  });

  final String nombre;

  /// `usuario` u `operador`.
  final String rol;

  /// Cuántas entregas hay en cada estado, con la llave de la API
  /// (`pendiente`, `aceptada`, `en_traslado`, `entregada`).
  final Map<String, int> conteos;

  final VoidCallback? onNuevaSolicitud;
  final VoidCallback? onMisEntregas;
  final VoidCallback? onPorAtender;
  final VoidCallback? onAsignadas;

  /// Al tocar una tarjeta de conteo: abre el listado filtrado por ese estado.
  final ValueChanged<String>? onVerEstado;

  /// Abre el perfil (tema, contraseña y cerrar sesión).
  final VoidCallback? onPerfil;

  bool get _esOperador => rol == 'operador';

  static const _estados = ['pendiente', 'aceptada', 'en_traslado', 'entregada'];

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final primerNombre = nombre.trim().split(' ').first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inicio'),
        actions: [
          if (onPerfil != null)
            IconButton(
              onPressed: onPerfil,
              icon: const Icon(Icons.account_circle_rounded),
              tooltip: 'Perfil',
            ),
        ],
      ),
      floatingActionButton: _esOperador
          ? null
          : FloatingActionButton.extended(
              onPressed: onNuevaSolicitud,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva solicitud'),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 96),
            children: [
              Text('Hola, $primerNombre', style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(
                    _esOperador ? Icons.badge_rounded : Icons.person_rounded,
                    size: 18,
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(Formato.rol(rol), style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(_esOperador ? 'Todas las entregas' : 'Tus entregas', style: tema.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (context, c) {
                  final columnas = c.maxWidth >= 640 ? 4 : 2;
                  const espacio = AppSpacing.sm;
                  final ancho = (c.maxWidth - espacio * (columnas - 1)) / columnas;
                  return Wrap(
                    spacing: espacio,
                    runSpacing: espacio,
                    children: [
                      for (final e in _estados)
                        SizedBox(
                          width: ancho,
                          child: _TarjetaConteo(
                            estado: EstadoVisual.desdeApi(e),
                            cantidad: conteos[e] ?? 0,
                            onTap: onVerEstado == null ? null : () => onVerEstado!(e),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Accesos', style: tema.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (_esOperador) ...[
                _Acceso(
                  icono: Icons.inbox_rounded,
                  titulo: 'Por atender',
                  subtitulo: 'Entregas pendientes que nadie ha aceptado',
                  onTap: onPorAtender,
                ),
                const SizedBox(height: AppSpacing.sm),
                _Acceso(
                  icono: Icons.assignment_ind_rounded,
                  titulo: 'Asignadas a mí',
                  subtitulo: 'Las que aceptaste: recoger y entregar',
                  onTap: onAsignadas,
                ),
              ] else ...[
                _Acceso(
                  icono: Icons.add_box_rounded,
                  titulo: 'Nueva solicitud',
                  subtitulo: 'Pide un traslado dentro del campus',
                  onTap: onNuevaSolicitud,
                ),
                const SizedBox(height: AppSpacing.sm),
                _Acceso(
                  icono: Icons.list_alt_rounded,
                  titulo: 'Mis entregas',
                  subtitulo: 'Revisa el estado y el historial',
                  onTap: onMisEntregas,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TarjetaConteo extends StatelessWidget {
  const _TarjetaConteo({required this.estado, required this.cantidad, this.onTap});

  final EstadoVisual estado;
  final int cantidad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = estado.color(context);

    return Semantics(
      button: onTap != null,
      label: '${estado.etiqueta}: $cantidad',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(estado.icono, color: color),
                const SizedBox(height: AppSpacing.sm),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: cantidad),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text(
                    '$v',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  estado.etiqueta,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Acceso extends StatelessWidget {
  const _Acceso({required this.icono, required this.titulo, required this.subtitulo, this.onTap});

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        leading: CircleAvatar(
          backgroundColor: esquema.primary.withValues(alpha: 0.12),
          foregroundColor: esquema.primary,
          child: Icon(icono),
        ),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitulo),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
