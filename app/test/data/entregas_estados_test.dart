import 'dart:convert';
import 'dart:typed_data';

import 'package:entregas_app/data/api/api_client.dart';
import 'package:entregas_app/data/api/api_exceptions.dart';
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
    responde = (r) => json(detalleJson(estado: 'aceptada'));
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

  test('aceptar usa POST /entregas/{id}/aceptar', () async {
    final d = await entregas.aceptar(12);
    expect(peticiones.single.method, 'POST');
    expect(peticiones.single.url.path, '/entregas/12/aceptar');
    expect(d.estado, 'aceptada');
  });

  group('registrarRecoleccion', () {
    test('sin nota manda un cuerpo vacío', () async {
      await entregas.registrarRecoleccion(12);
      expect(peticiones.single.url.path, '/entregas/12/recoleccion');
      expect(jsonDecode(peticiones.single.body), isEmpty);
    });

    test('con nota la manda sin espacios sobrantes', () async {
      await entregas.registrarRecoleccion(12, nota: '  Sobre sellado ');
      expect(jsonDecode(peticiones.single.body), {'nota': 'Sobre sellado'});
    });

    test('una nota en blanco no se manda', () async {
      await entregas.registrarRecoleccion(12, nota: '   ');
      expect(jsonDecode(peticiones.single.body), isEmpty);
    });
  });

  test('entregar manda el nombre de quien recibió', () async {
    await entregas.entregar(12, receptorNombre: 'María López');
    expect(peticiones.single.url.path, '/entregas/12/entrega');
    expect(jsonDecode(utf8.decode(peticiones.single.bodyBytes)), {
      'receptor_nombre': 'María López',
    });
  });

  test(
    'si falta el receptor, el 422 del servidor llega como ApiException',
    () async {
      responde = (r) => json({
        'detail': [
          {
            'loc': ['body', 'receptor_nombre'],
            'msg': 'String should have at least 1 character',
            'type': 'x',
          },
        ],
      }, 422);
      expect(
        () => entregas.entregar(12, receptorNombre: ' '),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codigo, 'codigo', 422)
              .having(
                (e) => e.mensaje,
                'mensaje',
                startsWith('receptor_nombre:'),
              ),
        ),
      );
    },
  );

  test('reportarImpacto manda la intensidad y devuelve el evento', () async {
    responde = (r) => json({
      'id': 40,
      'tipo_evento': 'impacto',
      'estado_anterior': null,
      'estado_nuevo': null,
      'usuario': {'id': 7, 'nombre': 'Luis Mora'},
      'intensidad': 18.4,
      'detalle': null,
      'creado_en': '2026-11-20T16:01:12Z',
    }, 201);
    final e = await entregas.reportarImpacto(12, 18.4);
    expect(peticiones.single.url.path, '/entregas/12/impactos');
    expect(jsonDecode(peticiones.single.body), {'intensidad': 18.4});
    expect(e.tipoEvento, 'impacto');
    expect(e.intensidad, 18.4);
  });

  test('subirEvidencia manda el archivo y devuelve la evidencia', () async {
    responde = (r) => json({
      'id': 9,
      'tipo_mime': 'image/png',
      'creada_en': '2026-11-20T15:33:02Z',
    }, 201);
    final foto = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]);
    final ev = await entregas.subirEvidencia(
      12,
      foto,
      nombreArchivo: 'captura.png',
    );
    expect(peticiones.single.url.path, '/entregas/12/evidencias');
    expect(
      peticiones.single.headers['content-type'],
      startsWith('multipart/form-data'),
    );
    expect(
      latin1.decode(peticiones.single.bodyBytes),
      contains('filename="captura.png"'),
    );
    expect((ev.id, ev.tipoMime), (9, 'image/png'));
  });

  test('una foto de más de 2 MB llega como ApiException 413', () async {
    responde = (r) => json({'detail': 'La imagen pesa más de 2 MB.'}, 413);
    expect(
      () => entregas.subirEvidencia(12, Uint8List(10)),
      throwsA(isA<ApiException>().having((e) => e.codigo, 'codigo', 413)),
    );
  });

  test('descargarEvidencia devuelve los bytes', () async {
    responde = (r) => http.Response.bytes(
      [1, 2, 3, 4],
      200,
      headers: {'content-type': 'image/png'},
    );
    final bytes = await entregas.descargarEvidencia(9);
    expect(peticiones.single.url.path, '/evidencias/9');
    expect(bytes, Uint8List.fromList([1, 2, 3, 4]));
  });
}
