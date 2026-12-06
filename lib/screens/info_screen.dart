import 'package:flutter/material.dart';

import '../api/schedule.dart';
import '../api/sinbad_api.dart';
import '../api/trip_detail.dart';
import '../format.dart';
import '../theme/sb.dart';
import 'trip_shell.dart' show SessionEnded;

/// Trip info (T5, hifi `Info`): Flights, Hotel, Meet and Notes. Flights and hotels come from the
/// plan (the flight and stay items of every day); Meet and Notes are what the office wrote.
class InfoScreen extends StatefulWidget {
  const InfoScreen({
    super.key,
    required this.api,
    required this.trip,
    required this.onSessionEnded,
    this.initial = 0,
  });

  final SinbadApi api;
  final TripDetail trip;
  final SessionEnded onSessionEnded;

  /// Which chip is open: 0 Flights, 1 Hotel, 2 Meet, 3 Notes.
  final int initial;

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  static const _chips = ['Flights', 'Hotel', 'Meet', 'Notes'];

  late int _chip = widget.initial;
  late Future<List<Item>> _items = _load();

  Future<List<Item>> _load() async {
    try {
      final days = await Future.wait([
        for (var day = 1; day <= widget.trip.days; day++)
          widget.api.daySchedule(widget.trip.id, day: day),
      ]);
      return [for (final d in days) ...d.items];
    } on ApiException catch (e) {
      if (e.isUnauthorized) await widget.onSessionEnded();
      rethrow;
    }
  }

  void _reload() => setState(() => _items = _load());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Sb.surface,
        titleSpacing: 0,
        leading: IconButton(
          key: const Key('info-back'),
          tooltip: 'Back to My trip',
          icon: const SbIcon('back', color: Sb.ink),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Trip info', style: Sb.titleS),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Sb.line),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(Sb.gutter),
        children: [
          Row(
            children: [
              for (var i = 0; i < _chips.length; i++) ...[
                if (i > 0) const SizedBox(width: Sb.space2),
                Expanded(child: _chipFor(i)),
              ],
            ],
          ),
          const SizedBox(height: Sb.space4),
          if (_chip == 2)
            _note(widget.trip.meetingPoint, 'No meeting point yet.')
          else if (_chip == 3)
            _note(widget.trip.instructions, 'No notes yet.')
          else
            FutureBuilder<List<Item>>(
              future: _items,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.only(top: Sb.space8),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return Column(
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : "Couldn't reach Sinbad. Check your connection.",
                        textAlign: TextAlign.center,
                        style: Sb.muted,
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Try again'),
                      ),
                    ],
                  );
                }
                final type = _chip == 0 ? 'flight' : 'stay';
                final items = [
                  for (final i in snapshot.data!)
                    if (i.type == type && !i.isCancelled) i,
                ];
                if (items.isEmpty) {
                  return Text(
                    _chip == 0 ? 'No flights on the plan.' : 'No stays yet.',
                    style: Sb.muted,
                  );
                }
                return Column(
                  children: [
                    for (final item in items)
                      _chip == 0 ? _flight(item) : _stay(item),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _chipFor(int i) {
    final current = i == _chip;
    return GestureDetector(
      key: Key('chip-${_chips[i].toLowerCase()}'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _chip = i),
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: current ? Sb.ink : null,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: current ? Sb.ink : Sb.lineStrong),
        ),
        child: Text(
          _chips[i],
          style: Sb.smallBold.copyWith(color: current ? Colors.white : Sb.ink),
        ),
      ),
    );
  }

  Widget _note(String? text, String empty) => text == null
      ? Text(empty, style: Sb.muted)
      : SbCard(child: Text(text, style: Sb.body));

  /// `sb-card` with a flight: when and who flies it, then departure and arrival times either side
  /// of the plane. The plan has no airport codes or flight numbers, so the title says where.
  Widget _flight(Item item) => Padding(
    padding: const EdgeInsets.only(bottom: Sb.space3),
    child: SbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDay(widget.trip.startDate, item.day),
                style: Sb.smallMuted,
              ),
              if (item.provider != null)
                Text(item.provider!, style: Sb.smallMuted),
            ],
          ),
          const SizedBox(height: Sb.space2),
          Text(item.title, style: Sb.titleS),
          const SizedBox(height: Sb.space2),
          Row(
            children: [
              Text(item.start, style: Sb.display),
              const Expanded(child: _FlightPath()),
              Text(item.end, style: Sb.display),
            ],
          ),
          if (item.place != null) ...[
            const SizedBox(height: Sb.space2),
            Text(item.place!, style: Sb.smallMuted),
          ],
          if (item.bring != null) Text(item.bring!, style: Sb.smallMuted),
        ],
      ),
    ),
  );

  Widget _stay(Item item) => Padding(
    padding: const EdgeInsets.only(bottom: Sb.space3),
    child: SbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: Sb.bold),
          const SizedBox(height: 2),
          Text(
            [
              '${formatDay(widget.trip.startDate, item.day)} · check-in ${item.start}',
              ?item.place,
            ].join(' · '),
            style: Sb.smallMuted,
          ),
          if (item.providerPhone != null)
            Text(item.providerPhone!, style: Sb.smallMuted),
        ],
      ),
    ),
  );
}

/// `sb-flight__path`: a dashed line either side of a plane.
class _FlightPath extends StatelessWidget {
  const _FlightPath();

  @override
  Widget build(BuildContext context) {
    const dash = Expanded(
      child: Divider(height: 1, thickness: 1.5, color: Sb.lineStrong),
    );
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: Sb.space3),
      child: Row(
        children: [
          dash,
          SizedBox(width: Sb.space2),
          SbIcon('plane', size: 18, color: Sb.sky600),
          SizedBox(width: Sb.space2),
          dash,
        ],
      ),
    );
  }
}
