import 'package:flutter/material.dart';

import '../../modelos/vistas.dart';
import '../../theme/app_spacing.dart';
import '../../theme/estado_visual.dart';
import '../../widgets/widgets.dart';

/// Listado de entregas con búsqueda, filtros y «deslizar para actualizar».
///
/// [entregas] en `null` significa «todavía cargando». Si [error] no es `null`
/// se muestra el estado de error. La búsqueda y los filtros se aplican aquí
/// sobre la lista recibida.
class PantallaListado extends StatefulWidget {
  const PantallaListado({
    super.key,
    required this.entregas,
    required this.onActualizar,
    required this.onAbrir,
    this.titulo = 'Mis entregas',
    this.categorias = const [],
    this.error,
    this.estadoInicial,
    this.onNueva,
  });

  final List<EntregaVista>? entregas;
  final String titulo;
  final List<CategoriaVista> categorias;
  final String? error;

  /// Filtro de estado con el que abre (por ejemplo, desde la pantalla principal).
  final String? estadoInicial;

  /// Se llama al deslizar hacia abajo y al presionar «Reintentar».
  final Future<void> Function() onActualizar;
  final ValueChanged<EntregaVista> onAbrir;

  /// Si se pasa, aparece el botón para crear una entrega (solo usuario).
  final VoidCallback? onNueva;

  @override
  State<PantallaListado> createState() => _PantallaListadoState();
}

class _PantallaListadoState extends State<PantallaListado> {
  final _buscar = TextEditingController();
  late String? _estado = widget.estadoInicial;
  int? _categoriaId;

  static const _estados = ['pendiente', 'aceptada', 'en_traslado', 'entregada'];

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  List<EntregaVista> _filtrar(List<EntregaVista> todas) {
    final q = _buscar.text.trim().toLowerCase();
    return todas.where((e) {
      if (_estado != null && (e.estado != _estado || e.cancelada)) return false;
      if (_categoriaId != null && e.categoriaId != _categoriaId) return false;
      if (q.isEmpty) return true;
      return e.descripcion.toLowerCase().contains(q) ||
          e.origenDescripcion.toLowerCase().contains(q) ||
          e.destinoDescripcion.toLowerCase().contains(q);
    }).toList();
  }

  bool get _hayFiltros => _estado != null || _categoriaId != null || _buscar.text.isNotEmpty;

  void _limpiar() => setState(() {
    _estado = null;
    _categoriaId = null;
    _buscar.clear();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      floatingActionButton: widget.onNueva == null
          ? null
          : FloatingActionButton.extended(
              onPressed: widget.onNueva,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Nueva'),
            ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
          child: Column(
            children: [
              _Filtros(
                buscar: _buscar,
                estado: _estado,
                estados: _estados,
                categorias: widget.categorias,
                categoriaId: _categoriaId,
                onBuscar: () => setState(() {}),
                onEstado: (e) => setState(() => _estado = e),
                onCategoria: (id) => setState(() => _categoriaId = id),
              ),
              Expanded(child: _contenido()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenido() {
    if (widget.error != null) {
      return EstadoError(mensaje: widget.error!, onReintentar: widget.onActualizar);
    }
    final todas = widget.entregas;
    if (todas == null) return const IndicadorCarga(mensaje: 'Cargando entregas…');

    final visibles = _filtrar(todas);

    return RefreshIndicator(
      onRefresh: widget.onActualizar,
      child: visibles.isEmpty
          // Un ListView para que «deslizar para actualizar» funcione aun sin datos.
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 360,
                  child: todas.isEmpty
                      ? EstadoVacio(
                          titulo: 'Aún no hay entregas',
                          mensaje: widget.onNueva != null
                              ? 'Cuando pidas un traslado aparecerá aquí.'
                              : 'Desliza hacia abajo para actualizar.',
                        )
                      : EstadoVacio(
                          icono: Icons.search_off_rounded,
                          titulo: 'Sin resultados',
                          mensaje: 'Ninguna entrega coincide con la búsqueda o los filtros.',
                          accion: _hayFiltros
                              ? OutlinedButton(onPressed: _limpiar, child: const Text('Quitar filtros'))
                              : null,
                        ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 96),
              itemCount: visibles.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final e = visibles[i];
                return TarjetaEntrega(
                  descripcion: e.descripcion,
                  origen: e.origenDescripcion,
                  destino: e.destinoDescripcion,
                  estado: e.estado,
                  cancelada: e.cancelada,
                  esFragil: e.esFragil,
                  categoria: e.categoria,
                  fecha: Formato.fecha(e.creadaEn),
                  onTap: () => widget.onAbrir(e),
                );
              },
            ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.buscar,
    required this.estado,
    required this.estados,
    required this.categorias,
    required this.categoriaId,
    required this.onBuscar,
    required this.onEstado,
    required this.onCategoria,
  });

  final TextEditingController buscar;
  final String? estado;
  final List<String> estados;
  final List<CategoriaVista> categorias;
  final int? categoriaId;
  final VoidCallback onBuscar;
  final ValueChanged<String?> onEstado;
  final ValueChanged<int?> onCategoria;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
      child: Column(
        children: [
          TextField(
            controller: buscar,
            onChanged: (_) => onBuscar(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por descripción, origen o destino',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: ListenableBuilder(
                listenable: buscar,
                builder: (_, _) => buscar.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Borrar búsqueda',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          buscar.clear();
                          onBuscar();
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ChoiceChip(label: const Text('Todas'), selected: estado == null, onSelected: (_) => onEstado(null)),
                for (final e in estados) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Builder(
                    builder: (context) {
                      final v = EstadoVisual.desdeApi(e);
                      return ChoiceChip(
                        avatar: Icon(v.icono, size: 18, color: v.color(context)),
                        label: Text(v.etiqueta),
                        selected: estado == e,
                        onSelected: (sel) => onEstado(sel ? e : null),
                      );
                    },
                  ),
                ],
                if (categorias.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.md),
                  // -1 = «todas» (un valor null cerraría el menú sin avisar).
                  PopupMenuButton<int>(
                    tooltip: 'Filtrar por categoría',
                    initialValue: categoriaId ?? -1,
                    onSelected: (id) => onCategoria(id == -1 ? null : id),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: -1, child: Text('Todas las categorías')),
                      for (final c in categorias) PopupMenuItem(value: c.id, child: Text(c.nombre)),
                    ],
                    child: Chip(
                      avatar: const Icon(Icons.category_rounded, size: 18),
                      label: Text(
                        categoriaId == null
                            ? 'Categoría'
                            : categorias.firstWhere((c) => c.id == categoriaId, orElse: () => categorias.first).nombre,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ),
    );
  }
}
