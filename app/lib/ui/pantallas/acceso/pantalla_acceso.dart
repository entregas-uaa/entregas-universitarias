import 'package:flutter/material.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/widgets.dart';

/// Lo que hace el botón de «Iniciar sesión». Devuelve `null` si todo salió
/// bien, o el mensaje de error del servidor para mostrarlo en pantalla.
typedef AccionIniciarSesion = Future<String?> Function(String correo, String contrasena);

/// Lo que hace el botón de «Crear cuenta». Igual que [AccionIniciarSesion].
typedef AccionRegistrar = Future<String?> Function(String nombre, String correo, String contrasena);

enum ModoAcceso { iniciarSesion, registro }

/// Pantalla de inicio de sesión y registro.
///
/// No habla con el backend: valida los campos y llama a [onIniciarSesion] u
/// [onRegistrar], que conecta Santiago desde `state/`. Mientras esperan, el
/// botón muestra «cargando»; si regresan un mensaje, se muestra arriba del botón.
class PantallaAcceso extends StatefulWidget {
  const PantallaAcceso({
    super.key,
    required this.onIniciarSesion,
    required this.onRegistrar,
    this.modoInicial = ModoAcceso.iniciarSesion,
  });

  final AccionIniciarSesion onIniciarSesion;
  final AccionRegistrar onRegistrar;
  final ModoAcceso modoInicial;

  @override
  State<PantallaAcceso> createState() => _PantallaAccesoState();
}

class _PantallaAccesoState extends State<PantallaAcceso> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmar = TextEditingController();

  late ModoAcceso _modo = widget.modoInicial;
  bool _cargando = false;
  String? _errorServidor;

  bool get _esRegistro => _modo == ModoAcceso.registro;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    _confirmar.dispose();
    super.dispose();
  }

  void _cambiarModo(ModoAcceso modo) {
    if (_cargando || modo == _modo) return;
    setState(() {
      _modo = modo;
      _errorServidor = null;
    });
  }

  Future<void> _enviar() async {
    if (_cargando) return;
    if (!(_formulario.currentState?.validate() ?? false)) return;

    setState(() {
      _cargando = true;
      _errorServidor = null;
    });

    final correo = _correo.text.trim();
    final error = _esRegistro
        ? await widget.onRegistrar(_nombre.text.trim(), correo, _contrasena.text)
        : await widget.onIniciarSesion(correo, _contrasena.text);

    if (!mounted) return;
    setState(() {
      _cargando = false;
      _errorServidor = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Encabezado(esRegistro: _esRegistro),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Form(
                        key: _formulario,
                        child: AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SegmentedButton<ModoAcceso>(
                                segments: const [
                                  ButtonSegment(
                                    value: ModoAcceso.iniciarSesion,
                                    label: Text('Iniciar sesión'),
                                    icon: Icon(Icons.login_rounded),
                                  ),
                                  ButtonSegment(
                                    value: ModoAcceso.registro,
                                    label: Text('Crear cuenta'),
                                    icon: Icon(Icons.person_add_rounded),
                                  ),
                                ],
                                selected: {_modo},
                                showSelectedIcon: false,
                                onSelectionChanged: _cargando ? null : (s) => _cambiarModo(s.first),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              _Aparece(
                                visible: _esRegistro,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                  child: CampoTexto(
                                    etiqueta: 'Nombre',
                                    icono: Icons.person_rounded,
                                    controller: _nombre,
                                    habilitado: !_cargando,
                                    accion: TextInputAction.next,
                                    autofill: const [AutofillHints.name],
                                    validator: (v) => Validadores.obligatorio(v, campo: 'El nombre'),
                                  ),
                                ),
                              ),
                              CampoTexto(
                                etiqueta: 'Correo',
                                icono: Icons.mail_rounded,
                                controller: _correo,
                                habilitado: !_cargando,
                                tipoTeclado: TextInputType.emailAddress,
                                accion: TextInputAction.next,
                                autofill: const [AutofillHints.email],
                                validator: Validadores.correo,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              CampoTexto(
                                etiqueta: 'Contraseña',
                                icono: Icons.lock_rounded,
                                controller: _contrasena,
                                habilitado: !_cargando,
                                esContrasena: true,
                                ayuda: _esRegistro ? 'Al menos 8 caracteres' : null,
                                accion: _esRegistro ? TextInputAction.next : TextInputAction.done,
                                autofill: [_esRegistro ? AutofillHints.newPassword : AutofillHints.password],
                                validator: Validadores.contrasena,
                                onSubmitted: _esRegistro ? null : (_) => _enviar(),
                              ),
                              _Aparece(
                                visible: _esRegistro,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: AppSpacing.md),
                                  child: CampoTexto(
                                    etiqueta: 'Confirmar contraseña',
                                    icono: Icons.lock_rounded,
                                    controller: _confirmar,
                                    habilitado: !_cargando,
                                    esContrasena: true,
                                    accion: TextInputAction.done,
                                    validator: Validadores.igualA(() => _contrasena.text),
                                    onSubmitted: (_) => _enviar(),
                                  ),
                                ),
                              ),
                              _Aparece(
                                visible: _errorServidor != null,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: AppSpacing.md),
                                  child: _MensajeError(mensaje: _errorServidor ?? ''),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              BotonPrimario(
                                texto: _esRegistro ? 'Crear cuenta' : 'Iniciar sesión',
                                icono: Icons.arrow_forward_rounded,
                                cargando: _cargando,
                                onPressed: _enviar,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: _cargando
                        ? null
                        : () => _cambiarModo(_esRegistro ? ModoAcceso.iniciarSesion : ModoAcceso.registro),
                    child: Text(
                      _esRegistro ? '¿Ya tienes cuenta? Inicia sesión' : '¿No tienes cuenta? Crea una',
                      style: TextStyle(color: tema.colorScheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.esRegistro});

  final bool esRegistro;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: tema.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.grande),
          ),
          child: Icon(Icons.local_shipping_rounded, size: 34, color: tema.colorScheme.primary),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Entregas universitarias',
          textAlign: TextAlign.center,
          style: tema.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.xs),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            esRegistro
                ? 'Crea tu cuenta para pedir traslados en el campus'
                : 'Inicia sesión para ver y pedir tus entregas',
            key: ValueKey(esRegistro),
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Muestra u oculta [child] con una animación de tamaño y opacidad.
class _Aparece extends StatelessWidget {
  const _Aparece({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: visible ? 1 : 0,
        child: visible ? child : const SizedBox(width: double.infinity),
      ),
    );
  }
}

/// Recuadro con el error que regresó el servidor (por ejemplo, un 401).
class _MensajeError extends StatelessWidget {
  const _MensajeError({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadius.medio),
          border: Border.all(color: error.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, color: error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                mensaje,
                style: TextStyle(color: error, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
