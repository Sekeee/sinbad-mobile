import 'api/schedule.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// `2026-06-12`, `2026-06-18` → `Jun 12 – Jun 18`.
String formatDateRange(String start, String end) =>
    '${formatShortDate(start)} – ${formatShortDate(end)}';

/// `2026-06-12` → `Jun 12`.
String formatShortDate(String date) {
  final parts = date.split('-');
  return '${_months[int.parse(parts[1]) - 1]} ${int.parse(parts[2])}';
}

/// Which day of the trip [today] is, from 1 to [days], by the phone's calendar date. Prefer the
/// server's `today` (`TripDetail.today`, in the trip's timezone) where it's known.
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

/// Day [day] of a trip starting on [startDate], as `Sun, Jun 14`.
String formatDay(String startDate, int day) {
  final start = DateTime.parse(startDate);
  final date = DateTime.utc(start.year, start.month, start.day + day - 1);
  return '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}';
}

/// `240` → `4 h`, `90` → `1 h 30`, `45` → `45 min`.
String formatDuration(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
}

/// What the row shows under an item's title: its kind, then its place.
String itemMeta(Item item) {
  const labels = {
    'meeting': 'Meeting point',
    'transfer': 'Transfer',
    'meal': 'Meal',
    'activity': 'Activity',
    'stay': 'Stay',
    'flight': 'Flight',
    'other': 'Stop',
  };
  return [
    labels[item.type] ?? 'Stop',
    ?item.place,
    if (item.type == 'transfer') ?_length(item),
    if (item.type == 'meal' && item.included) 'included',
  ].join(' · ');
}

/// How long an item runs (`3 h`), when its end is after its start on the same day.
String? _length(Item item) {
  int minutes(String hhmm) {
    final p = hhmm.split(':');
    return int.parse(p[0]) * 60 + int.parse(p[1]);
  }

  final length = minutes(item.end) - minutes(item.start);
  return length > 0 ? formatDuration(length) : null;
}

/// How long ago, for the alerts list: `10 min ago`, `1 h ago`, `Yesterday`, `Jun 10`.
String formatAgo(DateTime then, DateTime now) {
  final t = then.toLocal();
  final diff = now.difference(t);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  final today = DateTime(now.year, now.month, now.day);
  if (!t.isBefore(today)) return '${diff.inHours} h ago';
  if (!t.isBefore(today.subtract(const Duration(days: 1)))) return 'Yesterday';
  return '${_months[t.month - 1]} ${t.day}';
}
