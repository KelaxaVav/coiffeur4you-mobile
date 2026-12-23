import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/utils/zurich_time.dart';

Future<void> showCreateBlockSheet(
  BuildContext context, {
  required String initialDateKey,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SalonColors.alabaster,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => CreateBlockSheet(initialDateKey: initialDateKey),
  );
}

class CreateBlockSheet extends ConsumerStatefulWidget {
  const CreateBlockSheet({super.key, required this.initialDateKey});

  final String initialDateKey;

  @override
  ConsumerState<CreateBlockSheet> createState() => _CreateBlockSheetState();
}

class _CreateBlockSheetState extends ConsumerState<CreateBlockSheet> {
  final _reasonCtrl = TextEditingController();
  late String _startDateKey;
  String? _endDateKey;
  bool _allDay = false;
  TimeOfDay _fromTime = const TimeOfDay(hour: 12, minute: 0);
  TimeOfDay _toTime = const TimeOfDay(hour: 14, minute: 0);
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startDateKey = widget.initialDateKey;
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
    final picked = await showDatePicker(
      context: context,
      initialDate: parseDateKey(_startDateKey),
      firstDate: DateTime(2025),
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
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: SalonColors.hairline,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              t.blockTime,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: SalonColors.espresso,
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SalonColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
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
                    label: Text(_endDateKey ?? t.endDateOptional.split(' ').first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                t.allDayToggle,
                style: const TextStyle(fontSize: 14),
              ),
              value: _allDay,
              onChanged: (v) => setState(() => _allDay = v),
            ),
            if (!_allDay) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isFrom: true),
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text('${t.fromTimeLabel}: ${_formatTime(_fromTime)}'),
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
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _reasonCtrl,
              decoration: InputDecoration(
                labelText: t.reasonOptional,
                hintText: t.reasonHint,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: const Icon(Icons.block, size: 18),
              label: Text(t.saveBlockButton),
            ),
          ],
        ),
      ),
    );
  }
}
