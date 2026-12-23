class BreakWindow {
  const BreakWindow({
    required this.startTime,
    required this.endTime,
    this.label,
  });

  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final String? label;

  factory BreakWindow.fromMap(Map<String, dynamic> map) {
    return BreakWindow(
      startTime: (map['start_time'] as String?) ?? '12:00',
      endTime: (map['end_time'] as String?) ?? '13:15',
      label: map['label'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'start_time': startTime,
      'end_time': endTime,
      'label': (label != null && label!.trim().isNotEmpty) ? label!.trim() : null,
    };
  }

  BreakWindow copyWith({
    String? startTime,
    String? endTime,
    String? label,
  }) {
    return BreakWindow(
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      label: label ?? this.label,
    );
  }
}

class WorkingHour {
  const WorkingHour({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isOff,
    required this.breaks,
  });

  final int dayOfWeek; // 0 = Sun, 1 = Mon .. 6 = Sat
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final bool isOff;
  final List<BreakWindow> breaks;

  factory WorkingHour.fromMap(Map<String, dynamic> map, {int? fallbackDay}) {
    final rawBreaks = map['breaks'];
    final parsedBreaks = rawBreaks is List
        ? rawBreaks
            .whereType<Map<String, dynamic>>()
            .map(BreakWindow.fromMap)
            .toList()
        : <BreakWindow>[];
    return WorkingHour(
      dayOfWeek: (map['day_of_week'] as num?)?.toInt() ?? fallbackDay ?? 0,
      startTime: (map['start_time'] as String?) ?? '09:00',
      endTime: (map['end_time'] as String?) ?? '18:30',
      isOff: (map['is_off'] as bool?) ?? false,
      breaks: parsedBreaks,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'end_time': endTime,
      'is_off': isOff,
      'breaks': breaks.map((b) => b.toMap()).toList(),
    };
  }

  WorkingHour copyWith({
    String? startTime,
    String? endTime,
    bool? isOff,
    List<BreakWindow>? breaks,
  }) {
    return WorkingHour(
      dayOfWeek: dayOfWeek,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isOff: isOff ?? this.isOff,
      breaks: breaks ?? this.breaks,
    );
  }
}
