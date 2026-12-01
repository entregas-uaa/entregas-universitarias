import '../api/api_client.dart';
import '../models/sesion.dart';
import '../models/usuario.dart';

/// Registro, inicio de sesión y perfil.
class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// Hay un token cargado (no significa que siga siendo válido).
  bool get haySesion => _api.token != null;

  /// Crea una cuenta de usuario general. No inicia sesión.
  Future<Usuario> registro({
    required String nombre,
    required String correo,
    required String password,
  }) async {
    final json = await _api.post(
      '/auth/registro',
      cuerpo: {'nombre': nombre, 'correo': correo, 'password': password},
    );
    return Usuario.fromJson(json as Map<String, dynamic>);
  }

  /// Inicia sesión y deja el token listo para las siguientes peticiones.
  Future<Sesion> login({
    required String correo,
    required String password,
  }) async {
    final json = await _api.post(
      '/auth/login',
      cuerpo: {'correo': correo, 'password': password},
    );
    final sesion = Sesion.fromJson(json as Map<String, dynamic>);
    _api.token = sesion.accessToken;
    return sesion;
  }

  /// Vuelve a usar un token guardado antes (lo guarda `state/` o `services/`).
  void restaurarSesion(String token) => _api.token = token;

  void cerrarSesion() => _api.token = null;

  /// El usuario de la sesión actual. Si el token venció, lanza una
  /// [ApiException] con `sesionInvalida`.
  Future<Usuario> me() async {
    final json = await _api.get('/auth/me');
    return Usuario.fromJson(json as Map<String, dynamic>);
  }

  /// Cambia el nombre, la contraseña o ambos. Solo se envía lo que no sea null.
  Future<Usuario> actualizarPerfil({String? nombre, String? password}) async {
    final json = await _api.patch(
      '/auth/me',
      cuerpo: {'nombre': ?nombre, 'password': ?password},
    );
    return Usuario.fromJson(json as Map<String, dynamic>);
  }
}
