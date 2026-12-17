import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFFA8641E);
  static const Color primaryLight = Color(0xFFF6E7D6);
  static const Color brand = Color(0xFFB8732B);
  static const Color background = Color(0xFFFFFCF8);
  static const Color textDark = Color(0xFF2A211C);
  static const Color gold = Color(0xFFE0A23A);
  static const Color fieldFill = Color(0xFFF4EFEA);

  static const Color darkBackground = Color(0xFF18130F);
  static const Color darkSurface = Color(0xFF241C16);
  static const Color darkText = Color(0xFFF3ECE5);
  static const Color darkAccent = Color(0xFFE3A762);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primaryLight,
      secondaryContainer: primaryLight,
      onSurface: textDark,
      surfaceContainerLowest: Colors.white,
    );
    return _build(scheme, background, fieldFill);
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
      primary: darkAccent,
      onPrimary: textDark,
      surface: darkBackground,
      onSurface: darkText,
      surfaceContainerLowest: darkSurface,
    );
    return _build(scheme, darkBackground, darkSurface);
  }

  static ThemeData _build(ColorScheme scheme, Color background, Color fill) {
    const pill = StadiumBorder();
    const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 14);
    final rounded = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: scheme.brightness,
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: pill,
          padding: buttonPadding,
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: scheme.primary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        border: OutlineInputBorder(borderRadius: rounded, borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: rounded, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: rounded,
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: rounded,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: rounded,
          borderSide: BorderSide(color: scheme.error, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        shape: pill,
        side: BorderSide.none,
        backgroundColor: scheme.brightness == Brightness.light ? primaryLight : darkSurface,
        selectedColor: scheme.primary,
        labelStyle: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w600),
        secondaryLabelStyle: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.brightness == Brightness.light ? primaryLight : darkSurface,
        elevation: 3,
        shadowColor: Colors.black26,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.brightness == Brightness.light
              ? primaryLight
              : scheme.primary.withValues(alpha: 0.25),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: const StadiumBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

extension AppColors on BuildContext {
  Color get surfaceCard => Theme.of(this).colorScheme.surfaceContainerLowest;

  Color get accent => Theme.of(this).colorScheme.primary;
}
