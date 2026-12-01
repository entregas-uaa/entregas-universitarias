import 'dart:convert';

import 'package:entregas_app/data/api/api_client.dart';
import 'package:entregas_app/data/models/categoria.dart';
import 'package:entregas_app/data/models/sesion.dart';
import 'package:entregas_app/data/models/usuario.dart';
import 'package:entregas_app/data/repositories/auth_repository.dart';
import 'package:entregas_app/data/repositories/categorias_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response json(Object cuerpo, [int codigo = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  codigo,
  headers: {'content-type': 'application/json'},
);

const usuarioJson = {
  'id': 7,
  'nombre': 'Ana Pérez',
  'correo': 'ana@correo.com',
  'rol': 'usuario',
};

void main() {
  group('modelos', () {
    test('Usuario', () {
      final u = Usuario.fromJson(usuarioJson);
      expect(u.id, 7);
      expect(u.nombre, 'Ana Pérez');
      expect(u.esOperador, isFalse);
      expect(
        Usuario.fromJson({...usuarioJson, 'rol': 'operador'}).esOperador,
        isTrue,
      );
    });

    test('Sesion trae el token y el usuario', () {
      final s = Sesion.fromJson({
        'access_token': 'tok',
        'token_type': 'bearer',
        'usuario': usuarioJson,
      });
      expect(s.accessToken, 'tok');
      expect(s.usuario.correo, 'ana@correo.com');
    });

    test('Categoria', () {
      final c = Categoria.fromJson({'id': 1, 'nombre': 'Documento'});
      expect((c.id, c.nombre), (1, 'Documento'));
    });
  });

  group('AuthRepository', () {
    late List<http.Request> peticiones;
    late ApiClient api;
    late AuthRepository auth;

    setUp(() {
      peticiones = [];
      api = ApiClient(
        urlBase: 'http://servidor.prueba',
        cliente: MockClient((r) async {
          peticiones.add(r);
          return switch (r.url.path) {
            '/auth/login' => json({
              'access_token': 'tok',
              'token_type': 'bearer',
              'usuario': usuarioJson,
            }),
            '/auth/registro' => json(usuarioJson, 201),
            _ => json(usuarioJson),
          };
        }),
      );
      auth = AuthRepository(api);
    });

    test('login guarda el token y las siguientes peticiones lo usan', () async {
      expect(auth.haySesion, isFalse);
      final sesion = await auth.login(
        correo: 'ana@correo.com',
        password: 'clave-de-prueba',
      );
      expect(auth.haySesion, isTrue);
      expect(sesion.usuario.nombre, 'Ana Pérez');
      expect(jsonDecode(peticiones.single.body), {
        'correo': 'ana@correo.com',
        'password': 'clave-de-prueba',
      });

      await auth.me();
      expect(peticiones.last.url.path, '/auth/me');
      expect(peticiones.last.headers['Authorization'], 'Bearer tok');
    });

    test('registro no inicia sesión', () async {
      final u = await auth.registro(
        nombre: 'Ana Pérez',
        correo: 'ana@correo.com',
        password: 'clave-de-prueba',
      );
      expect(u.id, 7);
      expect(auth.haySesion, isFalse);
      expect(peticiones.single.url.path, '/auth/registro');
    });

    test('restaurarSesion y cerrarSesion', () async {
      auth.restaurarSesion('guardado');
      await auth.me();
      expect(peticiones.single.headers['Authorization'], 'Bearer guardado');
      auth.cerrarSesion();
      expect(auth.haySesion, isFalse);
      await auth.me();
      expect(peticiones.last.headers.containsKey('Authorization'), isFalse);
    });

    test('actualizarPerfil solo manda lo que se cambia', () async {
      await auth.actualizarPerfil(nombre: 'Ana P.');
      expect(peticiones.single.method, 'PATCH');
      expect(jsonDecode(peticiones.single.body), {'nombre': 'Ana P.'});
    });
  });

  test('CategoriasRepository.listar', () async {
    final api = ApiClient(
      urlBase: 'http://servidor.prueba',
      cliente: MockClient(
        (r) async => json([
          {'id': 1, 'nombre': 'Documento'},
          {'id': 2, 'nombre': 'Material'},
        ]),
      ),
    );
    final categorias = await CategoriasRepository(api).listar();
    expect(categorias.map((c) => c.nombre), ['Documento', 'Material']);
  });
}
