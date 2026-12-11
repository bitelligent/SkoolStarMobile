// App Store screenshot build: the real app, signed in as a parent of a
// fictional tuition centre, fed by an in-process fake API (no network, no
// real accounts). Default SkoolzStar branding. Not part of the shipped app.
//
//   flutter run -t tool/store_demo/demo_main.dart \
//     --dart-define=API_BASE_URL=http://127.0.0.1:8765
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:skoolzstar/app.dart';
import 'package:skoolzstar/core/network/token_store.dart';
import 'package:skoolzstar/core/storage/key_value_store.dart';

import 'demo_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await _serveRealtime();
  final data = DemoData(DateTime.now());
  final tokens = InMemoryTokenStore();
  await tokens.save(accessToken: 'demo-token');
  await tokens.saveContext(jsonEncode(data.context));
  await tokens.saveContexts(jsonEncode([data.context]));

  runApp(
    SkoolzStarApp(
      tokenStore: tokens,
      keyValueStore: InMemoryKeyValueStore(),
      httpClient: MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        final body = data.respond(request);
        if (body == DemoData.unknown) {
          // ignore: avoid_print
          print('DEMO unhandled ${request.method} ${request.url}');
        }
        return http.Response(
          jsonEncode(body == DemoData.unknown ? <Object>[] : body),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    ),
  );
}

/// SignalR record separator.
const _sep = '\u001e';

/// A do-nothing chat hub on the API origin, so the app shows its normal
/// "connected" state instead of a reconnecting banner. Answers negotiate,
/// the handshake, pings and invocations; never pushes anything.
Future<void> _serveRealtime() async {
  final origin = Uri.parse(
    const String.fromEnvironment('API_BASE_URL', defaultValue: ''),
  );
  if (origin.host != '127.0.0.1') return;
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    origin.port,
  );
  server.listen((request) async {
    if (request.uri.path.endsWith('/negotiate')) {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({'connectionId': 'demo', 'connectionToken': 'demo'}),
        );
      await request.response.close();
      return;
    }
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    var shookHands = false;
    socket.listen((Object? data) {
      if (data is! String) return;
      for (final frame in data.split(_sep).where((f) => f.isNotEmpty)) {
        if (!shookHands) {
          shookHands = true;
          socket.add('{}$_sep');
          continue;
        }
        final json = jsonDecode(frame) as Map<String, dynamic>;
        switch (json['type']) {
          case 6:
            socket.add('{"type":6}$_sep');
          case 1 when json['invocationId'] != null:
            socket.add(
              '${jsonEncode({'type': 3, 'invocationId': json['invocationId'], 'result': null})}$_sep',
            );
        }
      }
    });
  });
}
