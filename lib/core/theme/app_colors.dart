import 'package:flutter/material.dart';

/// Centralised colour palette for the whole app. Changing a value here
/// re-skins every screen because nothing hard-codes hex values.
///
/// The look is ivory paper, midnight navy and gold. Navy and gold are the
/// institute's primary / secondary colours, so they live in `BrandColors`.
class AppColors {
  AppColors._();

  // Brand colours (primary / secondary and their shades) are institute
  // specific and live in `BrandColors` (`context.brand`).

  // ---------- Category accents (subject chips, class pills, category
  // tiles). Muted, ink-like tones so they sit quietly beside navy and gold;
  // each has a hard colour + its soft tinted variant.
  static const Color accentPurple = Color(0xFF6B4E7A);
  static const Color accentPurpleSoft = Color(0xFFEFE8F0);
  static const Color accentPink = Color(0xFF9A4E5E);
  static const Color accentPinkSoft = Color(0xFFF5E8EA);
  static const Color accentOrange = Color(0xFF9C6522);
  static const Color accentOrangeSoft = Color(0xFFF5EBDA);
  static const Color accentTeal = Color(0xFF3E6E66);
  static const Color accentTealSoft = Color(0xFFE3EEEB);
  static const Color accentCyan = Color(0xFF3F6A86);
  static const Color accentCyanSoft = Color(0xFFE4ECF2);
  static const Color accentIndigo = Color(0xFF3A4A84);
  static const Color accentIndigoSoft = Color(0xFFE6E8F2);

  // ---------- Status (muted; always shown with a word) ----------
  static const Color success = Color(0xFF2F6B4F);
  static const Color successSoft = Color(0xFFE4EEE8);
  static const Color danger = Color(0xFFA23B2E);
  static const Color dangerSoft = Color(0xFFF6E4E0);
  static const Color warning = Color(0xFF8A5A12);
  static const Color warningSoft = Color(0xFFF4EAD5);
  static const Color info = Color(0xFF34507E);
  static const Color infoSoft = Color(0xFFE4E9F2);

  // ---------- Neutrals (ivory paper) ----------
  static const Color background = Color(0xFFF6F1E7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF3EDE1);
  static const Color surfaceSubtle = Color(0xFFFAF7F0);
  static const Color border = Color(0xFFE4DCCB);
  static const Color borderStrong = Color(0xFFD4C8B0);
  static const Color divider = Color(0xFFEAE3D4);

  /// Initials avatars in lists: a sand disc with navy initials.
  static const Color avatarFill = Color(0xFFEEE6D6);

  // ---------- Text ----------
  static const Color textPrimary = Color(0xFF0B1433);
  static const Color textSecondary = Color(0xFF5B5546);
  static const Color textTertiary = Color(0xFF8E8674);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ---------- Icons / shadow ----------
  static const Color iconSubtle = Color(0xFF5B5546);
  static const Color shadow = Color(0x140B1433);
  static const Color shadowStrong = Color(0x1F0B1433);
}

/// Reusable linear gradients. Reference these in hero cards, CTAs, and
/// live banners — never hand-roll a gradient inside a screen.
class AppGradients {
  AppGradients._();

  // The brand gradient is institute specific: `context.brand.gradient`.
  // Hero cards (live class included) all use it, so no screen has a colour
  // of its own.

  static const LinearGradient success = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3A7D5D), Color(0xFF2F6B4F)],
  );

  static const LinearGradient warm = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB0782A), Color(0xFF8A5A12)],
  );
}

/// Shadow tokens. Use these on every surface so elevation is consistent.
class AppShadows {
  AppShadows._();

  // Cards rely on 1px borders, not shadows (design rule); kept as tokens so
  // every surface still opts in through one place.
  static List<BoxShadow> card = const [];

  static List<BoxShadow> cardSoft = const [];

  static List<BoxShadow> elevated = const [
    BoxShadow(
      color: Color(0x1F0B1433),
      blurRadius: 32,
      offset: Offset(0, 12),
    ),
  ];

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.18),
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}
