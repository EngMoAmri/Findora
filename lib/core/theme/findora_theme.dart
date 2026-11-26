import 'package:material_ui/material_ui.dart';

/// Colors and Material defaults shared by the Halloween desktop shell.
abstract final class FindoraColors {
  static const plum = Color(0xFF170A2B);
  static const deepPurple = Color(0xFF24103E);
  static const panel = Color(0xFF2D1550);
  static const panelLight = Color(0xFF3A1C60);
  static const line = Color(0xFF63368B);
  static const lavender = Color(0xFFD7B9FF);
  static const muted = Color(0xFFBCA1D6);
  static const orange = Color(0xFFFF991B);
  static const orangeSoft = Color(0xFFFFB83E);
  static const cream = Color(0xFFFFE9DE);
  static const green = Color(0xFF78DD6D);
  static const companionPanel = Color(0xFFE6DDF2);
}

ThemeData buildFindoraTheme() {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: FindoraColors.orange,
        brightness: Brightness.dark,
        surface: FindoraColors.deepPurple,
      ).copyWith(
        primary: FindoraColors.orange,
        onPrimary: FindoraColors.plum,
        secondary: FindoraColors.lavender,
        onSecondary: FindoraColors.plum,
        surface: FindoraColors.deepPurple,
        surfaceContainerHighest: FindoraColors.panelLight,
        outline: FindoraColors.line,
      );

  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: FindoraColors.plum,
    useMaterial3: true,
    fontFamily: 'Segoe UI',
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: FindoraColors.cream, fontSize: 13),
      bodyMedium: TextStyle(color: FindoraColors.cream, fontSize: 12),
      labelLarge: TextStyle(
        color: FindoraColors.cream,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: FindoraColors.cream,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF211036),
      hintStyle: const TextStyle(color: FindoraColors.muted),
      labelStyle: const TextStyle(color: FindoraColors.lavender),
      prefixIconColor: FindoraColors.lavender,
      suffixIconColor: FindoraColors.lavender,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: FindoraColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: FindoraColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: FindoraColors.orange, width: 1.5),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: FindoraColors.line,
      thickness: 1,
      space: 1,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: FindoraColors.lavender),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: FindoraColors.panel,
      textStyle: const TextStyle(color: FindoraColors.cream, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
