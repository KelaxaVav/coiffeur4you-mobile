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

/// Shared contract implemented by both [FirestoreService] (live Firebase)
/// and [DemoSalonRepository] (offline interactive demo mode).
abstract class SalonRepository {
  Stream<List<Booking>> watchBookingsForMonth(String monthKey);
  Future<Booking?> getBookingById(String bookingId);
  Stream<List<BlockedSlot>> watchBlockedSlotsForMonth(String monthKey);
  Stream<List<BlockedSlot>> watchUpcomingBlockedSlots();
  Stream<List<SalonService>> watchServices();
  Stream<List<WorkingHour>> watchWorkingHours();
  Stream<SalonSettings> watchSettings();

  Future<Booking> createWalkInBooking({
    required SalonService service,
    required String dateKey,
    required String startTimeHHMM,
    required String clientName,
    String clientPhone = '',
    String? clientNote,
    String locale = 'de',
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
