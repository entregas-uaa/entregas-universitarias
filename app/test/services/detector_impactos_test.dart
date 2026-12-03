import 'dart:async';

import 'package:entregas_app/services/detector_impactos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Un acelerómetro falso al que se le mandan lecturas a mano, y un reloj
/// falso que se adelanta a mano. Así se prueba sin teléfono.
class _Banco {
  final sensor = StreamController<AccelerometerEvent>();
  var ahora = DateTime(2026, 12, 2, 10);
  late final detector = DetectorImpactos(
    umbral: 25,
    pausa: const Duration(seconds: 2),
    fuente: () => sensor.stream,
    reloj: () => ahora,
  );
  final impactos = <Impacto>[];

  _Banco() {
    detector.impactos.listen(impactos.add);
  }

  /// Manda una lectura con esa magnitud (toda en el eje z).
  Future<void> lectura(double magnitud) async {
    sensor.add(AccelerometerEvent(0, 0, magnitud, ahora));
    await Future<void>.delayed(Duration.zero);
  }

  void avanzar(Duration d) => ahora = ahora.add(d);
}

void main() {
  test('la magnitud es la raíz de la suma de cuadrados', () {
    expect(calcularMagnitud(3, 4, 0), 5);
    expect(calcularMagnitud(0, 0, 9.8), closeTo(9.8, 1e-9));
  });

  test('en reposo o caminando no hay impactos', () async {
    final b = _Banco()..detector.iniciar();
    for (final m in [9.8, 11.5, 14.2, 18.0, 24.9]) {
      await b.lectura(m);
    }
    expect(b.impactos, isEmpty);
  });

  test('una lectura sobre el umbral es un impacto con su intensidad', () async {
    final b = _Banco()..detector.iniciar();
    await b.lectura(31.5);
    expect(b.impactos.single.intensidad, 31.5);
    expect(b.impactos.single.manual, isFalse);
  });

  test(
    'una sacudida con muchas lecturas fuertes cuenta una sola vez',
    () async {
      final b = _Banco()..detector.iniciar();
      for (var i = 0; i < 20; i++) {
        await b.lectura(30);
        b.avanzar(const Duration(milliseconds: 50)); // 1 s en total
      }
      expect(b.impactos, hasLength(1));
    },
  );

  test('después de la pausa de 2 s, otro golpe sí cuenta', () async {
    final b = _Banco()..detector.iniciar();
    await b.lectura(30);
    b.avanzar(const Duration(milliseconds: 1999));
    await b.lectura(30);
    b.avanzar(const Duration(milliseconds: 1));
    await b.lectura(30);
    expect(b.impactos, hasLength(2));
  });

  test('apagado no detecta nada', () async {
    final b = _Banco();
    b.detector.iniciar();
    await b.detector.detener();
    expect(b.detector.activo, isFalse);
    expect(b.sensor.hasListener, isFalse);
  });

  test('iniciar dos veces no duplica los impactos', () async {
    final b = _Banco()
      ..detector.iniciar()
      ..detector.iniciar();
    await b.lectura(30);
    expect(b.impactos, hasLength(1));
  });

  test('reportarManual avisa aunque no haya sensor', () async {
    final b = _Banco();
    b.detector.reportarManual();
    await Future<void>.delayed(Duration.zero);
    expect(b.impactos.single.manual, isTrue);
    expect(b.impactos.single.intensidad, 25);
  });

  test('si el sensor falla, se apaga sin cerrar la app', () async {
    final b = _Banco()..detector.iniciar();
    b.sensor.addError(Exception('sin acelerómetro'));
    await Future<void>.delayed(Duration.zero);
    expect(b.detector.sensorDisponible, isFalse);
    expect(b.detector.activo, isFalse);
  });

  test('lecturas emite cada magnitud para calibrar', () async {
    final b = _Banco();
    final lecturas = <double>[];
    b.detector.lecturas.listen(lecturas.add);
    b.detector.iniciar();
    await b.lectura(9.8);
    await b.lectura(27);
    expect(lecturas, [9.8, 27]);
  });
}
