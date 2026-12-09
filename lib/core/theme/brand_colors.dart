import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Institute brand colours, resolved at runtime (white-label).
///
/// Read them with `context.brand` so a branding change rebuilds the widgets
/// that depend on it. Every shade the UI needs is derived from the two colours
/// the backend provides (primary + secondary), so a client only ever supplies
/// two hex values.
@immutable
class BrandColors extends ThemeExtension<BrandColors> {
  const BrandColors({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primarySoft,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryText,
    required this.secondarySoft,
    required this.primaryRaised,
    required this.onPrimaryMuted,
    required this.onPrimaryAccent,
    required this.gradientStart,
  });

  /// Derives the whole palette from the institute's colours. A `null` or
  /// unusable colour falls back to the SkoolzStar default for that slot.
  factory BrandColors.fromSeeds({Color? primary, Color? secondary}) {
    if (primary == null && secondary == null) return fallback;

    final p = primary == null ? fallback.primary : _legibleOnWhite(primary);
    final s = secondary ?? fallback.secondary;
    final hsl = HSLColor.fromColor(p);
    final sHsl = HSLColor.fromColor(s);

    return BrandColors(
      primary: p,
      primaryDark: _withLightness(hsl, hsl.lightness - 0.08),
      primaryLight: _withLightness(hsl, 0.92, saturation: hsl.saturation),
      primarySoft: _withLightness(hsl, 0.96, saturation: hsl.saturation),
      secondary: s,
      onSecondary: _onColor(s),
      secondaryText: _readableOnLight(s),
      secondarySoft: _withLightness(
        sHsl,
        0.91,
        saturation: sHsl.saturation * 0.6,
      ),
      primaryRaised: _withLightness(hsl, hsl.lightness + 0.08),
      onPrimaryMuted: _mutedOn(p),
      onPrimaryAccent: _accentOn(p, s),
      // A whisper of gradient: bright brands would otherwise glare.
      gradientStart: _withLightness(hsl, hsl.lightness + 0.04),
    );
  }

  /// The SkoolzStar look (midnight navy + gold), used before / without
  /// institute branding.
  static const BrandColors fallback = BrandColors(
    primary: Color(0xFF0B1433),
    primaryDark: Color(0xFF060B1F),
    primaryLight: Color(0xFFDCE0EC),
    primarySoft: Color(0xFFECEEF4),
    secondary: Color(0xFFC9A24B),
    onSecondary: Color(0xFF0B1433),
    secondaryText: Color(0xFF7A5F1F),
    secondarySoft: Color(0xFFF3EAD3),
    primaryRaised: Color(0xFF16214A),
    onPrimaryMuted: Color(0xFF9AA3C7),
    onPrimaryAccent: Color(0xFFC9A24B),
    gradientStart: Color(0xFF16214A),
  );

  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primarySoft;
  final Color secondary;

  /// Readable foreground on [secondary].
  final Color onSecondary;

  /// [secondary] dark enough to be read as text on ivory / white.
  final Color secondaryText;

  /// Pale [secondary] tint: selected chips and highlighted fills.
  final Color secondarySoft;

  /// A step lighter than [primary]: tracks and segments on primary surfaces.
  final Color primaryRaised;

  /// Secondary text and inactive icons on [primary].
  final Color onPrimaryMuted;

  /// The accent drawn on [primary] surfaces (active tab, selected tile label,
  /// crest, stars): [secondary] when it is a highlight — lighter than
  /// [primary] and standing out from it (3:1), like gold on navy — otherwise
  /// white. A darker secondary (navy on green) reads as a heavy outline, and
  /// a clashing one vanishes; white works on any primary.
  final Color onPrimaryAccent;

  final Color gradientStart;

