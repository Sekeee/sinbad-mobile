import 'package:flutter/material.dart';

import '../api/sinbad_api.dart';
import '../api/trip.dart';
import '../format.dart';
import '../theme/sb.dart';
import '../widgets/trip_hero.dart';
import 'trip_shell.dart';

/// "My trips" (G1, hifi `GuideTrips`): the trips this person is on, from every company.
/// Now / Upcoming / Past as a segmented control; a trip in progress is the hero.
/// A trip opens its Trip and Schedule tabs.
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
      if (e.isUnauthorized) await _endSession();
      rethrow;
    }
  }

  Future<void> _endSession() async {
    await widget.api.signOut();
    widget.onSignedOut();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _trips = next);
    await next.then((_) {}, onError: (_) {});
  }

  void _open(Trip trip) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripShell(
          api: widget.api,
          tripId: trip.id,
          onSessionEnded: () async {
            await _endSession();
            if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
          },
        ),
      ),
    );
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
                      onPressed: _endSession,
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
                          GestureDetector(
                            key: Key('trip-${trip.id}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _open(trip),
                            child: segment == _Segment.now
                                ? _hero(trip)
                                : _TripCard(trip: trip),
                          ),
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

  /// The list only knows the phone's date; the Trip tab uses the server's `today`.
  Widget _hero(Trip trip) {
    final today = dayOfTrip(trip.startDate, trip.days, DateTime.now());
    return TripHero(
      label: 'Day $today of ${trip.days}',
      name: trip.name,
      meta: formatDateRange(trip.startDate, trip.endDate),
      days: trip.days,
      today: today,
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
