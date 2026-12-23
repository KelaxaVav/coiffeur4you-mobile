import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/blocked_slot.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';
import 'create_block_sheet.dart';

class BlocksScreen extends ConsumerWidget {
  const BlocksScreen({super.key});

  Future<void> _blockRestOfToday(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    final isDemo = ref.read(demoModeProvider);
    final uid = isDemo
        ? 'demo-owner'
        : (FirebaseAuth.instance.currentUser?.uid ?? 'owner-app');
    final todayKey = todayZurichDateKey();
    final startHHMM = currentZurichHHMM();

    await ref.read(firestoreServiceProvider).createBlockedSlots(
          startDateKey: todayKey,
          allDay: false,
          startTimeHHMM: startHHMM,
          endTimeHHMM: '23:55',
          reason: t.restOfTodayPreset,
          createdByUid: uid,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.blockSavedToast)),
      );
    }
  }

  Future<void> _blockTomorrowAllDay(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    final isDemo = ref.read(demoModeProvider);
    final uid = isDemo
        ? 'demo-owner'
        : (FirebaseAuth.instance.currentUser?.uid ?? 'owner-app');
    final tomorrowKey = addDaysToDateKey(todayZurichDateKey(), 1);

    await ref.read(firestoreServiceProvider).createBlockedSlots(
          startDateKey: tomorrowKey,
          allDay: true,
          reason: t.tomorrowAllDayPreset,
          createdByUid: uid,
        );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.blockSavedToast)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final blocksAsync = ref.watch(upcomingBlocksProvider);
    final todayKey = todayZurichDateKey();

    return Scaffold(
      appBar: AppBar(
        title: Text(t.blocksTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: t.blockTime,
              style: IconButton.styleFrom(
                backgroundColor: SalonColors.espresso,
                foregroundColor: SalonColors.champagne,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                showCreateBlockSheet(context, initialDateKey: todayKey);
              },
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick Preset Chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    avatar: const Icon(
                      Icons.nights_stay_outlined,
                      size: 16,
                      color: SalonColors.amberText,
                    ),
                    label: Text(t.restOfTodayPreset),
                    onPressed: () => _blockRestOfToday(context, ref),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(
                      Icons.event_busy_outlined,
                      size: 16,
                      color: SalonColors.amberText,
                    ),
                    label: Text(t.tomorrowAllDayPreset),
                    onPressed: () => _blockTomorrowAllDay(context, ref),
                  ),
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: SalonColors.espresso,
                    ),
                    label: Text(t.customBlockPreset),
                    onPressed: () =>
                        showCreateBlockSheet(context, initialDateKey: todayKey),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: blocksAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
              data: (blocks) {
                if (blocks.isEmpty) {
                  return SalonEmptyState(
                    icon: Icons.event_available_rounded,
                    title: t.noUpcomingBlocks,
                    action: FilledButton.icon(
                      onPressed: () => showCreateBlockSheet(
                        context,
                        initialDateKey: todayKey,
                      ),
                      icon: const Icon(Icons.block_rounded, size: 18),
                      label: Text(t.blockTime),
                    ),
                  );
                }

                final todayBlocks =
                    blocks.where((b) => b.dateKey == todayKey).toList();
                final futureBlocks =
                    blocks.where((b) => b.dateKey != todayKey).toList();

                return ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    if (todayBlocks.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                        child: Text(
                          t.todayGroupLabel.toUpperCase(),
                          style: SalonTypography.eyebrow,
                        ),
                      ),
                      for (final blk in todayBlocks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _BlockCardTile(block: blk, locale: locale),
                        ),
                      const SizedBox(height: 8),
                    ],
                    if (futureBlocks.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                        child: Text(
                          t.upcomingGroupLabel.toUpperCase(),
                          style: SalonTypography.eyebrow,
                        ),
                      ),
                      for (final blk in futureBlocks)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _BlockCardTile(block: blk, locale: locale),
                        ),
                    ],
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        t.swipeToRemoveHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SalonColors.stoneLight,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockCardTile extends ConsumerWidget {
  const _BlockCardTile({required this.block, required this.locale});

  final BlockedSlot block;
  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(stringsProvider);
    final dt = parseDateKey(block.dateKey);
    final monthShort = DateFormat('MMM', locale == 'en' ? 'en_GB' : 'de_CH')
        .format(dt)
        .toUpperCase();
    final timeLabel = block.allDay
        ? t.allDayBlocked
        : '${formatUtcIsoToZurichHHMM(block.startTime)} – ${formatUtcIsoToZurichHHMM(block.endTime)}';

    return Dismissible(
      key: ValueKey(block.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: SalonColors.dangerText,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) async {
        HapticFeedback.mediumImpact();
        await ref.read(firestoreServiceProvider).deleteBlockedSlot(block.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.blockDeletedToast)),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SalonColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: SalonColors.amberBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: SalonColors.amberBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text(
                    monthShort,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: SalonColors.amberText,
                    ),
                  ),
                  Text(
                    '${dt.day}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontFeatures: SalonTypography.tabular,
                      color: SalonColors.espresso,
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
                    timeLabel,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: SalonTypography.tabular,
                      color: SalonColors.espresso,
                    ),
                  ),
                  if (block.reason != null && block.reason!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      block.reason!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SalonColors.stone,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: t.unblock,
              icon: const Icon(
                Icons.close_rounded,
                color: SalonColors.stone,
                size: 20,
              ),
              onPressed: () async {
                HapticFeedback.lightImpact();
                await ref
                    .read(firestoreServiceProvider)
                    .deleteBlockedSlot(block.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(t.blockDeletedToast)),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
