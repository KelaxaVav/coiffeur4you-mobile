import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/salon_service.dart';
import '../../core/services/firestore_service.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';

Future<void> showCreateWalkInSheet(
  BuildContext context, {
  required String initialDateKey,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: SalonColors.alabaster,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => CreateWalkInSheet(initialDateKey: initialDateKey),
  );
}

class CreateWalkInSheet extends ConsumerStatefulWidget {
  const CreateWalkInSheet({super.key, required this.initialDateKey});

  final String initialDateKey;

  @override
  ConsumerState<CreateWalkInSheet> createState() => _CreateWalkInSheetState();
}

class _CreateWalkInSheetState extends ConsumerState<CreateWalkInSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late String _dateKey;
  late TimeOfDay _startTime;
  String? _selectedServiceId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final todayKey = todayZurichDateKey();
    _dateKey = widget.initialDateKey.compareTo(todayKey) < 0
        ? todayKey
        : widget.initialDateKey;
    final nowHHMM = currentZurichHHMM();
    final parts = nowHHMM.split(':').map(int.parse).toList();
    // Round up to next 15-min slot for convenience
    final roundedMins = ((parts[1] + 14) ~/ 15) * 15;
    final hour = (parts[0] + (roundedMins >= 60 ? 1 : 0)).clamp(8, 20);
    final minute = roundedMins >= 60 ? 0 : roundedMins;
    _startTime = TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickDate() async {
    final today = parseDateKey(todayZurichDateKey());
    final current = parseDateKey(_dateKey);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _dateKey = formatDateKey(picked));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  Future<void> _submit(List<SalonService> services) async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    final locale = ref.read(localeProvider);

    final service = services.firstWhere(
      (s) => s.id == _selectedServiceId,
      orElse: () => services.first,
    );

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(firestoreServiceProvider).createWalkInBooking(
            service: service,
            dateKey: _dateKey,
            startTimeHHMM: _formatTimeOfDay(_startTime),
            clientName: _nameCtrl.text.trim(),
            clientPhone: _phoneCtrl.text.trim(),
            clientNote: _noteCtrl.text.trim(),
            locale: locale,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.bookingCreatedToast)),
      );
    } on PastTimeException {
      setState(() => _error = t.pastTimeError);
    } on SlotConflictException {
      setState(() => _error = t.slotTakenError);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final servicesAsync = ref.watch(servicesProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
        child: servicesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(e.toString()),
          ),
          data: (services) {
            final activeServices =
                services.where((s) => s.isActive).toList().isNotEmpty
                    ? services.where((s) => s.isActive).toList()
                    : services;
            if (activeServices.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No services configured yet.'),
              );
            }
            _selectedServiceId ??= activeServices.first.id;
            final selectedSvc = activeServices.firstWhere(
              (s) => s.id == _selectedServiceId,
              orElse: () => activeServices.first,
            );
            final endHHMM = addMinutesToHHMM(
              _formatTimeOfDay(_startTime),
              selectedSvc.durationMins,
            );

            return Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SalonSheetHeader(
                    title: t.createWalkInTitle,
                    subtitle:
                        '${_formatTimeOfDay(_startTime)}–$endHHMM · ${formatChf(selectedSvc.priceChf)}',
                    icon: Icons.person_add_alt_1_rounded,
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
                  DropdownButtonFormField<String>(
                    initialValue: _selectedServiceId,
                    decoration: InputDecoration(labelText: t.serviceLabel),
                    items: activeServices
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              '${s.nameFor(locale)} · ${s.durationMins}m · ${formatChf(s.priceChf)}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => _selectedServiceId = val),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(_dateKey),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickTime,
                          icon: const Icon(Icons.schedule, size: 16),
                          label: Text(_formatTimeOfDay(_startTime)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(labelText: t.clientNameLabel),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? t.clientNameLabel
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: t.clientPhoneOptional,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noteCtrl,
                    decoration: InputDecoration(labelText: t.clientNoteOptional),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : () => _submit(activeServices),
                    child: Text(t.saveBookingButton),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
