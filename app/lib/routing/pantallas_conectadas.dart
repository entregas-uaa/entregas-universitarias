// Conecta las pantallas de ui/ con el estado: les pasa los datos de los
// providers y las funciones a las que llaman sus botones. Las pantallas de
// Rodrigo no saben de providers ni de rutas; aquí se juntan las dos cosas.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../services/detector_impactos.dart';
import '../services/imagenes.dart';
import '../services/ubicacion.dart';
import '../state/entregas_provider.dart';
import '../state/preferencias_provider.dart';
import '../state/sesion_provider.dart';
import '../ui/modelos/vistas.dart';
import '../ui/pantallas/acceso/pantalla_acceso.dart';
import '../ui/pantallas/detalle/pantalla_detalle.dart';
import '../ui/pantallas/formulario/pantalla_formulario_entrega.dart';
import '../ui/pantallas/listado/pantalla_listado.dart';
import '../ui/pantallas/operador/pantalla_modo_traslado.dart';
import '../ui/pantallas/operador/pantalla_operador.dart';
import '../ui/pantallas/perfil/pantalla_perfil.dart';
import '../ui/pantallas/principal/pantalla_principal.dart';
import '../ui/widgets/banner_sin_conexion.dart';
import '../ui/widgets/dialogos.dart';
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
      // El operador tiene su pantalla con las dos pestañas y sus acciones.
      onPorAtender: () => context.push(Rutas.administracion),
      onAsignadas: () => context.push(Rutas.administracion),
      onPerfil: () => context.push(Rutas.perfil),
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

/// Nueva solicitud (sin [id]) o editar una entrega (con [id]).
class FormularioConectado extends StatefulWidget {
  const FormularioConectado({super.key, this.id});

  final int? id;

  @override
  State<FormularioConectado> createState() => _FormularioConectadoState();
}

class _FormularioConectadoState extends State<FormularioConectado> {
  final _imagenes = ImagenesService();
  final _ubicacion = UbicacionService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<EntregasProvider>();
      // Las categorías llegan con la lista; si se entró directo, se piden.
      if (p.categorias.isEmpty) p.cargar();
      final id = widget.id;
      if (id != null && p.seleccionada?.id != id) p.abrir(id);
    });
  }

  Future<String?> _guardar(DatosEntrega datos) async {
    final p = context.read<EntregasProvider>();
    final id = widget.id;
    final error = id == null ? await p.crear(datos) : await p.editar(id, datos);
    if (error == null && mounted) _salir(id);
    return error;
  }

  void _salir(int? id) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(id == null ? Rutas.entregas : Rutas.detalle(id));
    }
  }

  Future<({double lat, double lng})?> _usarUbicacion() async {
    try {
      final c = await _ubicacion.obtenerUbicacion();
      return (lat: c.latitud, lng: c.longitud);
    } on UbicacionException {
      return null; // el formulario ya avisa que no se pudo
    }
  }

  Future<Uint8List?> _foto(
    Future<ImagenSeleccionada?> Function() fuente,
  ) async {
    try {
      return (await fuente())?.bytes;
    } on ImagenesException catch (e) {
      if (mounted) avisar(context, e.mensaje, error: true);
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntregasProvider>();
    final id = widget.id;
    final inicial = id == null ? null : p.seleccionada;

    if (id != null && inicial?.id != id) {
      return Scaffold(
        appBar: AppBar(title: const Text('Editar entrega')),
        body: p.cargando || p.error == null
            ? const IndicadorCarga(mensaje: 'Cargando entrega…')
            : EstadoError(mensaje: p.error!, onReintentar: () => p.abrir(id)),
      );
    }

    return PantallaFormularioEntrega(
      categorias: p.categorias,
      inicial: inicial,
      onGuardar: _guardar,
      onUsarUbicacion: _usarUbicacion,
      onTomarFoto: () => _foto(_imagenes.tomarFoto),
      onElegirFoto: () => _foto(_imagenes.elegirDeGaleria),
    );
  }
}

