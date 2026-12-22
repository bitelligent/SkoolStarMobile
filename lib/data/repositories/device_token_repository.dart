import 'package:skoolzstar/core/network/api_client.dart';
import 'package:skoolzstar/core/network/api_endpoints.dart';

/// Platform name the backend expects (lowercase).
enum PushPlatform { android, ios }

/// Keeps the backend's copy of this device's FCM token. Tokens belong to the
/// user account (not a role/context); registering the same token again is
/// safe and moves it to whoever is signed in.
abstract interface class DeviceTokenRepository {
  Future<void> register(String token, PushPlatform platform);

  /// Needs a still-valid access token: call before the session is cleared.
  Future<void> remove(String token);
}

class DeviceTokenRepositoryImpl implements DeviceTokenRepository {
  const DeviceTokenRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<void> register(String token, PushPlatform platform) => _api.post(
    ApiEndpoints.deviceTokens,
    body: {'token': token, 'platform': platform.name},
  );

  // Body is mandatory; the server only deletes the caller's own token.
  @override
  Future<void> remove(String token) =>
      _api.delete(ApiEndpoints.deviceTokens, body: {'token': token});
}
