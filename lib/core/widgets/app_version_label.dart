import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';

/// "Version 1.0.0" of the installed app, for the bottom edge of a screen.
/// Empty until known.
class AppVersionLabel extends StatefulWidget {
  const AppVersionLabel({super.key});

  @override
  State<AppVersionLabel> createState() => _AppVersionLabelState();
}

class _AppVersionLabelState extends State<AppVersionLabel> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _info,
    builder: (context, snapshot) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Text(
        snapshot.hasData ? 'Version ${snapshot.data!.version}' : '',
        textAlign: TextAlign.center,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
    ),
  );
}
