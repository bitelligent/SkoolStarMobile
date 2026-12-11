import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';

/// Font families bundled in `assets/fonts` (see pubspec).
abstract final class AppFonts {
  /// Serif for headings and names: the premium, editorial voice.
  static const serif = 'Fraunces';

  /// Geometric sans for numbers: stats, dates, scores.
  static const numeric = 'Outfit';

  /// Workhorse sans for body text, labels and buttons.
  static const sans = 'Inter';
}

/// Centralised typography.
///
/// Headings use Fraunces Light, numbers Outfit Light, everything else Inter.
/// Screens never pick a family themselves: they use these styles (or the
/// matching `TextTheme` slot) so a change here re-types the whole app.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _sans(double size, FontWeight weight, {Color? color}) =>
      TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.textPrimary,
        height: 1.35,
      );

  static TextStyle _serif(double size, FontWeight weight) => TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: size,
    fontWeight: weight,
    color: AppColors.textPrimary,
    height: 1.12,
    letterSpacing: -0.2,
  );

  static TextStyle _numeric(double size) => TextStyle(
    fontFamily: AppFonts.numeric,
    fontSize: size,
    fontWeight: FontWeight.w300,
    color: AppColors.textPrimary,
    height: 1.05,
  );

  // Display / heading (Fraunces)
  /// Screen titles: "Attendance", "My schedule".
  static TextStyle displayLarge = _serif(30, FontWeight.w300);
  static TextStyle displayMedium = _serif(28, FontWeight.w300);
  static TextStyle headingLarge = _serif(22, FontWeight.w300);

  /// Section titles, session title in a header.
  static TextStyle headingMedium = _serif(20, FontWeight.w400);

  /// Card titles: sessions, assignments.
  static TextStyle headingSmall = _serif(17, FontWeight.w400);

  // Title (Inter)
  static TextStyle titleLarge = _sans(16, FontWeight.w600);

  /// Names, row titles.
  static TextStyle titleMedium = _sans(15, FontWeight.w600);
  static TextStyle titleSmall = _sans(14, FontWeight.w600);

  // Body (Inter)
  static TextStyle bodyLarge = _sans(15, FontWeight.w400);

  /// Messages, descriptions.
  static TextStyle bodyMedium = _sans(14, FontWeight.w400);

  /// Under titles.
  static TextStyle bodySmall = _sans(13, FontWeight.w400);

  // Label / caption (Inter)
  static TextStyle labelLarge = _sans(13, FontWeight.w600);
  static TextStyle labelMedium = _sans(12, FontWeight.w500);
  static TextStyle labelSmall = _sans(11, FontWeight.w500);
  static TextStyle caption = _sans(
    11,
    FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Small caps-style overline: "MY CHILDREN", "TUITION CENTRE".
  static TextStyle eyebrow = _sans(
    11,
    FontWeight.w600,
  ).copyWith(letterSpacing: 2.2);

  // Numbers (Outfit)
  /// Stat tiles, big counts.
  static TextStyle statNumber = _numeric(26);

  /// Dates and figures inside lists.
  static TextStyle statSmall = _numeric(20);
}

extension AppTextStyleX on TextStyle {
  /// The design's one-word highlight: the same serif in light italic,
  /// coloured by the caller (gold text on ivory, gold on navy).
  TextStyle accent(Color color) => copyWith(
    fontFamily: AppFonts.serif,
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w300,
    color: color,
  );
}
