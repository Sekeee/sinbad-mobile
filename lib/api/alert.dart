/// One alert on a trip (`AlertListItem` in the API; T7).
class TripAlert {
  const TripAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.seen,
  });

  final String id;

  /// `schedule_change`, `cancellation`, `announcement` or `info`.
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;

  /// Travelers get true or false; guides get null (they see "seen by N of M" instead).
  final bool? seen;

  bool get unread => seen == false;

  TripAlert asSeen() => TripAlert(
    id: id,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    seen: true,
  );

  factory TripAlert.fromJson(Map<String, dynamic> json) => TripAlert(
    id: json['id'] as String,
    kind: json['kind'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    seen: json['seen'] as bool?,
  );
}
