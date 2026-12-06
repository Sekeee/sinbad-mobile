import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sinbad_mobile/api/cookie_store.dart';
import 'package:sinbad_mobile/api/schedule.dart';
import 'package:sinbad_mobile/api/sinbad_api.dart';
import 'package:sinbad_mobile/api/trip_detail.dart';
import 'package:sinbad_mobile/app.dart';
import 'package:sinbad_mobile/format.dart';

const _tripsJson = {
  'trips': [
    {
      'id': 't1',
      'name': 'Gobi',
      'company': 'Nomad Tours',
      'role': 'guide',
      'status': 'in_progress',
      'startDate': '2026-06-12',
      'endDate': '2026-06-18',
      'days': 7,
    },
    {
      'id': 't2',
      'name': 'Khuvsgul lake',
      'company': 'Nomad Tours',
      'role': 'traveler',
      'status': 'published',
      'startDate': '2026-07-02',
      'endDate': '2026-07-06',
      'days': 5,
    },
  ],
};

Map<String, dynamic> _item({
  required String id,
  required int day,
  required String type,
  required String title,
  required String start,
  String end = '23:00',
  String? place,
  bool included = false,
  String status = 'scheduled',
  Map<String, String>? planned,
  bool changed = false,
  Map<String, dynamic> details = const {},
}) => {
  'id': id,
  'day': day,
  'type': type,
  'title': title,
  'place': place,
  'details': details,
  'included': included,
  'fixedTime': false,
  'status': status,
  'start': start,
  'end': end,
  'planned': planned,
  'changed': changed,
};

const _tripDetailJson = {
  'role': 'traveler',
  'trip': {
    'id': 't1',
    'name': 'Gobi',
    'company': 'Nomad Tours',
    'status': 'in_progress',
    'startDate': '2026-06-12',
    'endDate': '2026-06-18',
    'timezone': 'Asia/Ulaanbaatar',
    'days': 7,
    'today': 3,
    'info': {
      'meetingPoint': 'Chinggis Khaan airport, arrivals hall',
      'instructions': '  ',
    },
  },
  'guides': [
    {'userId': 'g1', 'name': 'Bold', 'phone': '+976 9911 2233'},
  ],
};

Map<String, dynamic> _scheduleJson(int day) => {
  'day': day,
  'days': 7,
  'dayEndsAt': '22:00',
  'free': <dynamic>[],
  'freeMinutes': day == 3 ? 240 : 0,
  'items': day == 3
      ? [
          _item(
            id: 'i1',
            day: 3,
            type: 'meeting',
            title: 'Meet at hotel lobby',
            start: '09:00',
            end: '10:00',
            place: 'Hotel lobby',
            details: {
              'provider': 'Gobi Jeeps',
              'providerPhone': '+976 8800 1122',
              'bring': 'Warm jacket',
            },
          ),
          _item(
            id: 'i2',
            day: 3,
            type: 'transfer',
            title: 'Drive to Khongor dunes',
            start: '10:30',
            end: '13:30',
            changed: true,
            planned: {'start': '10:00', 'end': '13:00'},
          ),
          _item(
            id: 'i3',
            day: 3,
            type: 'meal',
            title: 'Lunch at ger camp',
            start: '13:30',
            end: '14:30',
            included: true,
          ),
          _item(
            id: 'i4',
            day: 3,
            type: 'activity',
            title: 'Camel ride',
            start: '16:00',
            end: '17:30',
            status: 'cancelled',
          ),
        ]
      : day == 1
      ? [
          _item(
            id: 'f1',
            day: 1,
            type: 'flight',
            title: 'Fly to Dalanzadgad',
            start: '07:30',
            end: '09:00',
            place: 'Chinggis Khaan airport',
            details: {'provider': 'Hunnu Air'},
          ),
        ]
      : day == 2
      ? [
          _item(
            id: 's1',
            day: 2,
            type: 'stay',
            title: 'Khongor ger camp',
            start: '19:00',
            place: 'Khongor sand dunes',
          ),
        ]
      : day == 5
      ? [
          _item(
            id: 'i5',
            day: 5,
            type: 'other',
            title: 'Free morning',
            start: '10:00',
          ),
        ]
      : <dynamic>[],
};

