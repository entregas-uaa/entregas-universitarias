class Categoria {
  const Categoria({required this.id, required this.nombre});

  final int id;
  final String nombre;

  factory Categoria.fromJson(Map<String, dynamic> json) =>
      Categoria(id: json['id'] as int, nombre: json['nombre'] as String);

  Map<String, Object?> toJson() => {'id': id, 'nombre': nombre};
}
