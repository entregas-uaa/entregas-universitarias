import 'package:flutter/material.dart';

import '../../modelos/vistas.dart';
import '../../theme/app_spacing.dart';
import '../../theme/estado_visual.dart';
import '../../widgets/widgets.dart';

/// Detalle de una entrega: datos, fotos, historial y acciones.
///
/// Las acciones cambian según quién la ve y el estado. Cada acción es una
/// función que regresa `null` si salió bien o el mensaje de error del servidor.
/// Si una función no se pasa, su botón no aparece.
class PantallaDetalle extends StatelessWidget {
  const PantallaDetalle({
    super.key,
    required this.entrega,
    this.onEditar,
    this.onCancelar,
    this.onAceptar,
    this.onRecoger,
    this.onEntregar,
    this.onModoTraslado,
    this.onAgregarFoto,
  });

  final EntregaVista entrega;

  /// Usuario dueño, solo si está pendiente.
  final VoidCallback? onEditar;
  final Future<String?> Function()? onCancelar;

  /// Operador.
  final Future<String?> Function()? onAceptar;

  /// Operador asignado.
  final Future<String?> Function()? onRecoger;
  final Future<String?> Function(String receptor)? onEntregar;

  /// Operador asignado, solo si es frágil y va en traslado.
  final VoidCallback? onModoTraslado;
  final VoidCallback? onAgregarFoto;

  @override
  Widget build(BuildContext context) {
    final e = entrega;

    return Scaffold(
      appBar: AppBar(
        title: Text('Entrega #${e.id}'),
        actions: [
          if (onEditar != null && e.esPendiente)
            IconButton(tooltip: 'Editar', onPressed: onEditar, icon: const Icon(Icons.edit_rounded)),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _Cabecera(entrega: e),
              const SizedBox(height: AppSpacing.md),
              _Acciones(detalle: this),
              const SizedBox(height: AppSpacing.md),
              _Datos(entrega: e),
              const SizedBox(height: AppSpacing.lg),
              _Seccion(
                titulo: 'Fotos de evidencia',
                accion: onAgregarFoto == null
                    ? null
                    : TextButton.icon(
                        onPressed: onAgregarFoto,
                        icon: const Icon(Icons.add_a_photo_rounded),
                        label: const Text('Agregar'),
                      ),
              ),
              _Fotos(fotos: e.fotos, idEntrega: e.id),
              const SizedBox(height: AppSpacing.lg),
              const _Seccion(titulo: 'Historial'),
              _Historial(eventos: e.historial),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.entrega});
  final EntregaVista entrega;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: ChipEstado.desdeApi(
                entrega.estado,
                cancelada: entrega.cancelada,
                key: ValueKey('${entrega.estado}-${entrega.cancelada}'),
              ),
            ),
            if (entrega.esFragil)
              Chip(
                avatar: Icon(Icons.wine_bar_rounded, size: 16, color: tema.colorScheme.error),
                label: const Text('Frágil'),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(entrega.descripcion, style: tema.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _Datos extends StatelessWidget {
  const _Datos({required this.entrega});
  final EntregaVista entrega;

  @override
  Widget build(BuildContext context) {
    final e = entrega;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          children: [
            _Dato(icono: Icons.trip_origin_rounded, etiqueta: 'Origen', valor: e.origenDescripcion),
            _Dato(icono: Icons.place_rounded, etiqueta: 'Destino', valor: e.destinoDescripcion),
            _Dato(icono: Icons.category_rounded, etiqueta: 'Categoría', valor: e.categoria),
            _Dato(icono: Icons.person_rounded, etiqueta: 'Solicitó', valor: e.solicitante),
            _Dato(icono: Icons.badge_rounded, etiqueta: 'Operador', valor: e.operador ?? 'Sin asignar'),
            _Dato(icono: Icons.event_rounded, etiqueta: 'Creada', valor: Formato.fecha(e.creadaEn)),
            if (e.receptorNombre != null)
              _Dato(icono: Icons.how_to_reg_rounded, etiqueta: 'Recibió', valor: e.receptorNombre!, destacado: true),
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.etiqueta, required this.valor, this.destacado = false});

  final IconData icono;
  final String etiqueta;
  final String valor;
  final bool destacado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListTile(
      dense: true,
      leading: Icon(icono, color: destacado ? EstadoVisual.entregada.color(context) : null),
      title: Text(etiqueta, style: TextStyle(color: tema.colorScheme.onSurfaceVariant)),
      subtitle: Text(valor, style: tema.textTheme.bodyLarge?.copyWith(fontWeight: destacado ? FontWeight.w600 : null)),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, this.accion});
  final String titulo;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(child: Text(titulo, style: Theme.of(context).textTheme.titleMedium)),
          ?accion,
        ],
      ),
    );
  }
}

