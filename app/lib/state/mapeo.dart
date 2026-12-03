// Convierte los modelos de data/ en los modelos de vista de ui/.
// Así ui/ no importa data/ y data/ no sabe nada de pantallas.

import 'package:flutter/widgets.dart';

import '../data/data.dart';
import '../ui/modelos/vistas.dart';

EntregaVista vistaDeResumen(ResumenEntrega e) => EntregaVista(
  id: e.id,
  descripcion: e.descripcion,
  estado: e.estado,
  categoria: e.categoria.nombre,
  categoriaId: e.categoria.id,
  esFragil: e.esFragil,
  cancelada: e.cancelada,
  origenDescripcion: e.origenDescripcion,
  destinoDescripcion: e.destinoDescripcion,
  solicitante: e.solicitante.nombre,
  operador: e.operador?.nombre,
  creadaEn: e.creadaEn.toLocal(),
);

EntregaVista vistaDeDetalle(
  DetalleEntrega e, {
  List<ImageProvider> fotos = const [],
}) => EntregaVista(
  id: e.id,
  descripcion: e.descripcion,
  estado: e.estado,
  categoria: e.categoria.nombre,
  categoriaId: e.categoria.id,
  esFragil: e.esFragil,
  cancelada: e.cancelada,
  origenDescripcion: e.origenDescripcion,
  destinoDescripcion: e.destinoDescripcion,
  solicitante: e.solicitante.nombre,
  operador: e.operador?.nombre,
  creadaEn: e.creadaEn.toLocal(),
  receptorNombre: e.receptorNombre,
  fotos: fotos,
  historial: [for (final h in e.historial) vistaDeEvento(h)],
);

EventoVista vistaDeEvento(EventoHistorial h) => EventoVista(
  tipoEvento: h.tipoEvento,
  usuario: h.usuario.nombre,
  creadoEn: h.creadoEn.toLocal(),
  estadoAnterior: h.estadoAnterior,
  estadoNuevo: h.estadoNuevo,
  intensidad: h.intensidad,
  detalle: h.detalle,
);

CategoriaVista vistaDeCategoria(Categoria c) =>
    CategoriaVista(id: c.id, nombre: c.nombre);

/// El texto que se le muestra al usuario para cualquier error.
String mensajeDeError(Object error) => switch (error) {
  ApiException(:final mensaje) => mensaje,
  SinConexionException(:final mensaje) => mensaje,
  _ => 'Ocurrió un error inesperado. Intenta de nuevo.',
};
