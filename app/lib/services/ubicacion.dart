import 'dart:async';

import 'package:geolocator/geolocator.dart';

class Coordenadas {
  final double latitud;
  final double longitud;
  const Coordenadas(this.latitud, this.longitud);
}

enum ErrorUbicacion {
  permisoNegado,
  permisoNegadoParaSiempre,
  gpsApagado,
  tiempoAgotado,
  desconocido,
}

class UbicacionException implements Exception {
  final ErrorUbicacion tipo;
  final String mensaje;
  const UbicacionException(this.tipo, this.mensaje);

  @override
  String toString() => mensaje;
}

class UbicacionService {
  static const Duration tiempoLimite = Duration(seconds: 15);

  Future<Coordenadas> obtenerUbicacion() async {
    try {
      // 1. ¿El GPS está encendido?
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const UbicacionException(ErrorUbicacion.gpsApagado,
            'La ubicación está apagada. Enciéndela para continuar.');
      }

      // 2. ¿Tenemos permiso? Si no, lo pedimos.
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) {
        throw const UbicacionException(ErrorUbicacion.permisoNegado,
            'Necesitamos tu ubicación para marcar el origen de la entrega.');
      }
      if (permiso == LocationPermission.deniedForever) {
        throw const UbicacionException(ErrorUbicacion.permisoNegadoParaSiempre,
            'Bloqueaste el permiso de ubicación. Actívalo desde los ajustes de la app.');
      }

      // 3. Pedimos la posición con tiempo límite.
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: tiempoLimite,
        ),
      );
      return Coordenadas(posicion.latitude, posicion.longitude);
    } on UbicacionException {
      rethrow;
    } on TimeoutException {
      throw const UbicacionException(ErrorUbicacion.tiempoAgotado,
          'No se pudo obtener la ubicación a tiempo. Intenta en un lugar abierto.');
    } on LocationServiceDisabledException {
      throw const UbicacionException(ErrorUbicacion.gpsApagado,
          'La ubicación está apagada. Enciéndela para continuar.');
    } on PermissionDeniedException {
      throw const UbicacionException(ErrorUbicacion.permisoNegado,
          'Necesitamos tu ubicación para marcar el origen de la entrega.');
    } catch (_) {
      throw const UbicacionException(
          ErrorUbicacion.desconocido, 'No se pudo obtener la ubicación.');
    }
  }

  /// Para el caso "negado para siempre".
  Future<bool> abrirAjustesDeLaApp() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false; // en web no existe
    }
  }

  /// Para el caso "GPS apagado".
  Future<bool> abrirAjustesDeUbicacion() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }
}