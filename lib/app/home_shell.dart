import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/agenda/agenda_screen.dart';
import '../features/blocks/blocks_screen.dart';
import '../features/bookings/booking_detail_sheet.dart';
import '../features/settings/manage_screen.dart';
import 'providers.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key, required this.user, this.isDemo = false});

  final User? user;
  final bool isDemo;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    if (!widget.isDemo && widget.user != null) {
      Future.microtask(_initPushNotifications);
    }
  }

  Future<void> _initPushNotifications() async {
    final user = widget.user;
    if (user == null) return;
    final locale = ref.read(localeProvider);
    final granted = await ref
        .read(pushServiceProvider)
        .initializeAndRegister(ownerUid: user.uid, locale: locale);
    if (mounted) {
      ref.read(pushEnabledProvider.notifier).setEnabled(granted);
    }
  }

  Future<void> _openBookingFromPush(PendingNotificationTarget target) async {
    ref.read(pendingNotificationProvider.notifier).clear();

    if (target.dateKey != null && target.dateKey!.length == 10) {
      ref.read(selectedDateProvider.notifier).select(target.dateKey!);
      ref
          .read(focusedMonthProvider.notifier)
          .setMonth(target.dateKey!.substring(0, 7));
    }

    if (_tabIndex != 0 && mounted) {
      setState(() => _tabIndex = 0);
    }

    final booking = await ref
        .read(firestoreServiceProvider)
        .getBookingById(target.bookingId);
    if (booking != null && mounted) {
      await showBookingDetailSheet(context, booking);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(stringsProvider);

    ref.listen<PendingNotificationTarget?>(pendingNotificationProvider, (
      prev,
      next,
    ) {
      if (next != null) {
        _openBookingFromPush(next);
      }
    });

    const pages = <Widget>[
      AgendaScreen(),
      BlocksScreen(),
      ManageScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            selectedIcon: const Icon(Icons.calendar_today),
            label: t.tabAgenda,
          ),
          NavigationDestination(
            icon: const Icon(Icons.block_outlined),
            selectedIcon: const Icon(Icons.block),
            label: t.tabBlocks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune_outlined),
            selectedIcon: const Icon(Icons.tune),
            label: t.tabManage,
          ),
        ],
      ),
    );
  }
}
