import 'package:coiffeur4you_owner/core/models/blocked_slot.dart';
import 'package:coiffeur4you_owner/core/models/booking.dart';
import 'package:coiffeur4you_owner/core/models/salon_settings.dart';
import 'package:coiffeur4you_owner/core/services/demo_salon_repository.dart';
import 'package:coiffeur4you_owner/core/services/salon_repository.dart';
import 'package:coiffeur4you_owner/core/utils/whatsapp.dart';
import 'package:coiffeur4you_owner/core/utils/zurich_time.dart';
import 'package:coiffeur4you_owner/l10n/app_strings.dart';
import 'package:coiffeur4you_owner/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    ensureZurichTimezoneInitialized();
    await Future.wait([
      initializeDateFormatting('de_CH'),
      initializeDateFormatting('en_GB'),
    ]);
  });

  group('Zurich timezone & CHF formatting', () {
    test('converts summer CEST (UTC+2) and winter CET (UTC+1) accurately', () {
      // Summer: 2026-06-15 10:00 Europe/Zurich == 08:00 UTC
      final summerUtc = zurichWallTimeToUtc('2026-06-15', '10:00');
      expect(summerUtc.toIso8601String(), '2026-06-15T08:00:00.000Z');
      expect(formatUtcIsoToZurichHHMM(summerUtc.toIso8601String()), '10:00');

      // Winter: 2026-01-15 10:00 Europe/Zurich == 09:00 UTC
      final winterUtc = zurichWallTimeToUtc('2026-01-15', '10:00');
      expect(winterUtc.toIso8601String(), '2026-01-15T09:00:00.000Z');
      expect(formatUtcIsoToZurichHHMM(winterUtc.toIso8601String()), '10:00');
    });

    test('detects overlapping intervals accurately', () {
      final a1 = DateTime.utc(2026, 6, 15, 8, 0);
      final a2 = DateTime.utc(2026, 6, 15, 9, 0);
      final b1 = DateTime.utc(2026, 6, 15, 9, 0);
      final b2 = DateTime.utc(2026, 6, 15, 10, 0);
      final c1 = DateTime.utc(2026, 6, 15, 8, 30);
      final c2 = DateTime.utc(2026, 6, 15, 9, 30);

      expect(intervalsOverlap(a1, a2, b1, b2), isFalse); // touching edge
      expect(intervalsOverlap(a1, a2, c1, c2), isTrue); // overlapping
    });

    test('formats CHF in Swiss notation', () {
      expect(formatChf(45), 'CHF 45.–');
      expect(formatChf(65.5), 'CHF 65.50');
    });
  });

  group('Firestore schema serialization', () {
    test('Booking.toMap emits the exact 19 keys required by firestore.rules', () {
      final booking = Booking(
        id: 'bk_01',
        serviceId: 'herren-schnitt',
        serviceNameDe: 'Herrenhaarschnitt',
        serviceNameEn: "Men's Haircut",
        serviceDurationMins: 35,
        servicePriceChf: 45,
        dateKey: '2026-06-15',
        clientName: 'Lukas Meyer',
        clientPhone: '+41 79 111 22 33',
        clientEmail: null,
        clientNote: 'Fade',
        startTime: '2026-06-15T08:00:00.000Z',
        endTime: '2026-06-15T08:35:00.000Z',
        blockedEndTime: '2026-06-15T08:40:00.000Z',
        status: 'confirmed',
        manageToken: 'abc123token',
        locale: 'de',
        createdAt: '2026-06-01T10:00:00.000Z',
        updatedAt: '2026-06-01T10:00:00.000Z',
      );

      final map = booking.toMap();
      expect(map.keys.length, 19);
      expect(Booking.fromMap(map).id, 'bk_01');
      expect(Booking.fromMap(map).clientName, 'Lukas Meyer');
    });

    test('BlockedSlot.toMap emits the exact 8 keys required by firestore.rules', () {
      final slot = BlockedSlot(
        id: 'blk_01',
        dateKey: '2026-06-15',
        startTime: '2026-06-15T12:00:00.000Z',
        endTime: '2026-06-15T13:00:00.000Z',
        allDay: false,
        reason: 'Arzttermin',
        createdAt: '2026-06-01T10:00:00.000Z',
        createdBy: 'owner_uid_123',
      );

      final map = slot.toMap();
      expect(map.keys.length, 8);
      expect(BlockedSlot.fromMap(map).reason, 'Arzttermin');
    });

    test('SalonSettings.toMap emits the 17 keys including booking window fields', () {
      final settings = SalonSettings.fallback.copyWith(
        slotStepMins: 30,
        minLeadTimeMins: 90,
      );
      final map = settings.toMap();
      expect(map.keys.length, 17);
      expect(map['slot_step_mins'], 30);
      expect(map['min_lead_time_mins'], 90);
      expect(SalonSettings.fromMap(map).slotStepMins, 30);
      expect(SalonSettings.fromMap(map).minLeadTimeMins, 90);
    });

    test('DemoSalonRepository supports search and rescheduling bookings', () async {
      final repo = DemoSalonRepository();
      addTearDown(repo.dispose);

      final hits = await repo.searchBookings('Lukas');
      expect(hits.length, 1);
      final lukas = hits.first;

      final tomorrow = addDaysToDateKey(todayZurichDateKey(), 1);
      final moved = await repo.rescheduleBooking(
        booking: lukas,
        newDateKey: tomorrow,
        newStartTimeHHMM: '11:30',
      );
      expect(moved.dateKey, tomorrow);
      expect(formatUtcIsoToZurichHHMM(moved.startTime), '11:30');

      // Past dates must be rejected for walk-ins, reschedules, and blocks
      final yesterday = addDaysToDateKey(todayZurichDateKey(), -1);
      final services = await repo.watchServices().first;
      await expectLater(
        repo.createWalkInBooking(
          service: services.first,
          dateKey: yesterday,
          startTimeHHMM: '10:00',
          clientName: 'Past Client',
        ),
        throwsA(isA<PastTimeException>()),
      );
      await expectLater(
        repo.rescheduleBooking(
          booking: moved,
          newDateKey: yesterday,
          newStartTimeHHMM: '10:00',
        ),
        throwsA(isA<PastTimeException>()),
      );
      await expectLater(
        repo.createBlockedSlots(
          startDateKey: yesterday,
          allDay: true,
          createdByUid: 'demo-owner',
        ),
        throwsA(isA<PastTimeException>()),
      );
    });
  });

  group('WhatsApp & Swiss German localization', () {
    test('normalizes Swiss mobile numbers to 41...', () {
      expect(normalizeWhatsAppDigits('079 123 45 67'), '41791234567');
      expect(normalizeWhatsAppDigits('+41 61 322 32 60'), '41613223260');
    });

    test('Swiss German UI copy uses ss and contains zero Eszett', () {
      final de = AppStrings.of('de');
      final sample = [
        de.loginTitle,
        de.loginSubtitle,
        de.allDayToggle,
        de.cancelConfirmBody,
        de.workingHoursSection,
        de.blocksTitle,
      ].join(' ');
      expect(sample.contains('ß'), isFalse);
    });
  });

  testWidgets('Renders LoginScreen and enters Demo Mode on tap', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: Coiffeur4YouOwnerApp()));
    await tester.pumpAndSettle();
    expect(find.text('COIFFEUR 4 YOU'), findsOneWidget);

    await tester.ensureVisible(find.text('Demo-Anmeldung (Coiffeur 4 you)'));
    await tester.tap(find.text('Demo-Anmeldung (Coiffeur 4 you)'));
    await tester.pumpAndSettle();

    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('Lukas Meyer · +41 79 345 12 88'), findsOneWidget);

    // Tap 1-tap Walk-In +30m quick block button
    await tester.ensureVisible(find.text('+30m'));
    await tester.tap(find.text('+30m'));
    await tester.pumpAndSettle();

    // Verify feedback SnackBar & chronological timeline entry
    expect(find.textContaining('30 Min. gesperrt'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Walk-In ('),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Walk-In ('), findsOneWidget);
  });

  testWidgets('Agenda renders with zero RenderFlex overflow on narrow 360dp phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: Coiffeur4YouOwnerApp()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Demo-Anmeldung (Coiffeur 4 you)'));
    await tester.tap(find.text('Demo-Anmeldung (Coiffeur 4 you)'));
    await tester.pumpAndSettle();

    // Tap next week arrow so the "Heute" button is also visible in the header
    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Heute'), findsOneWidget);
  });
}
