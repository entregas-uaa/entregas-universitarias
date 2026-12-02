import 'dart:convert';

import 'package:entregas_app/data/api/api_client.dart';
import 'package:entregas_app/data/api/api_exceptions.dart';
import 'package:entregas_app/data/models/entrega.dart';
import 'package:entregas_app/data/repositories/entregas_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'ayudas.dart';

void main() {
  late List<http.Request> peticiones;
  late http.Response Function(http.Request) responde;
  late EntregasRepository entregas;

  setUp(() {
    peticiones = [];
    responde = (r) => json(detalleJson());
    entregas = EntregasRepository(
      ApiClient(
        urlBase: 'http://servidor.prueba',
        cliente: MockClient((r) async {
          peticiones.add(r);
          return responde(r);
        }),
      ),
    );
  });

  group('listar', () {
    test('sin filtros pide /entregas sin consulta', () async {
      responde = (r) => json([resumenJson(id: 1), resumenJson(id: 2)]);
      final lista = await entregas.listar();
      expect(lista.map((e) => e.id), [1, 2]);
      expect(peticiones.single.method, 'GET');
      expect(peticiones.single.url.path, '/entregas');
      expect(peticiones.single.url.hasQuery, isFalse);
    });

    test('traduce los filtros a los nombres de la API', () async {
      responde = (r) => json([]);
      await entregas.listar(
        estado: EstadoEntrega.pendiente,
        categoriaId: 3,
        texto: '  tesis  ',
        soloMias: true,
      );
      expect(peticiones.single.url.queryParameters, {
        'estado': 'pendiente',
        'categoria_id': '3',
        'q': 'tesis',
        'mias': 'true',
      });
    });

    test('un texto en blanco no se manda', () async {
      responde = (r) => json([]);
      await entregas.listar(texto: '   ');
      expect(peticiones.single.url.hasQuery, isFalse);
    });
  });

  test('obtener pide una entrega por su id', () async {
    final d = await entregas.obtener(12);
    expect(peticiones.single.url.path, '/entregas/12');
    expect(d.historial, hasLength(2));
  });

  test('crear manda los datos y devuelve el detalle', () async {
    responde = (r) => json(detalleJson(), 201);
    const nueva = NuevaEntrega(
      categoriaId: 1,
      descripcion: 'Tesis',
      esFragil: false,
      origenDescripcion: 'Biblioteca',
      destinoDescripcion: 'Edificio 3',
    );
    final d = await entregas.crear(nueva);
    expect(peticiones.single.method, 'POST');
    expect(peticiones.single.url.path, '/entregas');
    expect(jsonDecode(peticiones.single.body), nueva.toJson());
    expect(d.id, 12);
  });

  group('editar', () {
    test('solo manda lo que se cambia', () async {
      await entregas.editar(12, descripcion: 'Tesis empastada');
      expect(peticiones.single.method, 'PATCH');
      expect(peticiones.single.url.path, '/entregas/12');
      expect(jsonDecode(peticiones.single.body), {
        'descripcion': 'Tesis empastada',
      });
    });

    test(
      'puede cambiar varias cosas a la vez, incluidas las coordenadas',
      () async {
        await entregas.editar(
          12,
          esFragil: true,
          origenLat: 21.9,
          origenLng: -102.3,
        );
        expect(jsonDecode(peticiones.single.body), {
          'es_fragil': true,
          'origen_lat': 21.9,
          'origen_lng': -102.3,
        });
      },
    );

    test('quitarCoordenadas manda las dos en null', () async {
      await entregas.editar(12, quitarCoordenadas: true);
      expect(jsonDecode(peticiones.single.body), {
        'origen_lat': null,
        'origen_lng': null,
      });
    });
  });

  test('cancelar usa POST /entregas/{id}/cancelar sin cuerpo', () async {
    await entregas.cancelar(12);
    expect(peticiones.single.method, 'POST');
    expect(peticiones.single.url.path, '/entregas/12/cancelar');
    expect(peticiones.single.bodyBytes, isEmpty);
  });

  test('los errores del servidor llegan como ApiException', () async {
    responde = (r) => json({'detail': 'La entrega ya no está pendiente.'}, 409);
    expect(
      () => entregas.editar(12, descripcion: 'x'),
      throwsA(
        isA<ApiException>().having((e) => e.conflicto, 'conflicto', isTrue),
      ),
    );
  });
}
