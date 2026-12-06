import 'package:flutter/material.dart';

import '../api/schedule.dart';
import '../format.dart';
import '../theme/sb.dart';

/// One item (hifi `ItemMeet`, `ItemTransfer`, `ItemMeal`, ...): when, where, and what the office
/// wrote for travelers (provider, phone, what to bring). Only what the API sends is shown.
class ItemScreen extends StatelessWidget {
  const ItemScreen({super.key, required this.item, required this.startDate});

  final Item item;
  final String startDate;

  @override
  Widget build(BuildContext context) {
    final wasStart =
        item.plannedStart != null && item.plannedStart != item.start
        ? item.plannedStart
        : null;
    final minutes = _minutes(item.end) - _minutes(item.start);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Sb.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Sb.ink),
        title: Text(itemMeta(item).split(' · ').first, style: Sb.title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Sb.gutter,
          Sb.space2,
          Sb.gutter,
          Sb.space6,
        ),
        children: [
          Text(
            item.title,
            style: Sb.display.copyWith(
              color: item.isCancelled ? Sb.danger : Sb.ink,
              decoration: item.isCancelled ? TextDecoration.lineThrough : null,
            ),
          ),
          const SizedBox(height: Sb.space2),
          Text(
            '${formatDay(startDate, item.day)} · ${item.start}'
            '${minutes > 0 ? ' · ${formatDuration(minutes)}' : ''}',
            style: Sb.muted,
          ),
          if (item.isCancelled)
            const _Notice('Cancelled', Sb.danger, Color(0xFFFDECEC))
          else if (item.changed && wasStart != null)
            _Notice('Changed · was $wasStart', Sb.changed, Sb.changedBg),
          const SizedBox(height: Sb.space4),
          const Divider(height: 1, color: Sb.line),
          if (item.place != null) _Fact('Where', item.place!),
          if (item.provider != null) _Fact('Provider', item.provider!),
          if (item.providerPhone != null) _Fact('Phone', item.providerPhone!),
          if (item.type == 'meal')
            _Fact('Meal', item.included ? 'Included' : 'Not included'),
          if (item.bring != null) _Fact('Bring', item.bring!),
        ],
      ),
    );
  }

  static int _minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, this.color, this.background);

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Sb.space3),
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Sb.space3,
        vertical: Sb.space2,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(Sb.radiusS),
      ),
      child: Text(text, style: Sb.smallBold.copyWith(color: color)),
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: Sb.space3),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: Sb.line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 88, child: Text(label, style: Sb.smallMuted)),
        Expanded(child: Text(value, style: Sb.body)),
      ],
    ),
  );
}
