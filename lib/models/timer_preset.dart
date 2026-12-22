import 'dart:convert';
import 'package:flutter/material.dart';

class TimerPreset {
  const TimerPreset({
    required this.id,
    required this.title,
    required this.durationSeconds,
    this.note = '',
    this.colorValue,
  });

  final String id;
  final String title;
  final int durationSeconds;
  final String note;
  final int? colorValue;

  Duration get duration => Duration(seconds: durationSeconds);

  Color? get tagColor => colorValue != null ? Color(colorValue!) : null;

  String get formattedDuration {
    final h = durationSeconds ~/ 3600;
    final m = (durationSeconds % 3600) ~/ 60;
    final s = durationSeconds % 60;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  TimerPreset copyWith({
    String? id,
    String? title,
    int? durationSeconds,
    String? note,
    int? colorValue,
    bool clearColor = false,
  }) {
    return TimerPreset(
      id: id ?? this.id,
      title: title ?? this.title,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      note: note ?? this.note,
      colorValue: clearColor ? null : (colorValue ?? this.colorValue),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'durationSeconds': durationSeconds,
      'note': note,
      'colorValue': colorValue,
    };
  }

  factory TimerPreset.fromJson(Map<String, dynamic> map) {
    return TimerPreset(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? 'Timer',
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 60,
      note: (map['note'] as String?) ?? '',
      colorValue: map['colorValue'] as int?,
    );
  }

  static List<TimerPreset> defaultPresets() => const [
        TimerPreset(
          id: 'preset_focus_25',
          title: 'Deep Focus',
          durationSeconds: 25 * 60,
          note: 'No notifications. Finish the current milestone.',
          colorValue: 0xFFE5A448,
        ),
        TimerPreset(
          id: 'preset_break_5',
          title: 'Short Break',
          durationSeconds: 5 * 60,
          note: 'Stand up, stretch, drink a glass of water.',
          colorValue: 0xFF38BDF8,
        ),
        TimerPreset(
          id: 'preset_hour_handoff',
          title: 'Hour Sprint',
          durationSeconds: 3605,
          note: 'Watch hours fade out & min/sec expand at 00:59:59.',
          colorValue: 0xFFF43F5E,
        ),
        TimerPreset(
          id: 'preset_study_90',
          title: 'Study Block',
          durationSeconds: 90 * 60,
          note: 'Review notes, practice problems, summarize key ideas.',
          colorValue: 0xFF27C96B,
        ),
      ];
}

class TimerStore extends ChangeNotifier {
  TimerStore({List<TimerPreset>? initial})
      : _presets = initial ?? TimerPreset.defaultPresets();

  List<TimerPreset> _presets;

  List<TimerPreset> get presets => List.unmodifiable(_presets);

  void addPreset(TimerPreset preset) {
    _presets = [..._presets, preset];
    notifyListeners();
  }

  void updatePreset(TimerPreset updated) {
    _presets = [
      for (final p in _presets)
        if (p.id == updated.id) updated else p,
    ];
    notifyListeners();
  }

  void deletePreset(String id) {
    _presets = _presets.where((p) => p.id != id).toList();
    notifyListeners();
  }

  void loadFromJsonString(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    _presets = decoded
        .whereType<Map<String, dynamic>>()
        .map(TimerPreset.fromJson)
        .toList();
    notifyListeners();
  }

  String toJsonString() =>
      jsonEncode(_presets.map((p) => p.toJson()).toList());
}
