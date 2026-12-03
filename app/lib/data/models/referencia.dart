/// Una persona o cosa citada dentro de otro objeto: solo su número y su nombre.
class Referencia {
  const Referencia({required this.id, required this.nombre});

  final int id;
  final String nombre;

  factory Referencia.fromJson(Map<String, dynamic> json) =>
      Referencia(id: json['id'] as int, nombre: json['nombre'] as String);

  Map<String, Object?> toJson() => {'id': id, 'nombre': nombre};
}