/// Botones según rol y estado. Muestra «cargando» mientras el servidor responde.
class _Acciones extends StatefulWidget {
  const _Acciones({required this.detalle});
  final PantallaDetalle detalle;

  @override
  State<_Acciones> createState() => _AccionesState();
}

class _AccionesState extends State<_Acciones> {
  bool _cargando = false;

  Future<void> _ejecutar(Future<String?> Function() accion, String exito) async {
    setState(() => _cargando = true);
    final error = await accion();
    if (!mounted) return;
    setState(() => _cargando = false);
    avisar(context, error ?? exito, error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.detalle;
    final e = d.entrega;
    final botones = <Widget>[];

    if (e.cancelada) {
      return const _Aviso(icono: Icons.cancel_rounded, texto: 'Esta entrega fue cancelada.');
    }

    if (e.esPendiente && d.onAceptar != null) {
      botones.add(
        BotonPrimario(
          texto: 'Aceptar entrega',
          icono: Icons.how_to_reg_rounded,
          cargando: _cargando,
          onPressed: () => _ejecutar(d.onAceptar!, 'Entrega aceptada'),
        ),
      );
    }
    if (e.estado == 'aceptada' && d.onRecoger != null) {
      botones.add(
        BotonPrimario(
          texto: 'Registrar recolección',
          icono: Icons.local_shipping_rounded,
          cargando: _cargando,
          onPressed: () async {
            if (await confirmar(
              context,
              titulo: '¿Ya recogiste el paquete?',
              mensaje: 'La entrega pasará a «En traslado».',
              textoConfirmar: 'Sí, lo recogí',
            )) {
              await _ejecutar(d.onRecoger!, 'Recolección registrada');
            }
          },
        ),
      );
    }
    if (e.estado == 'en_traslado' && d.onEntregar != null) {
      if (e.esFragil && d.onModoTraslado != null) {
        botones.add(
          OutlinedButton.icon(
            onPressed: d.onModoTraslado,
            icon: const Icon(Icons.sensors_rounded),
            label: const Text('Abrir modo traslado'),
          ),
        );
      }
      botones.add(
        BotonPrimario(
          texto: 'Entregar',
          icono: Icons.assignment_turned_in_rounded,
          cargando: _cargando,
          onPressed: () async {
            final receptor = await pedirReceptor(context);
            if (receptor != null) await _ejecutar(() => d.onEntregar!(receptor), 'Entrega completada');
          },
        ),
      );
    }
    if (e.esPendiente && d.onCancelar != null) {
      botones.add(
        OutlinedButton.icon(
          onPressed: _cargando
              ? null
              : () async {
                  if (await confirmar(
                    context,
                    titulo: '¿Cancelar esta entrega?',
                    mensaje: 'Ya no se podrá aceptar ni editar.',
                    textoConfirmar: 'Sí, cancelar',
                    peligroso: true,
                  )) {
                    await _ejecutar(d.onCancelar!, 'Entrega cancelada');
                  }
                },
          icon: const Icon(Icons.cancel_rounded),
          label: const Text('Cancelar entrega'),
        ),
      );
    }

    if (botones.isEmpty) {
      if (e.estado == 'entregada') {
        return const _Aviso(icono: Icons.check_circle_rounded, texto: 'Entrega completada.');
      }
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in botones)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: b,
          ),
      ],
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      children: [
        Icon(icono, color: color, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Text(texto, style: TextStyle(color: color)),
      ],
    );
  }
}

