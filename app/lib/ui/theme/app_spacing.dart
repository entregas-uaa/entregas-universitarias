/// Espacios y radios de la app. Se usan en vez de números sueltos para que
/// todas las pantallas respiren igual.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// Ancho máximo del contenido en pantallas grandes (escritorio y web).
  static const double anchoMaximo = 720;
}

abstract final class AppRadius {
  static const double chico = 8;
  static const double medio = 12;
  static const double grande = 16;
  static const double pastilla = 999;
}
