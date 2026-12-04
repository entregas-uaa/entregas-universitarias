import 'dart:convert';
import 'dart:typed_data';

import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/state/entregas_provider.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:entregas_app/ui/modelos/vistas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../data/ayudas.dart';

const _operador = {
  'id': 7,
  'nombre': 'Luis Operador',
  'correo': 'luis@correo.com',
  'rol': 'operador',
};

ApiClient _api(Future<http.Response> Function(http.Request) servidor) =>
    ApiClient(urlBase: 'https://api.prueba', cliente: MockClient(servidor));

EntregasProvider _provider(ApiClient api) =>
    EntregasProvider(EntregasRepository(api), CategoriasRepository(api))
      ..actualizarUsuario(Usuario.fromJson(_operador));

Map<String, Object?> _con({
  required int id,
  required String estado,
  int? operadorId,
  bool cancelada = false,
}) => {
  ...resumenJson(id: id, estado: estado),
  'cancelada': cancelada,
  'operador': operadorId == null ? null : {'id': operadorId, 'nombre': 'Op'},
};

void main() {
  test('porAtender y asignadas se separan de la lista completa', () async {
    final p = _provider(
      _api((peticion) async {
        if (peticion.url.path == '/categorias') return json([]);
        return json([
          _con(id: 1, estado: 'pendiente'),
          _con(id: 2, estado: 'pendiente', cancelada: true),
          _con(id: 3, estado: 'aceptada', operadorId: 7),
          _con(id: 4, estado: 'en_traslado', operadorId: 7),
          _con(id: 5, estado: 'aceptada', operadorId: 99), // de otro
        ]);
      }),
    );

    await p.cargar(soloMias: false);

    expect(p.porAtender!.map((e) => e.id), [1]);
    expect(p.asignadas!.map((e) => e.id), [3, 4]);
  });

  test('antes de cargar, las dos listas son null', () {
    final p = _provider(_api((_) async => json([])));
    expect(p.porAtender, isNull);
    expect(p.asignadas, isNull);
  });

  test('reportarImpacto manda la intensidad al servidor', () async {
    Object? cuerpo;
    String? ruta;
    final p = _provider(
      _api((peticion) async {
        ruta = peticion.url.path;
        cuerpo = jsonDecode(peticion.body);
        return json({
          'id': 1,
          'tipo_evento': 'impacto',
          'descripcion': 'Impacto',
          'intensidad': 31.5,
          'creado_en': '2026-12-03T10:00:00Z',
          'usuario': {'id': 7, 'nombre': 'Luis Operador'},
        }, 201);
      }),
    );

    final error = await p.reportarImpacto(12, 31.5);

    expect(error, isNull);
    expect(ruta, '/entregas/12/impactos');
    expect(cuerpo, {'intensidad': 31.5});
  });

  test('reportarImpacto sin conexión regresa el mensaje', () async {
    final p = _provider(
      _api((_) async => throw http.ClientException('Sin internet')),
    );

    final error = await p.reportarImpacto(12, 30);

    expect(error, contains('conectar'));
    expect(p.sinConexion, isTrue);
  });

  test('editar sube las fotos nuevas', () async {
    final subidas = <String>[];
    final p = _provider(
      _api((peticion) async {
        if (peticion.url.path.endsWith('/evidencias')) {
          subidas.add(peticion.url.path);
          return json({
            'id': 9,
            'tipo_mime': 'image/jpeg',
            'creada_en': '2026-12-03T10:00:00Z',
          }, 201);
        }
        return json(detalleJson(id: 12));
      }),
    );

    final error = await p.editar(
      12,
      DatosEntrega(
        categoriaId: 1,
        descripcion: 'Tesis',
        esFragil: false,
        origenDescripcion: 'A',
        destinoDescripcion: 'B',
        fotosNuevas: [
          Uint8List.fromList([1, 2, 3]),
        ],
      ),
    );

    expect(error, isNull);
    expect(subidas, ['/entregas/12/evidencias']);
  });

  test('cambiarContrasena manda la nueva al servidor', () async {
    http.Request? ultima;
    final sesion = SesionProvider(
      AuthRepository(
        _api((peticion) async {
          ultima = peticion;
          if (peticion.url.path == '/auth/login') {
            return json({'access_token': 'tok', 'usuario': _operador});
          }
          return json(_operador);
        }),
      ),
    );
    await sesion.iniciarSesion('luis@correo.com', '12345678');

    final error = await sesion.cambiarContrasena('nueva-clave-123');

    expect(error, isNull);
    expect(ultima!.method, 'PATCH');
    expect(ultima!.url.path, '/auth/me');
    expect(jsonDecode(ultima!.body), {'password': 'nueva-clave-123'});
  });
}
