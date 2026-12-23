class Booking {
  const Booking({
    required this.id,
    required this.serviceId,
    required this.serviceNameDe,
    required this.serviceNameEn,
    required this.serviceDurationMins,
    required this.servicePriceChf,
    required this.dateKey,
    required this.clientName,
    required this.clientPhone,
    required this.clientEmail,
    required this.clientNote,
    required this.startTime,
    required this.endTime,
    required this.blockedEndTime,
    required this.status,
    required this.manageToken,
    required this.locale,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String serviceId;
  final String serviceNameDe;
  final String serviceNameEn;
  final int serviceDurationMins;
  final double servicePriceChf;
  final String dateKey; // YYYY-MM-DD in Europe/Zurich
  final String clientName;
  final String clientPhone;
  final String? clientEmail;
  final String? clientNote;
  final String startTime; // ISO 8601 UTC
  final String endTime; // ISO 8601 UTC
  final String blockedEndTime; // ISO 8601 UTC
  final String status; // 'confirmed' | 'cancelled'
  final String manageToken;
  final String locale; // 'de' | 'en'
  final String createdAt;
  final String updatedAt;

  bool get isConfirmed => status == 'confirmed';
  bool get isCancelled => status == 'cancelled';

  String serviceNameFor(String appLocale) =>
      appLocale == 'en' ? serviceNameEn : serviceNameDe;

  DateTime get startUtc => DateTime.parse(startTime).toUtc();
  DateTime get endUtc => DateTime.parse(endTime).toUtc();
  DateTime get blockedEndUtc => DateTime.parse(blockedEndTime).toUtc();

  factory Booking.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Booking(
      id: (map['id'] as String?) ?? docId ?? '',
      serviceId: (map['service_id'] as String?) ?? '',
      serviceNameDe: (map['service_name_de'] as String?) ?? '',
      serviceNameEn: (map['service_name_en'] as String?) ?? '',
      serviceDurationMins: (map['service_duration_mins'] as num?)?.toInt() ?? 30,
      servicePriceChf: (map['service_price_chf'] as num?)?.toDouble() ?? 0,
      dateKey: (map['date_key'] as String?) ?? '',
      clientName: (map['client_name'] as String?) ?? '',
      clientPhone: (map['client_phone'] as String?) ?? '',
      clientEmail: map['client_email'] as String?,
      clientNote: map['client_note'] as String?,
      startTime: (map['start_time'] as String?) ?? '',
      endTime: (map['end_time'] as String?) ?? '',
      blockedEndTime:
          (map['blocked_end_time'] as String?) ??
          (map['end_time'] as String?) ??
          '',
      status: (map['status'] as String?) ?? 'confirmed',
      manageToken: (map['manage_token'] as String?) ?? '',
      locale: (map['locale'] as String?) == 'en' ? 'en' : 'de',
      createdAt: (map['created_at'] as String?) ?? '',
      updatedAt: (map['updated_at'] as String?) ?? '',
    );
  }

  /// Exact 19-key Firestore payload validated by `firestore.rules`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'service_id': serviceId,
      'service_name_de': serviceNameDe,
      'service_name_en': serviceNameEn,
      'service_duration_mins': serviceDurationMins,
      'service_price_chf': servicePriceChf,
      'date_key': dateKey,
      'client_name': clientName,
      'client_phone': clientPhone,
      'client_email': clientEmail,
      'client_note': clientNote,
      'start_time': startTime,
      'end_time': endTime,
      'blocked_end_time': blockedEndTime,
      'status': status,
      'manage_token': manageToken,
      'locale': locale,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  Booking copyWith({
    String? dateKey,
    String? startTime,
    String? endTime,
    String? blockedEndTime,
    String? status,
    String? updatedAt,
  }) {
    return Booking(
      id: id,
      serviceId: serviceId,
      serviceNameDe: serviceNameDe,
      serviceNameEn: serviceNameEn,
      serviceDurationMins: serviceDurationMins,
      servicePriceChf: servicePriceChf,
      dateKey: dateKey ?? this.dateKey,
      clientName: clientName,
      clientPhone: clientPhone,
      clientEmail: clientEmail,
      clientNote: clientNote,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      blockedEndTime: blockedEndTime ?? this.blockedEndTime,
      status: status ?? this.status,
      manageToken: manageToken,
      locale: locale,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
