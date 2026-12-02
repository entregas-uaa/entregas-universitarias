// DEV: datos de ejemplo para las demos. El PDF no acepta información simulada:
// esta carpeta se borra antes de la integración final.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../modelos/vistas.dart';

/// Espera un momento, como si respondiera el servidor.
Future<void> esperaServidor() => Future<void>.delayed(const Duration(milliseconds: 900));

const categoriasFalsas = [
  CategoriaVista(id: 1, nombre: 'Documento'),
  CategoriaVista(id: 2, nombre: 'Material'),
  CategoriaVista(id: 3, nombre: 'Paquete'),
];

/// Una imagen PNG chica (degradado azul) para que las fotos se vean.
final Uint8List fotoFalsaBytes = base64Decode(
  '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',
);

DateTime _hace(int horas) => DateTime.now().subtract(Duration(hours: horas));

final entregasFalsas = <EntregaVista>[
  EntregaVista(
    id: 12,
    descripcion: 'Tesis impresa para entregar a posgrado',
    estado: 'en_traslado',
    categoria: 'Documento',
    categoriaId: 1,
    origenDescripcion: 'Biblioteca, planta baja',
    destinoDescripcion: 'Edificio 3, oficina de posgrado',
    solicitante: 'Ana Pérez',
    operador: 'Luis Mora',
    creadaEn: _hace(5),
    fotos: [MemoryImage(fotoFalsaBytes), MemoryImage(fotoFalsaBytes)],
    historial: [
      EventoVista(tipoEvento: 'creacion', usuario: 'Ana Pérez', creadoEn: _hace(5), estadoNuevo: 'pendiente'),
      EventoVista(
        tipoEvento: 'cambio_estado',
        usuario: 'Luis Mora',
        creadoEn: _hace(4),
        estadoAnterior: 'pendiente',
        estadoNuevo: 'aceptada',
      ),
      EventoVista(
        tipoEvento: 'cambio_estado',
        usuario: 'Luis Mora',
        creadoEn: _hace(3),
        estadoAnterior: 'aceptada',
        estadoNuevo: 'en_traslado',
        detalle: 'Recogido en el mostrador',
      ),
    ],
  ),
  EntregaVista(
    id: 15,
    descripcion: 'Microscopio para el laboratorio de biología',
    estado: 'en_traslado',
    categoria: 'Material',
    categoriaId: 2,
    esFragil: true,
    origenDescripcion: 'Almacén central',
    destinoDescripcion: 'Edificio 5, laboratorio 2',
    solicitante: 'Carlos Ruiz',
    operador: 'Luis Mora',
    creadaEn: _hace(8),
    historial: [
      EventoVista(tipoEvento: 'creacion', usuario: 'Carlos Ruiz', creadoEn: _hace(8), estadoNuevo: 'pendiente'),
      EventoVista(tipoEvento: 'cambio_estado', usuario: 'Luis Mora', creadoEn: _hace(7), estadoNuevo: 'aceptada'),
      EventoVista(tipoEvento: 'cambio_estado', usuario: 'Luis Mora', creadoEn: _hace(6), estadoNuevo: 'en_traslado'),
      EventoVista(tipoEvento: 'impacto', usuario: 'Luis Mora', creadoEn: _hace(5), intensidad: 18.4),
    ],
  ),
  EntregaVista(
    id: 18,
    descripcion: 'Paquete de hojas para examen',
    estado: 'pendiente',
    categoria: 'Paquete',
    categoriaId: 3,
    origenDescripcion: 'Rectoría',
    destinoDescripcion: 'Edificio 1, sala de maestros',
    solicitante: 'Ana Pérez',
    creadaEn: _hace(1),
    historial: [
      EventoVista(tipoEvento: 'creacion', usuario: 'Ana Pérez', creadoEn: _hace(1), estadoNuevo: 'pendiente'),
    ],
  ),
  EntregaVista(
    id: 9,
    descripcion: 'Constancias firmadas para servicios escolares',
    estado: 'aceptada',
    categoria: 'Documento',
    categoriaId: 1,
    origenDescripcion: 'Dirección de Ingeniería',
    destinoDescripcion: 'Servicios escolares, ventanilla 4',
    solicitante: 'María López',
    operador: 'Luis Mora',
    creadaEn: _hace(26),
  ),
  EntregaVista(
    id: 4,
    descripcion: 'Proyector para el auditorio',
    estado: 'entregada',
    categoria: 'Material',
    categoriaId: 2,
    esFragil: true,
    origenDescripcion: 'Bodega de audiovisual',
    destinoDescripcion: 'Auditorio principal',
    solicitante: 'Ana Pérez',
    operador: 'Luis Mora',
    receptorNombre: 'Jorge Hernández',
    creadaEn: _hace(50),
  ),
  EntregaVista(
    id: 3,
    descripcion: 'Caja de papelería',
    estado: 'pendiente',
    cancelada: true,
    categoria: 'Paquete',
    categoriaId: 3,
    origenDescripcion: 'Almacén central',
    destinoDescripcion: 'Edificio 2, coordinación',
    solicitante: 'Ana Pérez',
    creadaEn: _hace(72),
  ),
];
