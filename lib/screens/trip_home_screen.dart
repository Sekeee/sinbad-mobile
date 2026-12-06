import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../alerts_store.dart';
import '../api/schedule.dart';
import '../api/sinbad_api.dart';
import '../api/trip_detail.dart';
import '../format.dart';
import '../theme/sb.dart';
import '../widgets/schedule_row.dart';
import '../widgets/trip_hero.dart';
import 'info_screen.dart';
import 'item_screen.dart';
import 'trip_shell.dart' show SessionEnded;

/// "My trip" (T3 / G2, hifi `Trip`): the hero, today's items, the four info tiles and your guide.
class TripHomeScreen extends StatefulWidget {
  const TripHomeScreen({
    super.key,
    required this.api,
    required this.tripId,
    required this.alerts,
    required this.onSessionEnded,
    required this.onOpenSchedule,
    required this.onOpenAlerts,
    required this.onOpenChat,
  });

  final SinbadApi api;
  final String tripId;
  final AlertsStore alerts;
  final SessionEnded onSessionEnded;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenAlerts;
  final VoidCallback onOpenChat;

  @override
  State<TripHomeScreen> createState() => _TripHomeScreenState();
}

class _TripHomeScreenState extends State<TripHomeScreen> {
  late Future<(TripDetail, DaySchedule)> _data = _load();

