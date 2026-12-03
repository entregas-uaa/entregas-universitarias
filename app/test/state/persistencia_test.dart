import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/state/entregas_provider.dart';
import 'package:entregas_app/state/preferencias_provider.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../data/ayudas.dart';
import '../services/hive_temporal.dart';

const _usuario = {
  'id': 1,
  'nombre': 'Ana Pérez',
  'correo': 'ana@correo.com',
  'rol': 'usuario',
};

ApiClient _api(Future<http.Response> Function(http.Request) servidor) =>
    ApiClient(urlBase: 'https://api.prueba', cliente: MockClient(servidor));

void main() {
  group('sesión', () {
    test('al iniciar sesión se guarda en el dispositivo', () async {
      final almacen = await abrirTemporal();
      final sesion = SesionProvider(
        AuthRepository(
          _api((_) async => json({'access_token': 'tok', 'usuario': _usuario})),
        ),
        almacen: almacen,
      );

      await sesion.iniciarSesion('ana@correo.com', '12345678');

      expect(almacen.leerSesion()?.accessToken, 'tok');
    });

    test('al volver a abrir la app ya hay sesión y se usa el token', () async {
      final almacen = await abrirTemporal();
      await almacen.guardarSesion(
        Sesion(accessToken: 'tok', usuario: Usuario.fromJson(_usuario)),
      );
      String? autorizacion;
      final api = _api((peticion) async {
        autorizacion = peticion.headers['Authorization'];
        return json({..._usuario, 'nombre': 'Ana P.'});
      });

      final sesion = SesionProvider(AuthRepository(api), almacen: almacen);

      // Sin esperar nada: el router ya ve la sesión desde el inicio.
      expect(sesion.haySesion, isTrue);
      expect(sesion.token, 'tok');

      await sesion.verificarSesion();
      expect(autorizacion, 'Bearer tok');
      expect(sesion.usuario?.nombre, 'Ana P.');
      expect(almacen.leerSesion()?.usuario.nombre, 'Ana P.');
    });

    test('si el token guardado venció, se cierra la sesión', () async {
      final almacen = await abrirTemporal();
      await almacen.guardarSesion(
        Sesion(accessToken: 'viejo', usuario: Usuario.fromJson(_usuario)),
      );
      final sesion = SesionProvider(
        AuthRepository(
          _api((_) async => json({'detail': 'Token inválido'}, 401)),
        ),
        almacen: almacen,
      );

      await sesion.verificarSesion();

      expect(sesion.haySesion, isFalse);
      expect(almacen.leerSesion(), isNull);
    });

    test('sin conexión al abrir, se queda la sesión guardada', () async {
      final almacen = await abrirTemporal();
      await almacen.guardarSesion(
        Sesion(accessToken: 'tok', usuario: Usuario.fromJson(_usuario)),
      );
      final sesion = SesionProvider(
        AuthRepository(
          _api((_) async => throw const SinConexionException('Sin conexión')),
        ),
        almacen: almacen,
      );

      await sesion.verificarSesion();

      expect(sesion.haySesion, isTrue);
      expect(almacen.leerSesion(), isNotNull);
    });

    test('cerrar sesión borra la sesión y la caché del dispositivo', () async {
      final almacen = await abrirTemporal();
      final sesion = SesionProvider(
        AuthRepository(
          _api((_) async => json({'access_token': 'tok', 'usuario': _usuario})),
        ),
        almacen: almacen,
      );
      await sesion.iniciarSesion('ana@correo.com', '12345678');
      await almacen.guardarLista([ResumenEntrega.fromJson(resumenJson())]);

      await sesion.cerrarSesion();

      expect(almacen.leerSesion(), isNull);
      expect(almacen.leerLista(), isNull);
    });
  });

  group('caché de entregas', () {
    test('cargar guarda la lista y las categorías', () async {
      final almacen = await abrirTemporal();
      final api = _api((peticion) async {
        if (peticion.url.path == '/categorias') {
          return json([
            {'id': 1, 'nombre': 'Documento'},
          ]);
        }
        return json([resumenJson(id: 1), resumenJson(id: 2)]);
      });
      final p = EntregasProvider(
        EntregasRepository(api),
        CategoriasRepository(api),
        almacen: almacen,
      );

      await p.cargar();
      await pumpEventQueue();

      expect(almacen.leerLista()!.map((e) => e.id), [1, 2]);
      expect(almacen.leerCategorias()!.single.nombre, 'Documento');
    });

    test('abrir guarda el detalle', () async {
      final almacen = await abrirTemporal();
      final api = _api((_) async => json(detalleJson(id: 12)));
      final p = EntregasProvider(
        EntregasRepository(api),
        CategoriasRepository(api),
        almacen: almacen,
      );

      await p.abrir(12);
      await pumpEventQueue();

      expect(almacen.leerDetalle(12)?.id, 12);
    });

    test('una acción actualiza la lista guardada', () async {
      final almacen = await abrirTemporal();
      final api = _api((peticion) async {
        if (peticion.url.path == '/categorias') return json([]);
        if (peticion.method == 'GET') return json([resumenJson(id: 12)]);
        return json(detalleJson(id: 12, estado: 'aceptada'));
      });
      final p = EntregasProvider(
        EntregasRepository(api),
        CategoriasRepository(api),
        almacen: almacen,
      );
      await p.cargar();

      await p.aceptar(12);
      await pumpEventQueue();

      expect(almacen.leerLista()!.single.estado, 'aceptada');
      expect(almacen.leerDetalle(12)?.estado, 'aceptada');
    });
  });

  group('preferencias', () {
    test('el tema elegido se conserva al volver a abrir', () async {
      final almacen = await abrirTemporal();
      expect(PreferenciasProvider(almacen: almacen).oscuro, isNull);

      PreferenciasProvider(almacen: almacen).cambiarTema(true);

      expect(PreferenciasProvider(almacen: almacen).oscuro, isTrue);
    });
  });
}
