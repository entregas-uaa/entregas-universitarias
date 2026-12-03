import 'package:flutter/material.dart';

import '../../modelos/vistas.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/widgets.dart';

/// Administración y seguimiento del operador: dos pestañas, «Por atender»
/// (pendientes sin operador) y «Asignadas a mí», con acciones rápidas.
///
/// Cada acción regresa `null` si salió bien o el mensaje de error del servidor.
class PantallaOperador extends StatelessWidget {
  const PantallaOperador({
    super.key,
    required this.porAtender,
    required this.asignadas,
    required this.onActualizar,
    required this.onAbrir,
    required this.onAceptar,
    required this.onRecoger,
    required this.onEntregar,
    this.error,
  });

  /// `null` mientras carga.
  final List<EntregaVista>? porAtender;
  final List<EntregaVista>? asignadas;
  final String? error;

  final Future<void> Function() onActualizar;
  final ValueChanged<EntregaVista> onAbrir;
  final Future<String?> Function(EntregaVista e) onAceptar;
  final Future<String?> Function(EntregaVista e) onRecoger;
  final Future<String?> Function(EntregaVista e, String receptor) onEntregar;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Seguimiento'),
          bottom: TabBar(
            tabs: [
              Tab(icon: const Icon(Icons.inbox_rounded), text: 'Por atender (${porAtender?.length ?? '…'})'),
              Tab(icon: const Icon(Icons.assignment_ind_rounded), text: 'Asignadas a mí (${asignadas?.length ?? '…'})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _Lista(
              entregas: porAtender,
              error: error,
              vacio: 'No hay entregas pendientes por atender.',
              onActualizar: onActualizar,
              onAbrir: onAbrir,
              accionDe: (e) => e.esPendiente
                  ? _Accion('Aceptar', Icons.how_to_reg_rounded, () => onAceptar(e), 'Entrega aceptada')
                  : null,
            ),
            _Lista(
              entregas: asignadas,
              error: error,
              vacio: 'Todavía no tienes entregas asignadas.',
              onActualizar: onActualizar,
              onAbrir: onAbrir,
              accionDe: (e) => switch (e.estado) {
                'aceptada' => _Accion(
                  'Recoger',
                  Icons.local_shipping_rounded,
                  () => onRecoger(e),
                  'Recolección registrada',
                ),
                'en_traslado' => _Accion(
                  'Entregar',
                  Icons.assignment_turned_in_rounded,
                  () => onEntregar(e, ''),
                  'Entrega completada',
                  pideReceptor: (receptor) => onEntregar(e, receptor),
                ),
                _ => null,
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Accion {
  const _Accion(this.texto, this.icono, this.ejecutar, this.exito, {this.pideReceptor});

  final String texto;
  final IconData icono;
  final Future<String?> Function() ejecutar;
  final String exito;

  /// Si existe, antes de ejecutar se pide el nombre de quien recibió.
  final Future<String?> Function(String receptor)? pideReceptor;
}

class _Lista extends StatelessWidget {
  const _Lista({
    required this.entregas,
    required this.error,
    required this.vacio,
    required this.onActualizar,
    required this.onAbrir,
    required this.accionDe,
  });

  final List<EntregaVista>? entregas;
  final String? error;
  final String vacio;
  final Future<void> Function() onActualizar;
  final ValueChanged<EntregaVista> onAbrir;
  final _Accion? Function(EntregaVista e) accionDe;

  @override
  Widget build(BuildContext context) {
    if (error != null) return EstadoError(mensaje: error!, onReintentar: onActualizar);
    final lista = entregas;
    if (lista == null) return const IndicadorCarga();

    return RefreshIndicator(
      onRefresh: onActualizar,
      child: lista.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 360,
                  child: EstadoVacio(titulo: vacio, icono: Icons.task_alt_rounded),
                ),
              ],
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Espacio abajo para que un botón flotante no tape el último elemento.
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 96),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final e = lista[i];
                    final accion = accionDe(e);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TarjetaEntrega(
                          descripcion: e.descripcion,
                          origen: e.origenDescripcion,
                          destino: e.destinoDescripcion,
                          estado: e.estado,
                          cancelada: e.cancelada,
                          esFragil: e.esFragil,
                          categoria: e.categoria,
                          fecha: '${e.solicitante} · ${Formato.fecha(e.creadaEn)}',
                          onTap: () => onAbrir(e),
                        ),
                        if (accion != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.xs),
                              child: _BotonAccion(accion: accion),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
    );
  }
}

class _BotonAccion extends StatefulWidget {
  const _BotonAccion({required this.accion});
  final _Accion accion;

  @override
  State<_BotonAccion> createState() => _BotonAccionState();
}

class _BotonAccionState extends State<_BotonAccion> {
  bool _cargando = false;

  Future<void> _presionar() async {
    final a = widget.accion;
    Future<String?> Function() ejecutar = a.ejecutar;
    if (a.pideReceptor != null) {
      final receptor = await pedirReceptor(context);
      if (receptor == null) return;
      ejecutar = () => a.pideReceptor!(receptor);
    }
    if (!mounted) return;
    setState(() => _cargando = true);
    final error = await ejecutar();
    if (!mounted) return;
    setState(() => _cargando = false);
    avisar(context, error ?? a.exito, error: error != null);
  }

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonalIcon(
      // El tema hace los FilledButton de ancho completo; aquí debe ser compacto.
      style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
      onPressed: _cargando ? null : _presionar,
      icon: _cargando
          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(widget.accion.icono),
      label: Text(widget.accion.texto),
    );
  }
}
