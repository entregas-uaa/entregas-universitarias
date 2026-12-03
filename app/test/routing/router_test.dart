import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/routing/router.dart';
import 'package:entregas_app/routing/rutas.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import '../data/ayudas.dart';

/// Una sesión con el rol indicado (o sin sesión si [rol] es null).
Future<SesionProvider> _sesion(String? rol) async {
  final api = ApiClient(
    urlBase: 'https://api.prueba',
    cliente: MockClient(
      (_) async => json({
        'access_token': 'tok',
        'usuario': {
          'id': 1,
          'nombre': 'Ana',
          'correo': 'ana@correo.com',
          'rol': rol ?? 'usuario',
        },
      }),
    ),
  );
  final sesion = SesionProvider(AuthRepository(api));
  if (rol != null) await sesion.iniciarSesion('ana@correo.com', '12345678');
  return sesion;
}

void main() {
  group('sin sesión', () {
    test('cualquier ruta privada manda al inicio de sesión', () async {
      final s = await _sesion(null);
      for (final ruta in [
        Rutas.inicio,
        Rutas.entregas,
        Rutas.detalle(12),
        Rutas.nueva,
        Rutas.administracion,
        Rutas.perfil,
      ]) {
        expect(redirigir(s, ruta), Rutas.acceso, reason: ruta);
      }
    });

    test('el acceso y el registro se pueden ver', () async {
      final s = await _sesion(null);
      expect(redirigir(s, Rutas.acceso), isNull);
      expect(redirigir(s, Rutas.registro), isNull);
    });
  });

  group('usuario general', () {
    test('administración lo regresa al inicio', () async {
      final s = await _sesion('usuario');
      expect(redirigir(s, Rutas.administracion), Rutas.inicio);
    });

    test('puede abrir sus pantallas', () async {
      final s = await _sesion('usuario');
      expect(redirigir(s, Rutas.entregas), isNull);
      expect(redirigir(s, Rutas.detalle(12)), isNull);
      expect(redirigir(s, Rutas.nueva), isNull);
      expect(redirigir(s, Rutas.perfil), isNull);
    });

    test('si ya entró, el acceso lo manda al inicio', () async {
      final s = await _sesion('usuario');
      expect(redirigir(s, Rutas.acceso), Rutas.inicio);
      expect(redirigir(s, Rutas.registro), Rutas.inicio);
    });
  });

  group('operador', () {
    test('puede abrir administración', () async {
      final s = await _sesion('operador');
      expect(redirigir(s, Rutas.administracion), isNull);
    });
  });

  test(
    'al cerrar sesión, el router vuelve a decidir y manda al acceso',
    () async {
      final s = await _sesion('usuario');
      final router = crearRouter(s);
      addTearDown(router.dispose);
      expect(redirigir(s, Rutas.inicio), isNull);

      s.cerrarSesion();

      expect(redirigir(s, Rutas.inicio), Rutas.acceso);
    },
  );

  test('las rutas del listado llevan sus filtros', () {
    expect(Rutas.listado(), '/entregas');
    expect(Rutas.listado(estado: 'pendiente'), '/entregas?estado=pendiente');
    expect(Rutas.listado(mias: true), '/entregas?mias=true');
  });
}
