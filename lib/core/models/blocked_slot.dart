class BlockedSlot {
  const BlockedSlot({
    required this.id,
    required this.dateKey,
    required this.startTime,
    required this.endTime,
    required this.allDay,
    required this.reason,
    required this.createdAt,
    required this.createdBy,
  });

  final String id;
  final String dateKey; // YYYY-MM-DD in Europe/Zurich
  final String startTime; // ISO 8601 UTC
  final String endTime; // ISO 8601 UTC
  final bool allDay;
  final String? reason;
  final String createdAt;
  final String createdBy;

  DateTime get startUtc => DateTime.parse(startTime).toUtc();
  DateTime get endUtc => DateTime.parse(endTime).toUtc();

  factory BlockedSlot.fromMap(Map<String, dynamic> map, {String? docId}) {
    return BlockedSlot(
      id: (map['id'] as String?) ?? docId ?? '',
      dateKey: (map['date_key'] as String?) ?? '',
      startTime: (map['start_time'] as String?) ?? '',
      endTime: (map['end_time'] as String?) ?? '',
      allDay: (map['all_day'] as bool?) ?? false,
      reason: map['reason'] as String?,
      createdAt: (map['created_at'] as String?) ?? '',
      createdBy: (map['created_by'] as String?) ?? 'owner-app',
    );
  }

  /// Exact 8-key Firestore payload validated by `firestore.rules`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date_key': dateKey,
      'start_time': startTime,
      'end_time': endTime,
      'all_day': allDay,
      'reason': reason,
      'created_at': createdAt,
      'created_by': createdBy,
    };
  }
}
