import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  const AppTheme._();

  // LIGHT THEME
  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0E5E62),
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF0E5E62),
      onPrimary: Colors.white,
      secondary: const Color(0xFFB8894F),
      onSecondary: Colors.white,
      error: const Color(0xFFB42318),
      onError: Colors.white,
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF102528),
    );

    final bodyText = GoogleFonts.manropeTextTheme();
    final displayText = GoogleFonts.playfairDisplayTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF2F5F7),

      textTheme: bodyText.copyWith(
        displayLarge: displayText.displayLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: const Color(0xFF102528),
        ),
      ),

      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF102528),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  // DARK THEME
  static ThemeData darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0E5E62),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF4ECDC4),
      onPrimary: const Color(0xFF102528),
      secondary: const Color(0xFFD4A574),
      onSecondary: const Color(0xFF1C1C1C),
      error: const Color(0xFFEF9A9A),
      onError: const Color(0xFF5C0B00),
      surface: const Color(0xFF1A1A1A),
      onSurface: const Color(0xFFE8F0F1),
    );

    final bodyText = GoogleFonts.manropeTextTheme(
      ThemeData.dark().textTheme,
    );

    final displayText = GoogleFonts.playfairDisplayTextTheme(
      ThemeData.dark().textTheme,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0F0F0F),

      textTheme: bodyText.copyWith(
        displayLarge: displayText.displayLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: const Color(0xFFE8F0F1),
        ),
      ),

      appBarTheme: const AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFE8F0F1),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: const Color(0xFF2A2A2A),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF2A2A2A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}