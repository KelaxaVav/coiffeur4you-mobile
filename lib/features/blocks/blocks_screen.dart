import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/utils/zurich_time.dart';
import 'create_block_sheet.dart';

class BlocksScreen extends ConsumerWidget {
  const BlocksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final blocksAsync = ref.watch(upcomingBlocksProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.blocksTitle),
        actions: [
          IconButton(
            tooltip: t.blockTime,
            onPressed: () => showCreateBlockSheet(
              context,
              initialDateKey: todayZurichDateKey(),
            ),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: blocksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (blocks) {
          if (blocks.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.event_available_outlined,
                      size: 48,
                      color: SalonColors.champagneDark,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t.noUpcomingBlocks,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: SalonColors.stone),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => showCreateBlockSheet(
                        context,
                        initialDateKey: todayZurichDateKey(),
                      ),
                      icon: const Icon(Icons.block, size: 18),
                      label: Text(t.blockTime),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: blocks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final blk = blocks[index];
              final dateLabel = formatZurichDisplayDate(blk.dateKey, locale);
              final timeLabel = blk.allDay
                  ? t.allDayBlocked
                  : '${formatUtcIsoToZurichHHMM(blk.startTime)} – ${formatUtcIsoToZurichHHMM(blk.endTime)}';

              return Card(
                color: SalonColors.amberBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: SalonColors.champagne.withValues(alpha: 0.7),
                  ),
                ),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white,
                    child: Icon(Icons.block, color: SalonColors.amberText, size: 18),
                  ),
                  title: Text(
                    dateLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: SalonColors.espresso,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeLabel,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                          color: SalonColors.amberText,
                        ),
                      ),
                      if (blk.reason != null && blk.reason!.isNotEmpty)
                        Text(
                          blk.reason!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: SalonColors.stone,
                          ),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    tooltip: t.unblock,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: SalonColors.dangerText,
                    ),
                    onPressed: () async {
                      await ref
                          .read(firestoreServiceProvider)
                          .deleteBlockedSlot(blk.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(t.blockDeletedToast)),
                        );
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
