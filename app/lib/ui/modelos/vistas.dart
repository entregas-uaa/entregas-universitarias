import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Datos que las pantallas necesitan para dibujar una entrega.
///
/// Usa los mismos nombres que los modelos de `data/` (`ResumenEntrega` y
/// `DetalleEntrega`), así que `state/` solo copia campo por campo. La UI no
/// importa `data/` para que una capa no dependa de la otra.
class EntregaVista {
  const EntregaVista({
    required this.id,
    required this.descripcion,
    required this.estado,
    required this.categoria,
    required this.origenDescripcion,
    required this.destinoDescripcion,
    required this.solicitante,
    required this.creadaEn,
    this.categoriaId,
    this.esFragil = false,
    this.cancelada = false,
    this.operador,
    this.receptorNombre,
    this.fotos = const [],
    this.historial = const [],
  });

  final int id;
  final String descripcion;

  /// `pendiente`, `aceptada`, `en_traslado` o `entregada`.
  final String estado;
  final String categoria;
  final int? categoriaId;
  final bool esFragil;
  final bool cancelada;
  final String origenDescripcion;
  final String destinoDescripcion;
  final String solicitante;
  final String? operador;
  final DateTime creadaEn;
  final String? receptorNombre;

  /// Fotos ya listas para mostrar (por ejemplo `MemoryImage` con los bytes).
  final List<ImageProvider> fotos;
  final List<EventoVista> historial;

  bool get esPendiente => estado == 'pendiente' && !cancelada;
}

/// Un renglón del historial.
class EventoVista {
  const EventoVista({
    required this.tipoEvento,
    required this.usuario,
    required this.creadoEn,
    this.estadoAnterior,
    this.estadoNuevo,
    this.intensidad,
    this.detalle,
  });

  /// `creacion`, `edicion`, `cambio_estado`, `impacto` o `cancelacion`.
  final String tipoEvento;
  final String usuario;
  final DateTime creadoEn;
  final String? estadoAnterior;
  final String? estadoNuevo;
  final double? intensidad;
  final String? detalle;
}

class CategoriaVista {
  const CategoriaVista({required this.id, required this.nombre});

  final int id;
  final String nombre;
}

/// Lo que regresa el formulario al guardar.
class DatosEntrega {
  const DatosEntrega({
    required this.categoriaId,
    required this.descripcion,
    required this.esFragil,
    required this.origenDescripcion,
    required this.destinoDescripcion,
    this.origenLat,
    this.origenLng,
    this.fotosNuevas = const [],
  });

  final int categoriaId;
  final String descripcion;
  final bool esFragil;
  final String origenDescripcion;
  final String destinoDescripcion;
  final double? origenLat;
  final double? origenLng;

  /// Bytes de las fotos que se agregaron en el formulario.
  final List<Uint8List> fotosNuevas;
}