Map<String, dynamic> _alert(
  String id,
  String kind,
  String title,
  String body, {
  required bool seen,
}) => {
  'id': id,
  'tripId': 't1',
  'companyId': 'c1',
  'kind': kind,
  'title': title,
  'body': body,
  'batchId': null,
  'pinned': false,
  'createdBy': null,
  'createdAt': DateTime.now()
      .subtract(const Duration(minutes: 10))
      .toUtc()
      .toIso8601String(),
  'seen': seen,
};

http.Response _json(
  Object body, {
  int status = 200,
  Map<String, String> headers = const {},
}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json', ...headers},
);

/// A fake server that follows the real contract: a right code sets a session cookie, and
/// `/api/me/trips` needs it.
class _FakeServer {
  _FakeServer({this.requireCaptcha = false});

  /// Like the deployed API: a code request needs a Turnstile token.
  final bool requireCaptcha;
  final requests = <http.Request>[];
  final seenAlerts = <String>{};

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    final body = request.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(request.body);
    final seen = RegExp(
      r'^/api/trips/t1/alerts/(\w+)/seen$',
    ).firstMatch(request.url.path);
    if (seen != null && request.method == 'POST') {
      seenAlerts.add(seen.group(1)!);
      return http.Response('', 204);
    }
    switch (request.url.path) {
      case '/api/auth/email-otp/send-verification-otp':
        if (requireCaptcha && request.headers['x-captcha-response'] == null) {
          return _json({
            'message': 'Missing CAPTCHA response',
            'code': 'MISSING_RESPONSE',
          }, status: 400);
        }
        return _json({'success': true});
      case '/api/auth/sign-in/email-otp':
        if (body['otp'] != '123456') {
          return _json({
            'code': 'INVALID_OTP',
            'message': 'Invalid OTP',
          }, status: 400);
        }
        return _json(
          {'token': 'x'},
          headers: {
            'set-cookie':
                'better-auth.session_token=abc.def; Max-Age=604800; Path=/; HttpOnly, '
                'better-auth.other=1; Expires=Wed, 21 Oct 2026 07:28:00 GMT; Path=/',
          },
        );
      case '/api/me/trips':
        if (!(request.headers['cookie'] ?? '').contains(
          'better-auth.session_token=abc.def',
        )) {
          return _json({
            'key': 'UNAUTHORIZED',
            'code': 10001,
            'message': 'Sign in first',
          }, status: 401);
        }
        return _json(_tripsJson);
      case '/api/trips/t1':
        return _json(_tripDetailJson);
      case '/api/trips/t1/schedule':
        final day = int.tryParse(request.url.queryParameters['day'] ?? '') ?? 3;
        return _json(_scheduleJson(day));
      case '/api/trips/t1/alerts':
        return _json({
          'alerts': [
            _alert(
              'a1',
              'schedule_change',
              'Schedule changed · Day 3',
              'Drive to Khongor dunes moved from 10:00 to 10:30.',
              seen: seenAlerts.contains('a1'),
            ),
            _alert(
              'a2',
              'announcement',
              'Announcement from Bold',
              'Lunch moves to 13:30 today.',
              seen: seenAlerts.contains('a2'),
            ),
            _alert(
              'a3',
              'info',
              'Welcome to Gobi',
              'Your guide is Bold.',
              seen: true,
            ),
          ],
        });
      case '/api/auth/sign-out':
        return _json({'success': true});
    }
    return http.Response('not found', 404);
  }
}

/// The number badge on the Trip tab's bell.
Finder _bellCount(String n) =>
    find.descendant(of: find.byKey(const Key('bell')), matching: find.text(n));

