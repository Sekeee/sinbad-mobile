import 'package:flutter/material.dart';

import '../api/schedule.dart';
import '../format.dart';
import '../theme/sb.dart';

/// `sb-row`: time, title and a quiet line under it. A changed item is tinted amber with a badge
/// ("Changed · was 10:00"); a cancelled one is struck through in red; a done one fades.
class ScheduleRow extends StatelessWidget {
  const ScheduleRow({
    super.key,
    required this.item,
    this.compact = false,
    this.onTap,
  });

  final Item item;

  /// The short form for the Trip tab's "Today" list: time and title only.
  final bool compact;

  /// Opens the item; the row then ends in a chevron.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wasStart =
        item.plannedStart != null && item.plannedStart != item.start
        ? item.plannedStart
        : null;
    final changed = item.changed && !item.isCancelled && wasStart != null;
    final faded = item.isDone;
    final titleColor = item.isCancelled
        ? Sb.danger
        : faded
        ? Sb.ink3
        : Sb.ink;
    final decoration = item.isCancelled || faded
        ? TextDecoration.lineThrough
        : null;

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: Sb.space3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Text(
              item.start,
              style: Sb.bold.copyWith(
                color: faded ? Sb.ink3 : Sb.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: Sb.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Sb.body.copyWith(
                    fontWeight: FontWeight.w500,
                    color: titleColor,
                    decoration: decoration,
                    decorationColor: titleColor,
                  ),
                ),
                if (!compact) ...[
                  Text(itemMeta(item), style: Sb.smallMuted),
                  if (item.isCancelled)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Cancelled',
                        style: TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                          color: Sb.danger,
                        ),
                      ),
                    )
                  else if (changed)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: SbBadge.changed('Changed · was $wasStart'),
                    ),
                ],
              ],
            ),
          ),
          if (onTap != null)
            const Padding(
              padding: EdgeInsets.only(left: Sb.space2, top: 2),
              child: Icon(Icons.chevron_right, size: 20, color: Sb.ink3),
            ),
        ],
      ),
    );

    if (!changed) return _tappable(row);
    // The amber tint reaches 12px past the text on both sides (`sb-row--changed`), so the text
    // stays aligned with the other rows.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -Sb.space3,
          right: -Sb.space3,
          top: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Sb.changedBg,
              borderRadius: BorderRadius.circular(Sb.radiusS),
            ),
          ),
        ),
        _tappable(row),
      ],
    );
  }

  Widget _tappable(Widget row) => onTap == null
      ? row
      : GestureDetector(
          key: Key('item-${item.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: row,
        );
}
