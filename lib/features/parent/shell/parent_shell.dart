import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:skoolzstar/core/router/app_routes.dart';
import 'package:skoolzstar/core/theme/app_colors.dart';
import 'package:skoolzstar/core/theme/system_ui.dart';
import 'package:skoolzstar/core/widgets/app_bottom_nav.dart';
import 'package:skoolzstar/core/widgets/back_to_home_scope.dart';
import 'package:skoolzstar/features/notifications/widgets/notification_bell.dart';
import 'package:skoolzstar/features/parent/common/child_gate.dart';
import 'package:skoolzstar/features/parent/common/child_switcher_header.dart';

/// Frame of the parent module: the always-visible child switcher on top, the
/// current tab in the middle and the bottom navigation.
///
/// The switcher lives here, above the tab navigator, so it stays put while
/// moving between tabs and every tab reacts to the selected child.
class ParentShell extends StatelessWidget {
  const ParentShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppSystemUi.onLight,
      child: BackToHomeScope(
        navigationShell: navigationShell,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              ChildSwitcherHeader(
                trailing: NotificationBell(
                  onTap: () => context.push(AppRoutes.parentNotificationsPath),
                ),
              ),
              // The header already handled the status bar: screens below it (the
              // chat screen uses its own SafeArea) must not pad for it again.
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: ChildGate(builder: (_) => navigationShell),
                ),
              ),
            ],
          ),
          bottomNavigationBar: AppBottomNav(
            currentIndex: navigationShell.currentIndex,
            onTap: _onTap,
            items: AppBottomNav.parentItems,
          ),
        ),
      ),
    );
  }
}
