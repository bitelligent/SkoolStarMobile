import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:skoolzstar/app.dart';
import 'package:skoolzstar/core/network/jwt.dart';
import 'package:skoolzstar/core/network/secure_token_store.dart';
import 'package:skoolzstar/core/network/system_proxy.dart';
import 'package:skoolzstar/core/push/push_notification_service.dart';
import 'package:skoolzstar/core/storage/fresh_install_guard.dart';
import 'package:skoolzstar/core/storage/key_value_store.dart';
import 'package:skoolzstar/data/repositories/branding_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Route all HTTP/WebSocket traffic through the device proxy, if one is
  // set: Dart ignores it otherwise and the app can't reach the API on
  // proxy-only networks.
  await SystemProxy.install();

  // A reinstall on iOS still finds the old Keychain: start it signed out.
  await FreshInstallGuard.run();

  // Restore the saved session before the first frame so the router can
  // decide between login and dashboard synchronously.
  final tokenStore = SecureTokenStore();
  await tokenStore.load();

  // A saved token past its expiry can only produce a burst of 401s: drop it
  // and open on the login screen instead.
  if (isJwtExpired(tokenStore.accessToken)) await tokenStore.clear();

  // Last known institute branding, so a restored session is themed from the
  // first frame. Signed out, `BrandCubit` ignores it and shows the defaults.
  final keyValueStore = SecureKeyValueStore();
  final branding = await readCachedBranding(keyValueStore);

  // Firebase + push listeners, before the first frame so a push that
  // cold-started the app is captured. Inert when Firebase isn't configured.
  final push = await PushNotificationService.create();

  runApp(
    SkoolzStarApp(
      tokenStore: tokenStore,
      keyValueStore: keyValueStore,
      initialBranding: branding,
      push: push,
    ),
  );
}