/// Pantalla del operador: «Por atender» y «Asignadas a mí» con sus acciones.
class OperadorConectado extends StatefulWidget {
  const OperadorConectado({super.key});

  @override
  State<OperadorConectado> createState() => _OperadorConectadoState();
}

class _OperadorConectadoState extends State<OperadorConectado> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Las dos pestañas salen de la lista completa.
      if (mounted) context.read<EntregasProvider>().cargar(soloMias: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntregasProvider>();
    return PantallaOperador(
      porAtender: p.porAtender,
      asignadas: p.asignadas,
      error: p.entregas == null ? p.error : null,
      onActualizar: () => p.cargar(soloMias: false),
      onAbrir: (e) => context.push(Rutas.detalle(e.id)),
      onAceptar: (e) => p.aceptar(e.id),
      onRecoger: (e) => p.registrarRecoleccion(e.id),
      onEntregar: (e, receptor) => p.entregar(e.id, receptor),
    );
  }
}

/// Modo traslado de una entrega frágil: enciende el acelerómetro al abrirse,
/// lo apaga al salir y avisa al servidor de cada golpe.
class TrasladoConectado extends StatefulWidget {
  const TrasladoConectado({super.key, required this.id});

  final int id;

  @override
  State<TrasladoConectado> createState() => _TrasladoConectadoState();
}

class _TrasladoConectadoState extends State<TrasladoConectado> {
  final _detector = DetectorImpactos();
  final _suscripciones = <StreamSubscription<Object?>>[];
  double _nivel = 0;
  int _impactos = 0;

  @override
  void initState() {
    super.initState();
    _suscripciones.add(_detector.impactos.listen(_alGolpe));
    if (DetectorImpactos.soportadoEnEstaPlataforma) {
      _suscripciones.add(
        _detector.lecturas.listen((m) {
          if (mounted) setState(() => _nivel = m);
        }),
      );
      _detector.iniciar();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<EntregasProvider>();
      if (p.seleccionada?.id != widget.id) p.abrir(widget.id);
    });
  }

  Future<void> _alGolpe(Impacto impacto) async {
    if (!mounted) return;
    setState(() => _impactos++);
    final error = await context.read<EntregasProvider>().reportarImpacto(
      widget.id,
      impacto.intensidad,
    );
    if (error != null && mounted) {
      avisar(context, 'No se pudo registrar el golpe: $error', error: true);
    }
  }

  @override
  void dispose() {
    for (final s in _suscripciones) {
      s.cancel();
    }
    _detector.cerrar(); // apaga el sensor al salir
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seleccionada = context.watch<EntregasProvider>().seleccionada;
    return PantallaModoTraslado(
      descripcion: seleccionada?.id == widget.id
          ? seleccionada!.descripcion
          : 'Entrega #${widget.id}',
      nivel: _nivel,
      impactos: _impactos,
      umbral: _detector.umbral,
      nivelMaximo: _detector.umbral * 1.6,
      sensorDisponible:
          DetectorImpactos.soportadoEnEstaPlataforma &&
          _detector.sensorDisponible,
      // El aviso de sin conexión ya lo pone ConBannerSinConexion arriba.
      conectado: true,
      onReportarIncidente: _detector.reportarManual,
    );
  }
}

class PerfilConectado extends StatelessWidget {
  const PerfilConectado({super.key});

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionProvider>();
    final preferencias = context.watch<PreferenciasProvider>();
    final usuario = sesion.usuario;
    if (usuario == null) return const SizedBox.shrink();

    return PantallaPerfil(
      nombre: usuario.nombre,
      correo: usuario.correo,
      rol: usuario.rol,
      // Si nunca se eligió, se muestra el tema que tiene el teléfono.
      oscuro:
          preferencias.oscuro ??
          MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      onCambiarTema: preferencias.cambiarTema,
      onCambiarContrasena: sesion.cambiarContrasena,
      // Al cerrar sesión, el router manda solo a la pantalla de acceso.
      onCerrarSesion: sesion.cerrarSesion,
    );
  }
}
