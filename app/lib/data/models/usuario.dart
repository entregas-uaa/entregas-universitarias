class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
  });

  final int id;
  final String nombre;
  final String correo;

  /// `usuario` u `operador`.
  final String rol;

  bool get esOperador => rol == 'operador';

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'] as int,
    nombre: json['nombre'] as String,
    correo: json['correo'] as String,
    rol: json['rol'] as String,
  );

  /// El mismo formato que lee [Usuario.fromJson]. Sirve para guardarlo en el teléfono.
  Map<String, Object?> toJson() => {
    'id': id,
    'nombre': nombre,
    'correo': correo,
    'rol': rol,
  };
}
