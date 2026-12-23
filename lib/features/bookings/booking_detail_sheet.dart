import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/booking.dart';
import '../../core/services/salon_repository.dart';
import '../../core/utils/whatsapp.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';

Future<void> showBookingDetailSheet(
  BuildContext context,
  Booking booking,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SalonColors.alabaster,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => BookingDetailSheet(booking: booking),
  );
}

class BookingDetailSheet extends ConsumerStatefulWidget {
  const BookingDetailSheet({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<BookingDetailSheet> createState() => _BookingDetailSheetState();
}

class _BookingDetailSheetState extends ConsumerState<BookingDetailSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _reschedule() async {
    HapticFeedback.lightImpact();
    final t = ref.read(stringsProvider);
    final bk = widget.booking;
    final today = parseDateKey(todayZurichDateKey());
    final currentDate = parseDateKey(bk.dateKey);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: currentDate.isBefore(today) ? today : currentDate,
      firstDate: today,
      lastDate: DateTime(2030),
    );
    if (pickedDate == null || !mounted) return;

    final startParts =
        formatUtcIsoToZurichHHMM(bk.startTime).split(':').map(int.parse).toList();
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: startParts[0], minute: startParts[1]),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (pickedTime == null || !mounted) return;

    final newDateKey = formatDateKey(pickedDate);
    final newStartHHMM =
        '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}';

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref.read(firestoreServiceProvider).rescheduleBooking(
            booking: bk,
            newDateKey: newDateKey,
            newStartTimeHHMM: newStartHHMM,
          );
      if (!mounted) return;
      ref.read(selectedDateProvider.notifier).select(newDateKey);
      ref
          .read(focusedMonthProvider.notifier)
          .setMonth(newDateKey.substring(0, 7));
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.rescheduledToast)),
      );
    } on PastTimeException {
      if (mounted) setState(() => _error = t.pastTimeError);
    } on SlotConflictException {
      if (mounted) setState(() => _error = t.slotTakenError);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmCancel() async {
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SalonColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(t.cancelConfirmTitle),
        content: Text(t.cancelConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.keepButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: SalonColors.dangerText,
              minimumSize: const Size(48, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.confirmCancelButton),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(firestoreServiceProvider).cancelBooking(widget.booking.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.bookingCancelledToast)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final bk = widget.booking;
    final startLabel = formatUtcIsoToZurichHHMM(bk.startTime);
    final endLabel = formatUtcIsoToZurichHHMM(bk.endTime);
    final dateLabel = formatZurichDisplayDate(bk.dateKey, locale);
    final hasPhone =
        bk.clientPhone.isNotEmpty &&
        bk.clientPhone.toLowerCase() != 'walk-in';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SalonSheetHeader(
              title: bk.clientName,
              subtitle: bk.serviceNameFor(locale),
              icon: Icons.event_note_rounded,
              trailing: StatusPill(
                label: bk.isConfirmed ? t.confirmedLabel : t.cancelledLabel,
                background: bk.isConfirmed
                    ? SalonColors.emeraldBg
                    : SalonColors.dangerBg,
                foreground: bk.isConfirmed
                    ? SalonColors.emeraldText
                    : SalonColors.dangerText,
                border: bk.isConfirmed
                    ? SalonColors.emeraldBorder
                    : SalonColors.dangerBorder,
              ),
            ),
            const SizedBox(height: 18),

            // Highlight Time & Price Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SalonColors.espresso,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dateLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: SalonColors.alabaster.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$startLabel – $endLabel',
                          style: SalonTypography.metricNumber.copyWith(
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${bk.serviceDurationMins} ${t.minShort}',
                        style: TextStyle(
                          fontSize: 12,
                          color: SalonColors.alabaster.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formatChf(bk.servicePriceChf),
                        style: SalonTypography.metricNumber.copyWith(
                          fontSize: 19,
                          color: SalonColors.champagne,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _DetailRow(
                      label: t.serviceLabel,
                      value: bk.serviceNameFor(locale),
                    ),
                    if (bk.clientPhone.isNotEmpty) ...[
                      const Divider(height: 22),
                      _DetailRow(label: t.phoneLabel, value: bk.clientPhone),
                    ],
                    if (bk.clientEmail != null &&
                        bk.clientEmail!.trim().isNotEmpty) ...[
                      const Divider(height: 22),
                      _DetailRow(label: t.emailLabel, value: bk.clientEmail!),
                    ],
                    if (bk.clientNote != null &&
                        bk.clientNote!.trim().isNotEmpty) ...[
                      const Divider(height: 22),
                      _DetailRow(label: t.noteLabel, value: bk.clientNote!),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SalonColors.dangerBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: SalonColors.dangerBorder),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: SalonColors.dangerText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (hasPhone)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        callClientPhone(bk.clientPhone);
                      },
                      icon: const Icon(Icons.phone_outlined, size: 18),
                      label: Text(t.callButton),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        openClientWhatsApp(bk);
                      },
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                      ),
                      label: Text(t.whatsappButton),
                    ),
                  ),
                ],
              ),
            if (bk.isConfirmed) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _reschedule,
                      icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                      label: Text(t.rescheduleButton),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _busy ? null : _confirmCancel,
                      style: TextButton.styleFrom(
                        foregroundColor: SalonColors.dangerText,
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(t.cancelBookingButton),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: SalonColors.stone),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SalonColors.espresso,
            ),
          ),
        ),
      ],
    );
  }
}
