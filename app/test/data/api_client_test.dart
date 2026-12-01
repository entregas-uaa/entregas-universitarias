import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:entregas_app/data/api/api_client.dart';
import 'package:entregas_app/data/api/api_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Responde como FastAPI: JSON en UTF-8 y sin "charset" en el encabezado.
http.Response json(Object cuerpo, [int codigo = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  codigo,
  headers: {'content-type': 'application/json'},
);

ApiClient clienteCon(MockClientHandler manejador, {Duration? tiempoMaximo}) =>
    ApiClient(
      urlBase: 'http://servidor.prueba',
      cliente: MockClient(manejador),
      tiempoMaximo: tiempoMaximo,
    );

void main() {
  group('encabezados y cuerpo', () {
    test('envía el token en Authorization cuando hay sesión', () async {
      late http.Request recibida;
      final api = clienteCon((r) async {
        recibida = r;
        return json({'ok': true});
      })..token = 'abc123';
      await api.get('/auth/me');
      expect(recibida.headers['Authorization'], 'Bearer abc123');
    });

    test('sin sesión no manda Authorization', () async {
      late http.Request recibida;
      final api = clienteCon((r) async {
        recibida = r;
        return json({'ok': true});
      });
      await api.get('/categorias');
      expect(recibida.headers.containsKey('Authorization'), isFalse);
    });

    test('POST manda JSON en UTF-8', () async {
      late http.Request recibida;
      final api = clienteCon((r) async {
        recibida = r;
        return json({'ok': true});
      });
      await api.post('/auth/registro', cuerpo: {'nombre': 'María Ñandú'});
      expect(recibida.method, 'POST');
      expect(recibida.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(utf8.decode(recibida.bodyBytes)), {
        'nombre': 'María Ñandú',
      });
    });

    test('codifica los caracteres especiales de la consulta', () async {
      late http.Request recibida;
      final api = clienteCon((r) async {
        recibida = r;
        return json([]);
      });
      await api.get('/entregas', consulta: {'q': 'tesis & más'});
      expect(recibida.url.path, '/entregas');
      expect(recibida.url.queryParameters['q'], 'tesis & más');
      expect(recibida.url.query, isNot(contains(' ')));
    });

    test(
      'decodifica los acentos aunque el servidor no indique charset',
      () async {
        final api = clienteCon((r) async => json({'nombre': 'María López ñ'}));
        final respuesta = await api.get('/auth/me') as Map<String, dynamic>;
        expect(respuesta['nombre'], 'María López ñ');
      },
    );
  });

  group('errores del servidor', () {
    test('un detail de texto se vuelve el mensaje', () async {
      final api = clienteCon(
        (r) async => json({'detail': 'La entrega ya está cancelada.'}, 409),
      );
      expect(
        () => api.post('/entregas/1/cancelar'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codigo, 'codigo', 409)
              .having((e) => e.conflicto, 'conflicto', isTrue)
              .having(
                (e) => e.mensaje,
                'mensaje',
                'La entrega ya está cancelada.',
              ),
        ),
      );
    });

    test('401 marca la sesión como inválida', () async {
      final api = clienteCon(
        (r) async => json({'detail': 'La sesión no es válida.'}, 401),
      );
      expect(
        () => api.get('/auth/me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.sesionInvalida,
            'sesionInvalida',
            isTrue,
          ),
        ),
      );
    });

    test('un 422 junta el campo y el motivo de cada error', () async {
      final api = clienteCon(
        (r) async => json({
          'detail': [
            {
              'loc': ['body', 'descripcion'],
              'msg': 'campo vacío',
              'type': 'x',
            },
            {
              'loc': ['body', 'categoria_id'],
              'msg': 'no existe',
              'type': 'x',
            },
          ],
        }, 422),
      );
      expect(
        () => api.post('/entregas', cuerpo: {}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codigo, 'codigo', 422)
              .having(
                (e) => e.mensaje,
                'mensaje',
                'descripcion: campo vacío\ncategoria_id: no existe',
              ),
        ),
      );
    });

    test('una página de error que no es JSON da un mensaje claro', () async {
      final api = clienteCon(
        (r) async => http.Response('<html>Bad gateway</html>', 502),
      );
      expect(
        () => api.get('/entregas'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.codigo, 'codigo', 502)
              .having(
                (e) => e.mensaje,
                'mensaje',
                contains('no está disponible'),
              ),
        ),
      );
    });

    test('un 200 que no es JSON también es un error', () async {
      final api = clienteCon((r) async => http.Response('<html></html>', 200));
      expect(() => api.get('/health'), throwsA(isA<ApiException>()));
    });
  });

  group('sin conexión', () {
    test('una falla de red se vuelve SinConexionException', () async {
      final api = clienteCon(
        (r) async => throw http.ClientException('sin internet'),
      );
      expect(() => api.get('/entregas'), throwsA(isA<SinConexionException>()));
    });

    test('si el servidor tarda demasiado, también', () async {
      final api = clienteCon(
        (r) => Completer<http.Response>().future, // nunca responde
        tiempoMaximo: const Duration(milliseconds: 50),
      );
      expect(
        () => api.get('/entregas'),
        throwsA(
          isA<SinConexionException>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('tardó demasiado'),
          ),
        ),
      );
    });
  });

  group('archivos', () {
    test('descargar devuelve los bytes', () async {
      final api = clienteCon((r) async => http.Response.bytes([1, 2, 3], 200));
      expect(
        await api.descargar('/evidencias/5'),
        Uint8List.fromList([1, 2, 3]),
      );
    });

    test('descargar con error lanza ApiException', () async {
      final api = clienteCon(
        (r) async => json({'detail': 'La evidencia no existe.'}, 404),
      );
      expect(
        () => api.descargar('/evidencias/99'),
        throwsA(
          isA<ApiException>().having((e) => e.noExiste, 'noExiste', isTrue),
        ),
      );
    });

    test('subirArchivo manda multipart con el campo "archivo"', () async {
      late http.Request recibida;
      final api = clienteCon((r) async {
        recibida = r;
        return json({'id': 1});
      });
      await api.subirArchivo(
        '/entregas/3/evidencias',
        campo: 'archivo',
        bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]),
        nombreArchivo: 'foto.jpg',
      );
      expect(
        recibida.headers['content-type'],
        startsWith('multipart/form-data'),
      );
      final cuerpo = latin1.decode(recibida.bodyBytes);
      expect(cuerpo, contains('name="archivo"'));
      expect(cuerpo, contains('filename="foto.jpg"'));
    });
  });
}
