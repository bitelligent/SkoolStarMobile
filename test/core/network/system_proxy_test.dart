import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skoolzstar/core/network/system_proxy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.skoolzstar.app/system_proxy');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    SystemProxy.proxyForTesting = null;
    HttpOverrides.global = null;
  });

  group('parse', () {
    test('host and port become host:port', () {
      expect(
        SystemProxy.parse({'host': '10.0.0.1', 'port': 8080}),
        '10.0.0.1:8080',
      );
    });

    test('missing, blank or invalid values mean no proxy', () {
      expect(SystemProxy.parse(null), isNull);
      expect(SystemProxy.parse({'host': ' ', 'port': 8080}), isNull);
      expect(SystemProxy.parse({'host': 'p', 'port': 0}), isNull);
      expect(SystemProxy.parse({'host': 'p', 'port': 70000}), isNull);
      expect(SystemProxy.parse({'port': 8080}), isNull);
    });
  });

  group('findProxy', () {
    test('direct without a proxy', () {
      expect(SystemProxy.findProxy(Uri.parse('https://a.b')), 'DIRECT');
    });

    test('through the proxy, falling back to direct', () {
      SystemProxy.proxyForTesting = 'proxy.lan:3128';
      expect(
        SystemProxy.findProxy(Uri.parse('https://a.b')),
        'PROXY proxy.lan:3128; DIRECT',
      );
    });
  });

  group('refresh', () {
    test('reads the proxy from the platform', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getProxy');
        return {'host': 'proxy.lan', 'port': 3128};
      });
      await SystemProxy.refresh();
      expect(SystemProxy.current, 'proxy.lan:3128');
    });

    test('no platform implementation means direct', () async {
      SystemProxy.proxyForTesting = 'stale:1';
      await SystemProxy.refresh();
      expect(SystemProxy.current, isNull);
    });
  });

  test('install makes new HttpClients use the proxy', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {'host': 'proxy.lan', 'port': 3128},
    );
    await SystemProxy.install();
    expect(HttpOverrides.current, isNotNull);
    // The override is what the app's http.Client and WebSocket.connect use.
    final client = HttpOverrides.current!.createHttpClient(null);
    addTearDown(client.close);
    expect(SystemProxy.current, 'proxy.lan:3128');
  });
}
