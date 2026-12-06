import 'package:flutter/material.dart';

import '../alerts_store.dart';
import '../api/sinbad_api.dart';
import '../theme/sb.dart';
import 'alerts_screen.dart';
import 'chat_screen.dart';
import 'schedule_screen.dart';
import 'trip_home_screen.dart';

/// Called when the server says the session is over (401): sign out and go back to Login.
typedef SessionEnded = Future<void> Function();

/// One trip with the design's tab bar: Trip, Schedule, Chat, Alerts.
class TripShell extends StatefulWidget {
  const TripShell({
    super.key,
    required this.api,
    required this.tripId,
    required this.onSessionEnded,
  });

  final SinbadApi api;
  final String tripId;
  final SessionEnded onSessionEnded;

  @override
  State<TripShell> createState() => _TripShellState();
}

class _TripShellState extends State<TripShell> {
  static const _schedule = 1, _chat = 2, _alerts = 3;

  int _tab = 0;
  late final AlertsStore _alertsStore = AlertsStore(
    api: widget.api,
    tripId: widget.tripId,
  );
  bool _sessionEnded = false;

  @override
  void initState() {
    super.initState();
    _alertsStore.addListener(_checkSession);
    _alertsStore.load();
  }

  void _checkSession() {
    final error = _alertsStore.error;
    if (!_sessionEnded && error is ApiException && error.isUnauthorized) {
      _sessionEnded = true;
      widget.onSessionEnded();
    }
  }

  @override
  void dispose() {
    _alertsStore
      ..removeListener(_checkSession)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _tab,
          children: [
            TripHomeScreen(
              api: widget.api,
              tripId: widget.tripId,
              alerts: _alertsStore,
              onSessionEnded: widget.onSessionEnded,
              onOpenSchedule: () => setState(() => _tab = _schedule),
              onOpenAlerts: () => setState(() => _tab = _alerts),
              onOpenChat: () => setState(() => _tab = _chat),
            ),
            ScheduleScreen(
              api: widget.api,
              tripId: widget.tripId,
              onSessionEnded: widget.onSessionEnded,
            ),
            const ChatScreen(),
            AlertsScreen(store: _alertsStore),
          ],
        ),
      ),
      bottomNavigationBar: SbTabBar(
        tabs: const [
          SbTab('Trip', 'compass'),
          SbTab('Schedule', 'calendar'),
          SbTab('Chat', 'chat'),
          SbTab('Alerts', 'bell'),
        ],
        current: _tab,
        onSelected: (i) => setState(() => _tab = i),
      ),
    );
  }
}
