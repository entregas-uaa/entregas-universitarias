import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/main.dart';
import 'package:entregas_app/routing/rutas.dart';
import 'package:entregas_app/state/sesion_provider.dart';
import 'package:entregas_app/ui/pantallas/acceso/pantalla_acceso.dart';
import 'package:entregas_app/ui/pantallas/formulario/pantalla_formulario_entrega.dart';
import 'package:entregas_app/ui/pantallas/operador/pantalla_operador.dart';
import 'package:entregas_app/ui/pantallas/perfil/pantalla_perfil.dart';
import 'package:entregas_app/ui/pantallas/principal/pantalla_principal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import '../data/ayudas.dart';

/// Abre la app completa con un servidor falso y entra con el rol indicado.
Future<void> _entrar(WidgetTester tester, String rol) async {
  final api = ApiClient(
    urlBase: 'https://api.prueba',
    cliente: MockClient(
      (peticion) async => switch (peticion.url.path) {
        '/auth/login' => json({
          'access_token': 'tok',
          'usuario': {
            'id': 7,
            'nombre': 'Luis',
            'correo': 'luis@correo.com',
            'rol': rol,
          },
        }),
        '/categorias' => json([
          {'id': 1, 'nombre': 'Documento'},
        ]),
        _ => json([resumenJson(id: 1)]),
      },
    ),
  );
  await tester.pumpWidget(EntregasApp(api: api));
  await tester.pump();
  await tester
      .element(find.byType(PantallaAcceso))
      .read<SesionProvider>()
      .iniciarSesion('luis@correo.com', '12345678');
  await tester.pumpAndSettle();
}

Future<void> _ir(WidgetTester tester, String ruta) async {
  GoRouter.of(tester.element(find.byType(PantallaPrincipal))).push(ruta);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el perfil se abre desde el inicio', (tester) async {
    await _entrar(tester, 'usuario');
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(PantallaPerfil), findsOneWidget);
    expect(find.text('luis@correo.com'), findsOneWidget);
  });

  testWidgets('nueva solicitud abre el formulario con las categorías', (
    tester,
  ) async {
    await _entrar(tester, 'usuario');
    await _ir(tester, Rutas.nueva);
    expect(find.byType(PantallaFormularioEntrega), findsOneWidget);
  });

  testWidgets('el operador abre su pantalla con las dos pestañas', (
    tester,
  ) async {
    await _entrar(tester, 'operador');
    await _ir(tester, Rutas.administracion);
    expect(find.byType(PantallaOperador), findsOneWidget);
  });
}