  /// Text / icons placed on [primary]. `fromSeeds` guarantees the primary is
  /// dark enough for white.
  Color get onPrimary => Colors.white;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gradientStart, primary],
  );

  static Color _withLightness(
    HSLColor hsl,
    double lightness, {
    double? saturation,
  }) => hsl
      .withLightness(lightness.clamp(0.0, 1.0))
      .withSaturation((saturation ?? hsl.saturation).clamp(0.0, 1.0))
      .toColor();

  /// Darkens [c] until white text on it reaches a 3:1 contrast, so a client
  /// that picks a very light brand colour cannot make buttons unreadable or
  /// invisible on the white surfaces.
  static Color _legibleOnWhite(Color c) {
    var hsl = HSLColor.fromColor(c);
    for (var i = 0; i < 40 && hsl.toColor().computeLuminance() > 0.30; i++) {
      hsl = hsl.withLightness((hsl.lightness - 0.03).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  /// Darkens [c] until it reaches a 4.5:1 contrast on the ivory background,
  /// the bar for small text.
  static Color _readableOnLight(Color c) {
    var hsl = HSLColor.fromColor(c);
    for (var i = 0; i < 40 && hsl.toColor().computeLuminance() > 0.16; i++) {
      hsl = hsl.withLightness((hsl.lightness - 0.03).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  /// UI-component contrast bar (WCAG 1.4.11) for the accent on [primary].
  static const _minAccentContrast = 3.0;

  /// Secondary text / inactive icons on [primary]: a white tint that still
  /// reads clearly. Starts at the design's 62% blend and lightens until it
  /// reaches 85% of white's own contrast (capped at 4.5:1), so a mid-bright
  /// primary like green doesn't wash inactive tabs out while navy keeps its
  /// softer tone.
  static Color _mutedOn(Color primary) {
    final target = math.min(4.5, _contrast(Colors.white, primary) * 0.85);
    var t = 0.62;
    var c = Color.lerp(primary, Colors.white, t)!;
    while (t < 1 && _contrast(c, primary) < target) {
      t = math.min(1, t + 0.01);
      c = Color.lerp(primary, Colors.white, t)!;
    }
    return c;
  }

  static Color _accentOn(Color primary, Color secondary) {
    final lighter = secondary.computeLuminance() > primary.computeLuminance();
    return lighter && _contrast(secondary, primary) >= _minAccentContrast
        ? secondary
        : Colors.white;
  }

  /// WCAG contrast ratio between two opaque colours (1 to 21).
  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  static Color _onColor(Color c) =>
      c.computeLuminance() > 0.5 ? const Color(0xFF0F172A) : Colors.white;

  @override
  BrandColors copyWith({
    Color? primary,
    Color? primaryDark,
    Color? primaryLight,
    Color? primarySoft,
    Color? secondary,
    Color? onSecondary,
    Color? secondaryText,
    Color? secondarySoft,
    Color? primaryRaised,
    Color? onPrimaryMuted,
    Color? onPrimaryAccent,
    Color? gradientStart,
  }) => BrandColors(
    primary: primary ?? this.primary,
    primaryDark: primaryDark ?? this.primaryDark,
    primaryLight: primaryLight ?? this.primaryLight,
    primarySoft: primarySoft ?? this.primarySoft,
    secondary: secondary ?? this.secondary,
    onSecondary: onSecondary ?? this.onSecondary,
    secondaryText: secondaryText ?? this.secondaryText,
    secondarySoft: secondarySoft ?? this.secondarySoft,
    primaryRaised: primaryRaised ?? this.primaryRaised,
    onPrimaryMuted: onPrimaryMuted ?? this.onPrimaryMuted,
    onPrimaryAccent: onPrimaryAccent ?? this.onPrimaryAccent,
    gradientStart: gradientStart ?? this.gradientStart,
  );

  @override
  BrandColors lerp(ThemeExtension<BrandColors>? other, double t) {
    if (other is! BrandColors) return this;
    return BrandColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      onSecondary: Color.lerp(onSecondary, other.onSecondary, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      secondarySoft: Color.lerp(secondarySoft, other.secondarySoft, t)!,
      primaryRaised: Color.lerp(primaryRaised, other.primaryRaised, t)!,
      onPrimaryMuted: Color.lerp(onPrimaryMuted, other.onPrimaryMuted, t)!,
      onPrimaryAccent: Color.lerp(onPrimaryAccent, other.onPrimaryAccent, t)!,
      gradientStart: Color.lerp(gradientStart, other.gradientStart, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BrandColors &&
      other.primary == primary &&
      other.primaryDark == primaryDark &&
      other.primaryLight == primaryLight &&
      other.primarySoft == primarySoft &&
      other.secondary == secondary &&
      other.onSecondary == onSecondary &&
      other.secondaryText == secondaryText &&
      other.secondarySoft == secondarySoft &&
      other.primaryRaised == primaryRaised &&
      other.onPrimaryMuted == onPrimaryMuted &&
      other.onPrimaryAccent == onPrimaryAccent &&
      other.gradientStart == gradientStart;

  @override
  int get hashCode => Object.hash(
    primary,
    primaryDark,
    primaryLight,
    primarySoft,
    secondary,
    onSecondary,
    secondaryText,
    secondarySoft,
    primaryRaised,
    onPrimaryMuted,
    onPrimaryAccent,
    gradientStart,
  );
}

extension BrandContext on BuildContext {
  /// Institute colours; the SkoolzStar defaults when no brand is applied (e.g.
  /// in isolated widget tests).
  BrandColors get brand =>
      Theme.of(this).extension<BrandColors>() ?? BrandColors.fallback;
}

/// `#RRGGBB`, `RRGGBB` or `#RGB` → opaque [Color]; `null` for anything else
/// (including alpha forms, which the backend does not promise).
Color? parseHexColor(String? raw) {
  var hex = raw?.trim() ?? '';
  if (hex.startsWith('#')) hex = hex.substring(1);
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length != 6) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}
