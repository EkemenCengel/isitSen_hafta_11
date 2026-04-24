import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Dark theme ──────────────────────────────────────────────
  static const Color darkBackground = Color(0xFF0D1117);
  static const Color darkSurface = Color(0xFF161B22);
  static const Color darkCard = Color(0xFF1C2128);
  static const Color darkBorder = Color(0xFF30363D);

  static const Color darkTextPrimary = Color(0xFFE6EDF3);
  static const Color darkTextSecondary = Color(0xFF8B949E);
  static const Color darkTextInterim = Color(0xFF6E7681);

  // ── Light theme ─────────────────────────────────────────────
  static const Color lightBackground = Color(0xFFF6F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFD0D7DE);

  static const Color lightTextPrimary = Color(0xFF1F2328);
  static const Color lightTextSecondary = Color(0xFF656D76);
  static const Color lightTextInterim = Color(0xFF8C959F);

  // ── Accent colors ──────────────────────────────────────────
  static const Color accentBlue = Color(0xFF58A6FF);
  static const Color accentGreen = Color(0xFF3FB950);
  static const Color accentPurple = Color(0xFFBC8CFF);

  // ── Alert colors ───────────────────────────────────────────
  static const Color alertRed = Color(0xFFFF4444);
  static const Color alertRedDark = Color(0xFF8B1A1A);
  static const Color alertOrange = Color(0xFFE3B341);
  static const Color alertBannerBg = Color(0x33FF4444);

  // ── Gradients ──────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF58A6FF), Color(0xFFBC8CFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient recordingGradient = LinearGradient(
    colors: [Color(0xFFFF4444), Color(0xFFFF6B6B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
