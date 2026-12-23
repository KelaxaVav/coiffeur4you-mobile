class SalonSettings {
  const SalonSettings({
    required this.id,
    required this.salonName,
    required this.legalName,
    required this.ownerName,
    required this.uidNumber,
    required this.phone,
    required this.whatsappNumber,
    required this.email,
    required this.address,
    required this.street,
    required this.postalCode,
    required this.city,
    required this.canton,
    required this.country,
    required this.timezone,
  });

  final String id;
  final String salonName;
  final String legalName;
  final String ownerName;
  final String uidNumber;
  final String phone;
  final String whatsappNumber;
  final String email;
  final String address;
  final String street;
  final String postalCode;
  final String city;
  final String canton;
  final String country;
  final String timezone;

  static const SalonSettings fallback = SalonSettings(
    id: 'salon',
    salonName: 'Coiffeur 4 you',
    legalName: 'Coiffeur 4 you Basel Kanagarathinam',
    ownerName: 'Nirojan Kanagarathinam',
    uidNumber: 'CHE-140.800.585',
    phone: '+41 61 322 32 60',
    whatsappNumber: '41613223260',
    email: '',
    address: 'Elsässerstrasse 21, 4056 Basel',
    street: 'Elsässerstrasse 21',
    postalCode: '4056',
    city: 'Basel',
    canton: 'BS',
    country: 'CH',
    timezone: 'Europe/Zurich',
  );

  factory SalonSettings.fromMap(Map<String, dynamic> map) {
    return SalonSettings(
      id: 'salon',
      salonName: (map['salon_name'] as String?) ?? fallback.salonName,
      legalName: (map['legal_name'] as String?) ?? fallback.legalName,
      ownerName: (map['owner_name'] as String?) ?? fallback.ownerName,
      uidNumber: (map['uid_number'] as String?) ?? fallback.uidNumber,
      phone: (map['phone'] as String?) ?? fallback.phone,
      whatsappNumber:
          (map['whatsapp_number'] as String?) ?? fallback.whatsappNumber,
      email: (map['email'] as String?) ?? '',
      address: (map['address'] as String?) ?? fallback.address,
      street: (map['street'] as String?) ?? fallback.street,
      postalCode: (map['postal_code'] as String?) ?? fallback.postalCode,
      city: (map['city'] as String?) ?? fallback.city,
      canton: (map['canton'] as String?) ?? fallback.canton,
      country: (map['country'] as String?) ?? fallback.country,
      timezone: (map['timezone'] as String?) ?? fallback.timezone,
    );
  }

  /// Exact 15-key Firestore payload validated by `firestore.rules`.
  Map<String, dynamic> toMap() {
    return {
      'id': 'salon',
      'salon_name': salonName,
      'legal_name': legalName,
      'owner_name': ownerName,
      'uid_number': uidNumber,
      'phone': phone,
      'whatsapp_number': whatsappNumber,
      'email': email,
      'address': address,
      'street': street,
      'postal_code': postalCode,
      'city': city,
      'canton': canton,
      'country': country,
      'timezone': timezone,
    };
  }
}
