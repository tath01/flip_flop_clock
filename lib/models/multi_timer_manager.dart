import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/system_feedback.dart';
import 'timer_preset.dart';

class ActiveTimer {
  ActiveTimer({
    required this.instanceId,
    required this.title,
    required int totalSeconds,
    this.note = '',
    this.presetId,
    this.color,
  })  : _totalSeconds = totalSeconds.clamp(1, 99 * 3600 + 59 * 60 + 59),
        _remainingSeconds = totalSeconds.clamp(1, 99 * 3600 + 59 * 60 + 59);

  final String instanceId;
  final String? presetId;
  String title;
  String note;
  Color? color;

  int _totalSeconds;
  int _remainingSeconds;
  bool _isRunning = false;
  bool _isCompleted = false;
  DateTime? _targetEnd;

  int get totalSeconds => _totalSeconds;
  int get remainingSeconds => _remainingSeconds;
  bool get isRunning => _isRunning;
  bool get isCompleted => _isCompleted;
  DateTime? get targetEnd => _targetEnd;

  int get hours => _remainingSeconds ~/ 3600;
  int get minutes => (_remainingSeconds % 3600) ~/ 60;
  int get seconds => _remainingSeconds % 60;

  bool get canReset =>
      _remainingSeconds != _totalSeconds || _isCompleted || _isRunning;

  double get progress {
    if (_totalSeconds <= 0) return 0.0;
    return (_remainingSeconds / _totalSeconds).clamp(0.0, 1.0);
  }

