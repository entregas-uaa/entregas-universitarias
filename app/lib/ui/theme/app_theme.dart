import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Tema claro y oscuro de la app. `main.dart` (Santiago) los usa así:
///
/// ```dart
/// MaterialApp(
///   theme: AppTheme.claro,
///   darkTheme: AppTheme.oscuro,
///   themeMode: modoTema, // viene de state/
/// )
/// ```
abstract final class AppTheme {
  static ThemeData get claro => _construir(
        brillo: Brightness.light,
        fondo: AppColors.claroFondo,
        superficie: AppColors.claroSuperficie,
        superficieAlta: AppColors.claroSuperficieAlta,
        borde: AppColors.claroBorde,
        texto: AppColors.claroTexto,
        textoSuave: AppColors.claroTextoSuave,
        primario: AppColors.claroPrimario,
        sobrePrimario: Colors.white,
        acento: AppColors.claroAcento,
        error: AppColors.claroError,
      );

  static ThemeData get oscuro => _construir(
        brillo: Brightness.dark,
        fondo: AppColors.oscuroFondo,
        superficie: AppColors.oscuroSuperficie,
        superficieAlta: AppColors.oscuroSuperficieAlta,
        borde: AppColors.oscuroBorde,
        texto: AppColors.oscuroTexto,
        textoSuave: AppColors.oscuroTextoSuave,
        primario: AppColors.oscuroPrimario,
        sobrePrimario: AppColors.claroTexto,
        acento: AppColors.oscuroAcento,
        error: AppColors.oscuroError,
      );

  static ThemeData _construir({
    required Brightness brillo,
    required Color fondo,
    required Color superficie,
    required Color superficieAlta,
    required Color borde,
    required Color texto,
    required Color textoSuave,
    required Color primario,
    required Color sobrePrimario,
    required Color acento,
    required Color error,
  }) {
    final esquema = ColorScheme(
      brightness: brillo,
      primary: primario,
      onPrimary: sobrePrimario,
      secondary: acento,
      onSecondary: brillo == Brightness.dark ? AppColors.claroTexto : Colors.white,
      error: error,
      onError: brillo == Brightness.dark ? AppColors.claroTexto : Colors.white,
      surface: superficie,
      onSurface: texto,
      onSurfaceVariant: textoSuave,
      surfaceContainerHighest: superficieAlta,
      outline: borde,
      outlineVariant: borde,
    );

    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.medio),
      borderSide: BorderSide(color: borde),
    );

    final base = ThemeData(useMaterial3: true, colorScheme: esquema);

    return base.copyWith(
      scaffoldBackgroundColor: fondo,
      textTheme: base.textTheme.apply(bodyColor: texto, displayColor: texto),
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: texto,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.grande),
          side: BorderSide(color: borde),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: superficie,
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(
          borderSide: BorderSide(color: primario, width: 2),
        ),
        errorBorder: bordeCampo.copyWith(borderSide: BorderSide(color: error)),
        focusedErrorBorder: bordeCampo.copyWith(
          borderSide: BorderSide(color: error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medio),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          side: BorderSide(color: borde),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medio),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: borde, space: 1),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
