import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color burgundy = Color(0xFF570D20);
  static const Color wineRed = Color(0xFF800020);
  static const Color deepBurgundy = Color(0xFF300712);

  static const Color ivory = Color(0xFFFFF9F2);
  static const Color midnightBlack = Color(0xFF0D090B);
  static const Color white = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF21171A);
  static const Color textSecondary = Color(0xFF786B70);
  static const Color softBlush = Color(0xFFE8C6C8);

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      midnightBlack,
      deepBurgundy,
      burgundy,
      wineRed,
    ],
    stops: [0.0, 0.35, 0.75, 1.0],
  );
}