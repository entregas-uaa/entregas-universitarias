/// El servidor respondió, pero con un error: sesión vencida (401), sin permiso
/// (403), no existe (404), acción no válida para el estado actual (409),
/// datos inválidos (422), etc. [mensaje] viene del servidor y se puede mostrar.
class ApiException implements Exception {
  const ApiException(this.codigo, this.mensaje);

  final int codigo;
  final String mensaje;

  /// El token no existe, es inválido o venció: hay que iniciar sesión otra vez.
  bool get sesionInvalida => codigo == 401;
  bool get sinPermiso => codigo == 403;
  bool get noExiste => codigo == 404;
  bool get conflicto => codigo == 409;

  @override
  String toString() => 'ApiException($codigo): $mensaje';
}

/// No se pudo hablar con el servidor: no hay internet, el servidor está
/// apagado o tardó demasiado. La app debe avisarlo sin cerrarse y mostrar lo
/// que tenga guardado en el teléfono.
class SinConexionException implements Exception {
  const SinConexionException([
    this.mensaje = 'No se pudo conectar con el servidor. Revisa tu conexión e inténtalo de nuevo.',
  ]);

  final String mensaje;

  @override
  String toString() => 'SinConexionException: $mensaje';
}
