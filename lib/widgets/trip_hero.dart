import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/sb.dart';

/// The trip hero (`sb-hero`): the trip's photo with its days as a strip along the bottom, today
/// highlighted. There is no photography yet, so a sky gradient stands in for it.
class TripHero extends StatelessWidget {
  const TripHero({
    super.key,
    required this.label,
    required this.name,
    required this.meta,
    this.days,
    this.today,
    this.minHeight = 208,
  });

  /// The small line above the name: `Day 3 of 7`, `Starts Jan 16`.
  final String label;
  final String name;

  /// The line under the name: dates, company.
  final String meta;

  /// With [days] and [today], the strip of days is drawn.
  final int? days;
  final int? today;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(
      fontFamily: 'Onest',
      fontSize: 14,
      height: 20 / 14,
      color: Color(0xE0FFFFFF),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(Sb.radiusL),
      child: Stack(
        children: [
          // The photo (a placeholder illustration until there is real photography), then the
          // dark fade at the bottom that keeps the white text readable (`sb-hero::after`).
          Positioned.fill(
            child: SvgPicture.asset(
              'assets/images/placeholder-gobi.svg',
              fit: BoxFit.cover,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.3, 1],
                  colors: [Color(0x000A1028), Color(0xB80A1028)],
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: minHeight),
            padding: const EdgeInsets.all(Sb.space5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: small),
                const SizedBox(height: Sb.space1),
                Text(name, style: Sb.display.copyWith(color: Colors.white)),
                const SizedBox(height: Sb.space1),
                Text(meta, style: small),
                if (days != null && today != null) ...[
                  const SizedBox(height: Sb.space3),
                  _DaysStrip(days: days!, today: today!),
                ],
              ],
            ),
          ),
        ],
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
