import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/blocked_slot.dart';
import '../../core/models/booking.dart';
import '../../core/models/working_hour.dart';
import '../../core/utils/whatsapp.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';
import '../blocks/create_block_sheet.dart';
import '../bookings/booking_detail_sheet.dart';
import '../bookings/booking_search_sheet.dart';
import '../bookings/create_walkin_sheet.dart';

class AgendaScreen extends ConsumerStatefulWidget {
  const AgendaScreen({super.key});

  @override
  ConsumerState<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends ConsumerState<AgendaScreen> {
  bool _monthExpanded = false;
  bool _showCancelled = false;
  bool _quickBlocking = false;

  void _selectDateKey(String key) {
    HapticFeedback.selectionClick();
    ref.read(selectedDateProvider.notifier).select(key);
    ref.read(focusedMonthProvider.notifier).setMonth(key.substring(0, 7));
  }

  Future<void> _quickBlockWalkIn(int durationMins) async {
    if (_quickBlocking) return;
    HapticFeedback.mediumImpact();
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
      _selectDateKey(todayKey);

      if (!mounted) return;
      final createdId = created.isNotEmpty ? created.first.id : null;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(t.quickBlockSuccess(durationMins)),
            action: createdId == null
                ? null
                : SnackBarAction(
                    label: t.undoButton,
                    onPressed: () {
                      HapticFeedback.lightImpact();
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
    HapticFeedback.lightImpact();
    final t = ref.read(stringsProvider);
    final locale = ref.read(localeProvider);
    final todayKey = todayZurichDateKey();
    final targetDateKey =
        selectedDateKey.compareTo(todayKey) < 0 ? todayKey : selectedDateKey;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SalonColors.alabaster,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SalonSheetHeader(
                title: formatZurichDisplayDate(targetDateKey, locale),
                icon: Icons.add_rounded,
              ),
              const SizedBox(height: 18),
              _QuickActionTile(
                icon: Icons.person_add_alt_1_rounded,
                iconBg: SalonColors.espresso,
                iconColor: SalonColors.champagne,
                title: t.newWalkIn,
                subtitle: t.createWalkInTitle,
                onTap: () {
                  Navigator.of(ctx).pop();
                  showCreateWalkInSheet(
                    context,
                    initialDateKey: targetDateKey,
                  );
                },
              ),
              const SizedBox(height: 10),
              _QuickActionTile(
                icon: Icons.block_rounded,
                iconBg: SalonColors.amberBg,
                iconColor: SalonColors.amberText,
                title: t.blockTime,
                subtitle: t.blocksTitle,
                onTap: () {
                  Navigator.of(ctx).pop();
                  showCreateBlockSheet(
                    context,
                    initialDateKey: targetDateKey,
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
    final todayKey = todayZurichDateKey();
    final selectedDate = parseDateKey(selectedDateKey);

    final bookingsAsync = ref.watch(monthBookingsProvider);
    final blocksAsync = ref.watch(monthBlocksProvider);
    final hours = ref.watch(workingHoursProvider).value ?? const <WorkingHour>[];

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
    final cancelledCount = dayBookingsRaw.length - confirmedBookings.length;
    final visibleBookings = _showCancelled ? dayBookingsRaw : confirmedBookings;
    final dayBlocks = blocksByDate[selectedDateKey] ?? const <BlockedSlot>[];

    // Merge confirmed/visible bookings + blocked slots chronologically
    final timelineItems = <_TimelineEntry>[
      for (final blk in dayBlocks) _TimelineEntry.block(blk),
      for (final bk in visibleBookings) _TimelineEntry.booking(bk),
    ]..sort((a, b) => a.sortIso.compareTo(b.sortIso));

    final estimatedRevenue = confirmedBookings.fold<double>(
      0,
      (sum, b) => sum + b.servicePriceChf,
    );

    final dow = selectedDate.weekday % 7; // Sunday = 0, Monday = 1 .. Sat = 6
    final dayHour = hours.where((h) => h.dayOfWeek == dow).firstOrNull;
    final isClosedByBlock = dayBlocks.any((b) => b.allDay);
    final isClosed = isClosedByBlock || (dayHour?.isOff ?? false);

    final nowUtc = DateTime.now().toUtc();
    final nextBooking = confirmedBookings
        .where((b) => b.endUtc.isAfter(nowUtc))
        .firstOrNull;

    final monthTitle = DateFormat(
      'MMMM yyyy',
      locale == 'en' ? 'en_GB' : 'de_CH',
    ).format(selectedDate);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: SalonColors.espresso,
        foregroundColor: SalonColors.alabaster,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        onPressed: () => _openQuickActions(selectedDateKey),
        icon: const Icon(Icons.add_rounded, color: SalonColors.champagne),
        label: Text(
          t.newWalkIn,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            // Editorial Top Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Flexible(
                                child: Text(
                                  'COIFFEUR 4 YOU',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SalonTypography.eyebrow,
                                ),
                              ),
                              if (isDemo) ...[
                                const SizedBox(width: 8),
                                const StatusPill(
                                  label: 'DEMO',
                                  background: SalonColors.amberBg,
                                  foreground: SalonColors.amberText,
                                  border: SalonColors.amberBorder,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _monthExpanded = !_monthExpanded);
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    monthTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SalonTypography.displayTitle.copyWith(
                                      fontSize: 22,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  _monthExpanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: SalonColors.stone,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (selectedDateKey != todayKey)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: TextButton(
                          onPressed: () => _selectDateKey(todayKey),
                          style: TextButton.styleFrom(
                            backgroundColor: SalonColors.champagneSoft,
                            foregroundColor: SalonColors.espresso,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          child: Text(
                            t.todayButton,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    IconButton.filledTonal(
                      tooltip: t.searchBookingsTooltip,
                      style: IconButton.styleFrom(
                        backgroundColor: SalonColors.surfaceSubtle,
                        foregroundColor: SalonColors.espresso,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        showBookingSearchSheet(context);
                      },
                      icon: const Icon(Icons.search_rounded, size: 20),
                    ),
                    const SizedBox(width: 6),
                    IconButton.filledTonal(
                      tooltip: _monthExpanded
                          ? t.weekToggleCollapse
                          : t.monthToggleExpand,
                      style: IconButton.styleFrom(
                        backgroundColor: SalonColors.surfaceSubtle,
                        foregroundColor: SalonColors.espresso,
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() => _monthExpanded = !_monthExpanded);
                      },
                      icon: Icon(
                        _monthExpanded
                            ? Icons.view_week_outlined
                            : Icons.calendar_month_outlined,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Sleek Week Pill Strip OR Expandable Month Grid
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: _monthExpanded
                      ? _MonthCalendarCard(
                          selectedDate: selectedDate,
                          selectedDateKey: selectedDateKey,
                          todayKey: todayKey,
                          locale: locale,
                          bookingsByDate: bookingsByDate,
                          blocksByDate: blocksByDate,
                          onSelectDate: _selectDateKey,
                        )
                      : _WeekStrip(
                          selectedDate: selectedDate,
                          selectedDateKey: selectedDateKey,
                          todayKey: todayKey,
                          locale: locale,
                          bookingsByDate: bookingsByDate,
                          blocksByDate: blocksByDate,
                          onSelectDate: _selectDateKey,
                        ),
                ),
              ),
            ),

            // Editorial Dark Espresso Day Summary Hero Card
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: _DayHeroCard(
                  dateLabel: formatZurichDisplayDate(selectedDateKey, locale),
                  confirmedCount: confirmedBookings.length,
                  estimatedRevenue: estimatedRevenue,
                  isClosed: isClosed,
                  workingWindow: dayHour == null || isClosed
                      ? t.closedBadge
                      : '${dayHour.startTime}–${dayHour.endTime}',
                  nextBooking: nextBooking,
                  locale: locale,
                  t: t,
                ),
              ),
            ),

            // 1-Tap Walk-In Quick-Block Strip
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: SalonColors.amberBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: SalonColors.amberBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.flash_on_rounded,
                          size: 16,
                          color: SalonColors.amberText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t.quickWalkInLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SalonColors.amberText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final mins in const [30, 45, 60, 90])
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: _quickBlocking
                                        ? null
                                        : () => _quickBlockWalkIn(mins),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: SalonColors.amberBorder,
                                        ),
                                      ),
                                      child: Text(
                                        '+${mins}m',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: SalonTypography.tabular,
                                          color: SalonColors.espresso,
                                        ),
                                      ),
                                    ),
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
            ),

            // Timeline Section Header + Cancelled Filter Pill
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatZurichDisplayDate(selectedDateKey, locale),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SalonTypography.sectionTitle,
                      ),
                    ),
                    if (cancelledCount > 0) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${t.cancelledFilterShort} ($cancelledCount)',
                          style: const TextStyle(fontSize: 11),
                        ),
                        selected: _showCancelled,
                        onSelected: (v) {
                          HapticFeedback.selectionClick();
                          setState(() => _showCancelled = v);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Timeline Content
            if (bookingsAsync.isLoading && allMonthBookings.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (timelineItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: SalonEmptyState(
                  icon: Icons.wb_sunny_outlined,
                  title: t.noItemsForDay,
                  subtitle: t.emptyDaySubtitle,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                sliver: SliverList.separated(
                  itemCount: timelineItems.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = timelineItems[index];
                    if (entry.block != null) {
                      return _TimelineBlockRow(block: entry.block!);
                    }
                    final bk = entry.booking!;
                    return _TimelineBookingRow(
                      booking: bk,
                      locale: locale,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        showBookingDetailSheet(context, bk);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimelineEntry {
  const _TimelineEntry.booking(this.booking) : block = null;
  const _TimelineEntry.block(this.block) : booking = null;

  final Booking? booking;
  final BlockedSlot? block;

  String get sortIso => booking?.startTime ?? block!.startTime;
}

class _DayHeroCard extends StatelessWidget {
  const _DayHeroCard({
    required this.dateLabel,
    required this.confirmedCount,
    required this.estimatedRevenue,
    required this.isClosed,
    required this.workingWindow,
    required this.nextBooking,
    required this.locale,
    required this.t,
  });

  final String dateLabel;
  final int confirmedCount;
  final double estimatedRevenue;
  final bool isClosed;
  final String workingWindow;
  final Booking? nextBooking;
  final String locale;
  final dynamic t;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [SalonColors.espresso, SalonColors.espressoSoft],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: SalonColors.espresso.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isClosed
                      ? SalonColors.dangerText.withValues(alpha: 0.25)
                      : SalonColors.champagne.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isClosed
                            ? const Color(0xFFFCA5A5)
                            : SalonColors.champagne,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      workingWindow,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        fontFeatures: SalonTypography.tabular,
                        color: SalonColors.alabaster,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dateLabel,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: SalonColors.alabaster.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$confirmedCount',
                      style: SalonTypography.metricNumber.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.bookingsCount as String,
                      style: TextStyle(
                        fontSize: 12,
                        color: SalonColors.alabaster.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: SalonColors.alabaster.withValues(alpha: 0.14),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatChf(estimatedRevenue),
                      style: SalonTypography.metricNumber.copyWith(
                        fontSize: 24,
                        color: SalonColors.champagne,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.revenueEstimate as String,
                      style: TextStyle(
                        fontSize: 12,
                        color: SalonColors.alabaster.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (nextBooking != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: SalonColors.alabaster.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: SalonColors.champagne,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${t.nextUpLabel}: ',
                    style: TextStyle(
                      fontSize: 12,
                      color: SalonColors.alabaster.withValues(alpha: 0.7),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${formatUtcIsoToZurichHHMM(nextBooking!.startTime)} · ${nextBooking!.clientName}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: SalonTypography.tabular,
                        color: SalonColors.alabaster,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.selectedDate,
    required this.selectedDateKey,
    required this.todayKey,
    required this.locale,
    required this.bookingsByDate,
    required this.blocksByDate,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final String selectedDateKey;
  final String todayKey;
  final String locale;
  final Map<String, List<Booking>> bookingsByDate;
  final Map<String, List<BlockedSlot>> blocksByDate;
  final ValueChanged<String> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - DateTime.monday),
    );
    final days = List<DateTime>.generate(
      7,
      (i) => monday.add(Duration(days: i)),
    );
    final tag = locale == 'en' ? 'en_GB' : 'de_CH';

    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onSelectDate(addDaysToDateKey(selectedDateKey, -7)),
          icon: const Icon(Icons.chevron_left_rounded, size: 20),
          color: SalonColors.stone,
        ),
        Expanded(
          child: Row(
            children: [
              for (final day in days)
                Expanded(
                  child: _DayPillCell(
                    dateKey: formatDateKey(day),
                    weekdayShort: DateFormat('E', tag)
                        .format(day)
                        .substring(0, 2)
                        .toUpperCase(),
                    dayNumber: day.day,
                    isSelected: formatDateKey(day) == selectedDateKey,
                    isToday: formatDateKey(day) == todayKey,
                    hasBookings: (bookingsByDate[formatDateKey(day)] ?? const [])
                        .any((b) => b.isConfirmed),
                    hasBlocks:
                        (blocksByDate[formatDateKey(day)] ?? const []).isNotEmpty,
                    onTap: () => onSelectDate(formatDateKey(day)),
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: () => onSelectDate(addDaysToDateKey(selectedDateKey, 7)),
          icon: const Icon(Icons.chevron_right_rounded, size: 20),
          color: SalonColors.stone,
        ),
      ],
    );
  }
}

class _DayPillCell extends StatelessWidget {
  const _DayPillCell({
    required this.dateKey,
    required this.weekdayShort,
    required this.dayNumber,
    required this.isSelected,
    required this.isToday,
    required this.hasBookings,
    required this.hasBlocks,
    required this.onTap,
  });

  final String dateKey;
  final String weekdayShort;
  final int dayNumber;
  final bool isSelected;
  final bool isToday;
  final bool hasBookings;
  final bool hasBlocks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? SalonColors.espresso
              : isToday
                  ? SalonColors.champagneSoft
                  : SalonColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? SalonColors.espresso
                : isToday
                    ? SalonColors.champagne
                    : SalonColors.hairline,
          ),
        ),
        child: Column(
          children: [
            Text(
              weekdayShort,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? SalonColors.alabaster.withValues(alpha: 0.72)
                    : SalonColors.stone,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '$dayNumber',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: SalonTypography.tabular,
                color: isSelected ? SalonColors.alabaster : SalonColors.espresso,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (hasBookings)
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? SalonColors.champagne
                          : SalonColors.espresso,
                    ),
                  ),
                if (hasBookings && hasBlocks) const SizedBox(width: 3),
                if (hasBlocks)
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? const Color(0xFFFCD34D)
                          : SalonColors.amberText,
                    ),
                  ),
                if (!hasBookings && !hasBlocks) const SizedBox(height: 5),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCalendarCard extends StatelessWidget {
  const _MonthCalendarCard({
    required this.selectedDate,
    required this.selectedDateKey,
    required this.todayKey,
    required this.locale,
    required this.bookingsByDate,
    required this.blocksByDate,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final String selectedDateKey;
  final String todayKey;
  final String locale;
  final Map<String, List<Booking>> bookingsByDate;
  final Map<String, List<BlockedSlot>> blocksByDate;
  final ValueChanged<String> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime.utc(selectedDate.year, selectedDate.month, 1, 12);
    final offset = firstOfMonth.weekday - DateTime.monday;
    final gridStart = firstOfMonth.subtract(Duration(days: offset));
    final cells = List<DateTime>.generate(
      42,
      (i) => gridStart.add(Duration(days: i)),
    );
    final headers = locale == 'en'
        ? const ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU']
        : const ['MO', 'DI', 'MI', 'DO', 'FR', 'SA', 'SO'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    final prev = DateTime.utc(
                      selectedDate.year,
                      selectedDate.month - 1,
                      1,
                      12,
                    );
                    onSelectDate(formatDateKey(prev));
                  },
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  DateFormat('MMMM yyyy', locale == 'en' ? 'en_GB' : 'de_CH')
                      .format(firstOfMonth),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SalonColors.espresso,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    final next = DateTime.utc(
                      selectedDate.year,
                      selectedDate.month + 1,
                      1,
                      12,
                    );
                    onSelectDate(formatDateKey(next));
                  },
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final h in headers)
                  Expanded(
                    child: Center(
                      child: Text(
                        h,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: SalonColors.stoneLight,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 42,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (_, idx) {
                final d = cells[idx];
                final key = formatDateKey(d);
                final inMonth = d.month == selectedDate.month;
                final isSelected = key == selectedDateKey;
                final isToday = key == todayKey;
                final hasBookings = (bookingsByDate[key] ?? const [])
                    .any((b) => b.isConfirmed);
                final hasBlocks = (blocksByDate[key] ?? const []).isNotEmpty;

                return GestureDetector(
                  onTap: () => onSelectDate(key),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? SalonColors.espresso
                          : isToday
                              ? SalonColors.champagneSoft
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${d.day}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontFeatures: SalonTypography.tabular,
                            color: isSelected
                                ? SalonColors.alabaster
                                : inMonth
                                    ? SalonColors.espresso
                                    : SalonColors.stoneLight.withValues(alpha: 0.45),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (hasBookings)
                              Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? SalonColors.champagne
                                      : SalonColors.espresso,
                                ),
                              ),
                            if (hasBookings && hasBlocks) const SizedBox(width: 2),
                            if (hasBlocks)
                              Container(
                                width: 4,
                                height: 4,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: SalonColors.amberText,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineBookingRow extends StatelessWidget {
  const _TimelineBookingRow({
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
    final hasPhone =
        booking.clientPhone.isNotEmpty &&
        booking.clientPhone.toLowerCase() != 'walk-in';

    return Opacity(
      opacity: booking.isCancelled ? 0.58 : 1,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Time rail column
            SizedBox(
              width: 54,
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(startLabel, style: SalonTypography.timeLabel),
                    const SizedBox(height: 2),
                    Text(
                      endLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontFeatures: SalonTypography.tabular,
                        color: SalonColors.stoneLight,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Vertical status indicator bar
            Container(
              width: 4,
              margin: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: booking.isConfirmed
                    ? SalonColors.champagneDark
                    : SalonColors.dangerText.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 12),
            // Main interactive appointment card
            Expanded(
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                booking.serviceNameFor(locale),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  decoration: booking.isCancelled
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: SalonColors.espresso,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatChf(booking.servicePriceChf),
                              style: SalonTypography.priceTag,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${booking.clientName} · ${booking.clientPhone}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: SalonColors.stone,
                                ),
                              ),
                            ),
                            if (hasPhone && booking.isConfirmed) ...[
                              const SizedBox(width: 4),
                              _MiniIconAction(
                                icon: Icons.phone_outlined,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  callClientPhone(booking.clientPhone);
                                },
                              ),
                              const SizedBox(width: 4),
                              _MiniIconAction(
                                icon: Icons.chat_bubble_outline_rounded,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  openClientWhatsApp(booking);
                                },
                              ),
                            ],
                          ],
                        ),
                        if (booking.clientNote != null &&
                            booking.clientNote!.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: SalonColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.notes_rounded,
                                  size: 13,
                                  color: SalonColors.champagneDark,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    booking.clientNote!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SalonColors.stone,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniIconAction extends StatelessWidget {
  const _MiniIconAction({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: SalonColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 16, color: SalonColors.espresso),
      ),
    );
  }
}

class _TimelineBlockRow extends ConsumerWidget {
  const _TimelineBlockRow({required this.block});

  final BlockedSlot block;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(stringsProvider);
    final startLabel = block.allDay
        ? '00:00'
        : formatUtcIsoToZurichHHMM(block.startTime);
    final endLabel = block.allDay
        ? '24:00'
        : formatUtcIsoToZurichHHMM(block.endTime);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 54,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    startLabel,
                    style: SalonTypography.timeLabel.copyWith(
                      color: SalonColors.amberText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    endLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontFeatures: SalonTypography.tabular,
                      color: SalonColors.stoneLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 4,
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: SalonColors.amberText,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: SalonColors.amberBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: SalonColors.amberBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.block_rounded,
                    size: 18,
                    color: SalonColors.amberText,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          block.allDay
                              ? t.allDayBlocked
                              : (block.reason?.isNotEmpty == true
                                  ? block.reason!
                                  : '$startLabel – $endLabel'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: SalonColors.amberText,
                          ),
                        ),
                        if (block.allDay && block.reason?.isNotEmpty == true)
                          Text(
                            block.reason!,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SalonColors.stone,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      HapticFeedback.lightImpact();
                      await ref
                          .read(firestoreServiceProvider)
                          .deleteBlockedSlot(block.id);
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: SalonColors.amberText,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: Text(
                      t.unblock,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SalonColors.espresso,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SalonColors.stone,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: SalonColors.stoneLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
