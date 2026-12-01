// DEV: pantalla temporal para ver todos los widgets. Se borra al final del proyecto.
import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/estado_visual.dart';
import '../widgets/widgets.dart';

class GaleriaWidgets extends StatefulWidget {
  const GaleriaWidgets({super.key});

  @override
  State<GaleriaWidgets> createState() => _GaleriaWidgetsState();
}

class _GaleriaWidgetsState extends State<GaleriaWidgets> {
  final _formulario = GlobalKey<FormState>();
  final _contrasena = TextEditingController();
  bool _oscuro = false;
  bool _cargando = false;
  bool _sinConexion = false;

  @override
  void dispose() {
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _simularEnvio() async {
    if (!(_formulario.currentState?.validate() ?? false)) return;
    setState(() => _cargando = true);
    await Future<void>.delayed(const Duration(seconds: 2)); // DEV
    if (mounted) setState(() => _cargando = false);
  }

  @override
  Widget build(BuildContext context) {
    // La galería cambia de tema por su cuenta; en la app real lo hace main.dart.
    return AnimatedTheme(
      data: _oscuro ? AppTheme.oscuro : AppTheme.claro,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Galería de widgets')),
          body: Column(
            children: [
              BannerSinConexion(
                visible: _sinConexion,
                onReintentar: () => setState(() => _sinConexion = false),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: AppSpacing.anchoMaximo),
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        InterruptorTema(oscuro: _oscuro, onChanged: (v) => setState(() => _oscuro = v)),
                        SwitchListTile(
                          title: const Text('Simular sin conexión'),
                          secondary: const Icon(Icons.wifi_off_rounded),
                          value: _sinConexion,
                          onChanged: (v) => setState(() => _sinConexion = v),
                        ),
                        const _Titulo('Chips de estado'),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [for (final e in EstadoVisual.values) ChipEstado(estado: e)],
                        ),
                        const _Titulo('Tarjetas de entrega'),
                        // DEV: datos falsos
                        TarjetaEntrega(
                          descripcion: 'Tesis impresa para entregar a posgrado',
                          origen: 'Biblioteca, planta baja',
                          destino: 'Edificio 3, oficina de posgrado',
                          estado: 'en_traslado',
                          categoria: 'Documento',
                          fecha: '20 nov 2026, 15:32',
                          onTap: () {},
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TarjetaEntrega(
                          descripcion: 'Microscopio para el laboratorio de biología',
                          origen: 'Almacén central',
                          destino: 'Edificio 5, laboratorio 2',
                          estado: 'pendiente',
                          categoria: 'Material',
                          esFragil: true,
                          onTap: () {},
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const TarjetaEntrega(
                          descripcion: 'Paquete de papelería',
                          origen: 'Rectoría',
                          destino: 'Edificio 1, sala de maestros',
                          estado: 'pendiente',
                          cancelada: true,
                          categoria: 'Paquete',
                        ),
                        const _Titulo('Formulario: campos y botón primario'),
                        Form(
                          key: _formulario,
                          child: Column(
                            children: [
                              const CampoTexto(
                                etiqueta: 'Nombre',
                                icono: Icons.person_rounded,
                                validator: Validadores.obligatorio,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              const CampoTexto(
                                etiqueta: 'Correo',
                                icono: Icons.mail_rounded,
                                tipoTeclado: TextInputType.emailAddress,
                                validator: Validadores.correo,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              CampoTexto(
                                etiqueta: 'Contraseña',
                                icono: Icons.lock_rounded,
                                controller: _contrasena,
                                esContrasena: true,
                                ayuda: 'Al menos 8 caracteres',
                                validator: Validadores.contrasena,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              CampoTexto(
                                etiqueta: 'Confirmar contraseña',
                                icono: Icons.lock_rounded,
                                esContrasena: true,
                                validator: Validadores.igualA(() => _contrasena.text),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              BotonPrimario(
                                texto: 'Crear cuenta',
                                icono: Icons.arrow_forward_rounded,
                                cargando: _cargando,
                                onPressed: _simularEnvio,
                              ),
                            ],
                          ),
                        ),
                        const _Titulo('Estado vacío'),
                        _Caja(
                          child: EstadoVacio(
                            titulo: 'Aún no tienes entregas',
                            mensaje: 'Cuando pidas un traslado aparecerá aquí.',
                            accion: FilledButton.icon(
                              onPressed: () {},
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Crear entrega'),
                            ),
                          ),
                        ),
                        const _Titulo('Estado de error'),
                        _Caja(
                          child: EstadoError(
                            mensaje: 'No pudimos conectar con el servidor.',
                            onReintentar: () {},
                          ),
                        ),
                        const _Titulo('Indicador de carga'),
                        const _Caja(child: IndicadorCarga()),
                        const SizedBox(height: AppSpacing.xl),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

class _Caja extends StatelessWidget {
  const _Caja({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(child: SizedBox(height: 260, child: child));
  }
}
