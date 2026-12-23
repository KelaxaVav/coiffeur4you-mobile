class SalonService {
  const SalonService({
    required this.id,
    required this.nameDe,
    required this.nameEn,
    this.descriptionDe,
    this.descriptionEn,
    required this.category,
    required this.durationMins,
    required this.bufferMins,
    required this.priceChf,
    required this.sortOrder,
    required this.isActive,
  });

  final String id;
  final String nameDe;
  final String nameEn;
  final String? descriptionDe;
  final String? descriptionEn;
  final String category; // 'haircuts' | 'coloring' | 'treatments' | 'styling'
  final int durationMins;
  final int bufferMins;
  final double priceChf;
  final int sortOrder;
  final bool isActive;

  String nameFor(String locale) => locale == 'en' ? nameEn : nameDe;

  factory SalonService.fromMap(Map<String, dynamic> map, {String? docId}) {
    return SalonService(
      id: (map['id'] as String?) ?? docId ?? '',
      nameDe: (map['name_de'] as String?) ?? '',
      nameEn: (map['name_en'] as String?) ?? '',
      descriptionDe: map['description_de'] as String?,
      descriptionEn: map['description_en'] as String?,
      category: (map['category'] as String?) ?? 'haircuts',
      durationMins: (map['duration_mins'] as num?)?.toInt() ?? 30,
      bufferMins: (map['buffer_mins'] as num?)?.toInt() ?? 5,
      priceChf: (map['price_chf'] as num?)?.toDouble() ?? 0,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 50,
      isActive: (map['is_active'] as bool?) ?? true,
    );
  }

  /// Exact allowed keys validated by `firestore.rules`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name_de': nameDe,
      'name_en': nameEn,
      'description_de': descriptionDe ?? '',
      'description_en': descriptionEn ?? '',
      'category': category,
      'duration_mins': durationMins,
      'buffer_mins': bufferMins,
      'price_chf': priceChf,
      'sort_order': sortOrder,
      'is_active': isActive,
    };
  }

  SalonService copyWith({
    String? nameDe,
    String? nameEn,
    String? descriptionDe,
    String? descriptionEn,
    String? category,
    int? durationMins,
    int? bufferMins,
    double? priceChf,
    int? sortOrder,
    bool? isActive,
  }) {
    return SalonService(
      id: id,
      nameDe: nameDe ?? this.nameDe,
      nameEn: nameEn ?? this.nameEn,
      descriptionDe: descriptionDe ?? this.descriptionDe,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      category: category ?? this.category,
      durationMins: durationMins ?? this.durationMins,
      bufferMins: bufferMins ?? this.bufferMins,
      priceChf: priceChf ?? this.priceChf,
      sortOrder: sortOrder ?? this.sortOrder,
      isActive: isActive ?? this.isActive,
    );
  }
}
