import 'package:flutter/material.dart';

abstract final class InternGoTheme {
  static const primary = Color(0xFF0C7FF2);
  static const primaryDeep = Color(0xFF0758C9);
  static const success = Color(0xFF027A48);
  static const primarySurface = Color(0xFFEAF4FF);
  static const danger = Color(0xFFB42318);
  static const navy = Color(0xFF0B1F3A);
  static const text = Color(0xFF101828);
  static const teal = Color(0xFF0E9384);
  static const secondaryText = Color(0xFF475467);
  static const warning = Color(0xFFF79009);
  static const background = Color(0xFFF5F7FA);
  static const border = Color(0xFFE4E7EC);
  static const softSurface = Color(0xFFF2F4F7);

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: primarySurface,
          onPrimaryContainer: navy,
          secondary: teal,
          onSecondary: Colors.white,
          error: danger,
          onError: Colors.white,
          surface: Colors.white,
          onSurface: text,
          outline: border,
          outlineVariant: const Color(0xFFD0D5DD),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: const Color(0xFFF9FAFB),
          surfaceContainerHighest: softSurface,
        ),
    scaffoldBackgroundColor: background,
    fontFamily: 'BeVietnamPro',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 32,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 24,
        height: 1.33,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
      titleLarge: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: text,
      ),
      titleMedium: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      titleSmall: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 15,
        height: 1.47,
        color: secondaryText,
      ),
      bodySmall: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 13,
        height: 1.38,
        color: secondaryText,
      ),
      labelLarge: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 14,
        height: 1.43,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      labelMedium: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 12,
        height: 1.33,
        fontWeight: FontWeight.w600,
        color: secondaryText,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: navy,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: 64,
      titleTextStyle: TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: navy,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        color: secondaryText,
      ),
      hintStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        color: Color(0xFF98A2B3),
      ),
      prefixIconColor: secondaryText,
      suffixIconColor: secondaryText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: danger, width: 1.6),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        foregroundColor: primary,
        side: const BorderSide(color: Color(0xFFB2CCFF)),
        textStyle: const TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: primary,
        textStyle: const TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: secondaryText,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x0A0B1F3A),
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE9EDF3)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF8FAFC),
      selectedColor: primarySurface,
      disabledColor: softSurface,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      labelStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: secondaryText,
      ),
      side: const BorderSide(color: border),
      shape: const StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primarySurface
              : Colors.white;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primary
              : secondaryText;
        }),
        side: const WidgetStatePropertyAll(BorderSide(color: border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'BeVietnamPro',
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: primary,
      minVerticalPadding: 10,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 15,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      subtitleTextStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 13,
        height: 1.4,
        color: secondaryText,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: Colors.white,
      indicatorColor: primarySurface,
      elevation: 0,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? primary
              : secondaryText,
          size: 22,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        return TextStyle(
          fontFamily: 'BeVietnamPro',
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? primary
              : secondaryText,
        );
      }),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      modalBackgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: navy,
      contentTextStyle: const TextStyle(
        fontFamily: 'BeVietnamPro',
        fontSize: 14,
        color: Colors.white,
      ),
      actionTextColor: const Color(0xFFD6E4FF),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: border, thickness: 1, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: primarySurface,
      circularTrackColor: primarySurface,
    ),
  );
}
