import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      surface: AppColors.lightBg,
      onSurface: AppColors.lightText,
      surfaceContainer: AppColors.lightBgPanel,
      primary: AppColors.lightAccent,
      onPrimary: Colors.white,
      secondary: AppColors.lightAccentSubtle,
      onSecondary: AppColors.lightAccent,
      outline: AppColors.lightBorder,
      outlineVariant: AppColors.lightBorderSubtle,
      error: AppColors.lightDanger,
    ),
    scaffoldBackgroundColor: AppColors.lightBg,
    dividerColor: AppColors.lightBorder,
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.lightText),
      bodyMedium: TextStyle(color: AppColors.lightText),
      bodySmall: TextStyle(color: AppColors.lightTextMuted),
      labelSmall: TextStyle(color: AppColors.lightTextSubtle),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.lightBgPanel,
      foregroundColor: AppColors.lightText,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.lightBgSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.lightBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.lightAccent),
      ),
      hintStyle: const TextStyle(color: AppColors.lightTextSubtle),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      surface: AppColors.darkBg,
      onSurface: AppColors.darkText,
      surfaceContainer: AppColors.darkBgPanel,
      primary: AppColors.darkAccent,
      onPrimary: Colors.white,
      secondary: AppColors.darkAccentSubtle,
      onSecondary: AppColors.darkText,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorderSubtle,
      error: AppColors.darkDanger,
    ),
    scaffoldBackgroundColor: AppColors.darkBg,
    dividerColor: AppColors.darkBorder,
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.darkText),
      bodyMedium: TextStyle(color: AppColors.darkText),
      bodySmall: TextStyle(color: AppColors.darkTextMuted),
      labelSmall: TextStyle(color: AppColors.darkTextSubtle),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkBgPanel,
      foregroundColor: AppColors.darkText,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkBgSubtle,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.darkAccent),
      ),
      hintStyle: const TextStyle(color: AppColors.darkTextSubtle),
    ),
  );
}
