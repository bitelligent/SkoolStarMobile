import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:skoolzstar/core/push/local_notifications.dart';
import 'package:skoolzstar/core/push/push_data.dart';
import 'package:skoolzstar/data/repositories/device_token_repository.dart';

// firebase_messaging 17 deprecates the registration-token API (getToken,
// onTokenRefresh, deleteToken) in favour of FID registration, which needs a
// native opt-in and a backend that targets FIDs. The Skoolz Star backend
// sends to registration tokens through the Admin SDK, so the token API is
// used on purpose until the backend moves.
// ignore_for_file: deprecated_member_use

/// Owns Firebase Cloud Messaging and the local banners.
///
/// The backend sends every push with a `notification` block, so the OS draws
/// it while the app is in the background or closed; the app only has to:
///
/// | State                 | Hook                                   |
/// | --------------------- | -------------------------------------- |
/// | foreground            | `onMessage` → local banner             |
/// | foreground, tapped    | local notification response            |
/// | background, tapped    | `onMessageOpenedApp`                   |
/// | terminated, tapped    | `getInitialMessage` (+ local launch)   |
///
/// Taps are queued on [taps] (single subscriber, buffered), so a tap that
/// cold-starts the app waits until the app is ready to navigate.
///
/// When Firebase is not configured (no google-services.json /
/// GoogleService-Info.plist yet) the service is inert and the rest of the app
/// works as before.
class PushNotificationService {
  PushNotificationService._({
    required bool enabled,
    FirebaseMessaging? messaging,
    LocalNotifications? local,
  }) : _enabled = enabled,
       _messaging = messaging,
       _local = local;

  /// A service that does nothing (Firebase unavailable, tests).
  PushNotificationService.disabled() : this._(enabled: false);

