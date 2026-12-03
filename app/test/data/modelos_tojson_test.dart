import 'dart:convert';

import 'package:entregas_app/data/data.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayudas.dart';

/// Simula guardar en el teléfono y volver a leer: toJson → texto → fromJson.
Map<String, dynamic> idaYVuelta(Map<String, Object?> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

void main() {
  test('ResumenEntrega se guarda y se lee igual', () {
    final original = ResumenEntrega.fromJson({
      ...resumenJson(estado: 'en_traslado'),
      'operador': {'id': 7, 'nombre': 'Luis Mora'},
    });
    final copia = ResumenEntrega.fromJson(idaYVuelta(original.toJson()));

    expect(copia.id, original.id);
    expect(copia.estado, 'en_traslado');
    expect(copia.categoria.nombre, 'Documento');
    expect(copia.solicitante.nombre, 'Ana Pérez');
    expect(copia.operador?.nombre, 'Luis Mora');
    expect(copia.creadaEn, original.creadaEn);
    expect(copia.actualizadaEn, original.actualizadaEn);
    expect(copia.actualizadaEn.isUtc, isTrue);
  });

  test('ResumenEntrega sin operador guarda null', () {
    final original = ResumenEntrega.fromJson(resumenJson());
    expect(original.toJson()['operador'], isNull);
    expect(
      ResumenEntrega.fromJson(idaYVuelta(original.toJson())).operador,
      isNull,
    );
  });

  test('DetalleEntrega conserva coordenadas, fotos e historial', () {
    final original = DetalleEntrega.fromJson(detalleJson());
    final copia = DetalleEntrega.fromJson(idaYVuelta(original.toJson()));

    expect(copia.origenLat, 21.9157);
    expect(copia.origenLng, -102.3187);
    expect(copia.receptorNombre, isNull);
    expect(copia.evidencias.single.id, 5);
    expect(copia.evidencias.single.tipoMime, 'image/jpeg');
    expect(copia.historial.map((h) => h.tipoEvento), ['creacion', 'impacto']);
    expect(copia.historial.last.intensidad, 18.0);
    expect(copia.historial.last.usuario.nombre, 'Luis Mora');
    expect(copia.historial.first.creadoEn, original.historial.first.creadoEn);
  });

  test('un DetalleEntrega guardado también se lee como ResumenEntrega', () {
    final detalle = DetalleEntrega.fromJson(detalleJson(id: 20));
    final resumen = ResumenEntrega.fromJson(idaYVuelta(detalle.toJson()));
    expect(resumen.id, 20);
  });

  test('Sesion y Usuario se guardan y se leen igual', () {
    const original = Sesion(
      accessToken: 'abc.def.ghi',
      usuario: Usuario(
        id: 7,
        nombre: 'Luis Mora',
        correo: 'luis@correo.com',
        rol: 'operador',
      ),
    );
    final copia = Sesion.fromJson(idaYVuelta(original.toJson()));

    expect(copia.accessToken, 'abc.def.ghi');
    expect(copia.usuario.correo, 'luis@correo.com');
    expect(copia.usuario.esOperador, isTrue);
  });

  test('Categoria se guarda y se lee igual', () {
    final copia = Categoria.fromJson(
      idaYVuelta(const Categoria(id: 3, nombre: 'Paquete').toJson()),
    );
    expect(copia.id, 3);
    expect(copia.nombre, 'Paquete');
  });
}
