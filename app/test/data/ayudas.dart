import 'dart:convert';

import 'package:http/http.dart' as http;

/// Responde como FastAPI: JSON en UTF-8 y sin "charset" en el encabezado.
http.Response json(Object cuerpo, [int codigo = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(cuerpo)),
  codigo,
  headers: {'content-type': 'application/json'},
);

/// Una entrega como la manda la API en un listado.
Map<String, Object?> resumenJson({int id = 12, String estado = 'pendiente'}) =>
    {
      'id': id,
      'descripcion': 'Tesis impresa para entregar a posgrado',
      'estado': estado,
      'es_fragil': false,
      'cancelada': false,
      'categoria': {'id': 1, 'nombre': 'Documento'},
      'origen_descripcion': 'Biblioteca, planta baja',
      'destino_descripcion': 'Edificio 3, oficina de posgrado',
      'solicitante': {'id': 1, 'nombre': 'Ana Pérez'},
      'operador': null,
      'creada_en': '2026-11-20T15:32:10Z',
      'actualizada_en': '2026-11-20T16:05:44.276604Z',
    };

/// Una entrega completa, con fotos e historial.
Map<String, Object?> detalleJson({
  int id = 12,
  String estado = 'pendiente',
}) => {
  ...resumenJson(id: id, estado: estado),
  'origen_lat': 21.9157,
  'origen_lng': -102.3187,
  'receptor_nombre': null,
  'evidencias': [
    {'id': 5, 'tipo_mime': 'image/jpeg', 'creada_en': '2026-11-20T15:33:02Z'},
  ],
  'historial': [
    {
      'id': 31,
      'tipo_evento': 'creacion',
      'estado_anterior': null,
      'estado_nuevo': 'pendiente',
      'usuario': {'id': 1, 'nombre': 'Ana Pérez'},
      'intensidad': null,
      'detalle': null,
      'creado_en': '2026-11-20T15:32:10Z',
    },
    {
      'id': 33,
      'tipo_evento': 'impacto',
      'estado_anterior': null,
      'estado_nuevo': null,
      'usuario': {'id': 7, 'nombre': 'Luis Mora'},
      'intensidad': 18,
      'detalle': null,
      'creado_en': '2026-11-20T16:01:12Z',
    },
  ],
};
