import 'dart:async';

import '../models/blocked_slot.dart';
import '../models/booking.dart';
import '../models/salon_service.dart';
import '../models/salon_settings.dart';
import '../models/working_hour.dart';
import '../utils/zurich_time.dart';
import 'salon_repository.dart';

/// Fully interactive in-memory repository for Demo Login mode.
/// Pre-seeded with realistic Coiffeur 4 you Basel data for today and upcoming days.
class DemoSalonRepository implements SalonRepository {
  DemoSalonRepository() {
    _seedInitialData();
  }

  final _changeController = StreamController<void>.broadcast();
  final List<Booking> _bookings = [];
  final List<BlockedSlot> _blocks = [];
  final List<SalonService> _services = [];
  final List<WorkingHour> _workingHours = [];
  SalonSettings _settings = SalonSettings.fallback;
  int _idCounter = 100;

  void _notify() {
    if (!_changeController.isClosed) {
      _changeController.add(null);
    }
  }

  Stream<T> _reactiveStream<T>(T Function() compute) async* {
    yield compute();
    await for (final _ in _changeController.stream) {
      yield compute();
    }
  }

  void _seedInitialData() {
    final today = todayZurichDateKey();
    final tomorrow = addDaysToDateKey(today, 1);
    final inTwoDays = addDaysToDateKey(today, 2);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    _services.addAll(const [
      SalonService(
        id: 'herren-schnitt',
        nameDe: 'Herrenhaarschnitt',
        nameEn: "Men's Haircut",
        descriptionDe: 'Waschen, präziser Schnitt, Kopfmassage & Styling',
        descriptionEn: 'Wash, precision cut, head massage & styling',
        category: 'haircuts',
        durationMins: 35,
        bufferMins: 5,
        priceChf: 45,
        sortOrder: 10,
        isActive: true,
      ),
      SalonService(
        id: 'herren-fade-bart',
        nameDe: 'Skin Fade & Bartpflege',
        nameEn: 'Skin Fade & Beard Trim',
        descriptionDe: 'Übergang, Konturen & Pflegeöl',
        descriptionEn: 'Clean fade, beard shaping & grooming oil',
        category: 'haircuts',
        durationMins: 50,
        bufferMins: 5,
        priceChf: 65,
        sortOrder: 20,
        isActive: true,
      ),
      SalonService(
        id: 'damen-schnitt',
        nameDe: 'Damenhaarschnitt & Föhnen',
        nameEn: "Women's Cut & Blow-Dry",
        descriptionDe: 'Beratung, Waschen, Schnitt & Finish',
        descriptionEn: 'Consultation, wash, cut & blow-dry',
        category: 'haircuts',
        durationMins: 60,
        bufferMins: 10,
        priceChf: 78,
        sortOrder: 30,
        isActive: true,
      ),
      SalonService(
        id: 'balayage-color',
        nameDe: 'Balayage / Ansatzfarbe',
        nameEn: 'Balayage / Root Colour',
        descriptionDe: 'Individuelle Farbberatung inkl. Pflege',
        descriptionEn: 'Custom colour with gloss treatment',
        category: 'coloring',
        durationMins: 120,
        bufferMins: 10,
        priceChf: 165,
        sortOrder: 40,
        isActive: true,
      ),
      SalonService(
        id: 'bart-trim',
        nameDe: 'Bartpflege & Konturen',
        nameEn: 'Beard Trim & Line-Up',
        category: 'styling',
        durationMins: 20,
        bufferMins: 5,
        priceChf: 25,
        sortOrder: 50,
        isActive: true,
      ),
      SalonService(
        id: 'kinder-schnitt',
        nameDe: 'Kinderhaarschnitt (bis 12 J.)',
        nameEn: "Children's Haircut (up to 12)",
        category: 'haircuts',
        durationMins: 25,
        bufferMins: 5,
        priceChf: 30,
        sortOrder: 60,
        isActive: true,
      ),
    ]);

    _workingHours.addAll(const [
      WorkingHour(
        dayOfWeek: 0,
        startTime: '09:00',
        endTime: '18:00',
        isOff: true,
        breaks: [],
      ),
      WorkingHour(
        dayOfWeek: 1,
        startTime: '09:00',
        endTime: '18:30',
        isOff: false,
        breaks: [
          BreakWindow(
            startTime: '12:00',
            endTime: '13:15',
            label: 'Mittagspause',
          ),
        ],
      ),
      WorkingHour(
        dayOfWeek: 2,
        startTime: '09:00',
        endTime: '18:30',
        isOff: false,
        breaks: [
          BreakWindow(
            startTime: '12:00',
            endTime: '13:15',
            label: 'Mittagspause',
          ),
        ],
      ),
      WorkingHour(
        dayOfWeek: 3,
        startTime: '09:00',
        endTime: '18:30',
        isOff: false,
        breaks: [
          BreakWindow(
            startTime: '12:00',
            endTime: '13:15',
            label: 'Mittagspause',
          ),
        ],
      ),
      WorkingHour(
        dayOfWeek: 4,
        startTime: '09:00',
        endTime: '19:00',
        isOff: false,
        breaks: [
          BreakWindow(
            startTime: '12:00',
            endTime: '13:15',
            label: 'Mittagspause',
          ),
        ],
      ),
      WorkingHour(
        dayOfWeek: 5,
        startTime: '09:00',
        endTime: '18:30',
        isOff: false,
        breaks: [
          BreakWindow(
            startTime: '12:00',
            endTime: '13:15',
            label: 'Mittagspause',
          ),
        ],
      ),
      WorkingHour(
        dayOfWeek: 6,
        startTime: '09:00',
        endTime: '16:00',
        isOff: false,
        breaks: [],
      ),
    ]);

    Booking makeBooking({
      required String id,
      required SalonService svc,
      required String dateKey,
      required String hhmm,
      required String clientName,
      required String clientPhone,
      String? note,
      String status = 'confirmed',
      String locale = 'de',
    }) {
      final start = zurichWallTimeToUtc(dateKey, hhmm);
      final end = start.add(Duration(minutes: svc.durationMins));
      final blockedEnd = start.add(
        Duration(minutes: svc.durationMins + svc.bufferMins),
      );
      return Booking(
        id: id,
        serviceId: svc.id,
        serviceNameDe: svc.nameDe,
        serviceNameEn: svc.nameEn,
        serviceDurationMins: svc.durationMins,
        servicePriceChf: svc.priceChf,
        dateKey: dateKey,
        clientName: clientName,
        clientPhone: clientPhone,
        clientEmail: null,
        clientNote: note,
        startTime: start.toIso8601String(),
        endTime: end.toIso8601String(),
        blockedEndTime: blockedEnd.toIso8601String(),
        status: status,
        manageToken: 'demo_token_$id',
        locale: locale,
        createdAt: nowIso,
        updatedAt: nowIso,
      );
    }

    _bookings.addAll([
      makeBooking(
        id: 'demo_bk_1',
        svc: _services[0],
        dateKey: today,
        hhmm: '09:30',
        clientName: 'Lukas Meyer',
        clientPhone: '+41 79 345 12 88',
        note: 'Seiten kurz, oben leicht kürzen',
      ),
      makeBooking(
        id: 'demo_bk_2',
        svc: _services[1],
        dateKey: today,
        hhmm: '10:30',
        clientName: 'Jose Javier G.',
        clientPhone: '+41 78 612 44 19',
        note: 'Mid skin fade + beard line-up',
        locale: 'en',
      ),
      makeBooking(
        id: 'demo_bk_3',
        svc: _services[2],
        dateKey: today,
        hhmm: '13:30',
        clientName: 'Elena Brunner',
        clientPhone: '+41 76 501 90 23',
      ),
      makeBooking(
        id: 'demo_bk_4',
        svc: _services[4],
        dateKey: today,
        hhmm: '16:15',
        clientName: 'Marco Keller',
        clientPhone: '+41 79 811 02 45',
        status: 'cancelled',
      ),
      makeBooking(
        id: 'demo_bk_5',
        svc: _services[1],
        dateKey: tomorrow,
        hhmm: '10:00',
        clientName: 'Roger Weber',
        clientPhone: '+41 79 204 77 10',
        note: 'Wie immer mit Kopfmassage',
      ),
      makeBooking(
        id: 'demo_bk_6',
        svc: _services[3],
        dateKey: inTwoDays,
        hhmm: '14:00',
        clientName: 'Sofia Schmid',
        clientPhone: '+41 78 900 31 54',
      ),
    ]);

    final blkStart = zurichWallTimeToUtc(today, '15:00');
    final blkEnd = zurichWallTimeToUtc(today, '15:45');
    _blocks.add(
      BlockedSlot(
        id: 'demo_blk_1',
        dateKey: today,
        startTime: blkStart.toIso8601String(),
        endTime: blkEnd.toIso8601String(),
        allDay: false,
        reason: 'Produktlieferung / Pause',
        createdAt: nowIso,
        createdBy: 'demo-owner',
      ),
    );
  }

