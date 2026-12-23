import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/services/salon_repository.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';

Future<void> showCreateBlockSheet(
  BuildContext context, {
  required String initialDateKey,
  bool initialAllDay = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SalonColors.alabaster,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => CreateBlockSheet(
      initialDateKey: initialDateKey,
      initialAllDay: initialAllDay,
    ),
  );
}

class CreateBlockSheet extends ConsumerStatefulWidget {
  const CreateBlockSheet({
    super.key,
    required this.initialDateKey,
    this.initialAllDay = false,
  });

  final String initialDateKey;
  final bool initialAllDay;

  @override
  ConsumerState<CreateBlockSheet> createState() => _CreateBlockSheetState();
}

class _CreateBlockSheetState extends ConsumerState<CreateBlockSheet> {
  final _reasonCtrl = TextEditingController();
  late String _startDateKey;
  String? _endDateKey;
  late bool _allDay;
  TimeOfDay _fromTime = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _toTime = const TimeOfDay(hour: 14, minute: 0);
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final todayKey = todayZurichDateKey();
    _startDateKey = widget.initialDateKey.compareTo(todayKey) < 0
        ? todayKey
        : widget.initialDateKey;
    _allDay = widget.initialAllDay;
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _toMins(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickStartDate() async {
    final today = parseDateKey(todayZurichDateKey());
    final current = parseDateKey(_startDateKey);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      final key = formatDateKey(picked);
      setState(() {
        _startDateKey = key;
        if (_endDateKey != null && _endDateKey!.compareTo(key) < 0) {
          _endDateKey = key;
        }
      });
    }
  }

  Future<void> _pickEndDate() async {
    final base = parseDateKey(_endDateKey ?? _startDateKey);
    final picked = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: parseDateKey(_startDateKey),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _endDateKey = formatDateKey(picked));
    }
  }

  Future<void> _pickTime({required bool isFrom}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isFrom ? _fromTime : _toTime,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromTime = picked;
        } else {
          _toTime = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    if (!_allDay && _toMins(_fromTime) >= _toMins(_toTime)) {
      setState(() {
        _error = t.isEn
            ? 'End time must be after start time.'
            : 'Endzeit muss nach der Startzeit liegen.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final isDemo = ref.read(demoModeProvider);
      final uid = isDemo
          ? 'demo-owner'
          : (FirebaseAuth.instance.currentUser?.uid ?? 'owner-app');
      await ref.read(firestoreServiceProvider).createBlockedSlots(
            startDateKey: _startDateKey,
            endDateKey: _endDateKey,
            allDay: _allDay,
            startTimeHHMM: _allDay ? null : _formatTime(_fromTime),
            endTimeHHMM: _allDay ? null : _formatTime(_toTime),
            reason: _reasonCtrl.text.trim(),
            createdByUid: uid,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.blockSavedToast)),
      );
    } on PastTimeException {
      setState(() => _error = t.pastTimeError);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(stringsProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SalonSheetHeader(
              title: t.blockTime,
              subtitle: _allDay
                  ? t.allDayBlocked
                  : '${_formatTime(_fromTime)} – ${_formatTime(_toTime)}',
              icon: Icons.block_rounded,
            ),
            const SizedBox(height: 18),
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
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(_startDateKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickEndDate,
                    icon: const Icon(Icons.date_range, size: 16),
                    label: Text(
                      _endDateKey ?? t.endDateOptional.split(' ').first,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Card(
              child: SwitchListTile(
                title: Text(
                  t.allDayToggle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SalonColors.espresso,
                  ),
                ),
                value: _allDay,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  setState(() => _allDay = v);
                },
              ),
            ),
            if (!_allDay) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isFrom: true),
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text(
                        '${t.fromTimeLabel}: ${_formatTime(_fromTime)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isFrom: false),
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text('${t.toTimeLabel}: ${_formatTime(_toTime)}'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _reasonCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: t.reasonOptional,
                hintText: t.reasonHint,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.block_rounded, size: 18),
              label: Text(t.saveBlockButton),
            ),
          ],
        ),
      ),
    );
  }
}
