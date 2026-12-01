/// Configuración de la conexión con la API.
abstract final class ApiConfig {
  static const String urlBase = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://entregas-universitarias-api.onrender.com',
  );

  /// Tiempo máximo de espera por petición. Es largo a propósito: el servidor
  /// gratuito se duerme y puede tardar cerca de un minuto en despertar.
  static const Duration tiempoMaximo = Duration(seconds: 60);
}
