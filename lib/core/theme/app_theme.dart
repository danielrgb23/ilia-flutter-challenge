import 'package:material_ui/material_ui.dart';

abstract final class AppTheme {
  static const _seed = Color(0xFF613096);

  static final light = _build(ColorScheme.fromSeed(seedColor: _seed));

  static final dark = _build(
    ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: Brightness.dark,
      surface: const Color(0xFF1C1D38),
    ),
  );

  static ThemeData _build(ColorScheme colors) => ThemeData(
    colorScheme: colors,
    inputDecorationTheme: const InputDecorationThemeData(
      border: OutlineInputBorder(),
    ),
  );
}
