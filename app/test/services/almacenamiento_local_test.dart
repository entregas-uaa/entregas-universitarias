import 'dart:io';

import 'package:entregas_app/data/data.dart';
import 'package:entregas_app/services/almacenamiento_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

import '../data/ayudas.dart';
import 'hive_temporal.dart';

final _usuario = Usuario.fromJson({
  'id': 1,
  'nombre': 'Ana Pérez',
  'correo': 'ana@correo.com',
  'rol': 'usuario',
});

void main() {
  test('sin nada guardado todo regresa null', () async {
    final a = await abrirTemporal();
    expect(a.leerSesion(), isNull);
    expect(a.leerLista(), isNull);
    expect(a.leerDetalle(12), isNull);
    expect(a.leerCategorias(), isNull);
    expect(a.preferencia('tema'), isNull);
  });

  test('la sesión se guarda y se lee igual', () async {
    final a = await abrirTemporal();
    await a.guardarSesion(Sesion(accessToken: 'tok', usuario: _usuario));

    final leida = a.leerSesion()!;
    expect(leida.accessToken, 'tok');
    expect(leida.usuario.nombre, 'Ana Pérez');
  });

  test('sigue guardado después de cerrar y volver a abrir', () async {
    final carpeta = await Directory.systemTemp.createTemp('hive_prueba');
    addTearDown(() => carpeta.delete(recursive: true));

    final antes = await AlmacenamientoLocal.abrirEn(carpeta.path);
    await antes.guardarSesion(Sesion(accessToken: 'tok', usuario: _usuario));
    await Hive.close(); // como si se cerrara la app

    final despues = await AlmacenamientoLocal.abrirEn(carpeta.path);
    expect(despues.leerSesion()?.accessToken, 'tok');
    await Hive.close();
  });

  test('actualizarUsuario cambia el usuario y conserva el token', () async {
    final a = await abrirTemporal();
    await a.guardarSesion(Sesion(accessToken: 'tok', usuario: _usuario));
    await a.actualizarUsuario(
      Usuario.fromJson({..._usuario.toJson(), 'nombre': 'Ana P.'}),
    );

    expect(a.leerSesion()?.accessToken, 'tok');
    expect(a.leerSesion()?.usuario.nombre, 'Ana P.');
  });

  test('las listas de «todas» y «mías» se guardan aparte', () async {
    final a = await abrirTemporal();
    await a.guardarLista([
      ResumenEntrega.fromJson(resumenJson(id: 1)),
      ResumenEntrega.fromJson(resumenJson(id: 2)),
    ]);
    await a.guardarLista([
      ResumenEntrega.fromJson(resumenJson(id: 3)),
    ], soloMias: true);

    expect(a.leerLista()!.map((e) => e.id), [1, 2]);
    expect(a.leerLista(soloMias: true)!.map((e) => e.id), [3]);
  });

  test('el detalle y las categorías se guardan completos', () async {
    final a = await abrirTemporal();
    await a.guardarDetalle(
      DetalleEntrega.fromJson(detalleJson(id: 12, estado: 'en_traslado')),
    );
    await a.guardarCategorias([
      Categoria.fromJson({'id': 1, 'nombre': 'Documento'}),
    ]);

    final detalle = a.leerDetalle(12)!;
    expect(detalle.estado, 'en_traslado');
    expect(detalle.historial, isNotEmpty);
    expect(a.leerCategorias()!.single.nombre, 'Documento');
  });

  test('un dato dañado no cierra la app: se borra y regresa null', () async {
    final a = await abrirTemporal();
    await Hive.box<String>(AlmacenamientoLocal.cajaCache).put('lista', '{mal');

    expect(a.leerLista(), isNull);
    expect(
      Hive.box<String>(AlmacenamientoLocal.cajaCache).get('lista'),
      isNull,
    );
  });

  test('al cerrar sesión se borra la sesión y la caché, no el tema', () async {
    final a = await abrirTemporal();
    await a.guardarSesion(Sesion(accessToken: 'tok', usuario: _usuario));
    await a.guardarLista([ResumenEntrega.fromJson(resumenJson())]);
    await a.guardarPreferencia('tema', 'oscuro');

    await a.borrarDatosDeSesion();

    expect(a.leerSesion(), isNull);
    expect(a.leerLista(), isNull);
    expect(a.preferencia('tema'), 'oscuro');
  });

  test('borrarTodo también quita las preferencias', () async {
    final a = await abrirTemporal();
    await a.guardarPreferencia('tema', 'oscuro');
    await a.borrarTodo();
    expect(a.preferencia('tema'), isNull);
  });
}
