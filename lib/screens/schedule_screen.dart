import 'package:flutter/material.dart';

import '../api/schedule.dart';
import '../api/sinbad_api.dart';
import '../api/trip_detail.dart';
import '../format.dart';
import '../theme/sb.dart';
import '../widgets/day_timeline.dart';
import '../widgets/schedule_row.dart';
import 'item_screen.dart';
import 'trip_shell.dart' show SessionEnded;

/// Schedule (T4, hifi `Schedule`): pick a day, see its items and how much of it is free.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.api,
    required this.tripId,
    required this.onSessionEnded,
  });

  final SinbadApi api;
  final String tripId;
  final SessionEnded onSessionEnded;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late Future<TripDetail> _trip = _guard(() => widget.api.trip(widget.tripId));
  late Future<DaySchedule> _day = _guard(
    () => widget.api.daySchedule(widget.tripId),
  );

  late Future<(TripDetail, DaySchedule)> _both = _join();

  Future<(TripDetail, DaySchedule)> _join() async => (await _trip, await _day);

  /// null until the first day arrives: the server picks today, or day 1 before the trip.
  int? _selected;

  /// The List / Day switch (`sb-segmented`).
  bool _dayView = false;

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.isUnauthorized) await widget.onSessionEnded();
      rethrow;
    }
  }

  void _select(int day) {
    setState(() {
      _selected = day;
      _day = _guard(() => widget.api.daySchedule(widget.tripId, day: day));
      _both = _join();
    });
  }

  void _reload() {
    setState(() {
      _trip = _guard(() => widget.api.trip(widget.tripId));
      _day = _guard(
        () => widget.api.daySchedule(widget.tripId, day: _selected),
      );
      _both = _join();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Sb.gutter),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Schedule', style: Sb.title),
                _Segmented(
                  dayView: _dayView,
                  onChanged: (v) => setState(() => _dayView = v),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<(TripDetail, DaySchedule)>(
            future: _both,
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
                          onPressed: _reload,
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final (trip, schedule) = snapshot.data!;
              return _Body(
                trip: trip,
                schedule: schedule,
                selected: _selected ?? schedule.day,
                onSelected: _select,
                dayView: _dayView,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.trip,
    required this.schedule,
    required this.selected,
    required this.onSelected,
    required this.dayView,
  });

  final TripDetail trip;
  final DaySchedule schedule;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool dayView;

  @override
  Widget build(BuildContext context) {
    void open(Item item) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemScreen(item: item, startDate: trip.startDate),
      ),
    );
    final isToday = trip.status == 'in_progress' && selected == trip.today;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DayPicker(
          days: trip.days,
          today: trip.status == 'in_progress' ? trip.today : null,
          selected: selected,
          onSelected: onSelected,
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(
            Sb.gutter,
            0,
            Sb.gutter,
            Sb.space2,
          ),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Sb.line)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDay(trip.startDate, selected), style: Sb.smallMuted),
              if (schedule.freeMinutes > 0)
                Text(
                  '${formatDuration(schedule.freeMinutes)} free${isToday ? ' today' : ''}',
                  style: Sb.smallBold,
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Sb.gutter,
              Sb.space2,
              Sb.gutter,
              Sb.space6,
            ),
            children: [
              if (dayView)
                DayTimeline(schedule: schedule, onOpen: open)
              else ...[
                if (schedule.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Sb.space8),
                    child: Center(
                      child: Text(
                        'Nothing planned for this day.',
                        style: Sb.muted,
                      ),
                    ),
                  ),
                for (final item in schedule.items)
                  ScheduleRow(item: item, onTap: () => open(item)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// `sb-segmented`: List | Day in a grey pill, the current one white.
class _Segmented extends StatelessWidget {
  const _Segmented({required this.dayView, required this.onChanged});

  final bool dayView;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(String label, bool value) {
      final current = dayView == value;
      return GestureDetector(
        key: Key('view-${label.toLowerCase()}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(value),
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: Sb.space4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: current ? Sb.surface : null,
            borderRadius: BorderRadius.circular(999),
            boxShadow: current
                ? const [
                    BoxShadow(
                      color: Color(0x1F1B1E23),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: Sb.smallBold.copyWith(color: current ? Sb.ink : Sb.ink2),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Sb.surface3,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [option('List', false), option('Day', true)],
      ),
    );
  }
}

/// `sb-daypick`: a chip per day; today in sky, the open day outlined.
class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.days,
    required this.today,
    required this.selected,
    required this.onSelected,
  });

  final int days;
  final int? today;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: Sb.gutter,
          vertical: Sb.space3,
        ),
        itemCount: days,
        separatorBuilder: (_, _) => const SizedBox(width: Sb.space2),
        itemBuilder: (context, index) {
          final day = index + 1;
          final isToday = day == today;
          final isPast = today != null && day < today!;
          final isSelected = day == selected;
          return GestureDetector(
            key: Key('day-$day'),
            onTap: () => onSelected(day),
            child: Container(
              width: 52,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isToday ? Sb.sky600 : null,
                borderRadius: BorderRadius.circular(Sb.radiusM),
                border: isSelected && !isToday
                    ? Border.all(color: Sb.ink, width: 1.5)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Day',
                    style: Sb.caption.copyWith(
                      color: isToday ? const Color(0xD9FFFFFF) : Sb.ink2,
                    ),
                  ),
                  Text(
                    '$day',
                    style: Sb.titleS.copyWith(
                      color: isToday
                          ? Colors.white
                          : isPast
                          ? Sb.ink3
                          : Sb.ink,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
