import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Debug-only HTTP logging with secrets redacted.
class ApiLogger {
  const ApiLogger();

  static const _sensitiveKeys = {
    'password',
    'currentpassword',
    'newpassword',
    'confirmnewpassword',
    'oldpassword',
    'accesstoken',
    'refreshtoken',
    'token',
    // A whole PDF; far too big to log.
    'pdfbase64',
    'authorization',
  };

  /// Emailed sign-in codes. Other `code` values (subject codes, error codes)
  /// stay readable.
  static final _signInCode = RegExp(r'^\d{6}$');

  static bool _isSensitive(Object? key, Object? value) {
    final name = '$key'.toLowerCase();
    return _sensitiveKeys.contains(name) ||
        (name == 'code' && _signInCode.hasMatch('$value'));
  }

  void request(String method, Uri url, Object? body) {
    if (!kDebugMode) return;
    developer.log(
      '→ $method $url${body == null ? '' : '\n${_pretty(body)}'}',
      name: 'API',
    );
  }

  void response(String method, Uri url, int status, String body) {
    if (!kDebugMode) return;
    Object? decoded;
    try {
      decoded = body.isEmpty ? null : jsonDecode(body);
    } on FormatException {
      decoded = body;
    }
    developer.log(
      '← $status $method $url${decoded == null ? '' : '\n${_pretty(decoded)}'}',
      name: 'API',
    );
  }

  void error(String method, Uri url, Object error) {
    if (!kDebugMode) return;
    developer.log('✗ $method $url → $error', name: 'API');
  }

  String _pretty(Object value) =>
      const JsonEncoder.withIndent('  ').convert(_redact(value));

  Object? _redact(Object? value) {
    if (value is Map) {
      return {
        for (final e in value.entries)
          e.key: _isSensitive(e.key, e.value) ? '***' : _redact(e.value),
      };
    }
    if (value is List) return value.map(_redact).toList();
    return value;
  }
}
