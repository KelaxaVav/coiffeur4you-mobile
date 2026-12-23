// table_calendar 3.3.0 still requires a legacy flutter/material Material ancestor
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter_material show Material;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/blocked_slot.dart';
import '../../core/models/booking.dart';
import '../../core/utils/zurich_time.dart';
import '../blocks/create_block_sheet.dart';
import '../bookings/booking_detail_sheet.dart';
import '../bookings/create_walkin_sheet.dart';

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  bool _showCancelled = false;
  bool _quickBlocking = false;

  Future<void> _quickBlockWalkIn(int durationMins) async {
    if (_quickBlocking) return;
    final t = ref.read(stringsProvider);
    final isDemo = ref.read(demoModeProvider);
    final uid = isDemo
        ? 'demo-owner'
        : (FirebaseAuth.instance.currentUser?.uid ?? 'owner-app');

    final todayKey = todayZurichDateKey();
    final startHHMM = currentZurichHHMM();
    final endHHMM = addMinutesToHHMM(startHHMM, durationMins);

    setState(() => _quickBlocking = true);
    try {
      final created = await ref.read(firestoreServiceProvider).createBlockedSlots(
            startDateKey: todayKey,
            allDay: false,
            startTimeHHMM: startHHMM,
            endTimeHHMM: endHHMM,
            reason: 'Walk-In ($startHHMM–$endHHMM)',
            createdByUid: uid,
          );
      ref.read(selectedDateProvider.notifier).select(todayKey);
      ref
          .read(focusedMonthProvider.notifier)
          .setMonth(todayKey.substring(0, 7));

      if (!mounted) return;
      final createdId = created.isNotEmpty ? created.first.id : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t.quickBlockSuccess(durationMins)),
          action: createdId == null
              ? null
              : SnackBarAction(
                  label: t.undoButton,
                  onPressed: () {
                    ref
                        .read(firestoreServiceProvider)
                        .deleteBlockedSlot(createdId);
                  },
                ),
        ),
      );
    } finally {
      if (mounted) setState(() => _quickBlocking = false);
    }
  }

  void _openQuickActions(String selectedDateKey) {
    final t = ref.read(stringsProvider);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SalonColors.alabaster,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: SalonColors.espresso,
                  foregroundColor: SalonColors.champagne,
                  child: Icon(Icons.person_add_alt_1_outlined),
                ),
                title: Text(
                  t.newWalkIn,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(selectedDateKey),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showCreateWalkInSheet(
                    context,
                    initialDateKey: selectedDateKey,
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: SalonColors.amberBg,
                  foregroundColor: SalonColors.amberText,
                  child: Icon(Icons.block),
                ),
                title: Text(
                  t.blockTime,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(selectedDateKey),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showCreateBlockSheet(
                    context,
                    initialDateKey: selectedDateKey,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final isDemo = ref.watch(demoModeProvider);
    final selectedDateKey = ref.watch(selectedDateProvider);
    final selectedDate = parseDateKey(selectedDateKey);

    final bookingsAsync = ref.watch(monthBookingsProvider);
    final blocksAsync = ref.watch(monthBlocksProvider);

    final allMonthBookings = bookingsAsync.value ?? const <Booking>[];
    final allMonthBlocks = blocksAsync.value ?? const <BlockedSlot>[];

    final bookingsByDate = <String, List<Booking>>{};
    for (final bk in allMonthBookings) {
      bookingsByDate.putIfAbsent(bk.dateKey, () => []).add(bk);
    }
    final blocksByDate = <String, List<BlockedSlot>>{};
    for (final blk in allMonthBlocks) {
      blocksByDate.putIfAbsent(blk.dateKey, () => []).add(blk);
    }

    final dayBookingsRaw = bookingsByDate[selectedDateKey] ?? const <Booking>[];
    final confirmedBookings =
        dayBookingsRaw.where((b) => b.isConfirmed).toList();
    final visibleBookings = _showCancelled ? dayBookingsRaw : confirmedBookings;
    final dayBlocks = blocksByDate[selectedDateKey] ?? const <BlockedSlot>[];

    final estimatedRevenue = confirmedBookings.fold<double>(
      0,
      (sum, b) => sum + b.servicePriceChf,
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Coiffeur 4 you'),
                if (isDemo) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: SalonColors.amberBg,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: SalonColors.champagne),
                    ),
                    child: const Text(
                      'DEMO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: SalonColors.amberText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Text(
              formatZurichDisplayDate(selectedDateKey, locale),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: SalonColors.stone,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              final today = todayZurichDateKey();
              ref.read(selectedDateProvider.notifier).select(today);
              ref
                  .read(focusedMonthProvider.notifier)
                  .setMonth(today.substring(0, 7));
            },
            child: Text(t.todayButton),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SalonColors.espresso,
        foregroundColor: SalonColors.alabaster,
        onPressed: () => _openQuickActions(selectedDateKey),
        icon: const Icon(Icons.add, color: SalonColors.champagne),
        label: Text(t.newWalkIn),
      ),
      body: Column(
        children: [
          // Calendar Strip / Month Toggle
          flutter_material.Material(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TableCalendar<Object>(
              locale: locale == 'en' ? 'en_GB' : 'de_CH',
              firstDay: DateTime.utc(2025, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: selectedDate,
              startingDayOfWeek: StartingDayOfWeek.monday,
              calendarFormat: _calendarFormat,
              availableCalendarFormats: {
                CalendarFormat.week: t.isEn ? 'Week' : 'Woche',
                CalendarFormat.month: t.isEn ? 'Month' : 'Monat',
              },
              onFormatChanged: (fmt) => setState(() => _calendarFormat = fmt),
              selectedDayPredicate: (day) =>
                  formatDateKey(day) == selectedDateKey,
              onDaySelected: (sel, focused) {
                final key = formatDateKey(sel);
                ref.read(selectedDateProvider.notifier).select(key);
                ref
                    .read(focusedMonthProvider.notifier)
                    .setMonth(key.substring(0, 7));
              },
              onPageChanged: (focused) {
                final key = formatDateKey(focused);
                ref
                    .read(focusedMonthProvider.notifier)
                    .setMonth(key.substring(0, 7));
              },
              eventLoader: (day) {
                final key = formatDateKey(day);
                final c = (bookingsByDate[key] ?? const [])
                    .where((b) => b.isConfirmed)
                    .toList();
                final bl = blocksByDate[key] ?? const [];
                return [...c, ...bl];
              },
              calendarStyle: CalendarStyle(
                todayDecoration: BoxDecoration(
                  color: SalonColors.champagne.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: const TextStyle(
                  color: SalonColors.espresso,
                  fontWeight: FontWeight.w700,
                ),
                selectedDecoration: const BoxDecoration(
                  color: SalonColors.espresso,
                  shape: BoxShape.circle,
                ),
                markerDecoration: const BoxDecoration(
                  color: SalonColors.champagneDark,
                  shape: BoxShape.circle,
                ),
              ),
              headerStyle: const HeaderStyle(
                titleCentered: false,
                formatButtonShowsNext: false,
                titleTextStyle: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: SalonColors.espresso,
                ),
              ),
            ),
          ),
          ),
          const Divider(height: 1),

          // Daily KPI Summary Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                _SummaryChip(
                  icon: Icons.event_note_outlined,
                  label: '${confirmedBookings.length} ${t.bookingsCount}',
                ),
                const SizedBox(width: 8),
                _SummaryChip(
                  icon: Icons.payments_outlined,
                  label: formatChf(estimatedRevenue),
                ),
                const Spacer(),
                FilterChip(
                  label: Text(
                    t.showCancelled,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: _showCancelled,
                  onSelected: (v) => setState(() => _showCancelled = v),
                ),
              ],
            ),
          ),

          // 1-Tap Walk-In Quick-Block Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: SalonColors.amberBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: SalonColors.champagne.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.block,
                    size: 16,
                    color: SalonColors.amberText,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    t.quickWalkInLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SalonColors.amberText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final mins in const [30, 45, 60, 90])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ActionChip(
                                visualDensity: VisualDensity.compact,
                                backgroundColor: Colors.white,
                                side: BorderSide(
                                  color: SalonColors.champagne
                                      .withValues(alpha: 0.8),
                                ),
                                label: Text(
                                  '+${mins}m',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: SalonColors.espresso,
                                  ),
                                ),
                                onPressed: _quickBlocking
                                    ? null
                                    : () => _quickBlockWalkIn(mins),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Day Timeline List
          Expanded(
            child: (bookingsAsync.isLoading && allMonthBookings.isEmpty)
                ? const Center(child: CircularProgressIndicator())
                : (visibleBookings.isEmpty && dayBlocks.isEmpty)
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.wb_sunny_outlined,
                                size: 42,
                                color: SalonColors.champagneDark,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                t.noItemsForDay,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: SalonColors.stone),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                        children: [
                          for (final blk in dayBlocks)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _BlockAgendaCard(block: blk),
                            ),
                          for (final bk in visibleBookings)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _BookingAgendaCard(
                                booking: bk,
                                locale: locale,
                                onTap: () => showBookingDetailSheet(context, bk),
                              ),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: SalonColors.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: SalonColors.champagneDark),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SalonColors.espresso,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockAgendaCard extends ConsumerWidget {
  const _BlockAgendaCard({required this.block});

  final BlockedSlot block;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(stringsProvider);
    final label = block.allDay
        ? t.allDayBlocked
        : '${formatUtcIsoToZurichHHMM(block.startTime)} – ${formatUtcIsoToZurichHHMM(block.endTime)}';

    return Card(
      color: SalonColors.amberBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: SalonColors.champagne.withValues(alpha: 0.7)),
      ),
      child: ListTile(
        leading: const Icon(Icons.block, color: SalonColors.amberText),
        title: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: SalonColors.amberText,
          ),
        ),
        subtitle: (block.reason != null && block.reason!.isNotEmpty)
            ? Text(block.reason!)
            : null,
        trailing: TextButton(
          onPressed: () async {
            await ref
                .read(firestoreServiceProvider)
                .deleteBlockedSlot(block.id);
          },
          child: Text(
            t.unblock,
            style: const TextStyle(color: SalonColors.amberText),
          ),
        ),
      ),
    );
  }
}

class _BookingAgendaCard extends StatelessWidget {
  const _BookingAgendaCard({
    required this.booking,
    required this.locale,
    required this.onTap,
  });

  final Booking booking;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final startLabel = formatUtcIsoToZurichHHMM(booking.startTime);
    final endLabel = formatUtcIsoToZurichHHMM(booking.endTime);

    return Opacity(
      opacity: booking.isCancelled ? 0.55 : 1,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: SalonColors.linen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        startLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: SalonColors.espresso,
                        ),
                      ),
                      Text(
                        endLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SalonColors.stone,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.serviceNameFor(locale),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: SalonColors.espresso,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${booking.clientName} · ${booking.clientPhone}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: SalonColors.stone,
                        ),
                      ),
                      if (booking.clientNote != null &&
                          booking.clientNote!.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          booking.clientNote!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: SalonColors.champagneDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatChf(booking.servicePriceChf),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: SalonColors.espresso,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Icon(
                      booking.isConfirmed
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      size: 16,
                      color: booking.isConfirmed
                          ? SalonColors.emeraldText
                          : SalonColors.dangerText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
