import 'referencia.dart';

/// Un renglón del historial de una entrega: creación, edición, cambio de
/// estado, impacto o cancelación.
class EventoHistorial {
  const EventoHistorial({
    required this.id,
    required this.tipoEvento,
    required this.estadoAnterior,
    required this.estadoNuevo,
    required this.usuario,
    required this.intensidad,
    required this.detalle,
    required this.creadoEn,
  });

  final int id;

  /// `creacion`, `edicion`, `cambio_estado`, `impacto` o `cancelacion`.
  final String tipoEvento;
  final String? estadoAnterior;
  final String? estadoNuevo;
  final Referencia usuario;

  /// Solo en los impactos.
  final double? intensidad;
  final String? detalle;
  final DateTime creadoEn;

  factory EventoHistorial.fromJson(Map<String, dynamic> json) =>
      EventoHistorial(
        id: json['id'] as int,
        tipoEvento: json['tipo_evento'] as String,
        estadoAnterior: json['estado_anterior'] as String?,
        estadoNuevo: json['estado_nuevo'] as String?,
        usuario: Referencia.fromJson(json['usuario'] as Map<String, dynamic>),
        // El servidor puede mandar 12 o 12.0: num cubre los dos.
        intensidad: (json['intensidad'] as num?)?.toDouble(),
        detalle: json['detalle'] as String?,
        creadoEn: DateTime.parse(json['creado_en'] as String),
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'tipo_evento': tipoEvento,
    'estado_anterior': estadoAnterior,
    'estado_nuevo': estadoNuevo,
    'usuario': usuario.toJson(),
    'intensidad': intensidad,
    'detalle': detalle,
    'creado_en': creadoEn.toUtc().toIso8601String(),
  };
}
