import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the session cookies live between launches. The server (Better Auth's expo plugin)
/// answers sign-in with `Set-Cookie`; a native app has no cookie jar, so we keep them ourselves.
abstract class CookieStore {
  Future<Map<String, String>> read();
  Future<void> write(Map<String, String> cookies);
  Future<void> clear();
}

class MemoryCookieStore implements CookieStore {
  Map<String, String> _cookies = {};

  @override
  Future<Map<String, String>> read() async => Map.of(_cookies);

  @override
  Future<void> write(Map<String, String> cookies) async =>
      _cookies = Map.of(cookies);

  @override
  Future<void> clear() async => _cookies = {};
}

/// Keychain on iOS, encrypted preferences on Android.
class SecureCookieStore implements CookieStore {
  SecureCookieStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'session_cookies';
  final FlutterSecureStorage _storage;

  @override
  Future<Map<String, String>> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return {};
    return Map<String, String>.from(jsonDecode(raw) as Map);
  }

  @override
  Future<void> write(Map<String, String> cookies) =>
      _storage.write(key: _key, value: jsonEncode(cookies));

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
