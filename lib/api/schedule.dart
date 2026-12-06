/// One itinerary item as the app gets it (`Item` in the API: sinbad-app `item-schemas.ts`).
class Item {
  const Item({
    required this.id,
    required this.day,
    required this.type,
    required this.title,
    required this.place,
    required this.included,
    required this.fixedTime,
    required this.status,
    required this.start,
    required this.end,
    required this.plannedStart,
    required this.changed,
    required this.details,
  });

  final String id;
  final int day;

  /// `meeting`, `transfer`, `meal`, `activity`, `stay`, `flight` or `other`.
  final String type;
  final String title;
  final String? place;
  final bool included;
  final bool fixedTime;

  /// `scheduled`, `delayed`, `cancelled` or `done`.
  final String status;

  /// Current times, `HH:MM`, in the trip's timezone.
  final String start;
  final String end;

  /// What the locked plan said, when it differs from [start] (a change travelers should see).
  final String? plannedStart;
  final bool changed;

  /// Type-specific fields (D3); shown on the item screens.
  final Map<String, dynamic> details;

  String? get provider => _text('provider');
  String? get providerPhone => _text('providerPhone');
  String? get bring => _text('bring');

  String? _text(String key) {
    final value = (details[key] as String?)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  bool get isCancelled => status == 'cancelled';
  bool get isDone => status == 'done';

  factory Item.fromJson(Map<String, dynamic> json) {
    final planned = json['planned'] as Map<String, dynamic>?;
    return Item(
      id: json['id'] as String,
      day: json['day'] as int,
      type: json['type'] as String,
      title: json['title'] as String,
      place: json['place'] as String?,
      included: json['included'] as bool,
      fixedTime: json['fixedTime'] as bool,
      status: json['status'] as String,
      start: json['start'] as String,
      end: json['end'] as String,
      plannedStart: planned?['start'] as String?,
      changed: json['changed'] as bool,
      details: Map<String, dynamic>.from(json['details'] as Map),
    );
  }
}

/// One day of the schedule (`GET /api/trips/{id}/schedule`), with its free time.
class DaySchedule {
  const DaySchedule({
    required this.day,
    required this.days,
    required this.items,
    required this.freeMinutes,
    this.dayEndsAt = '22:00',
  });

  final int day;

  /// The latest an item can be pushed to; where an open-ended stay is drawn to in the day view.
  final String dayEndsAt;
  final int days;
  final List<Item> items;
  final int freeMinutes;

  factory DaySchedule.fromJson(Map<String, dynamic> json) => DaySchedule(
    day: json['day'] as int,
    days: json['days'] as int,
    items: [
      for (final i in json['items'] as List)
        Item.fromJson(i as Map<String, dynamic>),
    ],
    freeMinutes: json['freeMinutes'] as int,
    dayEndsAt: (json['dayEndsAt'] as String?) ?? '22:00',
  );
}
