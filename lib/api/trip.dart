/// One row of `GET /api/me/trips` (G1 and the traveler's trip picker; the API never returns drafts).
class Trip {
  const Trip({
    required this.id,
    required this.name,
    required this.company,
    required this.role,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.days,
  });

  final String id;
  final String name;
  final String company;

  /// `guide` or `traveler`.
  final String role;

  /// `published`, `in_progress` or `completed`.
  final String status;

  /// Calendar dates, `yyyy-MM-dd`, in the trip's own timezone.
  final String startDate;
  final String endDate;
  final int days;

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    id: json['id'] as String,
    name: json['name'] as String,
    company: json['company'] as String,
    role: json['role'] as String,
    status: json['status'] as String,
    startDate: json['startDate'] as String,
    endDate: json['endDate'] as String,
    days: json['days'] as int,
  );
}
