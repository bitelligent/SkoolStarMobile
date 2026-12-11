import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:skoolzstar/core/storage/fresh_install_guard.dart';

class _FailingStorage extends Fake implements FlutterSecureStorage {
  @override
  Future<void> deleteAll({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw Exception('keychain locked');
}

void main() {
  const storage = FlutterSecureStorage();
  late SharedPreferencesAsync prefs;

  // What a previous install left in the Keychain.
  const leftovers = {
    'access_token': 'old-token',
    'branding.v1': '{"instituteId":8}',
  };

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    FlutterSecureStorage.setMockInitialValues(Map.of(leftovers));
  });

  test('first launch of an install wipes the old Keychain', () async {
    await FreshInstallGuard.run(prefs: prefs);

    expect(await storage.readAll(), isEmpty);
    expect(await prefs.getBool(FreshInstallGuard.markerKey), isTrue);
  });

  test('later launches keep the signed-in session', () async {
    await FreshInstallGuard.run(prefs: prefs);
    await storage.write(key: 'access_token', value: 'new-token');

    await FreshInstallGuard.run(prefs: prefs);
    expect(await storage.read(key: 'access_token'), 'new-token');
  });

  test('a reinstall (preferences wiped) starts clean again', () async {
    await FreshInstallGuard.run(prefs: prefs);
    await storage.write(key: 'access_token', value: 'new-token');

    // Uninstall: iOS drops the preferences but keeps the Keychain.
    await prefs.clear();
    await FreshInstallGuard.run(prefs: prefs);
    expect(await storage.readAll(), isEmpty);
  });

  test(
    'a storage failure never blocks start-up and retries next launch',
    () async {
      await expectLater(
        FreshInstallGuard.run(prefs: prefs, storage: _FailingStorage()),
        completes,
      );
      expect(await prefs.getBool(FreshInstallGuard.markerKey), isNull);

      await FreshInstallGuard.run(prefs: prefs);
      expect(await storage.readAll(), isEmpty);
    },
  );
}
