/// `GET /api/trips/{id}`: the trip header the apps show (T3 / G2).
class TripDetail {
  const TripDetail({
    required this.role,
    required this.id,
    required this.name,
    required this.company,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.timezone,
    required this.days,
    required this.today,
    required this.guides,
    this.meetingPoint,
    this.instructions,
  });

  /// `guide`, `traveler` (or `company_admin`, which the apps don't expect).
  final String role;
  final String id;
  final String name;
  final String company;

  /// `published`, `in_progress` or `completed`.
  final String status;
  final String startDate;
  final String endDate;
  final String timezone;
  final int days;

  /// Which day of the trip it is in the trip's own timezone (the server decides).
  final int today;
  final List<Guide> guides;

  /// What the office wrote for travelers (`trip.info`); null when empty.
  final String? meetingPoint;
  final String? instructions;

  factory TripDetail.fromJson(Map<String, dynamic> json) {
    final trip = json['trip'] as Map<String, dynamic>;
    final info = (trip['info'] as Map?) ?? const {};
    String? text(String key) {
      final value = (info[key] as String?)?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    return TripDetail(
      role: json['role'] as String,
      id: trip['id'] as String,
      name: trip['name'] as String,
      company: trip['company'] as String,
      status: trip['status'] as String,
      startDate: trip['startDate'] as String,
      endDate: trip['endDate'] as String,
      timezone: trip['timezone'] as String,
      days: trip['days'] as int,
      today: trip['today'] as int,
      guides: [
        for (final g in json['guides'] as List)
          Guide.fromJson(g as Map<String, dynamic>),
      ],
      meetingPoint: text('meetingPoint'),
      instructions: text('instructions'),
    );
  }
}

class Guide {
  const Guide({required this.userId, required this.name, required this.phone});

  final String userId;
  final String name;
  final String? phone;

  factory Guide.fromJson(Map<String, dynamic> json) => Guide(
    userId: json['userId'] as String,
    name: json['name'] as String,
    phone: json['phone'] as String?,
  );
}
