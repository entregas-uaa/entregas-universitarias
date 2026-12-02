import 'package:entregas_app/data/models/entrega.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

void main() {
  test('ResumenEntrega lee el JSON del listado', () {
    final e = ResumenEntrega.fromJson(resumenJson(estado: 'en_traslado'));
    expect(e.id, 12);
    expect(e.estado, EstadoEntrega.enTraslado);
    expect(e.categoria.nombre, 'Documento');
    expect(e.solicitante.nombre, 'Ana Pérez');
    expect(e.operador, isNull);
    expect(e.cancelada, isFalse);
  });

  test('las fechas llegan en UTC, también con microsegundos', () {
    final e = ResumenEntrega.fromJson(resumenJson());
    expect(e.creadaEn.isUtc, isTrue);
    expect(e.creadaEn, DateTime.utc(2026, 11, 20, 15, 32, 10));
    expect(e.actualizadaEn.isUtc, isTrue);
    expect(e.actualizadaEn.microsecond, 276604 % 1000);
  });

  test('un operador asignado se convierte en Referencia', () {
    final e = ResumenEntrega.fromJson({
      ...resumenJson(),
      'operador': {'id': 7, 'nombre': 'Luis Mora'},
    });
    expect(e.operador?.nombre, 'Luis Mora');
  });

  test('DetalleEntrega trae coordenadas, fotos e historial', () {
    final d = DetalleEntrega.fromJson(detalleJson());
    expect(d.origenLat, 21.9157);
    expect(d.origenLng, -102.3187);
    expect(d.receptorNombre, isNull);
    expect(d.evidencias.single.tipoMime, 'image/jpeg');
    expect(d.historial.map((h) => h.tipoEvento), ['creacion', 'impacto']);
    expect(d.historial.first.estadoAnterior, isNull);
    expect(d.historial.first.estadoNuevo, 'pendiente');
    expect(d.historial.last.usuario.nombre, 'Luis Mora');
  });

  test('la intensidad de un impacto llega como double aunque el JSON traiga un entero', () {
    final d = DetalleEntrega.fromJson(detalleJson());
    expect(d.historial.last.intensidad, 18.0);
    expect(d.historial.last.intensidad, isA<double>());
  });

  test('sin coordenadas, los campos quedan en null', () {
    final d = DetalleEntrega.fromJson({
      ...detalleJson(),
      'origen_lat': null,
      'origen_lng': null,
    });
    expect(d.origenLat, isNull);
    expect(d.origenLng, isNull);
  });

  group('NuevaEntrega.toJson', () {
    test('sin coordenadas no las incluye', () {
      const n = NuevaEntrega(
        categoriaId: 1,
        descripcion: 'Tesis',
        esFragil: false,
        origenDescripcion: 'Biblioteca',
        destinoDescripcion: 'Edificio 3',
      );
      expect(n.toJson(), {
        'categoria_id': 1,
        'descripcion': 'Tesis',
        'es_fragil': false,
        'origen_descripcion': 'Biblioteca',
        'destino_descripcion': 'Edificio 3',
      });
    });

    test('con coordenadas las incluye', () {
      const n = NuevaEntrega(
        categoriaId: 3,
        descripcion: 'Equipo',
        esFragil: true,
        origenDescripcion: 'Almacén',
        destinoDescripcion: 'Laboratorio',
        origenLat: 21.9,
        origenLng: -102.3,
      );
      expect(n.toJson()['origen_lat'], 21.9);
      expect(n.toJson()['origen_lng'], -102.3);
      expect(n.toJson()['es_fragil'], isTrue);
    });
  });
}
