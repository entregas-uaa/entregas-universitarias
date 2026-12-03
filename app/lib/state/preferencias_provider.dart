import 'package:flutter/foundation.dart';

import '../services/almacenamiento_local.dart';

/// Ajustes del dispositivo que se conservan entre sesiones. Por ahora, el tema.
///
/// `main.dart` lo usa para el `themeMode` y el `InterruptorTema` del perfil
/// llama a [cambiarTema].
class PreferenciasProvider extends ChangeNotifier {
  PreferenciasProvider({this._almacen})
    : _oscuro = switch (_almacen?.preferencia(claveTema)) {
        'oscuro' => true,
        'claro' => false,
        _ => null,
      };

  static const claveTema = 'tema';

  final AlmacenamientoLocal? _almacen;
  bool? _oscuro;

  /// true = oscuro, false = claro, null = sigue al tema del teléfono.
  bool? get oscuro => _oscuro;

  void cambiarTema(bool oscuro) {
    _oscuro = oscuro;
    _almacen?.guardarPreferencia(claveTema, oscuro ? 'oscuro' : 'claro');
    notifyListeners();
  }
}
