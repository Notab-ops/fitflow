import 'package:flutter/material.dart';

/// Paleta "Performance Dark": grafito azulado (no negro puro) para reducir la
/// fatiga visual, con acentos fitness desaturados para que las métricas respiren.
abstract final class AppColors {
  static const background = Color(0xFF0B1020);
  static const surface = Color(0xFF141B2D);
  static const surfaceHigh = Color(0xFF1C2540);
  static const outline = Color(0x1FFFFFFF);

  static const lime = Color(0xFFBEE86B); // pasos / energía
  static const coral = Color(0xFFF58B73); // intensidad
  static const cyan = Color(0xFF6BD8E8); // GPS / ruta
  static const violet = Color(0xFFADA8F7); // giroscopio / postura
  static const amber = Color(0xFFF3CB74); // tiempo

  static const textPrimary = Color(0xFFE8EDF8);
  static const textSecondary = Color(0xFFB7C0D6);
  static const textMuted = Color(0xFF7F8AA3);
}

abstract final class AppGradients {
  static const energy = [AppColors.lime, AppColors.cyan];
  static const heat = [AppColors.coral, AppColors.amber];
}

/// Escala tipográfica única para toda la app.
abstract final class AppText {
  static const eyebrow = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    color: AppColors.textMuted,
  );

  static const title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  static const body = TextStyle(
    fontSize: 14,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  static const numeric = TextStyle(
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
    height: 1,
    color: AppColors.textPrimary,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

abstract final class AppTheme {
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.lime,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.lime,
      onPrimary: AppColors.background,
      secondary: AppColors.cyan,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      error: AppColors.coral,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.title,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
