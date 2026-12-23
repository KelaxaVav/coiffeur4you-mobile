import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/blocked_slot.dart';
import '../core/models/booking.dart';
import '../core/models/salon_service.dart';
import '../core/models/salon_settings.dart';
import '../core/models/working_hour.dart';
import '../core/services/demo_salon_repository.dart';
import '../core/services/firestore_service.dart';
import '../core/services/push_notification_service.dart';
import '../core/services/salon_repository.dart';
import '../core/utils/zurich_time.dart';
import '../firebase_options.dart';
import '../l10n/app_strings.dart';

const _localePrefKey = 'c4y_owner_locale';

class LocaleNotifier extends Notifier<String> {
  @override
  String build() {
    _loadSaved();
    return 'de';
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_localePrefKey);
    if (saved == 'en' || saved == 'de') {
      state = saved!;
    }
  }

  Future<void> setLocale(String locale) async {
    final normalized = locale == 'en' ? 'en' : 'de';
    state = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localePrefKey, normalized);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, String>(
  LocaleNotifier.new,
);

final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings.of(ref.watch(localeProvider));
});

const String demoOwnerEmail = 'niro@coiffeur4you.ch';
const String demoOwnerPassword = 'demo1234';

/// Demo Login is automatically disabled in production release builds unless
/// explicitly opted in with `--dart-define=ALLOW_DEMO=true`.
const bool allowDemoLogin =
    kDebugMode || bool.fromEnvironment('ALLOW_DEMO');

class DemoModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void enterDemo() => state = true;
  void exitDemo() => state = false;
}

final demoModeProvider = NotifierProvider<DemoModeNotifier, bool>(
  DemoModeNotifier.new,
);

final demoRepositoryProvider = Provider<DemoSalonRepository>((ref) {
  final repo = DemoSalonRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

final firebaseConfiguredProvider = Provider<bool>(
  (ref) => DefaultFirebaseOptions.isConfigured,
);

/// Active repository: uses [DemoSalonRepository] in Demo Mode and
/// [FirestoreService] when signed in with a real Firebase owner account.
final firestoreServiceProvider = Provider<SalonRepository>((ref) {
  if (ref.watch(demoModeProvider)) {
    return ref.watch(demoRepositoryProvider);
  }
  return FirestoreService();
});

class PendingNotificationTarget {
  const PendingNotificationTarget({required this.bookingId, this.dateKey});
  final String bookingId;
  final String? dateKey;
}

class PendingNotificationNotifier extends Notifier<PendingNotificationTarget?> {
  @override
  PendingNotificationTarget? build() => null;

  void setTarget(String bookingId, String? dateKey) {
    state = PendingNotificationTarget(bookingId: bookingId, dateKey: dateKey);
  }

  void clear() => state = null;
}

final pendingNotificationProvider =
    NotifierProvider<PendingNotificationNotifier, PendingNotificationTarget?>(
      PendingNotificationNotifier.new,
    );

class PushEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setEnabled(bool value) => state = value;
}

final pushEnabledProvider = NotifierProvider<PushEnabledNotifier, bool>(
  PushEnabledNotifier.new,
);

final pushServiceProvider = Provider<PushNotificationService>((ref) {
  final svc = PushNotificationService(
    firestoreService: ref.watch(firestoreServiceProvider),
    onBookingTapped: (bookingId, dateKey) {
      ref.read(pendingNotificationProvider.notifier).setTarget(bookingId, dateKey);
    },
  );
  ref.onDispose(svc.dispose);
  return svc;
});

/// Streams the signed-in Firebase Auth user (emits null if Firebase isn't configured yet).
final authUserProvider = StreamProvider<User?>((ref) {
  if (!ref.watch(firebaseConfiguredProvider)) {
    return Stream<User?>.value(null);
  }
  return FirebaseAuth.instance.authStateChanges();
});

/// Verifies whether the signed-in user carries the `owner: true` custom claim.
final isOwnerClaimProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return false;
  final tokenResult = await user.getIdTokenResult(true);
  return tokenResult.claims?['owner'] == true;
});

class SelectedDateNotifier extends Notifier<String> {
  @override
  String build() => todayZurichDateKey();

  void select(String dateKey) => state = dateKey;
}

final selectedDateProvider = NotifierProvider<SelectedDateNotifier, String>(
  SelectedDateNotifier.new,
);

class FocusedMonthNotifier extends Notifier<String> {
  @override
  String build() => todayZurichDateKey().substring(0, 7);

  void setMonth(String monthKey) => state = monthKey;
}

final focusedMonthProvider = NotifierProvider<FocusedMonthNotifier, String>(
  FocusedMonthNotifier.new,
);

final monthBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final monthKey = ref.watch(focusedMonthProvider);
  return ref.watch(firestoreServiceProvider).watchBookingsForMonth(monthKey);
});

final monthBlocksProvider = StreamProvider<List<BlockedSlot>>((ref) {
  final monthKey = ref.watch(focusedMonthProvider);
  return ref.watch(firestoreServiceProvider).watchBlockedSlotsForMonth(monthKey);
});

final upcomingBlocksProvider = StreamProvider<List<BlockedSlot>>((ref) {
  return ref.watch(firestoreServiceProvider).watchUpcomingBlockedSlots();
});

final servicesProvider = StreamProvider<List<SalonService>>((ref) {
  return ref.watch(firestoreServiceProvider).watchServices();
});

final workingHoursProvider = StreamProvider<List<WorkingHour>>((ref) {
  return ref.watch(firestoreServiceProvider).watchWorkingHours();
});

final salonSettingsProvider = StreamProvider<SalonSettings>((ref) {
  return ref.watch(firestoreServiceProvider).watchSettings();
});

final isOfflineProvider = StreamProvider<bool>((ref) {
  if (ref.watch(demoModeProvider)) {
    return Stream<bool>.value(false);
  }
  return ref.watch(firestoreServiceProvider).watchIsOffline();
});
