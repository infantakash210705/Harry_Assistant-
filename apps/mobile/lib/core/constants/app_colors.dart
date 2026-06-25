// lib/core/constants/app_colors.dart
import 'package:flutter/material.dart';

/// Harry's dark-mode-first color system.
/// Single source of truth for every hex value used across the app —
/// widgets should reference these constants instead of inline Color(0x...).
class AppColors {
  AppColors._();

  // ── Background layers ──────────────────────────────────────────────────
  static const bg900 = Color(0xFF0A0A0F); // Deepest background (scaffold)
  static const bg800 = Color(0xFF111118); // Main surface / cards
  static const bg700 = Color(0xFF1A1A25); // Elevated card / input fields
  static const bg600 = Color(0xFF22223A); // Highest elevation

  // ── Primary — Electric Violet ──────────────────────────────────────────
  static const primary = Color(0xFF7C3AED);
  static const primaryLight = Color(0xFF9F67F5);
  static const primaryDim = Color(0xFF4A1D96);
  static const primaryDeep = Color(0xFF5B21B6);
  static const primaryDarkest = Color(0xFF4C1D95);

  // ── Accent — Teal ───────────────────────────────────────────────────────
  static const accent = Color(0xFF2DD4BF);
  static const accentDim = Color(0xFF0F766E);

  // ── Semantic ────────────────────────────────────────────────────────────
  static const success = Color(0xFF22C55E);
  static const successDim = Color(0xFF166534);
  static const successDark = Color(0xFF14532D);
  static const successLight = Color(0xFF4ADE80);

  static const warning = Color(0xFFEAB308);
  static const warningLight = Color(0xFFFCA5A5);

  static const danger = Color(0xFFEF4444);
  static const dangerDim = Color(0xFF7F1D1D);
  static const dangerDarkest = Color(0xFF1A0A0A);

  static const info = Color(0xFF3B82F6);
  static const infoDim = Color(0xFF1E4A7A);
  static const infoLight = Color(0xFF60A5FA);
  static const infoDarkest = Color(0xFF1A2A3A);

  static const purpleAccent = Color(0xFF8B5CF6);
  static const purpleSurface = Color(0xFF1A1040);
  static const purpleSurfaceAlt = Color(0xFF111130);
  static const purpleText = Color(0xFFDDD6FE);

  // ── Text ────────────────────────────────────────────────────────────────
  static const textPrimary = Color(0xFFF8F8FF);
  static const textSecondary = Color(0xFFAAAAAA);
  static const textMuted = Color(0xFF666680);
  static const textFaint = Color(0xFF444460);
  static const textLink = Color(0xFFAAAAFF);

  // ── Borders ─────────────────────────────────────────────────────────────
  static const border = Color(0xFF2A2A40);
  static const borderLight = Color(0xFF3A3A55);

  // ── Gradients ───────────────────────────────────────────────────────────
  static const harryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, accent],
  );

  static const harryButtonGradient = LinearGradient(
    colors: [primary, primaryDeep],
  );

  static const successGradient = LinearGradient(
    colors: [successDim, successDark],
  );

  // ── Category colors (goals, projects, etc.) ────────────────────────────
  static const Map<String, Color> categoryColors = {
    'personal': primary,
    'health': success,
    'study': info,
    'career': warning,
    'financial': accent,
  };

  static Color categoryColor(String category) =>
      categoryColors[category] ?? primary;
}