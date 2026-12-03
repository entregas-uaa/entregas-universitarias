import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/data.dart';
import '../services/almacenamiento_local.dart';
import '../ui/modelos/vistas.dart';
import 'mapeo.dart';

/// La lista de entregas, las categorías, el detalle abierto, si está cargando,
/// el error y las acciones sobre una entrega.
///
/// Las acciones regresan `null` si salieron bien o el mensaje de error, que es
/// la forma que piden los botones de `PantallaDetalle`.
///
/// Si recibe un [AlmacenamientoLocal], guarda en la caché cada lista y cada
/// detalle que llega del servidor.
class EntregasProvider extends ChangeNotifier {
  EntregasProvider(
    this._entregas,
    this._categorias, {
    this.alExpirarSesion,
    this._almacen,
  });

  final EntregasRepository _entregas;
  final CategoriasRepository _categorias;
  final AlmacenamientoLocal? _almacen;

  /// Se llama cuando la API responde 401 (token vencido o inválido).
  final VoidCallback? alExpirarSesion;

  List<ResumenEntrega>? _lista; // null = todavía no se ha cargado
  List<CategoriaVista> _categoriasVista = const [];
  DetalleEntrega? _detalle;
  List<ImageProvider> _fotos = const [];
  bool _cargando = false;
  bool _sinConexion = false;
  String? _error;
  bool _soloMias = false;
  int? _usuarioId;

  /// null mientras carga por primera vez (así lo espera `PantallaListado`).
  List<EntregaVista>? get entregas =>
      _lista?.map(vistaDeResumen).toList(growable: false);
  List<CategoriaVista> get categorias => _categoriasVista;
  EntregaVista? get seleccionada =>
      _detalle == null ? null : vistaDeDetalle(_detalle!, fotos: _fotos);
  bool get cargando => _cargando;
  bool get sinConexion => _sinConexion;
  String? get error => _error;
  bool get soloMias => _soloMias;

  /// El id del operador asignado a la entrega abierta (null si nadie la ha
  /// aceptado). Sirve para saber si el operador actual puede avanzarla.
  int? get operadorIdSeleccionada => _detalle?.operador?.id;

  /// Cuántas entregas hay en cada estado, sin contar las canceladas.
  /// Es lo que muestra `PantallaPrincipal`.
  Map<String, int> get conteos {
    final conteo = {
      EstadoEntrega.pendiente: 0,
      EstadoEntrega.aceptada: 0,
      EstadoEntrega.enTraslado: 0,
      EstadoEntrega.entregada: 0,
    };
    for (final e in _lista ?? const <ResumenEntrega>[]) {
      if (!e.cancelada) conteo[e.estado] = (conteo[e.estado] ?? 0) + 1;
    }
    return conteo;
  }

  /// Lo llama main.dart cada vez que cambia la sesión. Si cambió el usuario
  /// (o cerró sesión), se borra lo del anterior.
  ///
  /// No llama a notifyListeners porque se ejecuta mientras se construye la
  /// pantalla; las pantallas que lean después ya ven los datos limpios.
  void actualizarUsuario(Usuario? usuario) {
    if (usuario?.id == _usuarioId) return;
    _usuarioId = usuario?.id;
    _lista = null;
    _detalle = null;
    _fotos = const [];
    _error = null;
    _sinConexion = false;
    _soloMias = false;
  }