class _Fotos extends StatelessWidget {
  const _Fotos({required this.fotos, required this.idEntrega});
  final List<ImageProvider> fotos;
  final int idEntrega;

  @override
  Widget build(BuildContext context) {
    if (fotos.isEmpty) {
      return const _Aviso(icono: Icons.hide_image_rounded, texto: 'Sin fotos.');
    }
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: fotos.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final tag = 'foto-$idEntrega-$i';
          return Semantics(
            button: true,
            label: 'Foto ${i + 1} de ${fotos.length}, ampliar',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.medio),
              onTap: () => Navigator.of(context).push(
                PageRouteBuilder<void>(
                  opaque: false,
                  barrierColor: Colors.black87,
                  barrierDismissible: true,
                  pageBuilder: (_, _, _) => _FotoAmpliada(foto: fotos[i], tag: tag),
                ),
              ),
              child: Hero(
                tag: tag,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.medio),
                  child: Image(image: fotos[i], width: 110, height: 110, fit: BoxFit.cover),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FotoAmpliada extends StatelessWidget {
  const _FotoAmpliada({required this.foto, required this.tag});
  final ImageProvider foto;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'Cerrar',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Center(
          child: InteractiveViewer(
            maxScale: 4,
            child: Hero(
              tag: tag,
              child: Image(image: foto, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

/// Línea de tiempo del historial, del más reciente al más antiguo.
class _Historial extends StatelessWidget {
  const _Historial({required this.eventos});
  final List<EventoVista> eventos;

  @override
  Widget build(BuildContext context) {
    if (eventos.isEmpty) return const _Aviso(icono: Icons.history_rounded, texto: 'Sin movimientos.');
    final ordenados = [...eventos]..sort((a, b) => b.creadoEn.compareTo(a.creadoEn));

    return Column(
      children: [
        for (var i = 0; i < ordenados.length; i++)
          _RenglonHistorial(evento: ordenados[i], ultimo: i == ordenados.length - 1),
      ],
    );
  }
}

class _RenglonHistorial extends StatelessWidget {
  const _RenglonHistorial({required this.evento, required this.ultimo});
  final EventoVista evento;
  final bool ultimo;

  (IconData, Color, String) _estilo(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final ev = evento;
    switch (ev.tipoEvento) {
      case 'impacto':
        final i = ev.intensidad?.toStringAsFixed(1) ?? '?';
        return (Icons.bolt_rounded, esquema.error, 'Impacto detectado ($i m/s²)');
      case 'cancelacion':
        return (EstadoVisual.cancelada.icono, EstadoVisual.cancelada.color(context), 'Entrega cancelada');
      case 'edicion':
        return (Icons.edit_rounded, esquema.onSurfaceVariant, 'Datos editados');
      case 'creacion':
        return (Icons.add_circle_rounded, EstadoVisual.pendiente.color(context), 'Solicitud creada');
      default:
        final v = EstadoVisual.desdeApi(ev.estadoNuevo ?? 'pendiente');
        return (v.icono, v.color(context), 'Cambió a «${v.etiqueta}»');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final (icono, color, texto) = _estilo(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withValues(alpha: 0.6)),
                  ),
                  child: Icon(icono, size: 18, color: color),
                ),
                if (!ultimo) Expanded(child: Container(width: 2, color: tema.colorScheme.outlineVariant)),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4, bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(texto, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '${evento.usuario} · ${Formato.fecha(evento.creadoEn)}',
                    style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                  if (evento.detalle != null) ...[const SizedBox(height: 2), Text(evento.detalle!)],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
