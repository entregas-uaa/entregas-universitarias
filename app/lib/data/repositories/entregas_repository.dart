import '../api/api_client.dart';
import '../models/entrega.dart';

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

  Future<DetalleEntrega> _transicion(
    int id,
    String accion, {
    Map<String, Object?>? cuerpo,
  }) async {
    final json = await _api.post('/entregas/$id/$accion', cuerpo: cuerpo);
    return DetalleEntrega.fromJson(json as Map<String, dynamic>);
  }
}
