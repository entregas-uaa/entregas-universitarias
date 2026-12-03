// DEV: flutter run -d chrome -t lib/ui/dev/demo_perfil.dart
import '../pantallas/perfil/pantalla_perfil.dart';
import '../widgets/widgets.dart';
import 'app_demo.dart';
import 'datos_falsos.dart';

void main() => correrDemo(
  (context, oscuro, cambiarTema) => PantallaPerfil(
    nombre: 'Ana Pérez', // DEV
    correo: 'ana@correo.com',
    rol: 'usuario',
    oscuro: oscuro,
    onCambiarTema: cambiarTema,
    onCambiarContrasena: (_) async {
      await esperaServidor();
      return null;
    },
    onCerrarSesion: () => avisar(context, 'Sesión cerrada (lo conecta el estado)'),
  ),
);
