import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../data/ayudas.dart';

const _usuario = {
  'id': 1,
  'nombre': 'Ana Pérez',
  'correo': 'ana@correo.com',
  'rol': 'usuario',
};

/// Un servidor falso: responde según la ruta, como lo haría la API.
SesionProvider _sesionCon(
  Future<http.Response> Function(http.Request) servidor,
) {
  final api = ApiClient(
    urlBase: 'https://api.prueba',
    cliente: MockClient(servidor),
  );
  return SesionProvider(AuthRepository(api));
}

void main() {
  test('con datos correctos entra y guarda usuario y token', () async {
    final sesion = _sesionCon(
      (_) async => json({
        'access_token': 'tok-123',
        'token_type': 'bearer',
        'usuario': _usuario,
      }),
    );

    final error = await sesion.iniciarSesion('ana@correo.com', '12345678');

    expect(error, isNull);
    expect(sesion.haySesion, isTrue);
    expect(sesion.token, 'tok-123');
    expect(sesion.usuario?.nombre, 'Ana Pérez');
    expect(sesion.esOperador, isFalse);
  });

  test('con contraseña incorrecta regresa el mensaje del servidor', () async {
    final sesion = _sesionCon(
      (_) async => json({'detail': 'Correo o contraseña incorrectos.'}, 401),
    );

    final error = await sesion.iniciarSesion('ana@correo.com', 'mala');

    expect(error, 'Correo o contraseña incorrectos.');
    expect(sesion.haySesion, isFalse);
  });

  test('sin conexión regresa un mensaje y no se cae', () async {
    final sesion = _sesionCon(
      (_) async => throw http.ClientException('sin red'),
    );

    final error = await sesion.iniciarSesion('ana@correo.com', '12345678');

    expect(error, contains('No se pudo conectar'));
    expect(sesion.haySesion, isFalse);
  });

  test('registrar crea la cuenta e inicia sesión', () async {
    final rutas = <String>[];
    final sesion = _sesionCon((peticion) async {
      rutas.add(peticion.url.path);
      if (peticion.url.path == '/auth/registro') return json(_usuario, 201);
      return json({'access_token': 'tok', 'usuario': _usuario});
    });

    final error = await sesion.registrar(
      'Ana Pérez',
      'ana@correo.com',
      '12345678',
    );

    expect(error, isNull);
    expect(rutas, ['/auth/registro', '/auth/login']);
    expect(sesion.haySesion, isTrue);
  });

  test(
    'si el correo ya existe, registrar regresa el mensaje y no entra',
    () async {
      final sesion = _sesionCon(
        (_) async =>
            json({'detail': 'Ya existe una cuenta con ese correo.'}, 409),
      );

      final error = await sesion.registrar('Ana', 'ana@correo.com', '12345678');

      expect(error, 'Ya existe una cuenta con ese correo.');
      expect(sesion.haySesion, isFalse);
    },
  );

  test('cerrar sesión borra todo y avisa a las pantallas', () async {
    final sesion = _sesionCon(
      (_) async => json({'access_token': 'tok', 'usuario': _usuario}),
    );
    await sesion.iniciarSesion('ana@correo.com', '12345678');
    var avisos = 0;
    sesion.addListener(() => avisos++);

    sesion.cerrarSesion();

    expect(sesion.haySesion, isFalse);
    expect(sesion.token, isNull);
    expect(avisos, 1);
  });
}
