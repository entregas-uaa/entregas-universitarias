import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/data.dart';
import 'state/entregas_provider.dart';
import 'state/sesion_provider.dart';
import 'ui/pantallas/acceso/pantalla_acceso.dart';
import 'ui/pantallas/principal/pantalla_principal.dart';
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
      child: MaterialApp(
        title: 'Entregas universitarias',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.claro,
        darkTheme: AppTheme.oscuro,
        // Temporal: en S3 esto se reemplaza por las rutas de go_router.
        home: const _InicioTemporal(),
      ),
    );
  }
}

/// Sin sesión muestra el acceso; con sesión, la pantalla principal.
class _InicioTemporal extends StatelessWidget {
  const _InicioTemporal();

  @override
  Widget build(BuildContext context) {
    final sesion = context.watch<SesionProvider>();
    if (!sesion.haySesion) {
      return PantallaAcceso(
        onIniciarSesion: sesion.iniciarSesion,
        onRegistrar: sesion.registrar,
      );
    }
    return const _PrincipalTemporal();
  }
}

class _PrincipalTemporal extends StatefulWidget {
  const _PrincipalTemporal();

  @override
  State<_PrincipalTemporal> createState() => _PrincipalTemporalState();
}

class _PrincipalTemporalState extends State<_PrincipalTemporal> {
  @override
  void initState() {
    super.initState();
    // Se pide la lista después del primer dibujo, para no avisar cambios
    // mientras se construye la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<EntregasProvider>().cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final usuario = context.watch<SesionProvider>().usuario!;
    final entregas = context.watch<EntregasProvider>();
    return PantallaPrincipal(
      nombre: usuario.nombre,
      rol: usuario.rol,
      conteos: entregas.conteos,
    );
  }
}
