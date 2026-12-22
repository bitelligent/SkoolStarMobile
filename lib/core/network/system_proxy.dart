import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Makes every `dart:io` connection (REST, SignalR, network images) honour
/// the device's HTTP proxy.
///
/// Dart's [HttpClient] ignores the proxy configured in Android's Wi-Fi /
/// global settings, so on a network that only lets traffic out through a
/// proxy the app fails while the browser works. The host reads the proxy
/// through a platform channel; [findProxy] routes through it and falls back
/// to a direct connection if the proxy is unreachable.
class SystemProxy {
  SystemProxy._();

  static const MethodChannel _channel = MethodChannel(
    'com.skoolzstar.app/system_proxy',
  );

  /// `host:port`, or null for a direct connection.
  static String? _proxy;

  /// The proxy in use, for logging and tests.
  static String? get current => _proxy;

  static _ResumeObserver? _observer;

  /// Reads the proxy now, installs the [HttpOverrides] and re-reads the
  /// proxy whenever the app returns to the foreground (the user may have
  /// switched networks). Never throws: without a proxy the app connects
  /// directly, exactly as before.
  static Future<void> install() async {
    HttpOverrides.global = _ProxyHttpOverrides();
    await refresh();
    if (_observer == null) {
      _observer = _ResumeObserver();
      WidgetsBinding.instance.addObserver(_observer!);
    }
  }

  /// Re-reads the device proxy from the host platform.
  static Future<void> refresh() async {
    try {
      final result = await _channel
          .invokeMapMethod<String, Object?>('getProxy')
          .timeout(const Duration(seconds: 2));
      _proxy = parse(result);
    } on Object {
      // No host implementation (iOS, tests) or a platform error: go direct.
      _proxy = null;
    }
  }

  /// `{host, port}` from the platform → `host:port`, or null when unset.
  @visibleForTesting
  static String? parse(Map<String, Object?>? result) {
    if (result == null) return null;
    final host = result['host'];
    final port = result['port'];
    if (host is! String || host.trim().isEmpty) return null;
    if (port is! int || port <= 0 || port > 65535) return null;
    return '${host.trim()}:$port';
  }

  @visibleForTesting
  static set proxyForTesting(String? value) => _proxy = value;

  /// [HttpClient.findProxy] callback.
  static String findProxy(Uri uri) {
    final proxy = _proxy;
    if (proxy == null) return 'DIRECT';
    return 'PROXY $proxy; DIRECT';
  }
}

class _ProxyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)..findProxy = SystemProxy.findProxy;
}

class _ResumeObserver with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(SystemProxy.refresh());
  }
}