  String get formattedRemaining {
    final h = hours;
    final m = minutes;
    final s = seconds;
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:'
          '${m.toString().padLeft(2, '0')}:'
          '${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class MultiTimerManager extends ChangeNotifier {
  MultiTimerManager({
    int initialSeconds = 3605,
    String initialTitle = 'Hour Sprint',
    String initialNote = 'Watch hours fade out & min/sec expand at 00:59:59.',
    String? initialPresetId = 'preset_hour_handoff',
    Color? initialColor,
  }) {
    final first = ActiveTimer(
      instanceId: _nextId(),
      title: initialTitle,
      totalSeconds: initialSeconds,
      note: initialNote,
      presetId: initialPresetId,
      color: initialColor,
    );
    _timers.add(first);
    _selectedId = first.instanceId;
  }

  static int _idCounter = 0;
  static String _nextId() => 'active_timer_${++_idCounter}';

  final List<ActiveTimer> _timers = [];
  late String _selectedId;
  Timer? _ticker;
  bool _playSound = true;
  bool _haptic = true;
  String _systemSoundId = '';

  List<ActiveTimer> get timers => List.unmodifiable(_timers);

  ActiveTimer get selected {
    return _timers.firstWhere(
      (t) => t.instanceId == _selectedId,
      orElse: () => _timers.first,
    );
  }

  String get selectedId => selected.instanceId;

  int get runningCount => _timers.where((t) => t.isRunning).length;

  int get completedCount => _timers.where((t) => t.isCompleted).length;

  bool get anyRunning => runningCount > 0;

  bool get anyCompleted => completedCount > 0;

  bool isPresetActive(String presetId) =>
      _timers.any((t) => t.presetId == presetId);

  bool isPresetRunning(String presetId) =>
      _timers.any((t) => t.presetId == presetId && t.isRunning);

  bool isPresetCompleted(String presetId) =>
      _timers.any((t) => t.presetId == presetId && t.isCompleted);

  ActiveTimer? _findById(String id) {
    for (final t in _timers) {
      if (t.instanceId == id) return t;
    }
    return null;
  }

  void updateFeedbackPrefs({
    required bool playSound,
    required bool haptic,
    String? systemSoundId,
  }) {
    _playSound = playSound;
    _haptic = haptic;
    if (systemSoundId != null) _systemSoundId = systemSoundId;
  }

  void selectTimer(String instanceId, {bool haptic = false}) {
    if (_findById(instanceId) == null) return;
    if (_selectedId == instanceId) return;
    _selectedId = instanceId;
    if (haptic) HapticFeedback.selectionClick();
    notifyListeners();
  }

  /// Launches a preset concurrently without stopping already-running timers.
  /// If a timer for that preset is already open, selects it instead of duplicating.
  ActiveTimer launchPreset(
    TimerPreset preset, {
    bool autoStart = true,
    bool playSound = false,
    bool haptic = false,
    bool forceNewInstance = false,
  }) {
    updateFeedbackPrefs(playSound: playSound, haptic: haptic);

    if (!forceNewInstance) {
      for (final existing in _timers) {
        if (existing.presetId == preset.id) {
          _selectedId = existing.instanceId;
          if (existing.isCompleted) {
            existing._remainingSeconds = existing._totalSeconds;
            existing._isCompleted = false;
            if (autoStart) {
              _startTimerInternal(existing);
            }
          } else if (autoStart && !existing.isRunning) {
            _startTimerInternal(existing);
          } else if (haptic) {
            HapticFeedback.selectionClick();
          }
          notifyListeners();
          return existing;
        }
      }
    }

    // If the sole existing timer is untouched and idle (and not the same preset),
    // still add alongside when any timer is running so multi-timer works effortlessly.
    final created = ActiveTimer(
      instanceId: _nextId(),
      title: preset.title,
      totalSeconds: preset.durationSeconds,
      note: preset.note,
      presetId: preset.id,
      color: preset.tagColor,
    );

    if (_timers.length == 1 &&
        !_timers.first.isRunning &&
        !_timers.first.isCompleted &&
        _timers.first.remainingSeconds == _timers.first.totalSeconds &&
        !forceNewInstance) {
      _timers[0] = created;
    } else {
      _timers.add(created);
    }

    _selectedId = created.instanceId;
    if (autoStart) {
      _startTimerInternal(created);
    } else {
      if (playSound) SystemSound.play(SystemSoundType.click);
      if (haptic) HapticFeedback.selectionClick();
    }
    notifyListeners();
    return created;
  }

  /// Adds a brand new custom timer and selects it while existing timers keep running.
  ActiveTimer addCustomTimer({
    required int durationSeconds,
    required String title,
    String note = '',
    Color? color,
    bool autoStart = true,
    bool playSound = false,
    bool haptic = false,
  }) {
    updateFeedbackPrefs(playSound: playSound, haptic: haptic);
    final created = ActiveTimer(
      instanceId: _nextId(),
      title: title.trim().isEmpty ? 'Timer ${_timers.length + 1}' : title.trim(),
      totalSeconds: durationSeconds,
      note: note.trim(),
      color: color,
    );
    _timers.add(created);
    _selectedId = created.instanceId;
    if (autoStart) {
      _startTimerInternal(created);
    } else {
      if (haptic) HapticFeedback.selectionClick();
    }
    notifyListeners();
    return created;
  }

  void removeTimer(String instanceId, {bool haptic = false}) {
    if (_timers.length <= 1) {
      reset(instanceId, playSound: false, haptic: haptic);
      return;
    }
    final index = _timers.indexWhere((t) => t.instanceId == instanceId);
    if (index == -1) return;
    final removed = _timers.removeAt(index);
    removed._isRunning = false;
    removed._targetEnd = null;
    if (_selectedId == instanceId) {
      final nextIndex = index.clamp(0, _timers.length - 1);
      _selectedId = _timers[nextIndex].instanceId;
    }
    _ensureTickerState();
    if (haptic) HapticFeedback.selectionClick();
    notifyListeners();
  }

  void toggle(String instanceId, {bool? playSound, bool? haptic}) {
    final t = _findById(instanceId);
    if (t == null) return;
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    if (t.isRunning) {
      pause(instanceId, playSound: _playSound, haptic: _haptic);
    } else {
      start(instanceId, playSound: _playSound, haptic: _haptic);
    }
  }

  void start(String instanceId, {bool? playSound, bool? haptic}) {
    final t = _findById(instanceId);
    if (t == null) return;
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    _startTimerInternal(t);
    notifyListeners();
  }

  void _startTimerInternal(ActiveTimer t) {
    if (t._remainingSeconds <= 0) {
      t._remainingSeconds = t._totalSeconds;
    }
    if (t._remainingSeconds <= 0) return;
    t._isCompleted = false;
    t._isRunning = true;
    t._targetEnd = DateTime.now().add(Duration(seconds: t._remainingSeconds));
    if (_playSound) SystemSound.play(SystemSoundType.click);
    if (_haptic) HapticFeedback.lightImpact();
    _ensureTickerState();
  }

  void pause(String instanceId, {bool? playSound, bool? haptic}) {
    final t = _findById(instanceId);
    if (t == null) return;
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    t._isRunning = false;
    t._targetEnd = null;
    if (_playSound) SystemSound.play(SystemSoundType.click);
    if (_haptic) HapticFeedback.selectionClick();
    _ensureTickerState();
    notifyListeners();
  }

  void reset(
    String instanceId, {
    bool? playSound,
    bool? haptic,
    String? systemSoundId,
  }) {
    final t = _findById(instanceId);
    if (t == null) return;
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    if (systemSoundId != null) _systemSoundId = systemSoundId;
    final wasAlarming = t._isCompleted || anyCompleted;
    t._isRunning = false;
    t._targetEnd = null;
    t._remainingSeconds = t._totalSeconds;
    t._isCompleted = false;
    SystemFeedback.stopAlarm();
    if (!wasAlarming && _playSound) {
      SystemFeedback.playSystemSound(
        soundId: _systemSoundId,
        fallbackAlert: true,
        loop: false,
      );
    }
    if (_haptic) {
      SystemFeedback.vibrate(durationMs: wasAlarming ? 60 : 120);
    }
    _ensureTickerState();
    notifyListeners();
  }

  void pauseAll({bool? playSound, bool? haptic}) {
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    bool changed = false;
    for (final t in _timers) {
      if (t._isRunning) {
        t._isRunning = false;
        t._targetEnd = null;
        changed = true;
      }
    }
    if (!changed) return;
    if (_playSound) SystemSound.play(SystemSoundType.click);
    if (_haptic) HapticFeedback.selectionClick();
    _ensureTickerState();
    notifyListeners();
  }

  void resumeAll({bool? playSound, bool? haptic}) {
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    bool changed = false;
    final now = DateTime.now();
    for (final t in _timers) {
      if (!t._isRunning && !t._isCompleted && t._remainingSeconds > 0) {
        t._isRunning = true;
        t._targetEnd = now.add(Duration(seconds: t._remainingSeconds));
        changed = true;
      }
    }
    if (!changed) return;
    if (_playSound) SystemSound.play(SystemSoundType.click);
    if (_haptic) HapticFeedback.lightImpact();
    _ensureTickerState();
    notifyListeners();
  }

  void setCustomDuration(
    String instanceId,
    int seconds, {
    String? title,
    String? note,
  }) {
    final t = _findById(instanceId);
    if (t == null) return;
    final clamped = seconds.clamp(1, 99 * 3600 + 59 * 60 + 59);
    t._isRunning = false;
    t._targetEnd = null;
    t._totalSeconds = clamped;
    t._remainingSeconds = clamped;
    t._isCompleted = false;
    if (title != null) t.title = title;
    if (note != null) t.note = note;
    _ensureTickerState();
    notifyListeners();
  }

  void addSeconds(String instanceId, int delta) {
    final t = _findById(instanceId);
    if (t == null) return;
    final nextTotal =
        (t._totalSeconds + delta).clamp(1, 99 * 3600 + 59 * 60 + 59);
    final nextRem =
        (t._remainingSeconds + delta).clamp(1, 99 * 3600 + 59 * 60 + 59);
    t._totalSeconds = nextTotal > nextRem ? nextTotal : nextRem;
    t._remainingSeconds = nextRem;
    t._isCompleted = false;
    if (t._isRunning) {
      t._targetEnd = DateTime.now().add(Duration(seconds: t._remainingSeconds));
    }
    notifyListeners();
  }

  void setNote(String instanceId, String note) {
    final t = _findById(instanceId);
    if (t == null) return;
    t.note = note;
    notifyListeners();
  }

  void syncPresetUpdate(TimerPreset updated) {
    bool changed = false;
    for (final t in _timers) {
      if (t.presetId == updated.id) {
        t.title = updated.title;
        t.note = updated.note;
        t.color = updated.tagColor;
        if (!t.isRunning) {
          t._totalSeconds = updated.durationSeconds.clamp(1, 99 * 3600 + 59 * 60 + 59);
          t._remainingSeconds = t._totalSeconds;
          t._isCompleted = false;
        }
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void dismissCompleted(String instanceId, {bool? haptic}) {
    if (haptic != null) _haptic = haptic;
    SystemFeedback.stopAlarm();
    final t = _findById(instanceId);
    if (t != null) {
      t._isRunning = false;
      t._targetEnd = null;
      t._isCompleted = false;
      t._remainingSeconds = t._totalSeconds;
    }
    if (_haptic) {
      SystemFeedback.vibrate(durationMs: 60);
    }
    _ensureTickerState();
    notifyListeners();
  }

  void dismissAllCompleted() {
    SystemFeedback.stopAlarm();
    bool changed = false;
    for (final t in _timers) {
      if (t._isCompleted) {
        t._isCompleted = false;
        t._isRunning = false;
        t._targetEnd = null;
        t._remainingSeconds = t._totalSeconds;
        changed = true;
      }
    }
    if (changed) {
      _ensureTickerState();
      notifyListeners();
    }
  }

  void syncNow({bool? playSound, bool? haptic, String? systemSoundId}) {
    if (playSound != null) _playSound = playSound;
    if (haptic != null) _haptic = haptic;
    if (systemSoundId != null) _systemSoundId = systemSoundId;
    final now = DateTime.now();
    bool changed = false;
    ActiveTimer? finishedTimer;

    for (final t in _timers) {
      final end = t._targetEnd;
      if (!t._isRunning || end == null) continue;
      final diffMs = end.difference(now).inMilliseconds;
      final nextSec = (diffMs / 1000.0).ceil().clamp(0, t._totalSeconds);
      if (nextSec != t._remainingSeconds) {
        t._remainingSeconds = nextSec;
        changed = true;
        if (t._remainingSeconds == 0) {
          t._isRunning = false;
          t._targetEnd = null;
          t._isCompleted = true;
          finishedTimer = t;
        }
      }
    }

    if (finishedTimer != null) {
      if (_playSound) {
        SystemFeedback.playSystemSound(
          soundId: _systemSoundId,
          fallbackAlert: true,
          loop: true,
        );
      }
      SystemFeedback.showAlarmNotification(
        title: "Time's Up! — ${finishedTimer.title}",
        body: finishedTimer.note.isNotEmpty
            ? finishedTimer.note
            : 'Tap Dismiss to stop the alarm.',
      );
      if (_haptic) {
        SystemFeedback.vibrate(durationMs: 260);
      }
    }
    if (changed) {
      _ensureTickerState();
      notifyListeners();
    }
  }

  void _ensureTickerState() {
    if (anyRunning) {
      _ticker ??= Timer.periodic(const Duration(milliseconds: 120), (_) {
        syncNow();
      });
    } else {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ticker = null;
    super.dispose();
  }
}
