import 'package:flutter/foundation.dart';

import '../data/data.dart';
import '../services/almacenamiento_local.dart';
import 'mapeo.dart';

/// Quién está usando la app: token, usuario y rol.
///
/// Las pantallas leen de aquí con `context.watch` y llaman a sus métodos;
/// nunca hablan con el repositorio.
///
/// Si recibe un [AlmacenamientoLocal], la sesión se guarda en el dispositivo
/// y se recupera al volver a abrir la app.
class SesionProvider extends ChangeNotifier {
  SesionProvider(this._auth, {this._almacen}) {
    _restaurar();
  }

  final AuthRepository _auth;
  final AlmacenamientoLocal? _almacen;

  String? _token;
  Usuario? _usuario;

  String? get token => _token;
  Usuario? get usuario => _usuario;
  bool get haySesion => _usuario != null;
  bool get esOperador => _usuario?.esOperador ?? false;

  /// Regresa null si entró, o el mensaje de error para mostrar.
  /// Tiene la forma que pide `PantallaAcceso.onIniciarSesion`.
  Future<String?> iniciarSesion(String correo, String contrasena) async {
    try {
      final sesion = await _auth.login(correo: correo, password: contrasena);
      _token = sesion.accessToken;
      _usuario = sesion.usuario;
      await _almacen?.guardarSesion(sesion);
      notifyListeners();
      return null;
    } catch (e) {
      // En el login, un 401 significa correo o contraseña incorrectos:
      // se muestra el mensaje del servidor y no se cierra nada.
      return mensajeDeError(e);
    }
  }

  /// Crea la cuenta y, si sale bien, inicia sesión con ella.
  /// Tiene la forma que pide `PantallaAcceso.onRegistrar`.
  Future<String?> registrar(
    String nombre,
    String correo,
    String contrasena,
  ) async {
    try {
      await _auth.registro(
        nombre: nombre,
        correo: correo,
        password: contrasena,
      );
    } catch (e) {
      return mensajeDeError(e);
    }
    return iniciarSesion(correo, contrasena);
  }

  /// Cambia la contraseña. Tiene la forma que pide
  /// `PantallaPerfil.onCambiarContrasena`.
  Future<String?> cambiarContrasena(String nueva) async {
    try {
      final usuario = await _auth.actualizarPerfil(password: nueva);
      _usuario = usuario;
      await _almacen?.actualizarUsuario(usuario);
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      if (e.sesionInvalida) await cerrarSesion();
      return e.mensaje;
    } catch (e) {
      return mensajeDeError(e);
    }
  }

  /// Pregunta al servidor si el token guardado sigue sirviendo y trae los
  /// datos al día del usuario. Se llama al abrir la app.
  ///
  /// - Token vencido (401): se cierra la sesión.
  /// - Sin conexión: se queda la sesión guardada, para trabajar con la caché.
  Future<void> verificarSesion() async {
    if (_token == null) return;
    try {
      final usuario = await _auth.me();
      _usuario = usuario;
      await _almacen?.actualizarUsuario(usuario);
      notifyListeners();
    } on ApiException catch (e) {
      if (e.sesionInvalida) await cerrarSesion();
    } catch (_) {
      // Sin conexión o servidor dormido: se sigue con lo guardado.
    }
  }

  /// Olvida el token y el usuario, y borra la sesión y la caché del
  /// dispositivo. También se llama cuando la API responde 401.
  ///
  /// Las pantallas cambian al instante; el borrado del disco termina después.
  Future<void> cerrarSesion() async {
    _auth.cerrarSesion();
    _token = null;
    _usuario = null;
    notifyListeners();
    await _almacen?.borrarDatosDeSesion();
  }

  /// Toma la sesión guardada (si hay) y le pasa el token al ApiClient.
  /// Es síncrono para que el router ya sepa, desde la primera pantalla,
  /// si hay sesión o no.
  void _restaurar() {
    final guardada = _almacen?.leerSesion();
    if (guardada == null) return;
    _auth.restaurarSesion(guardada.accessToken);
    _token = guardada.accessToken;
    _usuario = guardada.usuario;
  }
}
