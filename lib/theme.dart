import 'package:material_ui/material_ui.dart';

/// Colori scuri e caldi: l'app si usa soprattutto la sera.
abstract final class AppColors {
  static const background = Color(0xFF14122B);
  static const card = Color(0xFF26234A);
  static const accent = Color(0xFFFFC857);
  static const text = Color(0xFFF5F1E6);
  static const textDim = Color(0xFF9A96B8);

  /// Dietro a ogni finestra: quasi opaco, così le copertine non si confondono
  /// con il testo.
  static const backdrop = Color(0xD9060512);

  /// Player: nero puro e pulsanti scuri, per non attirare lo sguardo.
  static const playerBackground = Color(0xFF000000);
  static const playerButton = Color(0xFF1C1C1C);
  static const playerIcon = Color(0xFF8A8A8A);
  static const playerText = Color(0xFF8A8A8A);
  static const playerProgress = Color(0xFF6A6A6A);

  static const placeholders = [
    Color(0xFF5B5BD6),
    Color(0xFFE5484D),
    Color(0xFF30A46C),
    Color(0xFFF76B15),
    Color(0xFF8E4EC6),
    Color(0xFF0090FF),
  ];
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
    surface: AppColors.background,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    useMaterial3: true,
    dialogTheme: const DialogThemeData(barrierColor: AppColors.backdrop),
  );
}
