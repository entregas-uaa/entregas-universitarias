import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../modelos/vistas.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/widgets.dart';

/// Formulario para pedir una entrega o editar una pendiente.
///
/// Con [inicial] en `null` es «Nueva solicitud»; con una entrega, «Editar».
/// La cámara, la galería y la ubicación las da `services/` (Santiago) mediante
/// las funciones que recibe; si no se pasan, su botón no aparece.
class PantallaFormularioEntrega extends StatefulWidget {
  const PantallaFormularioEntrega({
    super.key,
    required this.categorias,
    required this.onGuardar,
    this.inicial,
    this.onUsarUbicacion,
    this.onTomarFoto,
    this.onElegirFoto,
  });

  final List<CategoriaVista> categorias;
  final EntregaVista? inicial;

  /// Regresa `null` si se guardó, o el mensaje de error del servidor.
  final Future<String?> Function(DatosEntrega datos) onGuardar;

  /// Regresa las coordenadas actuales, o `null` si no hay permiso o falló.
  final Future<({double lat, double lng})?> Function()? onUsarUbicacion;

  /// Regresan los bytes de la foto (ya comprimida), o `null` si se canceló.
  final Future<Uint8List?> Function()? onTomarFoto;
  final Future<Uint8List?> Function()? onElegirFoto;

  @override
  State<PantallaFormularioEntrega> createState() => _PantallaFormularioEntregaState();
}

class _PantallaFormularioEntregaState extends State<PantallaFormularioEntrega> {
  final _formulario = GlobalKey<FormState>();
  late final _descripcion = TextEditingController(text: widget.inicial?.descripcion);
  late final _origen = TextEditingController(text: widget.inicial?.origenDescripcion);
  late final _destino = TextEditingController(text: widget.inicial?.destinoDescripcion);
  late int? _categoriaId = widget.inicial?.categoriaId;
  late bool _fragil = widget.inicial?.esFragil ?? false;
  ({double lat, double lng})? _coordenadas;
  final List<Uint8List> _fotos = [];
  bool _guardando = false;
  bool _buscandoUbicacion = false;
  String? _error;

  bool get _editando => widget.inicial != null;

  @override
  void dispose() {
    _descripcion.dispose();
    _origen.dispose();
    _destino.dispose();
    super.dispose();
  }

  Future<void> _usarUbicacion() async {
    setState(() => _buscandoUbicacion = true);
    final c = await widget.onUsarUbicacion!();
    if (!mounted) return;
    setState(() {
      _buscandoUbicacion = false;
      _coordenadas = c;
    });
    if (c == null) avisar(context, 'No se pudo obtener la ubicación. Revisa el permiso.', error: true);
  }

  Future<void> _agregarFoto(Future<Uint8List?> Function() fuente) async {
    final bytes = await fuente();
    if (bytes != null && mounted) setState(() => _fotos.add(bytes));
  }

