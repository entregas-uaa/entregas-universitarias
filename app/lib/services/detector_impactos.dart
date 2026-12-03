import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Un golpe detectado (o reportado a mano).
class Impacto {
  const Impacto({
    required this.intensidad,
    required this.momento,
    this.manual = false,
  });

  /// Magnitud de la aceleración en m/s² en el momento del golpe.
  final double intensidad;
  final DateTime momento;

  /// true si vino del botón «Reportar incidente» y no del sensor.
  final bool manual;
}

/// Detecta golpes con el acelerómetro mientras el operador lleva una entrega
/// frágil en traslado.
///
/// Cómo funciona:
/// 1. Por cada lectura calcula la magnitud: √(x² + y² + z²).
/// 2. Si la magnitud pasa el [umbral], es un golpe.
/// 3. Después de un golpe ignora todo durante [pausa], para que una sola
///    sacudida no genere decenas de eventos.
///
/// Se usa el acelerómetro con gravedad (no el «sin gravedad») porque ese
/// existe en todos los teléfonos; el otro necesita giroscopio. Por eso en
/// reposo la magnitud es ~9.8 m/s² y el umbral va por encima de eso.
///
/// Solo corre entre [iniciar] y [detener]: la pantalla de traslado lo
/// enciende al abrirse y lo apaga al salir. No corre en segundo plano.
class DetectorImpactos {
  DetectorImpactos({
    this.umbral = umbralPorDefecto,
    this.pausa = const Duration(seconds: 2),
    Stream<AccelerometerEvent> Function()? fuente,
    DateTime Function()? reloj,
  }) : _fuente = fuente ?? _acelerometro,
       _reloj = reloj ?? DateTime.now;

  /// Calibrado en el Galaxy J6 (ver el Issue de S8). Si se cambia, anotar por qué.
  static const double umbralPorDefecto = 25;

  /// Magnitud en m/s² a partir de la cual una lectura cuenta como golpe.
  final double umbral;

  /// Tiempo después de un golpe en el que se ignoran las lecturas.
  final Duration pausa;

  final Stream<AccelerometerEvent> Function() _fuente;
  final DateTime Function() _reloj;

  final _impactos = StreamController<Impacto>.broadcast();
  final _lecturas = StreamController<double>.broadcast();
  StreamSubscription<AccelerometerEvent>? _suscripcion;
  DateTime? _ultimoImpacto;
  bool _sensorDisponible = true;

  /// Los golpes detectados, con su intensidad y su momento.
  Stream<Impacto> get impactos => _impactos.stream;

  /// Cada magnitud que se lee. Sirve para calibrar el umbral.
  Stream<double> get lecturas => _lecturas.stream;

  bool get activo => _suscripcion != null;

  /// false si el sensor falló o no existe (por ejemplo, en Windows). En ese
  /// caso la pantalla debe ofrecer el botón «Reportar incidente».
  bool get sensorDisponible => _sensorDisponible;

  /// En web y escritorio no hay acelerómetro útil: se usa [reportarManual].
  static bool get soportadoEnEstaPlataforma =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Empieza a escuchar el sensor. Llamarlo dos veces no duplica nada.
  void iniciar() {
    if (activo) return;
    _ultimoImpacto = null;
    _suscripcion = _fuente().listen(
      _procesar,
      onError: (Object _) {
        // Sin sensor la app no se cae: se apaga y se usa el botón manual.
        _sensorDisponible = false;
        detener();
      },
      cancelOnError: true,
    );
  }

  /// Deja de escuchar el sensor.
  Future<void> detener() async {
    final suscripcion = _suscripcion;
    _suscripcion = null;
    await suscripcion?.cancel();
  }

  /// Para el botón «Reportar incidente» de web y escritorio (o si el sensor
  /// no está disponible). No respeta la pausa: cada toque es un reporte.
  void reportarManual({double? intensidad}) {
    if (_impactos.isClosed) return;
    _impactos.add(
      Impacto(
        intensidad: intensidad ?? umbral,
        momento: _reloj(),
        manual: true,
      ),
    );
  }

  /// Apaga el sensor y cierra los flujos. Después ya no se puede usar.
  Future<void> cerrar() async {
    await detener();
    await _impactos.close();
    await _lecturas.close();
  }

  void _procesar(AccelerometerEvent e) {
    final magnitud = calcularMagnitud(e.x, e.y, e.z);
    _lecturas.add(magnitud);
    if (magnitud < umbral) return;

    final ahora = _reloj();
    final ultimo = _ultimoImpacto;
    if (ultimo != null && ahora.difference(ultimo) < pausa) return;

    _ultimoImpacto = ahora;
    _impactos.add(Impacto(intensidad: magnitud, momento: ahora));
  }

  static Stream<AccelerometerEvent> _acelerometro() =>
      accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval);
}

/// √(x² + y² + z²): qué tan fuerte es la aceleración, sin importar la dirección.
double calcularMagnitud(double x, double y, double z) =>
    math.sqrt(x * x + y * y + z * z);