  Future<(TripDetail, DaySchedule)> _load() async {
    try {
      final trip = await widget.api.trip(widget.tripId);
      final today = await widget.api.daySchedule(widget.tripId);
      return (trip, today);
    } on ApiException catch (e) {
      if (e.isUnauthorized) await widget.onSessionEnded();
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 60,
          child: Row(
            children: [
              IconButton(
                key: const Key('back-to-trips'),
                tooltip: 'My trips',
                icon: const SbIcon('back', color: Sb.ink),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const Expanded(child: Text('My trip', style: Sb.title)),
              _Bell(store: widget.alerts, onTap: widget.onOpenAlerts),
              const SizedBox(width: Sb.space2),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<(TripDetail, DaySchedule)>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                final error = snapshot.error;
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Sb.space6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error is ApiException
                              ? error.message
                              : "Couldn't reach Sinbad. Check your connection.",
                          textAlign: TextAlign.center,
                          style: Sb.muted,
                        ),
                        TextButton(
                          onPressed: _refresh,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final (trip, today) = snapshot.data!;
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    Sb.gutter,
                    Sb.space1,
                    Sb.gutter,
                    Sb.space6,
                  ),
                  children: [
                    _hero(trip),
                    const SizedBox(height: Sb.space4),
                    _todaySection(trip, today),
                    const SizedBox(height: Sb.space4),
                    const Divider(height: 1, color: Sb.line),
                    const SizedBox(height: Sb.space4),
                    _tiles(trip),
                    const SizedBox(height: Sb.space4),
                    _guides(trip),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _hero(TripDetail trip) {
    final inProgress = trip.status == 'in_progress';
    return TripHero(
      label: inProgress
          ? 'Day ${trip.today} of ${trip.days}'
          : trip.status == 'completed'
          ? 'Completed'
          : 'Starts ${formatShortDate(trip.startDate)}',
      name: trip.name,
      meta:
          '${formatDateRange(trip.startDate, trip.endDate)} · ${trip.company}',
      days: inProgress ? trip.days : null,
      today: inProgress ? trip.today : null,
      minHeight: 188,
    );
  }

  Widget _todaySection(TripDetail trip, DaySchedule today) {
    final live = trip.status == 'in_progress';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(live ? 'Today' : 'Day ${today.day}', style: Sb.titleS),
            GestureDetector(
              key: const Key('full-schedule'),
              onTap: widget.onOpenSchedule,
              child: Text(
                'Full schedule',
                style: Sb.small.copyWith(
                  color: Sb.sky700,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        if (today.items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Sb.space3),
            child: Text('Nothing planned for this day.', style: Sb.muted),
          ),
        for (final item in today.items)
          ScheduleRow(
            item: item,
            compact: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ItemScreen(item: item, startDate: trip.startDate),
              ),
            ),
          ),
      ],
    );
  }

  /// `sb-tiles`: Flights, Hotel, Meeting point and Instructions, each opening Trip info.
  Widget _tiles(TripDetail trip) {
    Widget tile(String label, String icon, int chip) => Expanded(
      child: GestureDetector(
        key: Key('tile-${label.toLowerCase().replaceAll(' ', '-')}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => InfoScreen(
              api: widget.api,
              trip: trip,
              onSessionEnded: widget.onSessionEnded,
              initial: chip,
            ),
          ),
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.all(Sb.space4),
          decoration: BoxDecoration(
            color: Sb.surface,
            border: Border.all(color: Sb.line),
            borderRadius: BorderRadius.circular(Sb.radiusM),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SbIcon(icon, size: 22, color: Sb.sky600),
              const SizedBox(height: Sb.space2),
              Text(label, style: Sb.bold),
            ],
          ),
        ),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            tile('Flights', 'plane', 0),
            const SizedBox(width: Sb.space3),
            tile('Hotel', 'bed', 1),
          ],
        ),
        const SizedBox(height: Sb.space3),
        Row(
          children: [
            tile('Meeting point', 'pin', 2),
            const SizedBox(width: Sb.space3),
            tile('Instructions', 'info', 3),
          ],
        ),
      ],
    );
  }

  Widget _guides(TripDetail trip) {
    if (trip.guides.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final guide in trip.guides)
          Container(
            margin: const EdgeInsets.only(bottom: Sb.space3),
            padding: const EdgeInsets.all(Sb.space4),
            decoration: BoxDecoration(
              color: Sb.surface2,
              borderRadius: BorderRadius.circular(Sb.radiusM),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Sb.sky100,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    guide.name.isEmpty ? '?' : guide.name[0].toUpperCase(),
                    style: Sb.smallBold.copyWith(color: Sb.sky700),
                  ),
                ),
                const SizedBox(width: Sb.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your guide', style: Sb.captionMuted),
                      Text(
                        guide.name,
                        style: Sb.bold,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (guide.phone != null)
                        Text(guide.phone!, style: Sb.smallMuted),
                    ],
                  ),
                ),
                if (guide.phone != null) ...[
                  _SmallButton(
                    key: const Key('call-guide'),
                    label: 'Call',
                    primary: false,
                    onTap: () => launchUrl(
                      Uri(
                        scheme: 'tel',
                        path: guide.phone!.replaceAll(' ', ''),
                      ),
                    ),
                  ),
                  const SizedBox(width: Sb.space2),
                ],
                _SmallButton(
                  key: const Key('chat-guide'),
                  label: 'Chat',
                  primary: true,
                  onTap: widget.onOpenChat,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// `sb-btn sb-btn--s`: 36px; [primary] is sky, otherwise white with an ink outline.
class _SmallButton extends StatelessWidget {
  const _SmallButton({
    super.key,
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: Sb.space3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: primary ? Sb.sky600 : Sb.surface,
        border: Border.all(color: primary ? Sb.sky600 : Sb.ink, width: 1.5),
        borderRadius: BorderRadius.circular(Sb.radiusS),
      ),
      child: Text(
        label,
        style: Sb.smallBold.copyWith(color: primary ? Colors.white : Sb.ink),
      ),
    ),
  );
}

/// The alerts bell with the number of unread alerts (`sb-icon-btn` + `sb-count`).
class _Bell extends StatelessWidget {
  const _Bell({required this.store, required this.onTap});

  final AlertsStore store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final unread = store.unread;
        return Semantics(
          label: unread > 0 ? 'Alerts, $unread new' : 'Alerts',
          button: true,
          child: GestureDetector(
            key: const Key('bell'),
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const SbIcon('bell', color: Sb.ink),
                  if (unread > 0)
                    Positioned(
                      top: 4,
                      right: 3,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Sb.sky600,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Sb.surface, width: 2),
                        ),
                        child: Text(
                          '$unread',
                          style: const TextStyle(
                            fontFamily: 'Onest',
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