  /// Pide la lista al servidor. Con [soloMias] el operador ve solo las suyas.
  /// Las categorías se piden una sola vez.
  Future<void> cargar({bool? soloMias}) async {
    if (soloMias != null) _soloMias = soloMias;
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _lista = await _entregas.listar(soloMias: _soloMias);
      _guardarLista();
      if (_categoriasVista.isEmpty) {
        final categorias = await _categorias.listar();
        _categoriasVista = categorias.map(vistaDeCategoria).toList();
        unawaited(_almacen?.guardarCategorias(categorias));
      }
      _sinConexion = false;
    } catch (e) {
      _registrarError(e);
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  /// Carga el detalle de una entrega (con historial y fotos) en [seleccionada].
  Future<void> abrir(int id) async {
    if (_detalle?.id != id) {
      _detalle = null;
      _fotos = const [];
    }
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final detalle = await _entregas.obtener(id);
      _detalle = detalle;
      unawaited(_almacen?.guardarDetalle(detalle));
      _sinConexion = false;
      _fotos = await _descargarFotos(detalle);
    } catch (e) {
      _registrarError(e);
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void cerrarDetalle() {
    _detalle = null;
    _fotos = const [];
    notifyListeners();
  }

  /// Crea la entrega y sube sus fotos. Si una foto falla, la entrega ya
  /// quedó creada y se avisa cuál fue el problema.
  Future<String?> crear(DatosEntrega datos) async {
    final DetalleEntrega creada;
    try {
      creada = await _entregas.crear(
        NuevaEntrega(
          categoriaId: datos.categoriaId,
          descripcion: datos.descripcion,
          esFragil: datos.esFragil,
          origenDescripcion: datos.origenDescripcion,
          destinoDescripcion: datos.destinoDescripcion,
          origenLat: datos.origenLat,
          origenLng: datos.origenLng,
        ),
      );
    } catch (e) {
      _registrarError(e);
      notifyListeners();
      return mensajeDeError(e);
    }

    _lista = [creada, ...?_lista];
    _guardarLista();
    notifyListeners();

    for (final foto in datos.fotosNuevas) {
      try {
        await _entregas.subirEvidencia(creada.id, foto);
      } catch (e) {
        return 'La entrega se creó, pero no se pudo subir una foto: '
            '${mensajeDeError(e)}';
      }
    }
    return null;
  }

  Future<String?> editar(int id, DatosEntrega datos) => _accion(
    id,
    () => _entregas.editar(
      id,
      categoriaId: datos.categoriaId,
      descripcion: datos.descripcion,
      esFragil: datos.esFragil,
      origenDescripcion: datos.origenDescripcion,
      destinoDescripcion: datos.destinoDescripcion,
      origenLat: datos.origenLat,
      origenLng: datos.origenLng,
    ),
  );

  Future<String?> cancelar(int id) => _accion(id, () => _entregas.cancelar(id));

  Future<String?> aceptar(int id) => _accion(id, () => _entregas.aceptar(id));

  Future<String?> registrarRecoleccion(int id, {String? nota}) =>
      _accion(id, () => _entregas.registrarRecoleccion(id, nota: nota));

  Future<String?> entregar(int id, String receptorNombre) =>
      _accion(id, () => _entregas.entregar(id, receptorNombre: receptorNombre));

  /// Ejecuta una acción y pone en la lista y en el detalle lo que respondió el
  /// servidor. Regresa null si salió bien o el mensaje de error.
  Future<String?> _accion(
    int id,
    Future<DetalleEntrega> Function() operacion,
  ) async {
    try {
      final detalle = await operacion();
      _ponerEnLista(detalle);
      if (_detalle?.id == id) _detalle = detalle;
      unawaited(_almacen?.guardarDetalle(detalle));
      _sinConexion = false;
      return null;
    } on ApiException catch (e) {
      if (e.sesionInvalida) alExpirarSesion?.call();
      // 409: el estado cambió en otro dispositivo. Se recarga para mostrar el real.
      if (e.conflicto) await _recargarEnSilencio(id);
      return e.mensaje;
    } catch (e) {
      _registrarError(e);
      return mensajeDeError(e);
    } finally {
      notifyListeners();
    }
  }

  void _ponerEnLista(ResumenEntrega entrega) {
    final lista = _lista;
    if (lista == null) return;
    final i = lista.indexWhere((e) => e.id == entrega.id);
    _lista = i == -1 ? [entrega, ...lista] : ([...lista]..[i] = entrega);
    _guardarLista();
  }

  /// Copia la lista actual a la caché (sin esperar a que termine).
  void _guardarLista() {
    final lista = _lista;
    if (lista == null) return;
    unawaited(_almacen?.guardarLista(lista, soloMias: _soloMias));
  }

  Future<void> _recargarEnSilencio(int id) async {
    try {
      final detalle = await _entregas.obtener(id);
      _ponerEnLista(detalle);
      if (_detalle?.id == id) _detalle = detalle;
    } catch (_) {
      // Si tampoco se puede recargar, se queda lo que había.
    }
  }

  Future<List<ImageProvider>> _descargarFotos(DetalleEntrega detalle) async {
    final fotos = <ImageProvider>[];
    for (final evidencia in detalle.evidencias) {
      try {
        fotos.add(
          MemoryImage(await _entregas.descargarEvidencia(evidencia.id)),
        );
      } catch (_) {
        // Una foto que no baja no impide ver el resto del detalle.
      }
    }
    return fotos;
  }

  void _registrarError(Object e) {
    _error = mensajeDeError(e);
    if (e is SinConexionException) _sinConexion = true;
    if (e is ApiException && e.sesionInvalida) alExpirarSesion?.call();
  }
}
