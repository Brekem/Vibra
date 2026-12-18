import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppColors {
  static const green = Color(0xFF16A34A);
  static const greenDark = Color(0xFF14532D);
  static const greenDeep = Color(0xFF052E16);
  static const greenSoft = Color(0xFFDCFCE7);
  static const greenTint = Color(0xFFF0FDF4);
  static const border = Color(0xFFE5EDE8);
  static const text = Color(0xFF0F1F15);
  static const muted = Color(0xFF64748B);
  static const warning = Color(0xFFB45309);
  static const warningSoft = Color(0xFFFEF3C7);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.green,
    primary: AppColors.green,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.green,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.green,
      thumbColor: AppColors.green,
      inactiveTrackColor: AppColors.greenSoft,
      trackHeight: 6,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
    ),
  );
}
