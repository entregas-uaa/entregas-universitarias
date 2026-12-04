import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/routing/pantallas_conectadas.dart';
import 'package:entregas_app/services/almacenamiento_local.dart';
import 'package:entregas_app/state/entregas_provider.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:entregas_app/ui/theme/app_theme.dart';
import 'package:entregas_app/ui/widgets/banner_sin_conexion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../data/ayudas.dart';
import '../services/hive_temporal.dart';

/// Un servidor falso que se puede «apagar» como con el modo avión.
class _Servidor {
  bool enLinea = true;
  var entregas = [resumenJson(id: 1), resumenJson(id: 2)];

  late final api = ApiClient(
    urlBase: 'https://api.prueba',
    cliente: MockClient((peticion) async {
      if (!enLinea) throw http.ClientException('Sin internet');
      return switch (peticion.url.path) {
        '/auth/login' => json({
          'access_token': 'tok',
          'usuario': {
            'id': 1,
            'nombre': 'Ana',
            'correo': 'ana@correo.com',
            'rol': 'usuario',
          },
        }),
        '/categorias' => json([
          {'id': 1, 'nombre': 'Documento'},
        ]),
        final ruta when ruta.startsWith('/entregas/') => json(
          detalleJson(id: int.parse(ruta.split('/').last)),
        ),
        _ => json(entregas),
      };
    }),
  );

  EntregasProvider provider([AlmacenamientoLocal? almacen]) => EntregasProvider(
    EntregasRepository(api),
    CategoriasRepository(api),
    almacen: almacen,
  );
}

void main() {
  test('sin conexión se ve la última lista guardada', () async {
    final almacen = await abrirTemporal();
    final servidor = _Servidor();
    await servidor.provider(almacen).cargar(); // con conexión: se guarda
    await pumpEventQueue();

    servidor.enLinea = false; // modo avión
    final p = servidor.provider(almacen); // como si se volviera a abrir
    await p.cargar();

    expect(p.sinConexion, isTrue);
    expect(p.entregas!.map((e) => e.id), [1, 2]);
    expect(p.categorias.single.nombre, 'Documento');
    expect(p.conteos['pendiente'], 2);
  });

  test('mientras el servidor responde ya se ve lo guardado', () async {
    final almacen = await abrirTemporal();
    await almacen.guardarLista([ResumenEntrega.fromJson(resumenJson(id: 7))]);
    final p = _Servidor().provider(almacen);

    final carga = p.cargar();
    expect(p.entregas!.single.id, 7); // antes de que llegue la respuesta
    expect(p.cargando, isTrue);
    await carga;

    expect(p.entregas!.map((e) => e.id), [1, 2]); // ya la del servidor
  });

  test('sin conexión y sin nada guardado, se muestra el error', () async {
    final almacen = await abrirTemporal();
    final servidor = _Servidor()..enLinea = false;
    final p = servidor.provider(almacen);

    await p.cargar();

    expect(p.entregas, isNull);
    expect(p.sinConexion, isTrue);
    expect(p.error, contains('conectar'));
  });

  test(
    'al volver la conexión, reintentar actualiza y quita el aviso',
    () async {
      final almacen = await abrirTemporal();
      final servidor = _Servidor();
      final p = servidor.provider(almacen);
      await p.cargar();
      await pumpEventQueue();

      servidor.enLinea = false;
      await p.cargar();
      expect(p.sinConexion, isTrue);

      servidor
        ..enLinea = true
        ..entregas = [
          resumenJson(id: 1),
          resumenJson(id: 2),
          resumenJson(id: 3),
        ];
      await p.reintentar();

      expect(p.sinConexion, isFalse);
      expect(p.entregas!.map((e) => e.id), [1, 2, 3]);
    },
  );

  test('sin conexión se abre el detalle guardado', () async {
    final almacen = await abrirTemporal();
    final servidor = _Servidor();
    await servidor.provider(almacen).abrir(12);
    await pumpEventQueue();

    servidor.enLinea = false;
    final p = servidor.provider(almacen);
    await p.abrir(12);

    expect(p.sinConexion, isTrue);
    expect(p.seleccionada?.id, 12);
    expect(p.seleccionada?.historial, isNotEmpty);
  });

  test('una acción sin conexión regresa el mensaje y no cambia nada', () async {
    final almacen = await abrirTemporal();
    final servidor = _Servidor();
    final p = servidor.provider(almacen);
    await p.cargar();

    servidor.enLinea = false;
    final error = await p.cancelar(1);

    expect(error, contains('conectar'));
    expect(p.sinConexion, isTrue);
    expect(p.entregas!.map((e) => e.id), [1, 2]);
  });

  group('banner', () {
    Future<(_Servidor, EntregasProvider)> montar(
      WidgetTester tester, {
      required bool conSesion,
    }) async {
      final servidor = _Servidor();
      final sesion = SesionProvider(AuthRepository(servidor.api));
      if (conSesion) await sesion.iniciarSesion('ana@correo.com', '12345678');
      final entregas = servidor.provider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: sesion),
            ChangeNotifierProvider.value(value: entregas),
          ],
          child: MaterialApp(
            theme: AppTheme.claro,
            home: const Scaffold(body: Text('pantalla')),
            builder: (context, child) => ConBannerSinConexion(child: child!),
          ),
        ),
      );
      return (servidor, entregas);
    }

    final aviso = find.textContaining('Sin conexión');

    testWidgets('aparece sin conexión y se quita al reintentar', (
      tester,
    ) async {
      final (servidor, entregas) = await montar(tester, conSesion: true);
      expect(aviso, findsNothing);

      servidor.enLinea = false;
      await entregas.cargar();
      await tester.pumpAndSettle();
      expect(find.byType(BannerSinConexion), findsOneWidget);
      expect(aviso, findsOneWidget);
      expect(find.text('pantalla'), findsOneWidget); // la pantalla sigue

      servidor.enLinea = true;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(aviso, findsNothing);
      expect(entregas.sinConexion, isFalse);
    });

    testWidgets('en la pantalla de acceso no aparece', (tester) async {
      final (servidor, entregas) = await montar(tester, conSesion: false);
      servidor.enLinea = false;
      await entregas.cargar();
      await tester.pumpAndSettle();
      expect(aviso, findsNothing);
    });
  });
}
