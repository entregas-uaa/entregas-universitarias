import 'package:flutter/material.dart';

import 'validadores.dart';

/// El tema hace los FilledButton de ancho completo; en un cuadro se ven mejor compactos.
const _botonCompacto = Size(0, 40);

/// Cuadro de «¿Seguro?». Regresa `true` si la persona confirma.
Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String mensaje,
  String textoConfirmar = 'Confirmar',
  bool peligroso = false,
}) async {
  final esquema = Theme.of(context).colorScheme;
  final r = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No, volver')),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: _botonCompacto,
            backgroundColor: peligroso ? esquema.error : null,
            foregroundColor: peligroso ? esquema.onError : null,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(textoConfirmar),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Cuadro para entregar: pide el nombre de quien recibió y no deja confirmar
/// vacío (es la regla del sistema). Regresa el nombre o `null` si se cancela.
Future<String?> pedirReceptor(BuildContext context) {
  return showDialog<String>(context: context, builder: (_) => const _DialogoReceptor());
}

class _DialogoReceptor extends StatefulWidget {
  const _DialogoReceptor();

  @override
  State<_DialogoReceptor> createState() => _DialogoReceptorState();
}

class _DialogoReceptorState extends State<_DialogoReceptor> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (_formulario.currentState?.validate() ?? false) Navigator.pop(context, _nombre.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.assignment_turned_in_rounded),
      title: const Text('Confirmar entrega'),
      content: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Escribe el nombre de la persona que recibió el paquete.'),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nombre,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre de quien recibió',
                prefixIcon: Icon(Icons.person_rounded),
              ),
              validator: (v) => Validadores.obligatorio(v, campo: 'El nombre de quien recibió'),
              onFieldSubmitted: (_) => _confirmar(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: _botonCompacto),
          onPressed: _confirmar,
          child: const Text('Marcar como entregada'),
        ),
      ],
    );
  }
}

/// Muestra un mensaje corto abajo. Si [error] es `true`, usa el color de error.
void avisar(BuildContext context, String mensaje, {bool error = false}) {
  final esquema = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensaje, style: error ? TextStyle(color: esquema.onError) : null),
        backgroundColor: error ? esquema.error : null,
      ),
    );
}
