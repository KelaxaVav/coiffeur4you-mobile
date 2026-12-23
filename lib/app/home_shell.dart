import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/utils/zurich_time.dart';
import '../features/agenda/agenda_screen.dart';
import '../features/blocks/blocks_screen.dart';
import '../features/bookings/booking_detail_sheet.dart';
import '../features/settings/manage_screen.dart';
import 'providers.dart';
import 'theme.dart';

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
    final todayKey = todayZurichDateKey();
    final todayConfirmedCount = (ref.watch(monthBookingsProvider).value ?? const [])
        .where((b) => b.dateKey == todayKey && b.isConfirmed)
        .length;
    final upcomingBlocksCount =
        (ref.watch(upcomingBlocksProvider).value ?? const []).length;
    final isOffline = ref.watch(isOfflineProvider).value ?? false;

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
      body: Column(
        children: [
          if (isOffline)
            Material(
              color: SalonColors.amberBg,
              child: SafeArea(
                bottom: false,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: SalonColors.amberBorder),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 14,
                        color: SalonColors.amberText,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          t.offlineBanner,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SalonColors.amberText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _tabIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: SalonColors.hairline)),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) {
            if (idx != _tabIndex) {
              HapticFeedback.selectionClick();
              setState(() => _tabIndex = idx);
            }
          },
          destinations: [
            NavigationDestination(
              icon: Badge(
                isLabelVisible: todayConfirmedCount > 0,
                backgroundColor: SalonColors.espresso,
                textColor: SalonColors.champagne,
                label: Text('$todayConfirmedCount'),
                child: const Icon(Icons.calendar_today_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: todayConfirmedCount > 0,
                backgroundColor: SalonColors.espresso,
                textColor: SalonColors.champagne,
                label: Text('$todayConfirmedCount'),
                child: const Icon(Icons.calendar_today_rounded),
              ),
              label: t.tabAgenda,
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: upcomingBlocksCount > 0,
                backgroundColor: SalonColors.amberText,
                textColor: Colors.white,
                label: Text('$upcomingBlocksCount'),
                child: const Icon(Icons.block_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: upcomingBlocksCount > 0,
                backgroundColor: SalonColors.amberText,
                textColor: Colors.white,
                label: Text('$upcomingBlocksCount'),
                child: const Icon(Icons.block_rounded),
              ),
              label: t.tabBlocks,
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_outlined),
              selectedIcon: const Icon(Icons.tune_rounded),
              label: t.tabManage,
            ),
          ],
        ),
      ),
    );
  }
}
