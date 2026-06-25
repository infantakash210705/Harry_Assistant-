// lib/app/theme.dart
import 'package:flutter/material.dart';

class HarryColors {
    // Background
    static const bg900 = Color(0xFF0A0A0F);   // Deepest background
    static const bg800 = Color(0xFF111118);   // Main background
    static const bg700 = Color(0xFF1A1A25);   // Card background
    static const bg600 = Color(0xFF22223A);   // Elevated card

    // Primary — Electric Violet
    static const primary = Color(0xFF7C3AED);
    static const primaryLight = Color(0xFF9F67F5);
    static const primaryDim = Color(0xFF4A1D96);

    // Accent — Teal
    static const accent = Color(0xFF2DD4BF);
    static const accentDim = Color(0xFF0F766E);

    // Semantic
    static const success = Color(0xFF22C55E);
    static const warning = Color(0xFFEAB308);
    static const danger = Color(0xFFEF4444);
    static const info = Color(0xFF3B82F6);

    // Text
    static const textPrimary = Color(0xFFF8F8FF);
    static const textSecondary = Color(0xFFAAAAAA);
    static const textMuted = Color(0xFF666680);

    // Borders
    static const border = Color(0xFF2A2A40);
    static const borderLight = Color(0xFF3A3A55);
}

// Typography Scale
class HarryTextStyles {
    static const heading1 = TextStyle(
        fontSize: 32, fontWeight: FontWeight.w700,
        letterSpacing: -0.5, color: HarryColors.textPrimary,
    );
    static const heading2 = TextStyle(
        fontSize: 24, fontWeight: FontWeight.w600,
        letterSpacing: -0.3, color: HarryColors.textPrimary,
    );
    static const heading3 = TextStyle(
        fontSize: 18, fontWeight: FontWeight.w600,
        color: HarryColors.textPrimary,
    );
    static const body = TextStyle(
        fontSize: 15, fontWeight: FontWeight.w400,
        height: 1.6, color: HarryColors.textPrimary,
    );
    static const caption = TextStyle(
        fontSize: 12, fontWeight: FontWeight.w400,
        color: HarryColors.textSecondary,
    );
    static const mono = TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 13, color: HarryColors.textPrimary,
    );
}

// Border Radius
class HarryRadius {
    static const sm = Radius.circular(8);
    static const md = Radius.circular(12);
    static const lg = Radius.circular(16);
    static const xl = Radius.circular(24);
    static const full = Radius.circular(999);
}