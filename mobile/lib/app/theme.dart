import 'package:flutter/material.dart';

abstract final class InternGoTheme {
  static const primary = Color(0xFF155EEF);
  static const success = Color(0xFF027A48);
  static const primarySurface = Color(0xFFEFF4FF);
  static const danger = Color(0xFFB42318);
  static const navy = Color(0xFF0B1F3A);
  static const text = Color(0xFF101828);
  static const teal = Color(0xFF0E9384);
  static const secondaryText = Color(0xFF475467);
  static const warning = Color(0xFFF79009);
  static const background = Color(0xFFF7F9FC);

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          secondary: teal,
          error: danger,
          surface: Colors.white,
        ),
    scaffoldBackgroundColor: background,
    fontFamily: 'BeVietnamPro',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 1.33,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: text,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      bodyMedium: TextStyle(fontSize: 15, height: 1.47, color: secondaryText),
      labelLarge: TextStyle(
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: navy,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
  );
}
