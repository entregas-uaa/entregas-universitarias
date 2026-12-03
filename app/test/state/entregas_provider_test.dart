import 'dart:typed_data';

import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/state/entregas_provider.dart';
import 'package:entregas_app/ui/modelos/vistas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../data/ayudas.dart';

const _categorias = [
  {'id': 1, 'nombre': 'Documento'},
  {'id': 2, 'nombre': 'Material'},
];

EntregasProvider _providerCon(
  Future<http.Response> Function(http.Request) servidor, {
  void Function()? alExpirarSesion,
}) {
  final api = ApiClient(
    urlBase: 'https://api.prueba',
    cliente: MockClient(servidor),
  );
  return EntregasProvider(
    EntregasRepository(api),
    CategoriasRepository(api),
    alExpirarSesion: alExpirarSesion,
  );
}

void main() {
  test(
    'antes de cargar, la lista es null (la pantalla muestra «Cargando»)',
    () {
      final p = _providerCon((_) async => json([]));
      expect(p.entregas, isNull);
    },
  );

  test('cargar trae entregas, categorías y conteos', () async {
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/categorias') return json(_categorias);
      return json([
        resumenJson(id: 1, estado: 'pendiente'),
        resumenJson(id: 2, estado: 'en_traslado'),
        {...resumenJson(id: 3, estado: 'pendiente'), 'cancelada': true},
      ]);
    });

    await p.cargar();

    expect(p.entregas!.map((e) => e.id), [1, 2, 3]);
    expect(p.entregas!.first.categoria, 'Documento');
    expect(p.entregas!.first.solicitante, 'Ana Pérez');
    expect(p.categorias.map((c) => c.nombre), ['Documento', 'Material']);
    // La cancelada no cuenta como pendiente.
    expect(p.conteos, {
      'pendiente': 1,
      'aceptada': 0,
      'en_traslado': 1,
      'entregada': 0,
    });
    expect(p.error, isNull);
    expect(p.cargando, isFalse);
  });

  test('soloMias manda mias=true al servidor', () async {
    Uri? pedida;
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/entregas') pedida = peticion.url;
      return json(peticion.url.path == '/categorias' ? _categorias : []);
    });

    await p.cargar(soloMias: true);

    expect(pedida?.queryParameters['mias'], 'true');
  });

  test('abrir carga el detalle con historial y fotos', () async {
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/evidencias/5') {
        return http.Response.bytes(Uint8List.fromList([1, 2, 3]), 200);
      }
      return json(detalleJson());
    });

    await p.abrir(12);

    final e = p.seleccionada!;
    expect(e.id, 12);
    expect(e.historial.map((h) => h.tipoEvento), ['creacion', 'impacto']);
    expect(e.historial.last.usuario, 'Luis Mora');
    expect(e.fotos, hasLength(1));
  });

  test('aceptar actualiza la lista y regresa null', () async {
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/categorias') return json(_categorias);
      if (peticion.url.path == '/entregas/12/aceptar') {
        return json({
          ...detalleJson(estado: 'aceptada'),
          'operador': {'id': 7, 'nombre': 'Luis Mora'},
        });
      }
      return json([resumenJson()]);
    });
    await p.cargar();

    final error = await p.aceptar(12);

    expect(error, isNull);
    expect(p.entregas!.single.estado, 'aceptada');
    expect(p.entregas!.single.operador, 'Luis Mora');
  });

  test('un 409 regresa el mensaje y recarga la entrega', () async {
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/categorias') return json(_categorias);
      if (peticion.method == 'POST') {
        return json({'detail': 'La entrega ya no está pendiente.'}, 409);
      }
      if (peticion.url.path == '/entregas/12') {
        return json(detalleJson(estado: 'aceptada'));
      }
      return json([resumenJson()]);
    });
    await p.cargar();

    final error = await p.cancelar(12);

    expect(error, 'La entrega ya no está pendiente.');
    expect(p.entregas!.single.estado, 'aceptada');
  });

  test('entregar sin receptor regresa el 422 del servidor', () async {
    final p = _providerCon(
      (_) async =>
          json({'detail': 'receptor_nombre: el campo es obligatorio'}, 422),
    );

    final error = await p.entregar(12, '');

    expect(error, contains('receptor_nombre'));
  });

  test('un 401 cierra la sesión', () async {
    var cerroSesion = false;
    final p = _providerCon(
      (_) async => json({'detail': 'La sesión no es válida o ya expiró.'}, 401),
      alExpirarSesion: () => cerroSesion = true,
    );

    await p.cargar();

    expect(cerroSesion, isTrue);
    expect(p.error, 'La sesión no es válida o ya expiró.');
  });

  test('sin conexión marca sinConexion y deja el mensaje', () async {
    final p = _providerCon((_) async => throw http.ClientException('sin red'));

    await p.cargar();

    expect(p.sinConexion, isTrue);
    expect(p.error, contains('No se pudo conectar'));
  });

  test('crear agrega la entrega a la lista y sube sus fotos', () async {
    final rutas = <String>[];
    final p = _providerCon((peticion) async {
      rutas.add('${peticion.method} ${peticion.url.path}');
      if (peticion.url.path == '/entregas' && peticion.method == 'POST') {
        return json(detalleJson(id: 40), 201);
      }
      if (peticion.url.path.endsWith('/evidencias')) {
        return json({
          'id': 9,
          'tipo_mime': 'image/jpeg',
          'creada_en': '2026-12-02T10:00:00Z',
        }, 201);
      }
      return json(peticion.url.path == '/categorias' ? _categorias : []);
    });
    await p.cargar();

    final error = await p.crear(
      DatosEntrega(
        categoriaId: 1,
        descripcion: 'Planos',
        esFragil: false,
        origenDescripcion: 'Biblioteca',
        destinoDescripcion: 'Edificio 3',
        fotosNuevas: [
          Uint8List.fromList([0xff, 0xd8, 0xff]),
        ],
      ),
    );

    expect(error, isNull);
    expect(p.entregas!.first.id, 40);
    expect(rutas, contains('POST /entregas/40/evidencias'));
  });

  test('al cambiar de usuario se borra lo del anterior', () async {
    final p = _providerCon((peticion) async {
      if (peticion.url.path == '/categorias') return json(_categorias);
      return json([resumenJson()]);
    });
    p.actualizarUsuario(
      const Usuario(id: 1, nombre: 'Ana', correo: 'a@b.c', rol: 'usuario'),
    );
    await p.cargar();
    expect(p.entregas, isNotEmpty);

    p.actualizarUsuario(null);

    expect(p.entregas, isNull);
  });
}
