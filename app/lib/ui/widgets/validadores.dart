/// Validaciones de formularios. Devuelven el mensaje de error o `null` si el
/// valor es válido (así lo espera `TextFormField.validator`).
abstract final class Validadores {
  static final _correo = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? obligatorio(String? valor, {String campo = 'Este campo'}) {
    if (valor == null || valor.trim().isEmpty) return '$campo es obligatorio';
    return null;
  }

  static String? correo(String? valor) {
    if (valor == null || valor.trim().isEmpty) return 'Escribe tu correo';
    if (!_correo.hasMatch(valor.trim())) return 'El correo no tiene un formato válido';
    return null;
  }

  static String? contrasena(String? valor) {
    if (valor == null || valor.isEmpty) return 'Escribe tu contraseña';
    if (valor.length < 8) return 'Debe tener al menos 8 caracteres';
    return null;
  }

  /// Para «confirmar contraseña»: compara con el valor del otro campo.
  static String? Function(String?) igualA(String Function() otro) {
    return (valor) => valor == otro() ? null : 'Las contraseñas no coinciden';
  }
}
