import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wipes secure storage left behind by a previous install.
///
/// iOS keeps Keychain items after an app is deleted, so a reinstall would
/// inherit the previous user's tokens, selected child and school branding.
/// Shared preferences *are* removed on uninstall, which makes a missing marker
/// there a reliable "first launch of this install" signal.
abstract final class FreshInstallGuard {
  static const markerKey = 'install.initialised.v1';

  /// Call once in `main`, before anything reads secure storage. Never throws:
  /// a storage failure must not stop the app from starting.
  static Future<void> run({
    SharedPreferencesAsync? prefs,
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  }) async {
    final store = prefs ?? SharedPreferencesAsync();
    try {
      if (await store.getBool(markerKey) ?? false) return;
      await storage.deleteAll();
      await store.setBool(markerKey, true);
    } on Object catch (e) {
      debugPrint('Fresh-install check failed: $e');
    }
  }
}
