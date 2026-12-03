/// Las direcciones de cada pantalla. Se usan con `context.go` o `context.push`
/// para no escribir la ruta a mano en cada lugar.
abstract final class Rutas {
  static const acceso = '/acceso';
  static const registro = '/registro';
  static const inicio = '/inicio';
  static const entregas = '/entregas';
  static const nueva = '/entregas/nueva';
  static const administracion = '/admin';
  static const perfil = '/perfil';

  static String detalle(int id) => '/entregas/$id';
  static String editar(int id) => '/entregas/$id/editar';
  static String traslado(int id) => '/entregas/$id/traslado';

  /// El listado, opcionalmente filtrado por estado o solo las del operador.
  static String listado({String? estado, bool mias = false}) {
    final filtros = {'estado': ?estado, if (mias) 'mias': 'true'};
    if (filtros.isEmpty) return entregas;
    return Uri(path: entregas, queryParameters: filtros).toString();
  }

  /// Las rutas que se pueden ver sin sesión.
  static const publicas = {acceso, registro};
}

/// Los nombres de cada ruta (para `context.goNamed`).
abstract final class NombresRuta {
  static const acceso = 'acceso';
  static const registro = 'registro';
  static const inicio = 'inicio';
  static const listado = 'listado';
  static const nueva = 'nueva';
  static const detalle = 'detalle';
  static const editar = 'editar';
  static const traslado = 'traslado';
  static const administracion = 'administracion';
  static const perfil = 'perfil';
}
