import 'evento_historial.dart';
import 'evidencia.dart';
import 'referencia.dart';

/// Los cuatro estados de una entrega, tal como los manda la API. Las pantallas
/// (`EstadoVisual.desdeApi`) reciben estos mismos textos.
abstract final class EstadoEntrega {
  static const pendiente = 'pendiente';
  static const aceptada = 'aceptada';
  static const enTraslado = 'en_traslado';
  static const entregada = 'entregada';
}

/// Lo que aparece en el listado de entregas.
class ResumenEntrega {
  const ResumenEntrega({
    required this.id,
    required this.descripcion,
    required this.estado,
    required this.esFragil,
    required this.cancelada,
    required this.categoria,
    required this.origenDescripcion,
    required this.destinoDescripcion,
    required this.solicitante,
    required this.operador,
    required this.creadaEn,
    required this.actualizadaEn,
  });

  final int id;
  final String descripcion;

  /// Uno de los valores de [EstadoEntrega].
  final String estado;
  final bool esFragil;

  /// Una entrega cancelada sigue en estado `pendiente`: esta bandera la distingue.
  final bool cancelada;
  final Referencia categoria;
  final String origenDescripcion;
  final String destinoDescripcion;
  final Referencia solicitante;

  /// Null mientras nadie la ha aceptado.
  final Referencia? operador;

  /// Las fechas llegan en UTC. Para mostrarlas, usa `.toLocal()`.
  final DateTime creadaEn;
  final DateTime actualizadaEn;

  factory ResumenEntrega.fromJson(Map<String, dynamic> json) => ResumenEntrega(
    id: json['id'] as int,
    descripcion: json['descripcion'] as String,
    estado: json['estado'] as String,
    esFragil: json['es_fragil'] as bool,
    cancelada: json['cancelada'] as bool,
    categoria: Referencia.fromJson(json['categoria'] as Map<String, dynamic>),
    origenDescripcion: json['origen_descripcion'] as String,
    destinoDescripcion: json['destino_descripcion'] as String,
    solicitante: Referencia.fromJson(
      json['solicitante'] as Map<String, dynamic>,
    ),
    operador: json['operador'] == null
        ? null
        : Referencia.fromJson(json['operador'] as Map<String, dynamic>),
    creadaEn: DateTime.parse(json['creada_en'] as String),
    actualizadaEn: DateTime.parse(json['actualizada_en'] as String),
  );

  /// El mismo formato que lee [ResumenEntrega.fromJson]. Sirve para guardar
  /// la lista en el teléfono y mostrarla sin conexión.
  Map<String, Object?> toJson() => {
    'id': id,
    'descripcion': descripcion,
    'estado': estado,
    'es_fragil': esFragil,
    'cancelada': cancelada,
    'categoria': categoria.toJson(),
    'origen_descripcion': origenDescripcion,
    'destino_descripcion': destinoDescripcion,
    'solicitante': solicitante.toJson(),
    'operador': operador?.toJson(),
    'creada_en': creadaEn.toUtc().toIso8601String(),
    'actualizada_en': actualizadaEn.toUtc().toIso8601String(),
  };
}

/// La entrega completa: lo del resumen más coordenadas, receptor, fotos e historial.
class DetalleEntrega extends ResumenEntrega {
  const DetalleEntrega({
    required super.id,
    required super.descripcion,
    required super.estado,
    required super.esFragil,
    required super.cancelada,
    required super.categoria,
    required super.origenDescripcion,
    required super.destinoDescripcion,
    required super.solicitante,
    required super.operador,
    required super.creadaEn,
    required super.actualizadaEn,
    required this.origenLat,
    required this.origenLng,
    required this.receptorNombre,
    required this.evidencias,
    required this.historial,
  });

  final double? origenLat;
  final double? origenLng;

  /// Solo cuando ya se entregó.
  final String? receptorNombre;
  final List<Evidencia> evidencias;
  final List<EventoHistorial> historial;

  factory DetalleEntrega.fromJson(Map<String, dynamic> json) {
    final r = ResumenEntrega.fromJson(json);
    return DetalleEntrega(
      id: r.id,
      descripcion: r.descripcion,
      estado: r.estado,
      esFragil: r.esFragil,
      cancelada: r.cancelada,
      categoria: r.categoria,
      origenDescripcion: r.origenDescripcion,
      destinoDescripcion: r.destinoDescripcion,
      solicitante: r.solicitante,
      operador: r.operador,
      creadaEn: r.creadaEn,
      actualizadaEn: r.actualizadaEn,
      origenLat: (json['origen_lat'] as num?)?.toDouble(),
      origenLng: (json['origen_lng'] as num?)?.toDouble(),
      receptorNombre: json['receptor_nombre'] as String?,
      evidencias: [
        for (final e in json['evidencias'] as List<dynamic>)
          Evidencia.fromJson(e as Map<String, dynamic>),
      ],
      historial: [
        for (final e in json['historial'] as List<dynamic>)
          EventoHistorial.fromJson(e as Map<String, dynamic>),
      ],
    );
  }

  /// Lo del resumen más coordenadas, receptor, fotos e historial.
  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'origen_lat': origenLat,
    'origen_lng': origenLng,
    'receptor_nombre': receptorNombre,
    'evidencias': [for (final e in evidencias) e.toJson()],
    'historial': [for (final h in historial) h.toJson()],
  };
}

/// Los datos para pedir una entrega nueva.
class NuevaEntrega {
  const NuevaEntrega({
    required this.categoriaId,
    required this.descripcion,
    required this.esFragil,
    required this.origenDescripcion,
    required this.destinoDescripcion,
    this.origenLat,
    this.origenLng,
  });

  final int categoriaId;
  final String descripcion;
  final bool esFragil;
  final String origenDescripcion;
  final String destinoDescripcion;

  /// Las coordenadas van juntas: las dos o ninguna.
  final double? origenLat;
  final double? origenLng;

  Map<String, Object?> toJson() => {
    'categoria_id': categoriaId,
    'descripcion': descripcion,
    'es_fragil': esFragil,
    'origen_descripcion': origenDescripcion,
    'destino_descripcion': destinoDescripcion,
    if (origenLat != null) 'origen_lat': origenLat,
    if (origenLng != null) 'origen_lng': origenLng,
  };
}
