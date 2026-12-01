import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_config.dart';
import 'api_exceptions.dart';

/// Hace las peticiones HTTP a la API. Toda la app usa una sola instancia: así
/// el token de la sesión se guarda en un solo lugar.
///
/// Los repositorios usan este cliente; ninguna pantalla lo usa directamente.
class ApiClient {
  ApiClient({String? urlBase, http.Client? cliente, Duration? tiempoMaximo})
    : _urlBase = Uri.parse(urlBase ?? ApiConfig.urlBase),
      _cliente = cliente ?? http.Client(),
      _tiempoMaximo = tiempoMaximo ?? ApiConfig.tiempoMaximo;

  final Uri _urlBase;
  final http.Client _cliente;
  final Duration _tiempoMaximo;

  /// Token de la sesión. Mientras no sea null, se envía en cada petición.
  String? token;

  Future<dynamic> get(String ruta, {Map<String, String>? consulta}) async {
    final respuesta = await _enviar(http.Request('GET', _uri(ruta, consulta)));
    return _leerJson(respuesta);
  }

  Future<dynamic> post(String ruta, {Object? cuerpo}) async {
    return _leerJson(await _enviar(_conJson('POST', ruta, cuerpo)));
  }

  Future<dynamic> patch(String ruta, {Object? cuerpo}) async {
    return _leerJson(await _enviar(_conJson('PATCH', ruta, cuerpo)));
  }

  /// Descarga un archivo.
  Future<Uint8List> descargar(String ruta) async {
    final respuesta = await _enviar(http.Request('GET', _uri(ruta)));
    _revisar(respuesta);
    return respuesta.bodyBytes;
  }

  /// Sube un archivo con `multipart/form-data`.
  Future<dynamic> subirArchivo(
    String ruta, {
    required String campo,
    required Uint8List bytes,
    required String nombreArchivo,
  }) async {
    final peticion = http.MultipartRequest('POST', _uri(ruta))
      ..files.add(
        http.MultipartFile.fromBytes(campo, bytes, filename: nombreArchivo),
      );
    return _leerJson(await _enviar(peticion));
  }

  void cerrar() => _cliente.close();

  Uri _uri(String ruta, [Map<String, String>? consulta]) {
    final hayConsulta = consulta != null && consulta.isNotEmpty;
    // replace codifica los caracteres especiales de la consulta (espacios, &, acentos).
    return _urlBase.replace(
      path: ruta,
      queryParameters: hayConsulta ? consulta : null,
    );
  }

  http.Request _conJson(String metodo, String ruta, Object? cuerpo) {
    final peticion = http.Request(metodo, _uri(ruta));
    if (cuerpo != null) {
      peticion.headers['Content-Type'] = 'application/json; charset=utf-8';
      peticion.bodyBytes = utf8.encode(jsonEncode(cuerpo));
    }
    return peticion;
  }

  Future<http.Response> _enviar(http.BaseRequest peticion) async {
    final actual = token;
    if (actual != null) {
      peticion.headers['Authorization'] = 'Bearer $actual';
    }
    Future<http.Response> intentar() async {
      final flujo = await _cliente.send(peticion);
      return http.Response.fromStream(flujo);
    }

    try {
      return await intentar().timeout(_tiempoMaximo);
    } on TimeoutException {
      throw const SinConexionException(
        'El servidor tardó demasiado en responder. Inténtalo de nuevo en un momento.',
      );
    } on http.ClientException {
      // Sin internet, servidor apagado, DNS que falla, etc.
      throw const SinConexionException();
    }
  }

  void _revisar(http.Response respuesta) {
    if (respuesta.statusCode < 200 || respuesta.statusCode > 299) {
      throw _errorDe(respuesta);
    }
  }

  dynamic _leerJson(http.Response respuesta) {
    _revisar(respuesta);
    if (respuesta.bodyBytes.isEmpty) return null;
    try {
      // Se decodifica a mano como UTF-8: sin "charset" en el encabezado,
      // `respuesta.body` usaría latin1 y los acentos saldrían mal.
      return jsonDecode(utf8.decode(respuesta.bodyBytes));
    } on FormatException {
      throw ApiException(
        respuesta.statusCode,
        'La respuesta del servidor no es válida.',
      );
    }
  }

  ApiException _errorDe(http.Response respuesta) {
    final codigo = respuesta.statusCode;
    var mensaje = codigo >= 500
        ? 'El servidor no está disponible en este momento.'
        : 'Error $codigo.';
    try {
      final cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
      final detalle = cuerpo is Map ? cuerpo['detail'] : null;
      if (detalle is String) {
        mensaje = detalle;
      } else if (detalle is List && detalle.isNotEmpty) {
        // 422: una lista con el campo y el motivo de cada error.
        mensaje = detalle.map(_textoDeValidacion).join('\n');
      }
    } on FormatException {
      // La respuesta no era JSON (por ejemplo, una página de error del servidor).
    }
    return ApiException(codigo, mensaje);
  }

  String _textoDeValidacion(dynamic error) {
    if (error is! Map) return '$error';
    final ubicacion = error['loc'];
    final campo = ubicacion is List && ubicacion.isNotEmpty
        ? ubicacion.last
        : null;
    final motivo = error['msg'] ?? 'valor no válido';
    return campo == null ? '$motivo' : '$campo: $motivo';
  }
}