  Future<void> _guardar() async {
    if (!(_formulario.currentState?.validate() ?? false)) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await widget.onGuardar(
      DatosEntrega(
        categoriaId: _categoriaId!,
        descripcion: _descripcion.text.trim(),
        esFragil: _fragil,
        origenDescripcion: _origen.text.trim(),
        destinoDescripcion: _destino.text.trim(),
        origenLat: _coordenadas?.lat,
        origenLng: _coordenadas?.lng,
        fotosNuevas: List.unmodifiable(_fotos),
      ),
    );
    if (!mounted) return;
    setState(() {
      _guardando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar entrega' : 'Nueva solicitud')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
          child: Form(
            key: _formulario,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _Titulo('¿Qué se va a trasladar?'),
                DropdownButtonFormField<int>(
                  initialValue: _categoriaId,
                  decoration: const InputDecoration(labelText: 'Categoría', prefixIcon: Icon(Icons.category_rounded)),
                  items: [for (final c in widget.categorias) DropdownMenuItem(value: c.id, child: Text(c.nombre))],
                  onChanged: _guardando ? null : (v) => setState(() => _categoriaId = v),
                  validator: (v) => v == null ? 'Elige una categoría' : null,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
                const SizedBox(height: AppSpacing.md),
                CampoTexto(
                  etiqueta: 'Descripción',
                  icono: Icons.notes_rounded,
                  controller: _descripcion,
                  lineas: 3,
                  habilitado: !_guardando,
                  ayuda: 'Qué es y cualquier detalle útil para quien lo lleve',
                  validator: (v) => Validadores.obligatorio(v, campo: 'La descripción'),
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(Icons.wine_bar_rounded, color: _fragil ? tema.colorScheme.error : null),
                  title: const Text('Es frágil'),
                  subtitle: const Text('El operador cuidará el paquete y se registrarán los golpes'),
                  value: _fragil,
                  onChanged: _guardando ? null : (v) => setState(() => _fragil = v),
                ),
                _Titulo('¿De dónde a dónde?'),
                CampoTexto(
                  etiqueta: 'Origen',
                  icono: Icons.trip_origin_rounded,
                  controller: _origen,
                  habilitado: !_guardando,
                  ayuda: 'Por ejemplo: Biblioteca, planta baja',
                  validator: (v) => Validadores.obligatorio(v, campo: 'El origen'),
                ),
                if (widget.onUsarUbicacion != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _guardando || _buscandoUbicacion ? null : _usarUbicacion,
                        icon: _buscandoUbicacion
                            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.my_location_rounded),
                        label: const Text('Usar mi ubicación'),
                      ),
                      if (_coordenadas != null)
                        InputChip(
                          avatar: const Icon(Icons.location_on_rounded, size: 18),
                          label: Text(
                            '${_coordenadas!.lat.toStringAsFixed(5)}, ${_coordenadas!.lng.toStringAsFixed(5)}',
                          ),
                          onDeleted: () => setState(() => _coordenadas = null),
                          deleteButtonTooltipMessage: 'Quitar ubicación',
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                CampoTexto(
                  etiqueta: 'Destino',
                  icono: Icons.place_rounded,
                  controller: _destino,
                  habilitado: !_guardando,
                  ayuda: 'Por ejemplo: Edificio 3, oficina de posgrado',
                  validator: (v) => Validadores.obligatorio(v, campo: 'El destino'),
                ),
                if (widget.onTomarFoto != null || widget.onElegirFoto != null) ...[
                  _Titulo(_editando ? 'Agregar fotos' : 'Fotos (opcional)'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      if (widget.onTomarFoto != null)
                        OutlinedButton.icon(
                          onPressed: _guardando ? null : () => _agregarFoto(widget.onTomarFoto!),
                          icon: const Icon(Icons.photo_camera_rounded),
                          label: const Text('Cámara'),
                        ),
                      if (widget.onElegirFoto != null)
                        OutlinedButton.icon(
                          onPressed: _guardando ? null : () => _agregarFoto(widget.onElegirFoto!),
                          icon: const Icon(Icons.photo_library_rounded),
                          label: const Text('Galería'),
                        ),
                    ],
                  ),
                  if (_fotos.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (var i = 0; i < _fotos.length; i++)
                          _Miniatura(bytes: _fotos[i], onQuitar: () => setState(() => _fotos.removeAt(i))),
                      ],
                    ),
                  ],
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _error!,
                    style: TextStyle(color: tema.colorScheme.error, fontWeight: FontWeight.w500),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                BotonPrimario(
                  texto: _editando ? 'Guardar cambios' : 'Enviar solicitud',
                  icono: Icons.send_rounded,
                  cargando: _guardando,
                  onPressed: _guardar,
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.md),
      child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.bytes, required this.onQuitar});
  final Uint8List bytes;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.medio),
          child: Image.memory(bytes, width: 88, height: 88, fit: BoxFit.cover),
        ),
        Positioned(
          top: -8,
          right: -8,
          child: IconButton.filledTonal(
            tooltip: 'Quitar foto',
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            onPressed: onQuitar,
            icon: const Icon(Icons.close_rounded),
          ),
        ),
      ],
    );
  }
}
