import '../api/api_client.dart';
import '../models/categoria.dart';

class CategoriasRepository {
  CategoriasRepository(this._api);

  final ApiClient _api;

  Future<List<Categoria>> listar() async {
    final json = await _api.get('/categorias') as List<dynamic>;
    return [
      for (final c in json) Categoria.fromJson(c as Map<String, dynamic>),
    ];
  }
}
