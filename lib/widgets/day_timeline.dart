import 'package:flutter/material.dart';

import '../api/schedule.dart';
import '../format.dart';
import '../theme/sb.dart';

/// The day as a timeline (`sb-tl`, hifi `ScheduleDay`): an hour grid, items as blocks sized by
/// their length, and the gaps between them as "Free · 1 h". An item that runs past the day's end
/// (a stay) is drawn to the end of the day with an open bottom.
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.schedule, required this.onOpen});

  final DaySchedule schedule;
  final ValueChanged<Item> onOpen;

  static const _hourHeight = 50.0;
  static const _minFree = 15;

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  @override
  Widget build(BuildContext context) {
    final items = [...schedule.items]
      ..sort((a, b) => _minutes(a.start).compareTo(_minutes(b.start)));
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: Sb.space8),
        child: Center(
          child: Text('Nothing planned for this day.', style: Sb.muted),
        ),
      );
    }
    final dayEnd = _minutes(schedule.dayEndsAt);
    // Where each item is drawn: an end before the start, or after the day's end, is the day's end.
    final spans = <Item, (int, int, bool)>{};
    for (final item in items) {
      final start = _minutes(item.start);
      var end = _minutes(item.end);
      final open = end <= start || end > dayEnd;
      if (open) end = dayEnd > start ? dayEnd : start + 60;
      spans[item] = (start, end, open);
    }
    final first = (spans.values.first.$1 ~/ 60) * 60;
    final last = spans.values.map((s) => s.$2).reduce((a, b) => a > b ? a : b);
    final top = ((last + 59) ~/ 60) * 60;
    double y(int minute) => (minute - first) * _hourHeight / 60;

    final children = <Widget>[
      for (var h = first; h <= top; h += 60)
        Positioned(
          top: y(h),
          left: 0,
          right: 0,
          child: Container(
            height: 0,
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Sb.line)),
            ),
          ),
        ),
      for (var h = first; h <= top; h += 60)
        Positioned(
          top: y(h) - 8,
          left: 0,
          child: Container(
            color: Sb.surface,
            padding: const EdgeInsets.only(right: Sb.space1),
            child: Text(
              '${(h ~/ 60).toString().padLeft(2, '0')}:00',
              style: const TextStyle(
                fontFamily: 'Onest',
                fontSize: 11,
                height: 16 / 11,
                color: Sb.ink3,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
    ];

    var reached = first;
    for (final item in items) {
      final (start, end, open) = spans[item]!;
      if (start - reached >= _minFree) {
        children.add(_free(reached, start, y));
      }
      children.add(_block(item, start, end, open, y));
      if (end > reached) reached = end;
    }
    return SizedBox(
      height: y(top),
      child: Stack(clipBehavior: Clip.none, children: children),
    );
  }

  Widget _free(int from, int to, double Function(int) y) => Positioned(
    top: y(from) + 3,
    height: y(to) - y(from) - 6,
    left: 52,
    right: 0,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(Sb.radiusS),
      child: CustomPaint(
        painter: _HatchPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Sb.space3),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Free · ${formatDuration(to - from)}',
              style: Sb.smallBold,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _block(
    Item item,
    int start,
    int end,
    bool open,
    double Function(int) y,
  ) {
    final changed = item.changed && !item.isCancelled && !item.isDone;
    final cancelled = item.isCancelled;
    final done = item.isDone;
    final height = y(end) - y(start) - 2;
    final meta = [
      '${item.start}–${_label(end)}',
      if (item.place != null) item.place!,
      if (item.type == 'meal' && item.included) 'included',
    ].join(' · ');
    final detail = open ? 'from ${item.start}' : meta;

    return Positioned(
      top: y(start) + 1,
      height: height < 22 ? 22 : height,
      left: 52,
      right: 0,
      child: GestureDetector(
        key: Key('block-${item.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onOpen(item),
        child: Container(
          clipBehavior: Clip.hardEdge,
          padding: EdgeInsets.symmetric(
            horizontal: Sb.space3,
            vertical: done
                ? 0
                : height < 60
                ? 3
                : 6,
          ),
          decoration: BoxDecoration(
            color: done
                ? Sb.surface2
                : cancelled
                ? const Color(0xFFFDECEC)
                : changed
                ? Sb.changedBg
                : Sb.surface,
            border: done
                ? null
                : Border.all(
                    color: cancelled
                        ? const Color(0xFFF2B8BA)
                        : changed
                        ? const Color(0xFFF0C176)
                        : Sb.lineStrong,
                  ),
            borderRadius: BorderRadius.circular(Sb.radiusS),
            boxShadow: done || cancelled
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0F1B1E23),
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
          ),
          child: done
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${item.title} · ${item.start}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Sb.caption.copyWith(color: Sb.ink3),
                  ),
                )
              : SingleChildScrollView(
                  // A short block shows what fits; the rest is clipped, not an overflow.
                  physics: const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sb.smallBold.copyWith(
                          decoration: cancelled
                              ? TextDecoration.lineThrough
                              : null,
                          color: cancelled ? Sb.ink2 : Sb.ink,
                        ),
                      ),
                      Text(
                        cancelled ? 'Cancelled' : detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sb.caption.copyWith(
                          color: cancelled ? Sb.danger : Sb.ink2,
                          fontWeight: cancelled ? FontWeight.w600 : null,
                        ),
                      ),
                      if (changed && item.plannedStart != null && height > 70)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: SbBadge.changed(
                            'Changed · was ${item.plannedStart}',
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  static String _label(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';
}

/// The light diagonal hatching of a free block.
class _HatchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Sb.surface);
    final paint = Paint()
      ..color = Sb.line
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
