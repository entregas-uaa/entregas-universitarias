import 'dart:typed_data';

import '../api/api_client.dart';
import '../models/entrega.dart';
import '../models/evento_historial.dart';
import '../models/evidencia.dart';

/// Todo lo que se hace con las entregas.
class EntregasRepository {
  EntregasRepository(this._api);

  final ApiClient _api;

  /// Lista las entregas. Un usuario general recibe solo las suyas; un operador,
  /// todas (o solo las asignadas a él con [soloMias]).
  Future<List<ResumenEntrega>> listar({
    String? estado,
    int? categoriaId,
    String? texto,
    bool soloMias = false,
  }) async {
    final consulta = <String, String>{
      'estado': ?estado,
      if (categoriaId != null) 'categoria_id': '$categoriaId',
      if (texto != null && texto.trim().isNotEmpty) 'q': texto.trim(),
      if (soloMias) 'mias': 'true',
    };
    final json =
        await _api.get('/entregas', consulta: consulta) as List<dynamic>;
    return [
      for (final e in json) ResumenEntrega.fromJson(e as Map<String, dynamic>),
    ];
  }

  Future<DetalleEntrega> obtener(int id) async {
    final json = await _api.get('/entregas/$id');
    return DetalleEntrega.fromJson(json as Map<String, dynamic>);
  }

  Future<DetalleEntrega> crear(NuevaEntrega entrega) async {
    final json = await _api.post('/entregas', cuerpo: entrega.toJson());
    return DetalleEntrega.fromJson(json as Map<String, dynamic>);
  }

  /// Cambia solo lo que se indique. Con [quitarCoordenadas] borra las dos
  /// coordenadas. Solo el dueño puede editar, y solo mientras está pendiente.
  Future<DetalleEntrega> editar(
    int id, {
    int? categoriaId,
    String? descripcion,
    bool? esFragil,
    String? origenDescripcion,
    String? destinoDescripcion,
    double? origenLat,
    double? origenLng,
    bool quitarCoordenadas = false,
  }) async {
    final cambios = <String, Object?>{
      'categoria_id': ?categoriaId,
      'descripcion': ?descripcion,
      'es_fragil': ?esFragil,
      'origen_descripcion': ?origenDescripcion,
      'destino_descripcion': ?destinoDescripcion,
      if (quitarCoordenadas) ...{
        'origen_lat': null,
        'origen_lng': null,
      } else ...{
        'origen_lat': ?origenLat,
        'origen_lng': ?origenLng,
      },
    };
    final json = await _api.patch('/entregas/$id', cuerpo: cambios);
    return DetalleEntrega.fromJson(json as Map<String, dynamic>);
  }

  /// No borra la entrega: la marca como cancelada.
  Future<DetalleEntrega> cancelar(int id) => _transicion(id, 'cancelar');

  // --- Lo que hace el operador: pendiente → aceptada → en_traslado → entregada ---

  /// El operador toma la entrega. Queda como su operador asignado.
  Future<DetalleEntrega> aceptar(int id) => _transicion(id, 'aceptar');

  /// El operador recogió el material. La [nota] es opcional.
  Future<DetalleEntrega> registrarRecoleccion(int id, {String? nota}) {
    final texto = nota?.trim();
    return _transicion(
      id,
      'recoleccion',
      cuerpo: {if (texto != null && texto.isNotEmpty) 'nota': texto},
    );
  }

  /// Finaliza la entrega. El nombre de quien recibió es obligatorio: sin él, el
  /// servidor responde 422.
  Future<DetalleEntrega> entregar(int id, {required String receptorNombre}) =>
      _transicion(id, 'entrega', cuerpo: {'receptor_nombre': receptorNombre});

  /// Registra un impacto detectado por el acelerómetro. Solo vale en entregas
  /// frágiles que están en traslado.
  Future<EventoHistorial> reportarImpacto(int id, double intensidad) async {
    final json = await _api.post(
      '/entregas/$id/impactos',
      cuerpo: {'intensidad': intensidad},
    );
    return EventoHistorial.fromJson(json as Map<String, dynamic>);
  }

  // --- Fotos ---

  /// Sube una foto JPEG o PNG de hasta 2 MB. Si es más grande, responde 413.
  Future<Evidencia> subirEvidencia(
    int entregaId,
    Uint8List bytes, {
    String nombreArchivo = 'foto.jpg',
  }) async {
    final json = await _api.subirArchivo(
      '/entregas/$entregaId/evidencias',
      campo: 'archivo',
      bytes: bytes,
      nombreArchivo: nombreArchivo,
    );
    return Evidencia.fromJson(json as Map<String, dynamic>);
  }

  /// Los bytes de una foto, listos para mostrarse con `Image.memory`.
  Future<Uint8List> descargarEvidencia(int evidenciaId) =>
      _api.descargar('/evidencias/$evidenciaId');

  Future<DetalleEntrega> _transicion(
    int id,
    String accion, {
    Map<String, Object?>? cuerpo,
  }) async {
    final json = await _api.post('/entregas/$id/$accion', cuerpo: cuerpo);
    return DetalleEntrega.fromJson(json as Map<String, dynamic>);
  }
}
