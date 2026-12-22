import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:skoolzstar/core/push/push_data.dart';

/// Shows a banner for pushes that arrive while the app is open (neither OS
/// draws one then) and reports taps on those banners.
class LocalNotifications {
  LocalNotifications({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Must match `default_notification_channel_id` in AndroidManifest.xml, so
  /// background pushes drawn by FCM land in the same heads-up channel.
  static const channel = AndroidNotificationChannel(
    'skoolzstar_default',
    'General',
    description: 'Messages, feedback and leave updates',
    importance: Importance.high,
  );

  /// Drawable name (res/drawable/ic_notification.xml): white silhouette.
  static const _icon = 'ic_notification';

  final FlutterLocalNotificationsPlugin _plugin;

  /// Creates the Android channel and starts listening for taps. Returns the
  /// payload of the banner that launched the app from a terminated state, if
  /// any.
  Future<PushData?> init({required void Function(PushData data) onTap}) async {
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        // Permission is asked once, through FirebaseMessaging, after login.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final data = decode(response.payload);
        if (data != null) onTap(data);
      },
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      return decode(launch?.notificationResponse?.payload);
    }
    return null;
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required PushData data,
  }) => _plugin.show(
    id: id,
    title: title,
    body: body,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.high,
        priority: Priority.high,
        icon: _icon,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
        presentBadge: true,
      ),
    ),
    payload: jsonEncode(data.toMap()),
  );

  @visibleForTesting
  static PushData? decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final map = jsonDecode(payload);
      return map is Map<String, dynamic> ? PushData.fromMap(map) : null;
    } on Object {
      return null;
    }
  }
}
