import 'package:flutter/foundation.dart';

import '../data/data.dart';
import 'mapeo.dart';

/// Quién está usando la app: token, usuario y rol.
///
/// Las pantallas leen de aquí con `context.watch` y llaman a sus métodos;
/// nunca hablan con el repositorio.
class SesionProvider extends ChangeNotifier {
  SesionProvider(this._auth);

  final AuthRepository _auth;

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

  /// Olvida el token y el usuario. También se llama cuando la API responde 401.
  void cerrarSesion() {
    _auth.cerrarSesion();
    _token = null;
    _usuario = null;
    notifyListeners();
  }
}
