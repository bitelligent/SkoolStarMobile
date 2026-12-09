import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Status-bar styles shared by the screens.
abstract final class AppSystemUi {
  /// Dark icons for light surfaces (the tab shells and plain top bars).
  /// Without it the white style of the login / splash screens lingers and the
  /// clock disappears on a white background.
  static const onLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark, // Android
    statusBarBrightness: Brightness.light, // iOS
  );

  /// Light icons for dark (navy) headers.
  static const onDark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // Android
    statusBarBrightness: Brightness.dark, // iOS
  );
}
