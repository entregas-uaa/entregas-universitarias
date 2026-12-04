import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'data/data.dart';
import 'routing/pantallas_conectadas.dart';
import 'routing/router.dart';
import 'services/almacenamiento_local.dart';
import 'state/entregas_provider.dart';
import 'state/preferencias_provider.dart';
import 'state/sesion_provider.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Se abren las cajas antes de dibujar para saber si ya hay sesión guardada.
  final almacen = await AlmacenamientoLocal.abrir();
  // Un solo ApiClient para toda la app: ahí vive el token de la sesión.
  runApp(EntregasApp(api: ApiClient(), almacen: almacen));
}

class EntregasApp extends StatelessWidget {
  const EntregasApp({super.key, required this.api, this.almacen});

  final ApiClient api;

  /// null en las pruebas de widgets: así no se toca el disco.
  final AlmacenamientoLocal? almacen;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => PreferenciasProvider(almacen: almacen),
        ),
        ChangeNotifierProvider(
          // Si había una sesión guardada, entra directo y luego revisa en
          // segundo plano que el token siga sirviendo.
          create: (_) =>
              SesionProvider(AuthRepository(api), almacen: almacen)
                ..verificarSesion(),
        ),
        // EntregasProvider depende de la sesión: si cambia el usuario se limpia,
        // y si la API responde 401 cierra la sesión.
        ChangeNotifierProxyProvider<SesionProvider, EntregasProvider>(
          create: (context) => EntregasProvider(
            EntregasRepository(api),
            CategoriasRepository(api),
            alExpirarSesion: context.read<SesionProvider>().cerrarSesion,
            almacen: almacen,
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
    final oscuro = context.watch<PreferenciasProvider>().oscuro;
    return MaterialApp.router(
      title: 'Entregas universitarias',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro,
      darkTheme: AppTheme.oscuro,
      themeMode: switch (oscuro) {
        true => ThemeMode.dark,
        false => ThemeMode.light,
        null => ThemeMode.system,
      },
      routerConfig: _router,
      // El aviso de «sin conexión» va arriba de todas las pantallas.
      builder: (context, child) =>
          ConBannerSinConexion(child: child ?? const SizedBox.shrink()),
    );
  }
}