void main() {
  test('formatDateRange', () {
    expect(formatDateRange('2026-06-12', '2026-06-18'), 'Jun 12 – Jun 18');
  });

  test('dayOfTrip counts from 1 and stays within the trip', () {
    expect(dayOfTrip('2026-06-12', 7, DateTime(2026, 6, 12, 23, 59)), 1);
    expect(dayOfTrip('2026-06-12', 7, DateTime(2026, 6, 14, 0, 1)), 3);
    expect(dayOfTrip('2026-06-12', 7, DateTime(2026, 6, 18)), 7);
    expect(dayOfTrip('2026-06-12', 7, DateTime(2026, 6, 30)), 7);
    expect(dayOfTrip('2026-06-12', 7, DateTime(2026, 6, 1)), 1);
  });

  group('SinbadApi', () {
    late _FakeServer server;
    late MemoryCookieStore cookies;
    late SinbadApi api;

    setUp(() {
      server = _FakeServer();
      cookies = MemoryCookieStore();
      api = SinbadApi(
        baseUrl: 'http://api.test',
        client: MockClient(server.handle),
        cookies: cookies,
      );
    });

    test(
      'sign-in keeps the session cookies, even with a comma in Expires',
      () async {
        await api.signIn('guide@example.com', '123456');
        expect(await cookies.read(), {
          'better-auth.session_token': 'abc.def',
          'better-auth.other': '1',
        });
        expect(server.requests.single.headers['expo-origin'], 'sinbad://');
      },
    );

    test(
      'a wrong code is an ApiException with the Better Auth code and keeps no session',
      () async {
        await expectLater(
          api.signIn('guide@example.com', '000000'),
          throwsA(
            isA<ApiException>().having((e) => e.key, 'key', 'INVALID_OTP'),
          ),
        );
        expect(await api.hasSession(), isFalse);
      },
    );

    test('trips need the session; signed in they parse', () async {
      await expectLater(
        api.myTrips(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isUnauthorized,
            'unauthorized',
            isTrue,
          ),
        ),
      );
      await api.signIn('guide@example.com', '123456');
      final trips = await api.myTrips();
      expect(trips.map((t) => t.name), ['Gobi', 'Khuvsgul lake']);
      expect(trips.first.role, 'guide');
    });

    test('sign-out clears the phone even if the server fails', () async {
      await api.signIn('guide@example.com', '123456');
      final failing = SinbadApi(
        baseUrl: 'http://api.test',
        client: MockClient((_) async => http.Response('boom', 500)),
        cookies: cookies,
      );
      await failing.signOut();
      expect(await cookies.read(), isEmpty);
    });
  });

  group('SinbadApp', () {
    testWidgets('email → code → my trips, grouped, then sign out', (
      tester,
    ) async {
      final server = _FakeServer();
      final api = SinbadApi(
        baseUrl: 'http://api.test',
        client: MockClient(server.handle),
        cookies: MemoryCookieStore(),
      );
      await tester.pumpWidget(SinbadApp(api: api));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('email')),
        'guide@example.com',
      );
      await tester.tap(find.byKey(const Key('send-code')));
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('code')), '000000');
      await tester.tap(find.byKey(const Key('sign-in')));
      await tester.pumpAndSettle();
      expect(
        find.text("That code isn't right. Check it and try again."),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('code')), '123456');
      await tester.tap(find.byKey(const Key('sign-in')));
      await tester.pumpAndSettle();

      expect(find.text('My trips'), findsOneWidget);
      // Opens on Now: the trip in progress is the hero, with its day of the trip.
      expect(find.text('Gobi'), findsOneWidget);
      expect(find.textContaining(RegExp(r'^Day \d+ of 7$')), findsOneWidget);
      expect(find.text('Jun 12 – Jun 18'), findsOneWidget);
      expect(find.text('Khuvsgul lake'), findsNothing);

      await tester.tap(find.byKey(const Key('segment-upcoming')));
      await tester.pumpAndSettle();
      expect(find.text('Khuvsgul lake'), findsOneWidget);
      expect(find.text('Jul 2 – Jul 6 · 5 days'), findsOneWidget);
      expect(find.text('Traveler · Nomad Tours'), findsOneWidget);
      expect(find.text('Gobi'), findsNothing);

      await tester.tap(find.byKey(const Key('segment-past')));
      await tester.pumpAndSettle();
      expect(find.text('No past trips.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sign-out')));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('My trips'), findsNothing);
    });

    testWidgets(
      'a saved session opens My trips; an expired one goes back to sign-in',
      (tester) async {
        final server = _FakeServer();
        Future<void> launch(MemoryCookieStore cookies) async {
          final api = SinbadApi(
            baseUrl: 'http://api.test',
            client: MockClient(server.handle),
            cookies: cookies,
          );
          await tester.pumpWidget(SinbadApp(api: api));
          await tester.pumpAndSettle();
        }

        final valid = MemoryCookieStore();
        await valid.write({'better-auth.session_token': 'abc.def'});
        await launch(valid);
        expect(find.text('Gobi'), findsOneWidget);

        // A fresh app: pumping SinbadApp again would reuse the first one's State.
        await tester.pumpWidget(const SizedBox());
        final expired = MemoryCookieStore();
        await expired.write({'better-auth.session_token': 'old'});
        await launch(expired);
        expect(find.byKey(const Key('send-code')), findsOneWidget);
        expect(await expired.read(), isEmpty);
      },
    );

    testWidgets('an unreachable server says so and offers to retry', (
      tester,
    ) async {
      final cookies = MemoryCookieStore();
      await cookies.write({'better-auth.session_token': 'abc.def'});
      final api = SinbadApi(
        baseUrl: 'http://api.test',
        client: MockClient((_) async => throw http.ClientException('offline')),
        cookies: cookies,
      );
      await tester.pumpWidget(SinbadApp(api: api));
      await tester.pumpAndSettle();
      expect(
        find.text("Couldn't reach Sinbad. Check your connection."),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
    });
  });

  group('captcha (the deployed API requires a Turnstile token)', () {
    SinbadApi apiFor(_FakeServer server) => SinbadApi(
      baseUrl: 'http://api.test',
      client: MockClient(server.handle),
      cookies: MemoryCookieStore(),
    );

    test('requestCode sends the token in x-captcha-response', () async {
      final server = _FakeServer(requireCaptcha: true);
      await apiFor(server).requestCode('a@b.co', captchaToken: 'tok');
      expect(server.requests.single.headers['x-captcha-response'], 'tok');
    });

    test('without a token the API says MISSING_RESPONSE', () async {
      await expectLater(
        apiFor(_FakeServer(requireCaptcha: true)).requestCode('a@b.co'),
        throwsA(
          isA<ApiException>().having((e) => e.key, 'key', 'MISSING_RESPONSE'),
        ),
      );
    });

    testWidgets('Send code runs the check first and sends its token', (
      tester,
    ) async {
      final server = _FakeServer(requireCaptcha: true);
      await tester.pumpWidget(
        SinbadApp(api: apiFor(server), solveCaptcha: (_) async => 'tok-1'),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), 'a@b.co');
      await tester.tap(find.byKey(const Key('send-code')));
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);
      expect(server.requests.single.headers['x-captcha-response'], 'tok-1');
    });

    testWidgets('Resend code waits 45 s, then asks for a new token', (
      tester,
    ) async {
      final server = _FakeServer(requireCaptcha: true);
      var checks = 0;
      await tester.pumpWidget(
        SinbadApp(
          api: apiFor(server),
          solveCaptcha: (_) async => 'tok-${++checks}',
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), 'a@b.co');
      await tester.tap(find.byKey(const Key('send-code')));
      await tester.pumpAndSettle();

      expect(find.text('Resend code in 0:45'), findsOneWidget);
      expect(find.byKey(const Key('resend')), findsNothing);
      await tester.pump(const Duration(seconds: 20));
      expect(find.text('Resend code in 0:25'), findsOneWidget);

      await tester.pump(const Duration(seconds: 26));
      expect(find.byKey(const Key('resend')), findsOneWidget);
      await tester.tap(find.byKey(const Key('resend')));
      await tester.pump();
      await tester.pump();

      expect(server.requests.length, 2);
      expect(server.requests.last.headers['x-captcha-response'], 'tok-2');
      expect(find.text('Resend code in 0:45'), findsOneWidget);
      // Stop the countdown so the test ends cleanly.
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closing the check sends nothing and stays on Login', (
      tester,
    ) async {
      final server = _FakeServer(requireCaptcha: true);
      await tester.pumpWidget(
        SinbadApp(api: apiFor(server), solveCaptcha: (_) async => null),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('email')), 'a@b.co');
      await tester.tap(find.byKey(const Key('send-code')));
      await tester.pumpAndSettle();
      expect(server.requests, isEmpty);
      expect(find.byKey(const Key('send-code')), findsOneWidget);
    });
  });

  group('trip: Trip and Schedule tabs', () {
    Future<_FakeServer> openGobi(WidgetTester tester) async {
      final server = _FakeServer();
      final cookies = MemoryCookieStore();
      await cookies.write({'better-auth.session_token': 'abc.def'});
      await tester.pumpWidget(
        SinbadApp(
          api: SinbadApi(
            baseUrl: 'http://api.test',
            client: MockClient(server.handle),
            cookies: cookies,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trip-t1')));
      await tester.pumpAndSettle();
      return server;
    }

    test('models parse the API shapes', () {
      final day = DaySchedule.fromJson(_scheduleJson(3));
      expect(day.items.length, 4);
      expect(day.items[1].plannedStart, '10:00');
      expect(day.items[3].isCancelled, isTrue);
      expect(day.freeMinutes, 240);
      final trip = TripDetail.fromJson(_tripDetailJson);
      expect(trip.today, 3);
      expect(trip.guides.single.phone, '+976 9911 2233');
    });

    test('formatAgo', () {
      final now = DateTime(2026, 12, 6, 15, 0);
      expect(formatAgo(DateTime(2026, 12, 6, 14, 59, 40), now), 'Just now');
      expect(formatAgo(DateTime(2026, 12, 6, 14, 50), now), '10 min ago');
      expect(formatAgo(DateTime(2026, 12, 6, 13, 0), now), '2 h ago');
      expect(formatAgo(DateTime(2026, 12, 5, 23, 0), now), 'Yesterday');
      expect(formatAgo(DateTime(2026, 12, 1, 9, 0), now), 'Dec 1');
    });

    test('formatting helpers', () {
      expect(formatDay('2026-06-12', 3), 'Sun, Jun 14');
      expect(formatDuration(240), '4 h');
      expect(formatDuration(90), '1 h 30');
      expect(formatDuration(45), '45 min');
    });

    testWidgets('Trip tab: the server\'s day, today\'s items, the guide', (
      tester,
    ) async {
      await openGobi(tester);
      expect(find.text('My trip'), findsOneWidget);
      expect(find.text('Day 3 of 7'), findsOneWidget);
      expect(find.text('Jun 12 – Jun 18 · Nomad Tours'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Meet at hotel lobby'), findsOneWidget);
      expect(find.text('Lunch at ger camp'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Your guide'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Your guide'), findsOneWidget);
      expect(find.text('Bold'), findsOneWidget);
      expect(find.text('+976 9911 2233'), findsOneWidget);

      await tester.tap(find.byKey(const Key('back-to-trips')));
      await tester.pumpAndSettle();
      expect(find.text('My trips'), findsOneWidget);
    });

    testWidgets('the tab bar has Trip, Schedule, Chat and Alerts', (
      tester,
    ) async {
      await openGobi(tester);
      for (final label in ['Trip', 'Schedule', 'Chat', 'Alerts']) {
        expect(find.byKey(Key('tab-${label.toLowerCase()}')), findsOneWidget);
      }
    });

    testWidgets('Chat says it is not available yet instead of faking one', (
      tester,
    ) async {
      await openGobi(tester);
      await tester.tap(find.byKey(const Key('tab-chat')));
      await tester.pumpAndSettle();
      expect(find.text("Chat isn't here yet"), findsOneWidget);
    });

    testWidgets('the bell counts unread alerts; opening one marks it seen', (
      tester,
    ) async {
      final server = await openGobi(tester);
      // The bell on the Trip tab: 2 unread of 3.
      expect(_bellCount('2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(find.text('Schedule changed · Day 3'), findsOneWidget);
      expect(find.text('Announcement from Bold'), findsOneWidget);
      expect(find.text('10 min ago'), findsNWidgets(3));

      await tester.tap(find.byKey(const Key('alert-a1')));
      await tester.pumpAndSettle();
      expect(
        server.requests.any(
          (r) => r.method == 'POST' && r.url.path.endsWith('/alerts/a1/seen'),
        ),
        isTrue,
      );
      // Back on the Trip tab the bell now says 1.
      await tester.tap(find.byKey(const Key('tab-trip')));
      await tester.pumpAndSettle();
      expect(_bellCount('1'), findsOneWidget);
    });

    testWidgets(
      'Trip info: flights and hotel from the plan, meeting point and notes from the office',
      (tester) async {
        await openGobi(tester);
        await tester.scrollUntilVisible(
          find.byKey(const Key('tile-flights')),
          200,
        );
        await tester.tap(find.byKey(const Key('tile-flights')));
        await tester.pumpAndSettle();
        // Flights come from the flight items of every day.
        expect(find.text('Fly to Dalanzadgad'), findsOneWidget);
        expect(find.text('Hunnu Air'), findsOneWidget);
        expect(find.text('07:30'), findsOneWidget);
        expect(find.text('09:00'), findsOneWidget);

        await tester.tap(find.byKey(const Key('chip-hotel')));
        await tester.pumpAndSettle();
        expect(find.text('Khongor ger camp'), findsOneWidget);
        expect(find.text('Fly to Dalanzadgad'), findsNothing);

        await tester.tap(find.byKey(const Key('chip-meet')));
        await tester.pumpAndSettle();
        expect(
          find.text('Chinggis Khaan airport, arrivals hall'),
          findsOneWidget,
        );

        // The office left Instructions blank, so Notes says so rather than showing nothing.
        await tester.tap(find.byKey(const Key('chip-notes')));
        await tester.pumpAndSettle();
        expect(find.text('No notes yet.'), findsOneWidget);

        await tester.tap(find.byKey(const Key('info-back')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('tile-flights')), findsOneWidget);
      },
    );

    testWidgets('the guide card has Call, and Chat goes to the Chat tab', (
      tester,
    ) async {
      await openGobi(tester);
      await tester.scrollUntilVisible(find.byKey(const Key('chat-guide')), 200);
      expect(find.byKey(const Key('call-guide')), findsOneWidget);
      await tester.tap(find.byKey(const Key('chat-guide')));
      await tester.pumpAndSettle();
      expect(find.text("Chat isn't here yet"), findsOneWidget);
    });

    testWidgets('Schedule Day view: blocks by time, free gaps, items open', (
      tester,
    ) async {
      await openGobi(tester);
      await tester.tap(find.byKey(const Key('tab-schedule')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('view-day')));
      await tester.pumpAndSettle();

      expect(find.text('09:00'), findsWidgets); // hour label
      // Gaps: 10:00-10:30 before the drive, 14:30-16:00 before the camel ride.
      expect(find.text('Free · 30 min'), findsOneWidget);
      expect(find.text('Free · 1 h 30'), findsOneWidget);
      expect(find.text('Meet at hotel lobby'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);

      await tester.tap(find.byKey(const Key('block-i1')));
      await tester.pumpAndSettle();
      expect(find.text('Gobi Jeeps'), findsOneWidget);
    });

    testWidgets('an item opens its screen with what the office wrote', (
      tester,
    ) async {
      await openGobi(tester);
      await tester.tap(find.byKey(const Key('tab-schedule')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('item-i1')));
      await tester.pumpAndSettle();

      expect(find.text('Sun, Jun 14 · 09:00 · 1 h'), findsOneWidget);
      expect(find.text('Gobi Jeeps'), findsOneWidget);
      expect(find.text('+976 8800 1122'), findsOneWidget);
      expect(find.text('Warm jacket'), findsOneWidget);
      expect(find.text('Hotel lobby'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('item-i1')), findsOneWidget);
    });

    testWidgets(
      'Schedule tab: free time, changed and cancelled items, other days',
      (tester) async {
        final server = await openGobi(tester);
        await tester.tap(find.byKey(const Key('tab-schedule')));
        await tester.pumpAndSettle();

        expect(find.text('Sun, Jun 14'), findsOneWidget);
        expect(find.text('4 h free today'), findsOneWidget);
        expect(find.text('Meeting point · Hotel lobby'), findsOneWidget);
        expect(find.text('Meal · included'), findsOneWidget);
        expect(find.text('Changed · was 10:00'), findsOneWidget);
        expect(find.text('Cancelled'), findsOneWidget);

        await tester.tap(find.byKey(const Key('day-5')));
        await tester.pumpAndSettle();
        expect(server.requests.last.url.queryParameters['day'], '5');
        expect(find.text('Tue, Jun 16'), findsOneWidget);
        expect(find.text('Free morning'), findsOneWidget);
        expect(find.text('Changed · was 10:00'), findsNothing);
        expect(find.textContaining('free'), findsNothing);

        await tester.tap(find.byKey(const Key('day-6')));
        await tester.pumpAndSettle();
        expect(find.text('Nothing planned for this day.'), findsOneWidget);
      },
    );
  });
}
