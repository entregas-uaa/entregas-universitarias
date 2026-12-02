import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Imagen ya comprimida y lista para subir.
class ImagenSeleccionada {
  final Uint8List bytes;
  final String nombre;
  final String tipoMime;

  const ImagenSeleccionada({
    required this.bytes,
    required this.nombre,
    required this.tipoMime,
  });
}

/// Error con un mensaje que la interfaz puede mostrar tal cual.
class ImagenesException implements Exception {
  final String mensaje;
  const ImagenesException(this.mensaje);

  @override
  String toString() => mensaje;
}

class ImagenesService {
  static const double anchoMaximo = 1280;
  static const int calidad = 70;
  static const int tamanoMaximo = 2 * 1024 * 1024; // 2 MB

  final ImagePicker _picker;

  ImagenesService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  /// Solo Android e iOS tienen cámara real; en web y Windows se usa el selector de archivos.
  bool get camaraDisponible =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Devuelve null si el usuario cancela.
  Future<ImagenSeleccionada?> tomarFoto() =>
      _elegir(camaraDisponible ? ImageSource.camera : ImageSource.gallery);

  /// Devuelve null si el usuario cancela.
  Future<ImagenSeleccionada?> elegirDeGaleria() => _elegir(ImageSource.gallery);

  Future<ImagenSeleccionada?> _elegir(ImageSource origen) async {
    try {
      final archivo = await _picker.pickImage(
        source: origen,
        maxWidth: anchoMaximo,
        imageQuality: calidad,
      );
      if (archivo == null) return null; // canceló

      final bytes = await archivo.readAsBytes();
      if (bytes.length > tamanoMaximo) {
        throw const ImagenesException(
            'La imagen pesa más de 2 MB. Elige otra o toma una nueva foto.');
      }

      return ImagenSeleccionada(
        bytes: bytes,
        nombre: archivo.name,
        tipoMime: archivo.mimeType ?? _mimePorNombre(archivo.name),
      );
    } on ImagenesException {
      rethrow;
    } on PlatformException catch (e) {
      if (e.code.endsWith('access_denied')) {
        throw ImagenesException(origen == ImageSource.camera
            ? 'No diste permiso para usar la cámara. Actívalo en los ajustes del teléfono.'
            : 'No diste permiso para ver tus fotos. Actívalo en los ajustes del teléfono.');
      }
      throw const ImagenesException('No se pudo abrir la cámara o la galería.');
    } catch (_) {
      throw const ImagenesException('Ocurrió un error al obtener la imagen.');
    }
  }

  String _mimePorNombre(String nombre) {
    final n = nombre.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    if (n.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }
}