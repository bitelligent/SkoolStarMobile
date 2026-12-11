import 'package:flutter/material.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';

/// Serif title whose last part is set in the accent italic: "My *profile*",
/// "Note to *parents*". [lead] keeps its trailing space if it needs one.
class AccentTitle extends StatelessWidget {
  const AccentTitle(this.lead, this.accent, {this.style, super.key});

  final String lead;
  final String accent;

  /// Defaults to [AppTextStyles.displayMedium] (screen titles).
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppTextStyles.displayMedium;
    return Text.rich(
      TextSpan(
        text: lead,
        children: [
          TextSpan(
            text: accent,
            style: base.accent(context.brand.secondaryText),
          ),
        ],
      ),
      style: base,
    );
  }
}