  /// Initialises Firebase and the listeners. Call once in `main`, after
  /// `WidgetsFlutterBinding.ensureInitialized()`. Never throws.
  static Future<PushNotificationService> create() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return PushNotificationService.disabled();
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    } on Object catch (e) {
      debugPrint('Push notifications disabled: Firebase not configured ($e)');
      return PushNotificationService.disabled();
    }
    final service = PushNotificationService._(
      enabled: true,
      messaging: FirebaseMessaging.instance,
      local: LocalNotifications(),
    );
    await service._init();
    return service;
  }

  final bool _enabled;
  final FirebaseMessaging? _messaging;
  final LocalNotifications? _local;

  bool get enabled => _enabled;

  // Not broadcast: events are held until the app subscribes.
  final _taps = StreamController<PushData>();
  final _received = StreamController<PushData>.broadcast();

  /// Notifications the user tapped, in any app state.
  Stream<PushData> get taps => _taps.stream;

  /// Pushes that arrived while the app was in the foreground (refresh the
  /// badge, the open list, ...).
  Stream<PushData> get received => _received.stream;

  final List<StreamSubscription<Object?>> _subs = [];
  StreamSubscription<String>? _refreshSub;

  DeviceTokenRepository? _tokens;
  bool Function() _isSignedIn = () => false;

  /// Last token the backend accepted in this run (null → register again).
  String? _registeredToken;
  Future<void>? _syncing;

  Future<void> _init() async {
    final messaging = _messaging!;
    final local = _local!;

    PushData? launchedBy;
    try {
      launchedBy = await local.init(onTap: _taps.add);
    } on Object catch (e) {
      debugPrint('Local notifications unavailable: $e');
    }

    // iOS: the app draws its own banner in the foreground (as on Android), so
    // the OS must not present the remote one too, or the user gets two.
    await _guard(
      () => messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      ),
    );

    _subs
      ..add(FirebaseMessaging.onMessage.listen(_onForegroundMessage))
      ..add(
        FirebaseMessaging.onMessageOpenedApp.listen(
          (m) => _taps.add(PushData.fromMap(m.data)),
        ),
      );

    // Both platforms: a push tapped while the app was terminated.
    final initial = await _guard(messaging.getInitialMessage);
    if (initial != null) launchedBy = PushData.fromMap(initial.data);
    if (launchedBy != null) _taps.add(launchedBy);
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    final data = PushData.fromMap(message.data);
    _received.add(data);
    final n = message.notification;
    final title = n?.title ?? '';
    final body = n?.body ?? '';
    if (title.isEmpty && body.isEmpty) return;
    await _guard(
      () => _local!.show(
        id: _bannerId(data, message),
        title: title,
        body: body,
        data: data,
      ),
    );
  }

  /// Stable per notification, so a repeated delivery replaces its banner.
  static int _bannerId(PushData data, RemoteMessage m) {
    final id = int.tryParse(data.notificationId ?? '');
    if (id != null) return id & 0x7fffffff;
    return (m.messageId ?? '${m.sentTime ?? DateTime.now()}').hashCode &
        0x7fffffff;
  }

  // ─── Device token ─────────────────────────────────────────────────

  /// Connects the token lifecycle to the session. [isSignedIn] is read
  /// whenever a token needs (re-)registering.
  void attach({
    required DeviceTokenRepository tokens,
    required bool Function() isSignedIn,
  }) {
    _tokens = tokens;
    _isSignedIn = isSignedIn;
  }

  /// Call after every successful login and on start with a restored session:
  /// asks for permission (once; later calls are no-ops for the OS) and
  /// registers the token with the backend.
  Future<void> onSignedIn() async {
    if (!_enabled) return;
    final messaging = _messaging!;
    await _guard(messaging.requestPermission);
    _refreshSub ??= messaging.onTokenRefresh.listen((token) {
      _registeredToken = null;
      unawaited(_register(token));
    });
    _registeredToken = null; // a new login registers again
    await syncToken();
  }

  /// Registers the current token if this run has not done so yet (e.g. the
  /// earlier attempt was offline). Cheap; safe to call on every resume.
  Future<void> syncToken() {
    if (!_enabled || !_isSignedIn()) return Future.value();
    return _syncing ??= () async {
      try {
        final token = await _currentToken();
        // Debug builds only: lets a developer send a test message from the
        // Firebase Console (the API log redacts tokens).
        if (kDebugMode && token != null) debugPrint('FCM token: $token');
        if (token != null && token != _registeredToken) await _register(token);
      } finally {
        _syncing = null;
      }
    }();
  }

  Future<void> _register(String token) async {
    final repo = _tokens;
    if (repo == null || !_isSignedIn()) return;
    final platform = defaultTargetPlatform == TargetPlatform.iOS
        ? PushPlatform.ios
        : PushPlatform.android;
    try {
      await repo.register(token, platform);
      _registeredToken = token;
    } on Object catch (e) {
      debugPrint('Device token registration failed: $e');
    }
  }

  /// Call on logout while the access token is still valid: removes this
  /// device from the backend and invalidates the FCM token, so no further
  /// pushes for this account reach the phone. Never throws.
  Future<void> onSigningOut() async {
    if (!_enabled) return;
    final messaging = _messaging!;
    await _refreshSub?.cancel();
    _refreshSub = null;
    final token = _registeredToken ?? await _guard<String?>(messaging.getToken);
    _registeredToken = null;
    final repo = _tokens;
    if (token != null && repo != null) {
      await _guard(
        () => repo.remove(token).timeout(const Duration(seconds: 8)),
      );
    }
    // Even if the server call failed, the old token stops working.
    await _guard(messaging.deleteToken);
  }

  Future<String?> _currentToken() async {
    final messaging = _messaging!;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // getToken fails until APNs has handed the device token over.
      for (var i = 0; i < 10; i++) {
        if (await _guard(messaging.getAPNSToken) != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 600));
      }
    }
    return _guard<String?>(messaging.getToken);
  }

  static Future<T?> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on Object catch (e) {
      debugPrint('Push: $e');
      return null;
    }
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _refreshSub?.cancel();
    await _taps.close();
    await _received.close();
  }
}
