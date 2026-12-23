import 'package:intl/intl.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const String zurichTimezoneName = 'Europe/Zurich';

bool _tzInitialized = false;

/// Initializes the IANA timezone database once at app startup or in tests.
void ensureZurichTimezoneInitialized() {
  if (_tzInitialized) return;
  tz_data.initializeTimeZones();
  _tzInitialized = true;
}

tz.Location get zurichLocation {
  ensureZurichTimezoneInitialized();
  return tz.getLocation(zurichTimezoneName);
}

/// Returns today's calendar key ("YYYY-MM-DD") in Europe/Zurich.
String todayZurichDateKey([DateTime? now]) {
  final current = tz.TZDateTime.from((now ?? DateTime.now()).toUtc(), zurichLocation);
  return formatDateKey(current);
}

/// Formats any DateTime's calendar date (year/month/day) to "YYYY-MM-DD".
String formatDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a "YYYY-MM-DD" date key into a UTC noon DateTime safe for calendar widgets.
DateTime parseDateKey(String dateKey) {
  final parts = dateKey.split('-').map(int.parse).toList();
  return DateTime.utc(parts[0], parts[1], parts[2], 12);
}

/// Converts a Zurich wall clock dateKey ("YYYY-MM-DD") + time ("HH:mm") to UTC DateTime.
DateTime zurichWallTimeToUtc(String dateKey, String hhmm) {
  final dateParts = dateKey.split('-').map(int.parse).toList();
  final timeParts = hhmm.split(':').map(int.parse).toList();
  final zdt = tz.TZDateTime(
    zurichLocation,
    dateParts[0],
    dateParts[1],
    dateParts[2],
    timeParts[0],
    timeParts[1],
  );
  return zdt.toUtc();
}

/// Returns the full-day [start, end] UTC boundaries for a Europe/Zurich calendar day.
({DateTime start, DateTime end}) zurichDayRangeUtc(String dateKey) {
  final dateParts = dateKey.split('-').map(int.parse).toList();
  final start = tz.TZDateTime(
    zurichLocation,
    dateParts[0],
    dateParts[1],
    dateParts[2],
    0,
    0,
    0,
  ).toUtc();
  final end = tz.TZDateTime(
    zurichLocation,
    dateParts[0],
    dateParts[1],
    dateParts[2],
    23,
    59,
    59,
    999,
  ).toUtc();
  return (start: start, end: end);
}

/// Formats a UTC ISO string or DateTime into "HH:mm" in Europe/Zurich.
String formatUtcIsoToZurichHHMM(String isoUtc) {
  final dt = DateTime.parse(isoUtc).toUtc();
  final zdt = tz.TZDateTime.from(dt, zurichLocation);
  final h = zdt.hour.toString().padLeft(2, '0');
  final m = zdt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Formats a dateKey ("YYYY-MM-DD") for display in Swiss German or English.
String formatZurichDisplayDate(String dateKey, String locale) {
  final dt = parseDateKey(dateKey);
  final tag = locale == 'en' ? 'en_GB' : 'de_CH';
  return DateFormat('EEE, d. MMM yyyy', tag).format(dt);
}

/// Formats CHF price in Swiss notation ("CHF 45.–" or "CHF 45.50").
String formatChf(double amount) {
  if (amount == amount.roundToDouble()) {
    return 'CHF ${amount.toInt()}.–';
  }
  return 'CHF ${amount.toStringAsFixed(2)}';
}

/// Checks whether two half-open intervals [aStart, aEnd) and [bStart, bEnd) overlap.
bool intervalsOverlap(
  DateTime aStart,
  DateTime aEnd,
  DateTime bStart,
  DateTime bEnd,
) {
  return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
}

/// Adds [days] calendar days to a "YYYY-MM-DD" dateKey.
String addDaysToDateKey(String dateKey, int days) {
  final dt = parseDateKey(dateKey).add(Duration(days: days));
  return formatDateKey(dt);
}

/// Returns the current Europe/Zurich wall clock time as "HH:mm".
String currentZurichHHMM([DateTime? now]) {
  final zdt = tz.TZDateTime.from((now ?? DateTime.now()).toUtc(), zurichLocation);
  final h = zdt.hour.toString().padLeft(2, '0');
  final m = zdt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Adds [deltaMins] to an "HH:mm" wall clock time, clamped to 23:55.
String addMinutesToHHMM(String hhmm, int deltaMins) {
  final parts = hhmm.split(':').map(int.parse).toList();
  final total = (parts[0] * 60 + parts[1] + deltaMins).clamp(0, 23 * 60 + 55);
  final h = (total ~/ 60).toString().padLeft(2, '0');
  final m = (total % 60).toString().padLeft(2, '0');
  return '$h:$m';
}
