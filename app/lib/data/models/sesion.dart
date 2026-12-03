import 'usuario.dart';

/// Lo que responde el inicio de sesión.
class Sesion {
  const Sesion({required this.accessToken, required this.usuario});

  final String accessToken;
  final Usuario usuario;

  factory Sesion.fromJson(Map<String, dynamic> json) => Sesion(
    accessToken: json['access_token'] as String,
    usuario: Usuario.fromJson(json['usuario'] as Map<String, dynamic>),
  );

  Map<String, Object?> toJson() => {
    'access_token': accessToken,
    'usuario': usuario.toJson(),
  };
}
