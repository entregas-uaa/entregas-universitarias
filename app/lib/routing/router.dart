import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../state/sesion_provider.dart';
import '../ui/pantallas/acceso/pantalla_acceso.dart';
import 'pantallas_conectadas.dart';
import 'pantallas_relleno.dart';
import 'rutas.dart';

/// Decide a dónde manda la app según la sesión y el rol.
///
/// - Sin sesión, cualquier ruta privada lleva al inicio de sesión.
/// - Con sesión, el acceso y el registro llevan al inicio.
/// - Administración solo se abre para operadores; los demás van al inicio.
///
/// Es solo para la interfaz: el permiso real lo valida el servidor.
String? redirigir(SesionProvider sesion, String ruta) {
  final publica = Rutas.publicas.contains(ruta);
  if (!sesion.haySesion) return publica ? null : Rutas.acceso;
  if (publica) return Rutas.inicio;
  if (ruta == Rutas.administracion && !sesion.esOperador) return Rutas.inicio;
  return null;
}

/// El mapa de rutas de la app. Se vuelve a evaluar cada vez que cambia la
/// sesión (por ejemplo, al iniciar o cerrar sesión, o con un 401).
GoRouter crearRouter(SesionProvider sesion) => GoRouter(
  initialLocation: Rutas.inicio,
  refreshListenable: sesion,
  redirect: (context, estado) => redirigir(sesion, estado.matchedLocation),
  routes: [
    GoRoute(
      path: Rutas.acceso,
      name: NombresRuta.acceso,
      builder: (context, estado) => const AccesoConectado(),
    ),
    GoRoute(
      path: Rutas.registro,
      name: NombresRuta.registro,
      builder: (context, estado) =>
          const AccesoConectado(modo: ModoAcceso.registro),
    ),
    GoRoute(
      path: Rutas.inicio,
      name: NombresRuta.inicio,
      builder: (context, estado) => const PrincipalConectada(),
    ),
    GoRoute(
      path: Rutas.entregas,
      name: NombresRuta.listado,
      builder: (context, estado) {
        final filtros = estado.uri.queryParameters;
        return ListadoConectado(
          // La llave hace que el listado se vuelva a armar si cambia el filtro.
          key: ValueKey(estado.uri.toString()),
          estado: filtros['estado'],
          soloMias: filtros['mias'] == 'true',
        );
      },
      routes: [
        // "nueva" va antes que ":id" para que no se lea como un número.
        GoRoute(
          path: 'nueva',
          name: NombresRuta.nueva,
          builder: (context, estado) =>
              const PantallaRelleno(titulo: 'Nueva entrega'),
        ),
        GoRoute(
          path: ':id',
          name: NombresRuta.detalle,
          builder: (context, estado) =>
              DetalleConectado(id: int.parse(estado.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'editar',
              name: NombresRuta.editar,
              builder: (context, estado) =>
                  const PantallaRelleno(titulo: 'Editar entrega'),
            ),
            GoRoute(
              path: 'traslado',
              name: NombresRuta.traslado,
              builder: (context, estado) =>
                  const PantallaRelleno(titulo: 'Modo traslado'),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: Rutas.administracion,
      name: NombresRuta.administracion,
      builder: (context, estado) =>
          const PantallaRelleno(titulo: 'Administración'),
    ),
    GoRoute(
      path: Rutas.perfil,
      name: NombresRuta.perfil,
      builder: (context, estado) => const PerfilRelleno(),
    ),
  ],
  errorBuilder: (context, estado) =>
      const PantallaRelleno(titulo: 'Esta pantalla no existe'),
);
