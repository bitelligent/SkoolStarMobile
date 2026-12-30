import 'package:flutter/widgets.dart';
import 'package:skoolzstar/core/utils/keyboard.dart';

/// Closes the keyboard when the user taps anywhere that isn't itself
/// interactive. Wraps the whole navigator, so screens, sheets and dialogs all
/// behave the same; buttons and text fields still win their own taps.
class KeyboardDismisser extends StatelessWidget {
  const KeyboardDismisser({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onTap: context.dismissKeyboard,
    child: child,
  );
}

/// Drops text focus whenever a page, sheet, dialog or picker opens. Without
/// it Flutter gives the focus back on close and the keyboard pops up again,
/// e.g. after choosing a date.
class KeyboardDismissObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) FocusManager.instance.primaryFocus?.unfocus();
  }
}
