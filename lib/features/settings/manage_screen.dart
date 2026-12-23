import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/models/salon_service.dart';
import '../../core/models/salon_settings.dart';
import '../../core/models/working_hour.dart';
import '../../core/utils/zurich_time.dart';
import '../../core/widgets/salon_ui.dart';

class ManageScreen extends ConsumerStatefulWidget {
  const ManageScreen({super.key});

  @override
  ConsumerState<ManageScreen> createState() => _ManageScreenState();
}

class _ManageScreenState extends ConsumerState<ManageScreen> {
  static const _displayOrder = [1, 2, 3, 4, 5, 6, 0];

  List<WorkingHour>? _hoursDraft;
  bool _savingHours = false;

  Future<String?> _pickHHMM(String current) async {
    final parts = current.split(':').map(int.parse).toList();
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return null;
    return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _saveWorkingHours(List<WorkingHour> hours) async {
    HapticFeedback.mediumImpact();
    final t = ref.read(stringsProvider);
    setState(() => _savingHours = true);
    try {
      await ref.read(firestoreServiceProvider).saveWorkingHours(hours);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.savedToast)),
        );
      }
    } finally {
      if (mounted) setState(() => _savingHours = false);
    }
  }

  Future<void> _editService(SalonService? existing) async {
    HapticFeedback.lightImpact();
    final t = ref.read(stringsProvider);
    final nameDeCtrl = TextEditingController(text: existing?.nameDe ?? '');
    final nameEnCtrl = TextEditingController(text: existing?.nameEn ?? '');
    final durCtrl = TextEditingController(
      text: '${existing?.durationMins ?? 40}',
    );
    final bufCtrl = TextEditingController(
      text: '${existing?.bufferMins ?? 5}',
    );
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.priceChf.toStringAsFixed(0) : '55',
    );
    var category = existing?.category ?? 'haircuts';
    var isActive = existing?.isActive ?? true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: SalonColors.alabaster,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SalonSheetHeader(
                    title: existing == null
                        ? t.addServiceButton
                        : t.editServiceTitle,
                    icon: Icons.content_cut_rounded,
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: nameDeCtrl,
                    decoration: InputDecoration(labelText: t.nameDeLabel),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameEnCtrl,
                    decoration: InputDecoration(labelText: t.nameEnLabel),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    items: const [
                      DropdownMenuItem(value: 'haircuts', child: Text('Haircuts')),
                      DropdownMenuItem(value: 'coloring', child: Text('Coloring')),
                      DropdownMenuItem(value: 'treatments', child: Text('Treatments')),
                      DropdownMenuItem(value: 'styling', child: Text('Styling')),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheetState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: durCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: t.durationMinsLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: bufCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: t.bufferMinsLabel,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: t.priceChfLabel,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: SwitchListTile(
                      title: Text(
                        t.activeToggle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      value: isActive,
                      onChanged: (v) => setSheetState(() => isActive = v),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (existing != null)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: SalonColors.dangerText,
                          ),
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await ref
                                .read(firestoreServiceProvider)
                                .deleteService(existing.id);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: Text(t.deleteButton),
                        ),
                      const Spacer(),
                      FilledButton(
                        onPressed: () async {
                          final de = nameDeCtrl.text.trim();
                          final en = nameEnCtrl.text.trim();
                          if (de.isEmpty || en.isEmpty) return;
                          HapticFeedback.mediumImpact();
                          final svc = SalonService(
                            id: existing?.id ?? '',
                            nameDe: de,
                            nameEn: en,
                            descriptionDe: existing?.descriptionDe ?? '',
                            descriptionEn: existing?.descriptionEn ?? '',
                            category: category,
                            durationMins:
                                (int.tryParse(durCtrl.text) ?? 35).clamp(5, 360),
                            bufferMins:
                                (int.tryParse(bufCtrl.text) ?? 5).clamp(0, 60),
                            priceChf: (double.tryParse(priceCtrl.text) ?? 0)
                                .clamp(0, 2000),
                            sortOrder: existing?.sortOrder ?? 50,
                            isActive: isActive,
                          );
                          await ref
                              .read(firestoreServiceProvider)
                              .upsertService(svc);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        child: Text(t.saveChanges),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _signOut() async {
    HapticFeedback.mediumImpact();
    if (ref.read(demoModeProvider)) {
      ref.read(demoModeProvider.notifier).exitDemo();
      return;
    }
    await ref.read(pushServiceProvider).unregisterOnSignOut();
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final isDemo = ref.watch(demoModeProvider);
    final pushEnabled = ref.watch(pushEnabledProvider);
    final user = isDemo ? null : ref.watch(authUserProvider).value;
    final hoursAsync = ref.watch(workingHoursProvider);
    final servicesAsync = ref.watch(servicesProvider);
    final settings =
        ref.watch(salonSettingsProvider).value ?? SalonSettings.fallback;

    final hours = _hoursDraft ?? hoursAsync.value ?? const <WorkingHour>[];
    if (_hoursDraft == null && hoursAsync.value != null) {
      _hoursDraft = List<WorkingHour>.from(hoursAsync.value!);
    }

    return Scaffold(
      appBar: AppBar(title: Text(t.manageTitle)),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Owner Studio Profile Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [SalonColors.espresso, SalonColors.espressoSoft],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: SalonColors.champagne.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'C4Y',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: SalonColors.champagne,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.salonName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: SalonColors.alabaster,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isDemo
                            ? demoOwnerEmail
                            : (user?.email ?? settings.address),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: SalonColors.alabaster.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusPill(
                  label: isDemo ? 'DEMO' : 'LIVE',
                  background: isDemo
                      ? SalonColors.amberBg
                      : SalonColors.emeraldBg,
                  foreground: isDemo
                      ? SalonColors.amberText
                      : SalonColors.emeraldText,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Push Notifications & App Language
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isDemo
                              ? SalonColors.champagneSoft
                              : (pushEnabled
                                  ? SalonColors.emeraldBg
                                  : SalonColors.amberBg),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          pushEnabled
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_outlined,
                          size: 20,
                          color: isDemo
                              ? SalonColors.champagneDark
                              : (pushEnabled
                                  ? SalonColors.emeraldText
                                  : SalonColors.amberText),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.notificationsSection,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: SalonColors.espresso,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isDemo
                                  ? t.demoPushInfo
                                  : (pushEnabled
                                      ? t.pushEnabled
                                      : t.pushDisabled),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDemo
                                    ? SalonColors.stone
                                    : (pushEnabled
                                        ? SalonColors.emeraldText
                                        : SalonColors.amberText),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isDemo && !pushEnabled && user != null)
                        TextButton(
                          onPressed: () async {
                            final ok = await ref
                                .read(pushServiceProvider)
                                .initializeAndRegister(
                                  ownerUid: user.uid,
                                  locale: locale,
                                );
                            ref.read(pushEnabledProvider.notifier).setEnabled(ok);
                          },
                          child: const Text('OK'),
                        ),
                    ],
                  ),
                  const Divider(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.languageLabel,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: SalonColors.espresso,
                          ),
                        ),
                      ),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 'de', label: Text('DE')),
                          ButtonSegment(value: 'en', label: Text('EN')),
                        ],
                        selected: {locale},
                        onSelectionChanged: (set) async {
                          HapticFeedback.selectionClick();
                          final next = set.first;
                          await ref
                              .read(localeProvider.notifier)
                              .setLocale(next);
                          if (user != null) {
                            await ref
                                .read(pushServiceProvider)
                                .updateDeviceLocale(
                                  ownerUid: user.uid,
                                  locale: next,
                                );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Booking Window & Notice Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: SalonColors.champagneSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.timer_outlined,
                          size: 20,
                          color: SalonColors.champagneDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          t.bookingWindowSection,
                          style: SalonTypography.sectionTitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.slotStepTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SalonColors.stone,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final mins in const [15, 30, 45, 60])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text('$mins ${t.minShort}'),
                          selected: settings.slotStepMins == mins,
                          onSelected: (_) async {
                            HapticFeedback.selectionClick();
                            await ref
                                .read(firestoreServiceProvider)
                                .saveSettings(
                                  settings.copyWith(slotStepMins: mins),
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(content: Text(t.savedToast)),
                                );
                            }
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t.minLeadTimeTitle,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SalonColors.stone,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final mins in const [15, 30, 60, 90, 120])
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text('$mins ${t.minShort}'),
                          selected: settings.minLeadTimeMins == mins,
                          onSelected: (_) async {
                            HapticFeedback.selectionClick();
                            await ref
                                .read(firestoreServiceProvider)
                                .saveSettings(
                                  settings.copyWith(minLeadTimeMins: mins),
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(content: Text(t.savedToast)),
                                );
                            }
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Opening Hours & Daily Breaks
          Card(
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: SalonColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.schedule_outlined,
                    size: 20,
                    color: SalonColors.champagneDark,
                  ),
                ),
                title: Text(
                  t.workingHoursSection,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SalonColors.espresso,
                  ),
                ),
                children: [
                  const Divider(),
                  if (hours.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    )
                  else ...[
                    for (final dow in _displayOrder)
                      ...hours
                          .where((h) => h.dayOfWeek == dow)
                          .map((day) => _buildDayEditor(day, t)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _savingHours
                              ? null
                              : () => _saveWorkingHours(hours),
                          child: Text(t.saveChanges),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Services & CHF Prices
          Card(
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: SalonColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.content_cut_rounded,
                    size: 20,
                    color: SalonColors.champagneDark,
                  ),
                ),
                title: Text(
                  t.servicesSection,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SalonColors.espresso,
                  ),
                ),
                children: [
                  const Divider(),
                  servicesAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(e.toString()),
                    ),
                    data: (services) => Column(
                      children: [
                        for (final svc in services)
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 2,
                            ),
                            title: Text(
                              svc.nameFor(locale),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: svc.isActive
                                    ? SalonColors.espresso
                                    : SalonColors.stoneLight,
                              ),
                            ),
                            subtitle: Text(
                              '${svc.durationMins} ${t.minShort} · ${formatChf(svc.priceChf)}',
                              style: const TextStyle(
                                fontFeatures: SalonTypography.tabular,
                                color: SalonColors.stone,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: svc.isActive,
                                  onChanged: (val) {
                                    HapticFeedback.selectionClick();
                                    ref
                                        .read(firestoreServiceProvider)
                                        .upsertService(
                                          svc.copyWith(isActive: val),
                                        );
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: SalonColors.stone,
                                  ),
                                  onPressed: () => _editService(svc),
                                ),
                              ],
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                          child: SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => _editService(null),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(t.addServiceButton),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          OutlinedButton.icon(
            onPressed: _signOut,
            style: OutlinedButton.styleFrom(
              foregroundColor: SalonColors.dangerText,
              side: const BorderSide(color: SalonColors.dangerBorder),
              backgroundColor: SalonColors.dangerBg,
            ),
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(t.signOutButton),
          ),
        ],
      ),
    );
  }

  Widget _buildDayEditor(WorkingHour day, dynamic t) {
    void updateDay(WorkingHour next) {
      setState(() {
        _hoursDraft = (_hoursDraft ?? [])
            .map((h) => h.dayOfWeek == day.dayOfWeek ? next : h)
            .toList();
      });
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.weekdayNames[day.dayOfWeek] as String,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SalonColors.espresso,
                  ),
                ),
              ),
              StatusPill(
                label: day.isOff
                    ? t.closedBadge as String
                    : t.openBadge as String,
                background: day.isOff
                    ? SalonColors.surfaceMuted
                    : SalonColors.emeraldBg,
                foreground: day.isOff
                    ? SalonColors.stone
                    : SalonColors.emeraldText,
              ),
              const SizedBox(width: 8),
              Switch(
                value: !day.isOff,
                onChanged: (isOpen) {
                  HapticFeedback.selectionClick();
                  updateDay(day.copyWith(isOff: !isOpen));
                },
              ),
            ],
          ),
          if (!day.isOff) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                OutlinedButton(
                  onPressed: () async {
                    final picked = await _pickHHMM(day.startTime);
                    if (picked != null) {
                      updateDay(day.copyWith(startTime: picked));
                    }
                  },
                  child: Text(
                    day.startTime,
                    style: const TextStyle(
                      fontFeatures: SalonTypography.tabular,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('–'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    final picked = await _pickHHMM(day.endTime);
                    if (picked != null) {
                      updateDay(day.copyWith(endTime: picked));
                    }
                  },
                  child: Text(
                    day.endTime,
                    style: const TextStyle(
                      fontFeatures: SalonTypography.tabular,
                    ),
                  ),
                ),
                const Spacer(),
                if (day.breaks.length < 4)
                  TextButton.icon(
                    onPressed: () => updateDay(
                      day.copyWith(
                        breaks: [
                          ...day.breaks,
                          const BreakWindow(
                            startTime: '12:00',
                            endTime: '13:15',
                            label: 'Mittagspause',
                          ),
                        ],
                      ),
                    ),
                    icon: const Icon(Icons.coffee_outlined, size: 15),
                    label: Text(
                      t.addBreakButton as String,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            for (var i = 0; i < day.breaks.length; i++)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: SalonColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.coffee_outlined,
                        size: 14,
                        color: SalonColors.champagneDark,
                      ),
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () async {
                          final picked = await _pickHHMM(day.breaks[i].startTime);
                          if (picked != null) {
                            final copy = List<BreakWindow>.from(day.breaks);
                            copy[i] = copy[i].copyWith(startTime: picked);
                            updateDay(day.copyWith(breaks: copy));
                          }
                        },
                        child: Text(day.breaks[i].startTime),
                      ),
                      const Text('–'),
                      TextButton(
                        onPressed: () async {
                          final picked = await _pickHHMM(day.breaks[i].endTime);
                          if (picked != null) {
                            final copy = List<BreakWindow>.from(day.breaks);
                            copy[i] = copy[i].copyWith(endTime: picked);
                            updateDay(day.copyWith(breaks: copy));
                          }
                        },
                        child: Text(day.breaks[i].endTime),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () {
                          final copy = List<BreakWindow>.from(day.breaks)
                            ..removeAt(i);
                          updateDay(day.copyWith(breaks: copy));
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 8),
          const Divider(),
        ],
      ),
    );
  }
}
