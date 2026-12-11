import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/avatar_circle.dart';
import 'package:skoolzstar/core/widgets/brand_marks.dart';

/// The dark hero card (greeting banner, LIVE NOW, profile header): navy with
/// a whisper of gradient and a faint gold ring, radius 24.
class AppGradientHero extends StatelessWidget {
  const AppGradientHero({
    required this.child,
    this.gradient,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.radius,
    this.glowColor,
    super.key,
  });

  final Widget child;
  final LinearGradient? gradient;
  final EdgeInsetsGeometry padding;
  final BorderRadius? radius;

  /// Colour of the decorative ring; gold by default.
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    final g = gradient ?? context.brand.gradient;
    final r = radius ?? BorderRadius.circular(AppRadius.xxl);
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(gradient: g, borderRadius: r),
      child: Stack(
        children: [
          // Decorative ring, as on the sign-in header.
          Positioned(
            right: -60,
            top: -70,
            child: IgnorePointer(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (glowColor ?? context.brand.onPrimaryAccent)
                        .withValues(
                          alpha: 0.18,
                        ),
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Avatar inside a hero card (the profile header): white disc with the
/// initials in the brand colour.
class HeroAvatar extends StatelessWidget {
  const HeroAvatar({
    required this.name,
    this.imageUrl,
    this.size = 64,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Solid white disc with initials in the brand colour: readable on any
    // school's primary, since that is guaranteed dark enough for white.
    return AvatarCircle(
      imageUrl: imageUrl,
      name: name,
      size: size,
      background: Colors.white,
      foreground: context.brand.primary,
    );
  }
}

/// Soft white tag with a star, for a role line inside a hero card:
/// "FATHER · AIMS ACADEMY".
class HeroTag extends StatelessWidget {
  const HeroTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BrandStar(size: 9, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.eyebrow.copyWith(
                color: Colors.white,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
