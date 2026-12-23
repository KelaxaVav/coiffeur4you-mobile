import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/booking.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';
import 'booking_detail_sheet.dart';

Future<void> showBookingSearchSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SalonColors.alabaster,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => const BookingSearchSheet(),
  );
}

class BookingSearchSheet extends ConsumerStatefulWidget {
  const BookingSearchSheet({super.key});

  @override
  ConsumerState<BookingSearchSheet> createState() => _BookingSearchSheetState();
}

class _BookingSearchSheetState extends ConsumerState<BookingSearchSheet> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List<Booking> _results = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _runSearch(''));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    setState(() => _loading = true);
    try {
      final hits = await ref.read(firestoreServiceProvider).searchBookings(query);
      if (mounted) {
        setState(() => _results = hits);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 220), () => _runSearch(val));
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final height = MediaQuery.of(context).size.height * 0.78;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SalonSheetHeader(
                title: t.searchBookingsTooltip,
                icon: Icons.search_rounded,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _searchCtrl,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: t.searchBookingsHint,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _runSearch('');
                          },
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _results.isEmpty
                        ? SalonEmptyState(
                            icon: Icons.search_off_rounded,
                            title: t.noSearchResults,
                          )
                        : ListView.separated(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: _results.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final bk = _results[idx];
                              final dateLabel = formatZurichDisplayDate(
                                bk.dateKey,
                                locale,
                              );
                              final startLabel =
                                  formatUtcIsoToZurichHHMM(bk.startTime);

                              return Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 4,
                                  ),
                                  title: Text(
                                    bk.clientName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: SalonColors.espresso,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${bk.serviceNameFor(locale)} · $dateLabel, $startLabel',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SalonColors.stone,
                                    ),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatChf(bk.servicePriceChf),
                                        style: SalonTypography.priceTag,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        bk.isConfirmed
                                            ? t.confirmedLabel
                                            : t.cancelledLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: bk.isConfirmed
                                              ? SalonColors.emeraldText
                                              : SalonColors.dangerText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    Navigator.of(context).pop();
                                    ref
                                        .read(selectedDateProvider.notifier)
                                        .select(bk.dateKey);
                                    ref
                                        .read(focusedMonthProvider.notifier)
                                        .setMonth(bk.dateKey.substring(0, 7));
                                    showBookingDetailSheet(context, bk);
                                  },
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
