/// Una foto de evidencia. Los bytes de la imagen no vienen aquí: se piden
/// aparte con `EntregasRepository.descargarEvidencia`.
class Evidencia {
  const Evidencia({
    required this.id,
    required this.tipoMime,
    required this.creadaEn,
  });

  final int id;

  /// `image/jpeg` o `image/png`.
  final String tipoMime;
  final DateTime creadaEn;

  factory Evidencia.fromJson(Map<String, dynamic> json) => Evidencia(
    id: json['id'] as int,
    tipoMime: json['tipo_mime'] as String,
    creadaEn: DateTime.parse(json['creada_en'] as String),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'tipo_mime': tipoMime,
    'creada_en': creadaEn.toUtc().toIso8601String(),
  };
}