  @override
  Stream<List<Booking>> watchBookingsForMonth(String monthKey) {
    final prefix = '$monthKey-';
    return _reactiveStream(() {
      final list = _bookings
          .where((b) => b.dateKey.startsWith(prefix))
          .toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    for (final b in _bookings) {
      if (b.id == bookingId) return b;
    }
    return null;
  }

  @override
  Future<List<Booking>> searchBookings(String query) async {
    final q = query.trim().toLowerCase();
    final items = _bookings.where((b) {
      if (q.isEmpty) return true;
      return b.clientName.toLowerCase().contains(q) ||
          b.clientPhone.toLowerCase().contains(q) ||
          b.serviceNameDe.toLowerCase().contains(q) ||
          b.serviceNameEn.toLowerCase().contains(q) ||
          b.dateKey.contains(q);
    }).toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    return items.take(50).toList();
  }

  @override
  Stream<List<BlockedSlot>> watchBlockedSlotsForMonth(String monthKey) {
    final prefix = '$monthKey-';
    return _reactiveStream(() {
      final list = _blocks
          .where((b) => b.dateKey.startsWith(prefix))
          .toList()
        ..sort((a, b) {
          final byDate = a.dateKey.compareTo(b.dateKey);
          return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
        });
      return list;
    });
  }

  @override
  Stream<List<BlockedSlot>> watchUpcomingBlockedSlots() {
    return _reactiveStream(() {
      final today = todayZurichDateKey();
      final list = _blocks
          .where((b) => b.dateKey.compareTo(today) >= 0)
          .toList()
        ..sort((a, b) {
          final byDate = a.dateKey.compareTo(b.dateKey);
          return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
        });
      return list;
    });
  }

  @override
  Stream<List<SalonService>> watchServices() {
    return _reactiveStream(() {
      final list = List<SalonService>.from(_services)
        ..sort((a, b) {
          final byOrder = a.sortOrder.compareTo(b.sortOrder);
          return byOrder != 0 ? byOrder : a.nameDe.compareTo(b.nameDe);
        });
      return list;
    });
  }

  @override
  Stream<List<WorkingHour>> watchWorkingHours() {
    return _reactiveStream(() {
      final list = List<WorkingHour>.from(_workingHours)
        ..sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
      return list;
    });
  }

  @override
  Stream<SalonSettings> watchSettings() {
    return _reactiveStream(() => _settings);
  }

  @override
  Stream<bool> watchIsOffline() {
    return Stream<bool>.value(false);
  }

  @override
  Future<Booking> createWalkInBooking({
    required SalonService service,
    required String dateKey,
    required String startTimeHHMM,
    required String clientName,
    String clientPhone = '',
    String? clientNote,
    String locale = 'de',
  }) async {
    final todayKey = todayZurichDateKey();
    final startUtc = zurichWallTimeToUtc(dateKey, startTimeHHMM);
    final graceCutoffUtc = DateTime.now().toUtc().subtract(
      const Duration(minutes: 5),
    );
    if (dateKey.compareTo(todayKey) < 0 || startUtc.isBefore(graceCutoffUtc)) {
      throw const PastTimeException();
    }
    final endUtc = startUtc.add(Duration(minutes: service.durationMins));
    final blockedEndUtc = startUtc.add(
      Duration(minutes: service.durationMins + service.bufferMins),
    );

    for (final blk in _blocks.where((b) => b.dateKey == dateKey)) {
      if (blk.allDay ||
          intervalsOverlap(startUtc, blockedEndUtc, blk.startUtc, blk.endUtc)) {
        throw const SlotConflictException('Time overlaps a blocked slot');
      }
    }

    for (final existing in _bookings.where(
      (b) => b.dateKey == dateKey && b.isConfirmed,
    )) {
      if (intervalsOverlap(
        startUtc,
        blockedEndUtc,
        existing.startUtc,
        existing.blockedEndUtc,
      )) {
        throw const SlotConflictException('Time overlaps an existing booking');
      }
    }

    final id = 'demo_bk_${++_idCounter}';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final created = Booking(
      id: id,
      serviceId: service.id,
      serviceNameDe: service.nameDe,
      serviceNameEn: service.nameEn,
      serviceDurationMins: service.durationMins,
      servicePriceChf: service.priceChf,
      dateKey: dateKey,
      clientName: clientName.trim(),
      clientPhone: clientPhone.trim().isEmpty ? 'Walk-In' : clientPhone.trim(),
      clientEmail: null,
      clientNote: (clientNote != null && clientNote.trim().isNotEmpty)
          ? clientNote.trim()
          : null,
      startTime: startUtc.toIso8601String(),
      endTime: endUtc.toIso8601String(),
      blockedEndTime: blockedEndUtc.toIso8601String(),
      status: 'confirmed',
      manageToken: 'demo_token_$id',
      locale: locale == 'en' ? 'en' : 'de',
      createdAt: nowIso,
      updatedAt: nowIso,
    );
    _bookings.add(created);
    _notify();
    return created;
  }

  @override
  Future<Booking> rescheduleBooking({
    required Booking booking,
    required String newDateKey,
    required String newStartTimeHHMM,
    int bufferMins = 5,
  }) async {
    final todayKey = todayZurichDateKey();
    final startUtc = zurichWallTimeToUtc(newDateKey, newStartTimeHHMM);
    final graceCutoffUtc = DateTime.now().toUtc().subtract(
      const Duration(minutes: 5),
    );
    if (newDateKey.compareTo(todayKey) < 0 || startUtc.isBefore(graceCutoffUtc)) {
      throw const PastTimeException();
    }
    final endUtc = startUtc.add(Duration(minutes: booking.serviceDurationMins));
    final blockedEndUtc = startUtc.add(
      Duration(minutes: booking.serviceDurationMins + bufferMins),
    );

    for (final blk in _blocks.where((b) => b.dateKey == newDateKey)) {
      if (blk.allDay ||
          intervalsOverlap(startUtc, blockedEndUtc, blk.startUtc, blk.endUtc)) {
        throw const SlotConflictException('Time overlaps a blocked slot');
      }
    }

    for (final existing in _bookings.where(
      (b) => b.id != booking.id && b.dateKey == newDateKey && b.isConfirmed,
    )) {
      if (intervalsOverlap(
        startUtc,
        blockedEndUtc,
        existing.startUtc,
        existing.blockedEndUtc,
      )) {
        throw const SlotConflictException('Time overlaps an existing booking');
      }
    }

    final idx = _bookings.indexWhere((b) => b.id == booking.id);
    if (idx < 0) return booking;
    final updated = _bookings[idx].copyWith(
      dateKey: newDateKey,
      startTime: startUtc.toIso8601String(),
      endTime: endUtc.toIso8601String(),
      blockedEndTime: blockedEndUtc.toIso8601String(),
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _bookings[idx] = updated;
    _notify();
    return updated;
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    _bookings[idx] = _bookings[idx].copyWith(
      status: 'cancelled',
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    _notify();
  }

  @override
  Future<List<BlockedSlot>> createBlockedSlots({
    required String startDateKey,
    String? endDateKey,
    required bool allDay,
    String? startTimeHHMM,
    String? endTimeHHMM,
    String? reason,
    required String createdByUid,
  }) async {
    final todayKey = todayZurichDateKey();
    if (startDateKey.compareTo(todayKey) < 0) {
      throw const PastTimeException();
    }
    final lastKey = (endDateKey != null && endDateKey.isNotEmpty)
        ? endDateKey
        : startDateKey;
    final dateKeys = <String>[];
    var cursor = startDateKey;
    while (cursor.compareTo(lastKey) <= 0 && dateKeys.length < 60) {
      dateKeys.add(cursor);
      cursor = addDaysToDateKey(cursor, 1);
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final created = <BlockedSlot>[];

    for (final key in dateKeys) {
      late final DateTime startUtc;
      late final DateTime endUtc;
      if (allDay) {
        final range = zurichDayRangeUtc(key);
        startUtc = range.start;
        endUtc = range.end;
      } else {
        startUtc = zurichWallTimeToUtc(key, startTimeHHMM ?? '12:00');
        endUtc = zurichWallTimeToUtc(key, endTimeHHMM ?? '13:00');
      }

      final slot = BlockedSlot(
        id: 'demo_blk_${++_idCounter}',
        dateKey: key,
        startTime: startUtc.toIso8601String(),
        endTime: endUtc.toIso8601String(),
        allDay: allDay,
        reason: (reason != null && reason.trim().isNotEmpty)
            ? reason.trim()
            : null,
        createdAt: nowIso,
        createdBy: createdByUid,
      );
      _blocks.add(slot);
      created.add(slot);
    }

    _notify();
    return created;
  }

  @override
  Future<void> deleteBlockedSlot(String blockId) async {
    _blocks.removeWhere((b) => b.id == blockId);
    _notify();
  }

  @override
  Future<void> saveWorkingHours(List<WorkingHour> hours) async {
    _workingHours
      ..clear()
      ..addAll(hours);
    _notify();
  }

  @override
  Future<void> saveSettings(SalonSettings settings) async {
    _settings = settings;
    _notify();
  }

  @override
  Future<void> upsertService(SalonService service) async {
    final id = service.id.isNotEmpty ? service.id : 'demo_svc_${++_idCounter}';
    final record = SalonService(
      id: id,
      nameDe: service.nameDe,
      nameEn: service.nameEn,
      descriptionDe: service.descriptionDe,
      descriptionEn: service.descriptionEn,
      category: service.category,
      durationMins: service.durationMins,
      bufferMins: service.bufferMins,
      priceChf: service.priceChf,
      sortOrder: service.sortOrder,
      isActive: service.isActive,
    );
    final idx = _services.indexWhere((s) => s.id == id);
    if (idx >= 0) {
      _services[idx] = record;
    } else {
      _services.add(record);
    }
    _notify();
  }

  @override
  Future<void> deleteService(String serviceId) async {
    _services.removeWhere((s) => s.id == serviceId);
    _notify();
  }

  @override
  Future<void> registerOwnerDevice({
    required String token,
    required String platform,
    required String ownerUid,
    required String locale,
    String? deviceName,
  }) async {}

  @override
  Future<void> unregisterOwnerDevice(String token) async {}

  void dispose() {
    _changeController.close();
  }
}
