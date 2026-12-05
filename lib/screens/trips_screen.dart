import 'package:flutter/material.dart';

import '../api/sinbad_api.dart';
import '../api/trip.dart';
import '../theme/sb.dart';

/// "My trips" (G1, hifi `GuideTrips`): the trips this person is on, from every company.
/// Now / Upcoming / Past as a segmented control; a trip in progress is the hero.
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key, required this.api, required this.onSignedOut});

  final SinbadApi api;
  final VoidCallback onSignedOut;

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

enum _Segment {
  now('Now', 'in_progress', 'No trip is running right now.'),
  upcoming('Upcoming', 'published', 'No upcoming trips.'),
  past('Past', 'completed', 'No past trips.');

  const _Segment(this.label, this.status, this.empty);
  final String label;
  final String status;
  final String empty;
}

class _TripsScreenState extends State<TripsScreen> {
  late Future<List<Trip>> _trips = _load();
  _Segment? _segment;

  Future<List<Trip>> _load() async {
    try {
      return await widget.api.myTrips();
    } on ApiException catch (e) {
      // The session ended (or was never valid): back to sign-in.
      if (e.isUnauthorized) {
        await widget.api.signOut();
        widget.onSignedOut();
      }
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _trips = next);
    await next.then((_) {}, onError: (_) {});
  }

  Future<void> _signOut() async {
    await widget.api.signOut();
    widget.onSignedOut();
  }

  /// Opens on the first segment that has something in it.
  _Segment _initialSegment(List<Trip> trips) => _Segment.values.firstWhere(
    (s) => trips.any((t) => t.status == s.status),
    orElse: () => _Segment.now,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: Sb.gutter, right: Sb.space2),
              child: SizedBox(
                height: 60,
                child: Row(
                  children: [
                    const Expanded(child: Text('My trips', style: Sb.title)),
                    IconButton(
                      key: const Key('sign-out'),
                      tooltip: 'Sign out',
                      icon: const Icon(Icons.logout, color: Sb.ink),
                      onPressed: _signOut,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Trip>>(
                future: _trips,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    return _Message(
                      text: error is ApiException
                          ? error.message
                          : "Couldn't reach Sinbad. Check your connection.",
                      action: TextButton(
                        onPressed: _refresh,
                        child: const Text('Try again'),
                      ),
                    );
                  }
                  final trips = snapshot.data!;
                  if (trips.isEmpty) {
                    return const _Message(text: "You aren't on any trips yet.");
                  }
                  final segment = _segment ?? _initialSegment(trips);
                  final shown = trips
                      .where((t) => t.status == segment.status)
                      .toList();
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Sb.gutter,
                        0,
                        Sb.gutter,
                        Sb.space6,
                      ),
                      children: [
                        _SegmentedControl(
                          selected: segment,
                          onSelected: (s) => setState(() => _segment = s),
                        ),
                        const SizedBox(height: Sb.space4),
                        if (shown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: Sb.space8),
                            child: Center(
                              child: Text(segment.empty, style: Sb.muted),
                            ),
                          ),
                        for (final trip in shown) ...[
                          segment == _Segment.now
                              ? _HeroCard(trip: trip)
                              : _TripCard(trip: trip),
                          const SizedBox(height: Sb.space4),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `sb-segmented sb-segmented--block`.
class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({required this.selected, required this.onSelected});

  final _Segment selected;
  final ValueChanged<_Segment> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Sb.surface3,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final s in _Segment.values)
            Expanded(
              child: GestureDetector(
                key: Key('segment-${s.name}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(s),
                child: Container(
                  height: 30,
                  alignment: Alignment.center,
                  decoration: s == selected
                      ? BoxDecoration(
                          color: Sb.surface,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1F1B1E23),
                              offset: Offset(0, 1),
                              blurRadius: 2,
                            ),
                          ],
                        )
                      : null,
                  child: Text(
                    s.label,
                    style: Sb.smallBold.copyWith(
                      color: s == selected ? Sb.ink : Sb.ink2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The trip hero (`sb-hero`): the trip's photo with its days as a strip along the bottom, today
/// highlighted. There is no photography yet, so the sky gradient stands in for it.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final today = dayOfTrip(trip.startDate, trip.days, DateTime.now());
    const meta = TextStyle(
      fontFamily: 'Onest',
      fontSize: 14,
      height: 20 / 14,
      color: Color(0xE0FFFFFF),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Sb.radiusL),
      child: Container(
        constraints: const BoxConstraints(minHeight: 208),
        padding: const EdgeInsets.all(Sb.space5),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Sb.sky500, Sb.sky700],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Day $today of ${trip.days}', style: meta),
            const SizedBox(height: Sb.space1),
            Text(trip.name, style: Sb.display.copyWith(color: Colors.white)),
            const SizedBox(height: Sb.space1),
            Text(formatDateRange(trip.startDate, trip.endDate), style: meta),
            const SizedBox(height: Sb.space3),
            _DaysStrip(days: trip.days, today: today),
          ],
        ),
      ),
    );
  }
}

/// `sb-days`: one bar per day; past days brighter, today white and a touch thicker.
class _DaysStrip extends StatelessWidget {
  const _DaysStrip({required this.days, required this.today});

  final int days;
  final int today;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (var day = 1; day <= days; day++) ...[
            if (day > 1) const SizedBox(width: 4),
            Expanded(
              child: Container(
                height: day == today ? 6 : 4,
                decoration: BoxDecoration(
                  color: day == today
                      ? Colors.white
                      : day < today
                      ? const Color(0xBFFFFFFF)
                      : const Color(0x59FFFFFF),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: day == today
                      ? const [BoxShadow(color: Sb.sky500, spreadRadius: 2)]
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// An upcoming or past trip: `sb-card` with the name in bold and the dates quiet.
class _TripCard extends StatelessWidget {
  const _TripCard({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final days = '${trip.days} ${trip.days == 1 ? 'day' : 'days'}';
    return SbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(trip.name, style: Sb.bold),
          const SizedBox(height: 2),
          Text(
            '${formatDateRange(trip.startDate, trip.endDate)} · $days',
            style: Sb.smallMuted,
          ),
          const SizedBox(height: Sb.space1),
          Text(
            '${trip.role == 'guide' ? 'Guide' : 'Traveler'} · ${trip.company}',
            style: Sb.captionMuted,
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Sb.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center, style: Sb.muted),
            ?action,
          ],
        ),
      ),
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `2026-06-12`, `2026-06-18` → `Jun 12 – Jun 18`.
String formatDateRange(String start, String end) =>
    '${_short(start)} – ${_short(end)}';

String _short(String date) {
  final parts = date.split('-');
  return '${_months[int.parse(parts[1]) - 1]} ${int.parse(parts[2])}';
}

/// Which day of the trip [today] is, from 1 to [days]. The trip's own timezone isn't in
/// `/api/me/trips`, so this uses the phone's calendar date; near midnight it can be a day off.
int dayOfTrip(String startDate, int days, DateTime today) {
  final start = DateTime.parse(startDate);
  final index =
      DateTime.utc(
        today.year,
        today.month,
        today.day,
      ).difference(DateTime.utc(start.year, start.month, start.day)).inDays +
      1;
  return index.clamp(1, days);
}
