import 'dart:convert';

import 'package:http/http.dart' as http;

import 'cookie_store.dart';
import 'alert.dart';
import 'schedule.dart';
import 'trip.dart';
import 'trip_detail.dart';

/// A failed call. [key] is the API's stable error key (`UNAUTHORIZED`, ...) or Better Auth's code
/// (`INVALID_OTP`, ...); match on it, show [message] to people.
class ApiException implements Exception {
  const ApiException(this.status, this.message, {this.key});

  final int status;
  final String message;
  final String? key;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => 'ApiException($status, $key, $message)';
}

/// The Sinbad API for the guide and traveler app.
class SinbadApi {
  SinbadApi({
    required this.baseUrl,
    required http.Client client,
    required CookieStore cookies,
  }) : _client = client,
       _cookies = cookies;

  final String baseUrl;
  final http.Client _client;
  final CookieStore _cookies;

  /// Better Auth's expo plugin trusts the app by this origin (`trustedOrigins` has "sinbad://").
  static const _appOrigin = 'sinbad://';

  /// D12/T2b: the same "sent" answer whether or not the address is on a trip.
  ///
  /// [captchaToken] is a Cloudflare Turnstile token (single use). The deployed API refuses a
  /// code request without one; a local `pnpm dev` with `CAPTCHA_OFF=1` doesn't need it.
  Future<void> requestCode(String email, {String? captchaToken}) => _post(
    '/api/auth/email-otp/send-verification-otp',
    {'email': email, 'type': 'sign-in'},
    extraHeaders: {'x-captcha-response': ?captchaToken},
  );

  Future<void> signIn(String email, String code) =>
      _post('/api/auth/sign-in/email-otp', {'email': email, 'otp': code});

  Future<List<Trip>> myTrips() async {
    final body = await _get('/api/me/trips') as Map<String, dynamic>;
    return [
      for (final t in body['trips'] as List)
        Trip.fromJson(t as Map<String, dynamic>),
    ];
  }

  Future<TripDetail> trip(String tripId) async => TripDetail.fromJson(
    await _get('/api/trips/$tripId') as Map<String, dynamic>,
  );

  /// One day of the schedule; without [day]: today during the trip, else day 1.
  Future<DaySchedule> daySchedule(String tripId, {int? day}) async =>
      DaySchedule.fromJson(
        await _get(
              '/api/trips/$tripId/schedule${day == null ? '' : '?day=$day'}',
            )
            as Map<String, dynamic>,
      );

  Future<List<TripAlert>> alerts(String tripId) async {
    final body =
        await _get('/api/trips/$tripId/alerts') as Map<String, dynamic>;
    return [
      for (final a in body['alerts'] as List)
        TripAlert.fromJson(a as Map<String, dynamic>),
    ];
  }

  /// A traveler has opened an alert (204).
  Future<void> markAlertSeen(String tripId, String alertId) =>
      _post('/api/trips/$tripId/alerts/$alertId/seen', const {});

  Future<bool> hasSession() async => (await _cookies.read()).isNotEmpty;

  Future<void> signOut() async {
    try {
      await _post('/api/auth/sign-out', const {});
    } on ApiException {
      // Already signed out on the server; clearing the phone is what matters.
    } finally {
      await _cookies.clear();
    }
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final cookies = await _cookies.read();
    return {
      'expo-origin': _appOrigin,
      'accept': 'application/json',
      if (json) 'content-type': 'application/json',
      if (cookies.isNotEmpty)
        'cookie': cookies.entries.map((e) => '${e.key}=${e.value}').join('; '),
    };
  }

  Future<Object?> _get(String path) async {
    final response = await _client.get(
      Uri.parse('$baseUrl$path'),
      headers: await _headers(),
    );
    return _decode(response);
  }

  Future<Object?> _post(
    String path,
    Map<String, Object?> body, {
    Map<String, String> extraHeaders = const {},
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl$path'),
      headers: {...await _headers(json: true), ...extraHeaders},
      body: jsonEncode(body),
    );
    await _storeCookies(response);
    return _decode(response);
  }

  Object? _decode(http.Response response) {
    final text = utf8.decode(response.bodyBytes);
    Object? json;
    if (text.isNotEmpty) {
      try {
        json = jsonDecode(text);
      } on FormatException {
        json = null;
      }
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    final map = json is Map<String, dynamic> ? json : const <String, dynamic>{};
    throw ApiException(
      response.statusCode,
      (map['message'] as String?) ??
          'Something went wrong (${response.statusCode})',
      key: (map['key'] ?? map['code'])?.toString(),
    );
  }

  /// Keeps `name=value` of every cookie the server set; an empty value (a sign-out) removes it.
  Future<void> _storeCookies(http.Response response) async {
    final header = response.headers['set-cookie'];
    if (header == null || header.isEmpty) return;
    final cookies = await _cookies.read();
    // `http` joins several Set-Cookie headers with ", "; an Expires date has a comma too, so only
    // split where a new `name=` starts.
    for (final cookie in header.split(RegExp(r',\s*(?=[A-Za-z0-9_.\-]+=)'))) {
      final pair = cookie.split(';').first;
      final eq = pair.indexOf('=');
      if (eq <= 0) continue;
      final name = pair.substring(0, eq).trim();
      final value = pair.substring(eq + 1).trim();
      if (value.isEmpty) {
        cookies.remove(name);
      } else {
        cookies[name] = value;
      }
    }
    await _cookies.write(cookies);
  }
}
