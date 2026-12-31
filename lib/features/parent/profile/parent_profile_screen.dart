import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/app_spacing.dart';
import 'package:skoolzstar/core/theme/app_text_styles.dart';
import 'package:skoolzstar/core/theme/brand_colors.dart';
import 'package:skoolzstar/core/widgets/app_action_row.dart';
import 'package:skoolzstar/core/widgets/app_card.dart';
import 'package:skoolzstar/core/widgets/app_gradient_hero.dart';
import 'package:skoolzstar/core/widgets/app_version_label.dart';
import 'package:skoolzstar/core/widgets/accent_title.dart';
import 'package:skoolzstar/data/models/auth/app_role.dart';
import 'package:skoolzstar/data/repositories/auth_repository.dart';
import 'package:skoolzstar/features/branding/brand_context.dart';
import 'package:skoolzstar/features/parent/common/children_cubit.dart';
import 'package:skoolzstar/features/parent/profile/parent_profile_cubit.dart';
import 'package:skoolzstar/features/profile/view/profile_screen.dart'
    show confirmLogout;

class ParentProfileScreen extends StatelessWidget {
  const ParentProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthRepository>();
    final isStudent = auth.session.value.role == AppRole.student;
    final institute = auth.currentContext?.instituteName ?? '';

    return BlocBuilder<ParentProfileCubit, ParentProfileState>(
      builder: (context, state) {
        final profile = state is ParentProfileLoaded ? state.profile : null;
        final studentName = isStudent
            ? context.watch<ChildrenCubit>().state.selectedChild?.name
            : null;
        final name =
            studentName ??
            ((profile?.name.isNotEmpty ?? false)
                ? profile!.name
                : (profile?.email ?? 'Parent'));

        final content = ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const AccentTitle('My ', 'Profile'),
            const SizedBox(height: AppSpacing.md),
            AppGradientHero(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  HeroAvatar(name: name),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headingLarge.copyWith(
                            color: context.brand.onPrimary,
                          ),
                        ),
                        if (profile != null && profile.email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            profile.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        HeroTag(
                          [
                            if (profile?.relationship.isNotEmpty ?? false)
                              profile!.relationship
                            else
                              isStudent ? 'Student' : 'Parent',
                            if (institute.isNotEmpty) institute,
                          ].join(' · '),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (state is ParentProfileError) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Could not load your details. ${state.message}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.danger,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: AppActionRow(
                icon: Icons.event_busy_rounded,
                iconColor: context.brand.primary,
                label: 'Leave requests',
                subtitle: 'Ask the school for leave and track the answer',
                onTap: () => context.pushNamed(AppRoutes.parentLeave),
              ),
            ),
            if (auth.session.value.canSwitchRole) ...[
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: AppActionRow(
                  icon: Icons.swap_horiz_rounded,
                  iconColor: context.brand.primary,
                  label: 'Switch role',
                  subtitle:
                      'Use ${context.appName} as a teacher or another role',
                  onTap: () => context.push(AppRoutes.selectRolePath),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
              label: Text(
                'Log out',
                style: AppTextStyles.titleSmall.copyWith(
                  color: AppColors.danger,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
            ),
          ],
        );
        return Column(
          children: [
            Expanded(child: content),
            const AppVersionLabel(),
          ],
        );
      },
    );
  }
}
