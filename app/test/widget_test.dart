import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/main.dart';
import 'package:entregas_app/ui/pantallas/acceso/pantalla_acceso.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'data/ayudas.dart';

void main() {
  testWidgets('sin sesión la app abre en la pantalla de acceso', (
    tester,
  ) async {
    final api = ApiClient(
      urlBase: 'https://api.prueba',
      cliente: MockClient((_) async => json({})),
    );

    await tester.pumpWidget(EntregasApp(api: api));
    await tester.pump();

    expect(find.byType(PantallaAcceso), findsOneWidget);
  });
}
