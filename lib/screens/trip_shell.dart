import 'package:flutter/material.dart';

import '../api/sinbad_api.dart';
import '../theme/sb.dart';
import 'schedule_screen.dart';
import 'trip_home_screen.dart';

/// Called when the server says the session is over (401): sign out and go back to Login.
typedef SessionEnded = Future<void> Function();

/// One trip, with its tab bar. Trip and Schedule exist; Chat and Alerts join when their API does.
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
  int _tab = 0;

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
              onSessionEnded: widget.onSessionEnded,
              onOpenSchedule: () => setState(() => _tab = 1),
            ),
            ScheduleScreen(
              api: widget.api,
              tripId: widget.tripId,
              onSessionEnded: widget.onSessionEnded,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SbTabBar(
        tabs: const [
          SbTab('Trip', Icons.explore_outlined),
          SbTab('Schedule', Icons.calendar_today_outlined),
        ],
        current: _tab,
        onSelected: (i) => setState(() => _tab = i),
      ),
    );
  }
}
