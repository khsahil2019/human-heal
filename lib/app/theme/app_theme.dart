import 'package:flutter/material.dart';
import 'color/appcolor.dart';

class AppTheme {
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: appColor.primaryColor,
      primary: appColor.primaryColor,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: appColor.textColor,
      error: appColor.errorColor,
    );

    return ThemeData(
      colorScheme: colorScheme,
      primaryColor: appColor.primaryBlue,
      scaffoldBackgroundColor: appColor.backgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: appColor.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 0.5,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: appColor.buttonColor,
          foregroundColor: Colors.white,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: appColor.primaryColor,
        ),
      ),
      useMaterial3: true,
    );
  }
}
