# sinbad-mobile

Flutter app for **guides and travelers** of the Sinbad tour platform. One app for every tour company; the
signed-in user's role decides the screens. Guides chat with the people on their trip and can edit the schedule
on the road; travelers get a push alert whenever the plan changes.

The owner writes in Mongolian (Latin letters). Answer in Mongolian unless asked otherwise.

## Sibling repos (read them, they hold the product knowledge)
- `../sinbad` (design): `docs/decisions.md` (product decisions D1–D15, screens T*/G*/A*), `design/lofi/*.dc.html`
  (one file per screen, e.g. GuideTrips, GuideDay, GuideItem, GuideChat, Chat, Alerts, Login) and `design/hifi`.
- `../sinbad-app` (API + back office): Hono on Cloudflare Workers, D1 via Drizzle, Better Auth. OpenAPI
  document at `/api/doc`. **Read its `AGENTS.md` before changing anything there**; its rules are strict.
- `../ai-factory`: a planned multi-agent orchestrator. Not built yet. This repo is meant to become one of its
  projects, so keep test and lint commands plain: `flutter test` and `dart analyze`.

## Decision that differs from the design repo
The owner chose **Flutter** on 2026-12-05. `../sinbad/docs/decisions.md` D1 still says React Native + Expo, picked
so the phone could reuse `src/lib/schedule.ts` offline. Consequences to handle here:
- The schedule push/overlap logic (decisions D6/D7: "delay from here", fixed-time items never pushed, one change
  id generated on the phone, one alert per batch) must be written in Dart and stay consistent with the server,
  which re-checks every change. The docs name `src/lib/schedule.ts` in sinbad-app, but as of 2026-12-05 it does
  **not exist** there (`src/lib` has no such file), so the server side isn't built either.
- Push goes through FCM/APNs directly (the design assumed Expo push).
- The design repo is not updated yet; tell the owner if a screen or decision depends on D1.

## Product facts worth knowing
- Sign-in is email + code (D13); `@better-auth/expo` is a dependency of the API.
- No signal is normal on trips (Gobi): the trip and the guide's unsent changes live on the device, sent when
  signal returns; the guide sees "waiting for signal" then "sent".
- Guides cannot delete admin items or change what is included or paid for.

## Environment
- Flutter 3.41.4 at `~/development/flutter`. Commands must run **outside the Claude sandbox**
  (`dangerouslyDisableSandbox`), or Flutter fails on its cache.
- `flutter test` works. `flutter analyze` crashes (the SDK ships `analysis_server_aot.dart.snapshot` only), so use
  **`dart analyze`**.
- iOS works (Xcode 26.3, a physical iPhone "Seke" is paired). Android licenses are not accepted yet
  (`flutter doctor --android-licenses`).
- Bundle id `app.sinbad.sinbad_mobile` is a placeholder; confirm with the owner before any store setup.

## API and sign-in (verified against the deployed API on 2026-12-05)
- Only one deployment exists: `https://sinbad.khangaljargal.workers.dev` (the owner calls it "dev"; it is the
  production branch of sinbad-app, on a teammate's Cloudflare account). The app uses it by default
  (`lib/config.dart`). Do not change its settings from here.
- Sign-in: `POST /api/auth/email-otp/send-verification-otp` then `POST /api/auth/sign-in/email-otp`. The app sends
  `expo-origin: sinbad://` and keeps `Set-Cookie` itself (Keychain). The code request needs a Cloudflare Turnstile
  token in `x-captcha-response`; `lib/screens/turnstile_sheet.dart` gets it from a WebView.
- The API answers "code sent" for any email; a code only arrives for a guide or traveler on a trip. Company and
  platform admins never get codes. Emails are matched exactly (`name+tag@…` is a different address).
- `GET /api/me/trips` lists a guide's trips and a traveler's trips; a traveler only sees a trip once paid
  ("Mark paid" in the back office, D2) and the trip is not a draft.
- Other mobile routes: `/api/trips/{id}`, `/schedule`, `/start`, `/changes`, `/announcements`, `/alerts`,
  `/units`, `/api/me/push-tokens`. There is **no chat API** yet.
- Local API instead: run `pnpm dev` in sinbad-app (needs `.dev.vars`, codes print in its terminal), then
  `flutter run --dart-define=API_BASE_URL=http://localhost:5173 --dart-define=TURNSTILE_SITE_KEY=`.
- Decided with the owner: no deep link from the invite email in v1; people open the app and type their email.

## Design
High-fi is the source (`../sinbad/design/hifi/sinbad`, tokens in `design/systems/sinbad/tokens.css`). Tokens and
shared widgets live in `lib/theme/sb.dart`; the font is Onest, bundled in `assets/fonts` (trips have no signal).
Icons are the design's own set (`lib/theme/sb_icon.dart`, paths copied from `design/systems/sinbad/icons.js`);
add an icon there when a screen needs one. The hero uses the design's placeholder illustration (no photography yet).
Not built yet from the design: item screens per type (one generic `ItemScreen` for all), Chat (the API has no
mobile chat; the tab says so and Chat on the guide card opens it), airport codes and flight numbers on flights (the
plan has none: a flight card shows title, times, place, provider), the "now" line on the day view, "Next:" line,
"Start trip now", traveler/unread counts, all guide-side screens, push notifications, offline storage.
The Trip tab keeps a back arrow the design lacks, to return to My trips.

## Status
Built and checked against the deployed API: sign-in (email, Turnstile, code, resend), saved session, My trips
(Now / Upcoming / Past, hero). Built and tested against a fake server only (not yet seen on a real trip): the
trip tabs Trip, Schedule (List and Day view), Chat (placeholder), Alerts with the bell; item screen; Trip info
(Flights and Hotel from the flight and stay items of every day, Meet and Notes from `trip.info`); guide card with
Call (`tel:`, not tried on a device) and Chat. `flutter test` and `dart analyze` pass. A test traveler exists on
the deployed API; no guide account has been tried.

## Open questions for the owner
1. A guide test account on the deployed API (a traveler one exists).
2. Whether Khangal has added the app's Turnstile hostname rules (sign-in works today, so it appears to).

## Working rules
Keep changes small, one feature at a time, verify with `flutter test` and `dart analyze`, and say plainly when
something could not be run or verified.
