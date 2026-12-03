import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../data/data.dart';

/// Guarda en el dispositivo la sesión, las preferencias y una copia de lo
/// último que llegó del servidor, para que la app funcione sin conexión.
///
/// Hay tres cajas de Hive:
/// - `sesion`: el token y el usuario, para no pedir el login cada vez.
/// - `preferencias`: ajustes del dispositivo (por ejemplo, el tema).
/// - `cache_entregas`: la lista, los detalles y las categorías.
///
/// Todo se guarda como texto JSON (con el `toJson` de cada modelo) y no como
/// mapas: Hive regresa los mapas como `Map<dynamic, dynamic>` y `fromJson`
/// espera `Map<String, dynamic>`.
///
/// Funciona igual en Android, Windows (archivos) y web (IndexedDB).
class AlmacenamientoLocal {
  AlmacenamientoLocal._(this._sesion, this._preferencias, this._cache);

  static const cajaSesion = 'sesion';
  static const cajaPreferencias = 'preferencias';
  static const cajaCache = 'cache_entregas';

  final Box<String> _sesion;
  final Box<String> _preferencias;
  final Box<String> _cache;

  /// Abre las cajas. Se llama una vez en `main()`, antes de `runApp`.
  static Future<AlmacenamientoLocal> abrir() async {
    await Hive.initFlutter();
    return _abrirCajas();
  }

  /// Para las pruebas: guarda en [carpeta] en lugar de la carpeta de la app.
  @visibleForTesting
  static Future<AlmacenamientoLocal> abrirEn(String carpeta) async {
    Hive.init(carpeta);
    return _abrirCajas();
  }

  static Future<AlmacenamientoLocal> _abrirCajas() async =>
      AlmacenamientoLocal._(
        await Hive.openBox<String>(cajaSesion),
        await Hive.openBox<String>(cajaPreferencias),
        await Hive.openBox<String>(cajaCache),
      );

  // ---------------------------------------------------------------- Sesión

  /// La sesión guardada, o null si no hay (o si lo guardado no se entiende).
  Sesion? leerSesion() => _leer(
    _sesion,
    'actual',
    (j) => Sesion.fromJson(j as Map<String, dynamic>),
  );

  Future<void> guardarSesion(Sesion sesion) =>
      _sesion.put('actual', jsonEncode(sesion.toJson()));

  /// Cambia el usuario guardado sin tocar el token (por ejemplo, después de
  /// pedir `/auth/me`).
  Future<void> actualizarUsuario(Usuario usuario) async {
    final sesion = leerSesion();
    if (sesion == null) return;
    await guardarSesion(
      Sesion(accessToken: sesion.accessToken, usuario: usuario),
    );
  }

  // ---------------------------------------------------------- Preferencias

  String? preferencia(String clave) => _preferencias.get(clave);

  Future<void> guardarPreferencia(String clave, String valor) =>
      _preferencias.put(clave, valor);

  // ----------------------------------------------------------------- Caché

  /// La última lista que llegó. [soloMias] separa «todas» de «las mías» del
  /// operador, porque son dos listas distintas.
  List<ResumenEntrega>? leerLista({bool soloMias = false}) => _leer(
    _cache,
    _claveLista(soloMias),
    (j) => [
      for (final e in j as List)
        ResumenEntrega.fromJson(e as Map<String, dynamic>),
    ],
  );

  Future<void> guardarLista(
    List<ResumenEntrega> lista, {
    bool soloMias = false,
  }) => _cache.put(
    _claveLista(soloMias),
    jsonEncode([for (final e in lista) e.toJson()]),
  );

  DetalleEntrega? leerDetalle(int id) => _leer(
    _cache,
    'detalle_$id',
    (j) => DetalleEntrega.fromJson(j as Map<String, dynamic>),
  );

  Future<void> guardarDetalle(DetalleEntrega detalle) =>
      _cache.put('detalle_${detalle.id}', jsonEncode(detalle.toJson()));

  List<Categoria>? leerCategorias() => _leer(
    _cache,
    'categorias',
    (j) => [
      for (final c in j as List) Categoria.fromJson(c as Map<String, dynamic>),
    ],
  );

  Future<void> guardarCategorias(List<Categoria> categorias) => _cache.put(
    'categorias',
    jsonEncode([for (final c in categorias) c.toJson()]),
  );

  // ------------------------------------------------------------- Borrar

  /// Se llama al cerrar sesión: borra el token, el usuario y toda la caché,
  /// para que el siguiente que entre no vea las entregas del anterior.
  /// Las preferencias se quedan porque son del dispositivo, no del usuario.
  Future<void> borrarDatosDeSesion() async {
    await _sesion.clear();
    await _cache.clear();
  }

  /// Borra también las preferencias.
  Future<void> borrarTodo() async {
    await borrarDatosDeSesion();
    await _preferencias.clear();
  }

  static String _claveLista(bool soloMias) => soloMias ? 'lista_mias' : 'lista';

  /// Lee un texto JSON y lo convierte. Si está dañado o es de una versión
  /// vieja, se borra y se regresa null en lugar de cerrar la app.
  static T? _leer<T>(
    Box<String> caja,
    String clave,
    T Function(Object?) convertir,
  ) {
    final texto = caja.get(clave);
    if (texto == null) return null;
    try {
      return convertir(jsonDecode(texto));
    } catch (_) {
      caja.delete(clave);
      return null;
    }
  }
}
