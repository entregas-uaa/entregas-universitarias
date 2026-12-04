// Conecta las pantallas de ui/ con el estado: les pasa los datos de los
// providers y las funciones a las que llaman sus botones. Las pantallas de
// Rodrigo no saben de providers ni de rutas; aquí se juntan las dos cosas.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/entregas_provider.dart';
import '../state/sesion_provider.dart';
import '../ui/pantallas/acceso/pantalla_acceso.dart';
import '../ui/pantallas/detalle/pantalla_detalle.dart';
import '../ui/pantallas/listado/pantalla_listado.dart';
import '../ui/pantallas/principal/pantalla_principal.dart';
import '../ui/widgets/banner_sin_conexion.dart';
import '../ui/widgets/estados_pantalla.dart';
import 'rutas.dart';

/// Pone el [BannerSinConexion] arriba de todas las pantallas. Se usa en el
/// `builder` de `MaterialApp.router`, así ninguna pantalla tiene que acordarse.
///
/// Solo aparece con sesión: en la pantalla de acceso el error ya se muestra
/// en el formulario.
class ConBannerSinConexion extends StatelessWidget {
  const ConBannerSinConexion({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final haySesion = context.watch<SesionProvider>().haySesion;
    final entregas = context.watch<EntregasProvider>();
    final visible = haySesion && entregas.sinConexion;

    return Column(
      children: [
        BannerSinConexion(
          visible: visible,
          onReintentar: entregas.cargando ? null : entregas.reintentar,
        ),
        Expanded(
          // El banner ya ocupa la barra de estado: la pantalla de abajo no
          // debe dejar ese espacio otra vez.
          child: MediaQuery.removePadding(
            context: context,
            removeTop: visible,
            child: child,
          ),
        ),
      ],
    );
  }
}

class AccesoConectado extends StatelessWidget {
  const AccesoConectado({super.key, this.modo = ModoAcceso.iniciarSesion});

  final ModoAcceso modo;

  @override
  Widget build(BuildContext context) {
    final sesion = context.read<SesionProvider>();
    // Al entrar, no hace falta navegar: el router ve la sesión y manda al inicio.
    return PantallaAcceso(
      modoInicial: modo,
      onIniciarSesion: sesion.iniciarSesion,
      onRegistrar: sesion.registrar,
    );
  }
}

class PrincipalConectada extends StatefulWidget {
  const PrincipalConectada({super.key});

  @override
  State<PrincipalConectada> createState() => _PrincipalConectadaState();
}

class _PrincipalConectadaState extends State<PrincipalConectada> {
  @override
  void initState() {
    super.initState();
    // Se pide la lista después del primer dibujo para no avisar cambios
    // mientras se construye la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EntregasProvider>().cargar(soloMias: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProvider>().usuario;
    final entregas = context.watch<EntregasProvider>();
    if (usuario == null) return const SizedBox.shrink();

    return PantallaPrincipal(
      nombre: usuario.nombre,
      rol: usuario.rol,
      conteos: entregas.conteos,
      onNuevaSolicitud: () => context.push(Rutas.nueva),
      onMisEntregas: () => context.push(Rutas.listado()),
      onPorAtender: () => context.push(Rutas.listado(estado: 'pendiente')),
      onAsignadas: () => context.push(Rutas.listado(mias: true)),
      onVerEstado: (estado) => context.push(Rutas.listado(estado: estado)),
    );
  }
}

class ListadoConectado extends StatefulWidget {
  const ListadoConectado({super.key, this.estado, this.soloMias = false});

  final String? estado;
  final bool soloMias;

  @override
  State<ListadoConectado> createState() => _ListadoConectadoState();
}

class _ListadoConectadoState extends State<ListadoConectado> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<EntregasProvider>().cargar(soloMias: widget.soloMias);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final esOperador = context.watch<SesionProvider>().esOperador;
    final p = context.watch<EntregasProvider>();
    final entregas = p.entregas;

    return PantallaListado(
      titulo: esOperador
          ? (widget.soloMias ? 'Asignadas a mí' : 'Todas las entregas')
          : 'Mis entregas',
      entregas: entregas,
      categorias: p.categorias,
      // Si ya hay datos (del servidor o de la caché), el error no tapa la
      // lista: el aviso lo da el banner de sin conexión.
      error: entregas == null ? p.error : null,
      estadoInicial: widget.estado,
      onActualizar: () => p.cargar(soloMias: widget.soloMias),
      onAbrir: (e) => context.push(Rutas.detalle(e.id)),
      onNueva: esOperador ? null : () => context.push(Rutas.nueva),
    );
  }
}

class DetalleConectado extends StatefulWidget {
  const DetalleConectado({super.key, required this.id});

  final int id;

  @override
  State<DetalleConectado> createState() => _DetalleConectadoState();
}

class _DetalleConectadoState extends State<DetalleConectado> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EntregasProvider>().abrir(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionProvider>();
    final p = context.watch<EntregasProvider>();
    final entrega = p.seleccionada;

    if (entrega == null || entrega.id != widget.id) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle')),
        body: p.cargando || p.error == null
            ? const IndicadorCarga(mensaje: 'Cargando entrega…')
            : EstadoError(
                mensaje: p.error!,
                onReintentar: () => p.abrir(widget.id),
              ),
      );
    }

    final id = entrega.id;
    final esOperador = sesion.esOperador;
    // Un usuario general solo ve sus propias entregas, así que es el dueño.
    final esDueno = !esOperador;
    final esAsignado =
        esOperador && p.operadorIdSeleccionada == sesion.usuario?.id;

    return PantallaDetalle(
      entrega: entrega,
      onEditar: esDueno && entrega.esPendiente
          ? () => context.push(Rutas.editar(id))
          : null,
      onCancelar: esDueno ? () => p.cancelar(id) : null,
      onAceptar: esOperador ? () => p.aceptar(id) : null,
      onRecoger: esAsignado ? () => p.registrarRecoleccion(id) : null,
      onEntregar: esAsignado ? (receptor) => p.entregar(id, receptor) : null,
      onModoTraslado:
          esAsignado && entrega.esFragil && entrega.estado == 'en_traslado'
          ? () => context.push(Rutas.traslado(id))
          : null,
    );
  }
}
