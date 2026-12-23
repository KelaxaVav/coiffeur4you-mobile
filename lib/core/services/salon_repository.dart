import '../models/blocked_slot.dart';
import '../models/booking.dart';
import '../models/salon_service.dart';
import '../models/salon_settings.dart';
import '../models/working_hour.dart';

class SlotConflictException implements Exception {
  const SlotConflictException([
    this.message = 'Slot is already taken or blocked',
  ]);
  final String message;

  @override
  String toString() => message;
}

class PastTimeException implements Exception {
  const PastTimeException([
    this.message = 'Bookings or blocks in the past are not allowed',
  ]);
  final String message;

  @override
  String toString() => message;
}

/// Shared contract implemented by both [FirestoreService] (live Firebase)
/// and [DemoSalonRepository] (offline interactive demo mode).
abstract class SalonRepository {
  Stream<List<Booking>> watchBookingsForMonth(String monthKey);
  Future<Booking?> getBookingById(String bookingId);
  Future<List<Booking>> searchBookings(String query);
  Stream<List<BlockedSlot>> watchBlockedSlotsForMonth(String monthKey);
  Stream<List<BlockedSlot>> watchUpcomingBlockedSlots();
  Stream<List<SalonService>> watchServices();
  Stream<List<WorkingHour>> watchWorkingHours();
  Stream<SalonSettings> watchSettings();
  Stream<bool> watchIsOffline();

  Future<Booking> createWalkInBooking({
    required SalonService service,
    required String dateKey,
    required String startTimeHHMM,
    required String clientName,
    String clientPhone = '',
    String? clientNote,
    String locale = 'de',
  });

  Future<Booking> rescheduleBooking({
    required Booking booking,
    required String newDateKey,
    required String newStartTimeHHMM,
    int bufferMins = 5,
  });

  Future<void> cancelBooking(String bookingId);

  Future<List<BlockedSlot>> createBlockedSlots({
    required String startDateKey,
    String? endDateKey,
    required bool allDay,
    String? startTimeHHMM,
    String? endTimeHHMM,
    String? reason,
    required String createdByUid,
  });

  Future<void> deleteBlockedSlot(String blockId);
  Future<void> saveWorkingHours(List<WorkingHour> hours);
  Future<void> saveSettings(SalonSettings settings);
  Future<void> upsertService(SalonService service);
  Future<void> deleteService(String serviceId);

  Future<void> registerOwnerDevice({
    required String token,
    required String platform,
    required String ownerUid,
    required String locale,
    String? deviceName,
  });

  Future<void> unregisterOwnerDevice(String token);
}
