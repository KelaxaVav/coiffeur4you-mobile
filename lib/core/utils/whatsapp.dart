import 'package:url_launcher/url_launcher.dart';
import '../models/booking.dart';
import 'zurich_time.dart';

/// Normalizes Swiss / international phone strings into pure WhatsApp digits.
String normalizeWhatsAppDigits(String rawPhone) {
  var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  }
  if (digits.startsWith('0') && digits.length == 10) {
    digits = '41${digits.substring(1)}';
  }
  return digits;
}

Uri? buildOwnerToClientWhatsAppUri(Booking booking) {
  final digits = normalizeWhatsAppDigits(booking.clientPhone);
  if (digits.length < 7) return null;

  final dateLabel = formatZurichDisplayDate(booking.dateKey, booking.locale);
  final timeLabel = formatUtcIsoToZurichHHMM(booking.startTime);
  final serviceName = booking.serviceNameFor(booking.locale);

  final message = booking.locale == 'en'
      ? 'Hello ${booking.clientName}, this is Coiffeur 4 you Basel regarding your appointment ($serviceName) on $dateLabel at $timeLabel.'
      : 'Hallo ${booking.clientName}, hier ist Coiffeur 4 you Basel bezüglich Ihrem Termin ($serviceName) am $dateLabel um $timeLabel Uhr.';

  return Uri.https('wa.me', '/$digits', {'text': message});
}

Future<bool> openClientWhatsApp(Booking booking) async {
  final uri = buildOwnerToClientWhatsAppUri(booking);
  if (uri == null) return false;
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<bool> callClientPhone(String phone) async {
  final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
  if (cleaned.isEmpty) return false;
  final uri = Uri(scheme: 'tel', path: cleaned);
  return launchUrl(uri);
}
