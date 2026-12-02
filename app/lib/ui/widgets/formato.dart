/// Formatos de texto para mostrar datos. Sin paquetes extra.
abstract final class Formato {
  static const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

  /// `20 nov 2026, 09:32` en la hora local del dispositivo.
  static String fecha(DateTime fecha) {
    final f = fecha.toLocal();
    final hh = f.hour.toString().padLeft(2, '0');
    final mm = f.minute.toString().padLeft(2, '0');
    return '${f.day} ${_meses[f.month - 1]} ${f.year}, $hh:$mm';
  }

  /// `usuario` → `Usuario general`, `operador` → `Operador`.
  static String rol(String rol) => rol == 'operador' ? 'Operador' : 'Usuario general';
}
