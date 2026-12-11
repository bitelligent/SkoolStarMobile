import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';

/// White rounded surface used everywhere for grouping content: a 1px line
/// border on the ivory page, no shadow (the design's flat paper look).
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.onTap,
    this.borderColor,
    this.borderRadius,
    this.background,
    this.showShadow = true,
    this.showBorder = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? borderColor;
  final BorderRadius? borderRadius;
  final Color? background;
  final bool showShadow;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(AppRadius.xl);
    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: background ?? AppColors.surface,
        borderRadius: radius,
        border: showBorder
            ? Border.all(color: borderColor ?? AppColors.border)
            : null,
        boxShadow: showShadow ? AppShadows.cardSoft : null,
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: card,
      ),
    );
  }
}

/// Card with a coloured left accent stripe — used for session cards,
/// highlighted rows, period markers.
class AccentCard extends StatelessWidget {
  const AccentCard({
    required this.child,
    required this.accentColor,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.margin,
    this.onTap,
    this.stripeWidth = 4,
    super.key,
  });

  final Widget child;
  final Color accentColor;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double stripeWidth;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      margin: margin,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: stripeWidth, color: accentColor),
            Expanded(
              child: Padding(padding: padding, child: child),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return body;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: body,
      ),
    );
  }
}

/// Full-width section title (serif title + optional trailing action).
class AppSectionTitle extends StatelessWidget {
  const AppSectionTitle({required this.title, this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: AppTextStyles.headingMedium),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
