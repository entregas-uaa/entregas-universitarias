import 'package:flutter/material.dart';

/// Campo de texto con etiqueta, icono y validación. El mensaje de error
/// aparece debajo del campo. Para contraseñas, [esContrasena] agrega el botón
/// de mostrar u ocultar.
class CampoTexto extends StatefulWidget {
  const CampoTexto({
    super.key,
    required this.etiqueta,
    this.controller,
    this.validator,
    this.icono,
    this.ayuda,
    this.tipoTeclado,
    this.esContrasena = false,
    this.lineas = 1,
    this.accion,
    this.onChanged,
    this.onSubmitted,
    this.habilitado = true,
    this.autofill,
  });

  final String etiqueta;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final IconData? icono;
  final String? ayuda;
  final TextInputType? tipoTeclado;
  final bool esContrasena;
  final int lineas;
  final TextInputAction? accion;
  final ValueChanged<String>? onChanged;

  /// Se llama al presionar Enter (útil en web y escritorio).
  final ValueChanged<String>? onSubmitted;

  /// En `false` el campo se ve deshabilitado (por ejemplo, mientras carga).
  final bool habilitado;

  /// Pistas para que el navegador o el teléfono ofrezcan autocompletar.
  final Iterable<String>? autofill;

  @override
  State<CampoTexto> createState() => _CampoTextoState();
}

class _CampoTextoState extends State<CampoTexto> {
  bool _oculto = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      keyboardType: widget.tipoTeclado,
      textInputAction: widget.accion,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
      enabled: widget.habilitado,
      autofillHints: widget.autofill,
      obscureText: widget.esContrasena && _oculto,
      maxLines: widget.esContrasena ? 1 : widget.lineas,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: widget.etiqueta,
        helperText: widget.ayuda,
        prefixIcon: widget.icono == null ? null : Icon(widget.icono),
        suffixIcon: widget.esContrasena
            ? IconButton(
                tooltip: _oculto ? 'Mostrar contraseña' : 'Ocultar contraseña',
                icon: Icon(_oculto ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                onPressed: () => setState(() => _oculto = !_oculto),
              )
            : null,
      ),
    );
  }
}
