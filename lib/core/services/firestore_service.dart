import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/blocked_slot.dart';
import '../models/booking.dart';
import '../models/salon_service.dart';
import '../models/salon_settings.dart';
import '../models/working_hour.dart';
import '../utils/zurich_time.dart';
import 'salon_repository.dart';

export 'salon_repository.dart' show PastTimeException, SlotConflictException;

class FirestoreService implements SalonRepository {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');
  CollectionReference<Map<String, dynamic>> get _services =>
      _db.collection('services');
  CollectionReference<Map<String, dynamic>> get _workingHours =>
      _db.collection('working_hours');
  CollectionReference<Map<String, dynamic>> get _blockedSlots =>
      _db.collection('blocked_slots');
  CollectionReference<Map<String, dynamic>> get _ownerDevices =>
      _db.collection('owner_devices');
  DocumentReference<Map<String, dynamic>> get _salonSettings =>
      _db.collection('settings').doc('salon');

  /// Streams all bookings within a calendar month ("YYYY-MM") ordered by start_time.
  @override
  Stream<List<Booking>> watchBookingsForMonth(String monthKey) {
    final startKey = '$monthKey-01';
    final endKey = '$monthKey-31';
    return _bookings
        .where('date_key', isGreaterThanOrEqualTo: startKey)
        .where('date_key', isLessThanOrEqualTo: endKey)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((d) => Booking.fromMap(d.data(), docId: d.id))
              .toList();
          items.sort((a, b) => a.startTime.compareTo(b.startTime));
          return items;
        });
  }

  /// Fetches a single booking by ID (used when tapping a push notification).
  @override
  Future<Booking?> getBookingById(String bookingId) async {
    final snap = await _bookings.doc(bookingId).get();
    if (!snap.exists || snap.data() == null) return null;
    return Booking.fromMap(snap.data()!, docId: snap.id);
  }

  @override
  Future<List<Booking>> searchBookings(String query) async {
    final q = query.trim().toLowerCase();
    final snap = await _bookings.get();
    final items = snap.docs
        .map((d) => Booking.fromMap(d.data(), docId: d.id))
        .where((b) {
          if (q.isEmpty) return true;
          return b.clientName.toLowerCase().contains(q) ||
              b.clientPhone.toLowerCase().contains(q) ||
              b.serviceNameDe.toLowerCase().contains(q) ||
              b.serviceNameEn.toLowerCase().contains(q) ||
              b.dateKey.contains(q);
        })
        .toList();
    items.sort((a, b) => b.startTime.compareTo(a.startTime));
    return items.take(50).toList();
  }

  /// Streams all blocked_slots for a calendar month ("YYYY-MM").
  @override
  Stream<List<BlockedSlot>> watchBlockedSlotsForMonth(String monthKey) {
    final startKey = '$monthKey-01';
    final endKey = '$monthKey-31';
    return _blockedSlots
        .where('date_key', isGreaterThanOrEqualTo: startKey)
        .where('date_key', isLessThanOrEqualTo: endKey)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((d) => BlockedSlot.fromMap(d.data(), docId: d.id))
              .toList();
          items.sort((a, b) {
            final byDate = a.dateKey.compareTo(b.dateKey);
            return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
          });
          return items;
        });
  }

  /// Streams upcoming blocked_slots from today onward.
  @override
  Stream<List<BlockedSlot>> watchUpcomingBlockedSlots() {
    final todayKey = todayZurichDateKey();
    return _blockedSlots
        .where('date_key', isGreaterThanOrEqualTo: todayKey)
        .snapshots()
        .map((snap) {
          final items = snap.docs
              .map((d) => BlockedSlot.fromMap(d.data(), docId: d.id))
              .toList();
          items.sort((a, b) {
            final byDate = a.dateKey.compareTo(b.dateKey);
            return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
          });
          return items;
        });
  }

  /// Streams all salon services sorted by `sort_order`.
  @override
  Stream<List<SalonService>> watchServices() {
    return _services.snapshots().map((snap) {
      final items = snap.docs
          .map((d) => SalonService.fromMap(d.data(), docId: d.id))
          .toList();
      items.sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        return byOrder != 0 ? byOrder : a.nameDe.compareTo(b.nameDe);
      });
      return items;
    });
  }

  /// Streams all 7 working hour documents sorted 0..6.
  @override
  Stream<List<WorkingHour>> watchWorkingHours() {
    return _workingHours.snapshots().map((snap) {
      final map = <int, WorkingHour>{
        for (var i = 0; i < 7; i++)
          i: WorkingHour(
            dayOfWeek: i,
            startTime: '09:00',
            endTime: '18:30',
            isOff: i == 0,
            breaks: const [],
          ),
      };
      for (final doc in snap.docs) {
        final parsed = WorkingHour.fromMap(
          doc.data(),
          fallbackDay: int.tryParse(doc.id),
        );
        map[parsed.dayOfWeek] = parsed;
      }
      final list = map.values.toList();
      list.sort((a, b) => a.dayOfWeek.compareTo(b.dayOfWeek));
      return list;
    });
  }

  @override
  Stream<SalonSettings> watchSettings() {
    return _salonSettings.snapshots().map((snap) {
      if (!snap.exists || snap.data() == null) return SalonSettings.fallback;
      return SalonSettings.fromMap(snap.data()!);
    });
  }

  @override
  Stream<bool> watchIsOffline() {
    return _salonSettings
        .snapshots(includeMetadataChanges: true)
        .map((snap) => snap.metadata.isFromCache);
  }

  /// Creates a manual/walk-in booking inside a Firestore transaction while
  /// verifying there are no overlapping confirmed bookings or blocked slots.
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
    final nowIso = DateTime.now().toUtc().toIso8601String();

    // Pre-fetch same-day bookings & blocked_slots (client SDK transactions only
    // support DocumentReference gets, so we read current day docs and re-verify
    // inside the transaction).
    final dayBookingsSnap = await _bookings
        .where('date_key', isEqualTo: dateKey)
        .get();
    final dayBlocksSnap = await _blockedSlots
        .where('date_key', isEqualTo: dateKey)
        .get();

    final bookingRef = _bookings.doc();
    final booking = Booking(
      id: bookingRef.id,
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
      manageToken: _generateRandomHex(24),
      locale: locale == 'en' ? 'en' : 'de',
      createdAt: nowIso,
      updatedAt: nowIso,
    );

    await _db.runTransaction((tx) async {
      for (final blockDoc in dayBlocksSnap.docs) {
        final fresh = await tx.get(blockDoc.reference);
        if (!fresh.exists || fresh.data() == null) continue;
        final blk = BlockedSlot.fromMap(fresh.data()!, docId: fresh.id);
        if (blk.allDay ||
            intervalsOverlap(startUtc, blockedEndUtc, blk.startUtc, blk.endUtc)) {
          throw const SlotConflictException('Time overlaps a blocked slot');
        }
      }

      for (final bkDoc in dayBookingsSnap.docs) {
        final fresh = await tx.get(bkDoc.reference);
        if (!fresh.exists || fresh.data() == null) continue;
        final existing = Booking.fromMap(fresh.data()!, docId: fresh.id);
        if (!existing.isConfirmed) continue;
        if (intervalsOverlap(
          startUtc,
          blockedEndUtc,
          existing.startUtc,
          existing.blockedEndUtc,
        )) {
          throw const SlotConflictException('Time overlaps an existing booking');
        }
      }

      tx.set(bookingRef, booking.toMap());
    });

    return booking;
  }

  /// Soft-cancels a booking (hard delete is forbidden by `firestore.rules`).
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
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final dayBookingsSnap = await _bookings
        .where('date_key', isEqualTo: newDateKey)
        .get();
    final dayBlocksSnap = await _blockedSlots
        .where('date_key', isEqualTo: newDateKey)
        .get();

    final updated = booking.copyWith(
      dateKey: newDateKey,
      startTime: startUtc.toIso8601String(),
      endTime: endUtc.toIso8601String(),
      blockedEndTime: blockedEndUtc.toIso8601String(),
      updatedAt: nowIso,
    );

    final targetRef = _bookings.doc(booking.id);
    await _db.runTransaction((tx) async {
      for (final blockDoc in dayBlocksSnap.docs) {
        final fresh = await tx.get(blockDoc.reference);
        if (!fresh.exists || fresh.data() == null) continue;
        final blk = BlockedSlot.fromMap(fresh.data()!, docId: fresh.id);
        if (blk.allDay ||
            intervalsOverlap(startUtc, blockedEndUtc, blk.startUtc, blk.endUtc)) {
          throw const SlotConflictException('Time overlaps a blocked slot');
        }
      }

      for (final bkDoc in dayBookingsSnap.docs) {
        if (bkDoc.id == booking.id) continue;
        final fresh = await tx.get(bkDoc.reference);
        if (!fresh.exists || fresh.data() == null) continue;
        final existing = Booking.fromMap(fresh.data()!, docId: fresh.id);
        if (!existing.isConfirmed) continue;
        if (intervalsOverlap(
          startUtc,
          blockedEndUtc,
          existing.startUtc,
          existing.blockedEndUtc,
        )) {
          throw const SlotConflictException('Time overlaps an existing booking');
        }
      }

      tx.update(targetRef, {
        'date_key': updated.dateKey,
        'start_time': updated.startTime,
        'end_time': updated.endTime,
        'blocked_end_time': updated.blockedEndTime,
        'updated_at': updated.updatedAt,
      });
    });

    return updated;
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    await _bookings.doc(bookingId).update({
      'status': 'cancelled',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Creates one or more blocked_slots (single day or multi-day vacation range).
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
    final batch = _db.batch();
    final created = <BlockedSlot>[];

    for (final key in dateKeys) {
      final ref = _blockedSlots.doc();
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
        id: ref.id,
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
      batch.set(ref, slot.toMap());
      created.add(slot);
    }

    await batch.commit();
    return created;
  }

  @override
  Future<void> deleteBlockedSlot(String blockId) async {
    await _blockedSlots.doc(blockId).delete();
  }

  @override
  Future<void> saveWorkingHours(List<WorkingHour> hours) async {
    final batch = _db.batch();
    for (final hr in hours) {
      batch.set(_workingHours.doc('${hr.dayOfWeek}'), hr.toMap());
    }
    await batch.commit();
  }

  @override
  Future<void> saveSettings(SalonSettings settings) async {
    await _salonSettings.set(settings.toMap());
  }

  @override
  Future<void> upsertService(SalonService service) async {
    final id = service.id.isNotEmpty ? service.id : _slugifyServiceId(service.nameDe);
    final toSave = SalonService(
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
    await _services.doc(id).set(toSave.toMap());
  }

  @override
  Future<void> deleteService(String serviceId) async {
    await _services.doc(serviceId).delete();
  }

  /// Registers or updates the owner's FCM push token in `owner_devices/{token}`.
  @override
  Future<void> registerOwnerDevice({
    required String token,
    required String platform,
    required String ownerUid,
    required String locale,
    String? deviceName,
  }) async {
    await _ownerDevices.doc(token).set({
      'token': token,
      'platform': platform == 'ios' ? 'ios' : 'android',
      'owner_uid': ownerUid,
      'locale': locale == 'en' ? 'en' : 'de',
      'device_name': deviceName,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> unregisterOwnerDevice(String token) async {
    if (token.isEmpty) return;
    await _ownerDevices.doc(token).delete();
  }

  String _generateRandomHex(int bytes) {
    final rng = Random.secure();
    final buffer = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  String _slugifyServiceId(String name) {
    final base = name
        .toLowerCase()
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final suffix = _generateRandomHex(3);
    return '${base.isEmpty ? 'service' : base}-$suffix';
  }
}
