import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'data/data.dart';
import 'routing/router.dart';
import 'state/entregas_provider.dart';
import 'state/sesion_provider.dart';
import 'ui/theme/app_theme.dart';

void main() {
  // Un solo ApiClient para toda la app: ahí vive el token de la sesión.
  runApp(EntregasApp(api: ApiClient()));
}

class EntregasApp extends StatelessWidget {
  const EntregasApp({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SesionProvider(AuthRepository(api)),
        ),
        // EntregasProvider depende de la sesión: si cambia el usuario se limpia,
        // y si la API responde 401 cierra la sesión.
        ChangeNotifierProxyProvider<SesionProvider, EntregasProvider>(
          create: (context) => EntregasProvider(
            EntregasRepository(api),
            CategoriasRepository(api),
            alExpirarSesion: context.read<SesionProvider>().cerrarSesion,
          ),
          update: (_, sesion, entregas) =>
              entregas!..actualizarUsuario(sesion.usuario),
        ),
      ],
      child: const _AppConRutas(),
    );
  }
}

/// Crea el router una sola vez, ya con la sesión disponible.
class _AppConRutas extends StatefulWidget {
  const _AppConRutas();

  @override
  State<_AppConRutas> createState() => _AppConRutasState();
}

class _AppConRutasState extends State<_AppConRutas> {
  late final GoRouter _router = crearRouter(context.read<SesionProvider>());

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Entregas universitarias',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      darkTheme: AppTheme.oscuro,
      routerConfig: _router,
    );
  }
}
