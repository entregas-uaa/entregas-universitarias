import 'package:flutter/material.dart';

/// Paleta de la app. Todos los colores salen de aquí: ninguna pantalla
/// escribe un color a mano.
///
/// Contraste revisado contra el fondo de cada tema (mínimo 4.5:1 para texto).
abstract final class AppColors {
  // ---------- Tema claro ----------
  static const claroFondo = Color(0xFFF3F6FB);
  static const claroSuperficie = Color(0xFFFFFFFF);
  static const claroSuperficieAlta = Color(0xFFE8EEF7);
  static const claroBorde = Color(0xFFC8D4E6);
  static const claroTexto = Color(0xFF0A1630); // 17.9:1 sobre blanco
  static const claroTextoSuave = Color(0xFF4E5F82); // 6.4:1 sobre blanco
  static const claroPrimario = Color(0xFF17348A); // 11.1:1 sobre blanco
  static const claroAcento = Color(0xFF0B6A85); // 6.2:1 sobre blanco
  static const claroError = Color(0xFFB91C1C); // 6.5:1 sobre blanco

  // ---------- Tema oscuro ----------
  static const oscuroFondo = Color(0xFF070B14);
  static const oscuroSuperficie = Color(0xFF0E1524);
  static const oscuroSuperficieAlta = Color(0xFF16213A);
  static const oscuroBorde = Color(0xFF2B3A5E);
  static const oscuroTexto = Color(0xFFE7ECF8); // 15.4:1 sobre la superficie
  static const oscuroTextoSuave = Color(0xFF9AA6C4); // 7.5:1 sobre la superficie
  static const oscuroPrimario = Color(0xFF8FB0FF); // 8.5:1 sobre la superficie
  static const oscuroAcento = Color(0xFF67E8F9);
  static const oscuroError = Color(0xFFF87171);

  // ---------- Estados de la entrega ----------
  // Cada estado tiene un color por tema; el chip además usa icono y palabra,
  // así el color nunca es lo único que los distingue.
  static const pendienteClaro = Color(0xFF92400E);
  static const pendienteOscuro = Color(0xFFFBBF24);

  static const aceptadaClaro = Color(0xFF1D4ED8);
  static const aceptadaOscuro = Color(0xFF93B4FF);

  static const enTrasladoClaro = Color(0xFF0E7490);
  static const enTrasladoOscuro = Color(0xFF67E8F9);

  static const entregadaClaro = Color(0xFF047857);
  static const entregadaOscuro = Color(0xFF34D399);

  static const canceladaClaro = Color(0xFFB91C1C);
  static const canceladaOscuro = Color(0xFFF87171);
}
