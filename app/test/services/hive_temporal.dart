import 'dart:io';

import 'package:entregas_app/services/almacenamiento_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';

/// Las cajas se guardan en una carpeta temporal que se borra al terminar.
Future<AlmacenamientoLocal> abrirTemporal() async {
  final carpeta = await Directory.systemTemp.createTemp('hive_prueba');
  addTearDown(() async {
    await Hive.close();
    await carpeta.delete(recursive: true);
  });
  return AlmacenamientoLocal.abrirEn(carpeta.path);
}
