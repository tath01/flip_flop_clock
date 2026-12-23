import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';
import '../models/multi_timer_manager.dart';
import '../models/timer_preset.dart';
import 'flip_time_display.dart';

class TimerView extends StatefulWidget {
  const TimerView({
    super.key,
    required this.settings,
    required this.timerStore,
    required this.manager,
    required this.focusMode,
  });

  final AppSettings settings;
  final TimerStore timerStore;
  final MultiTimerManager manager;
  final bool focusMode;

  @override
  State<TimerView> createState() => _TimerViewState();
}

class _TimerViewState extends State<TimerView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    widget.manager.addListener(_syncPulseAnimation);
    _syncPulseAnimation();
  }

  void _syncPulseAnimation() {
    if (widget.manager.anyCompleted) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else if (_pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.manager.syncNow(
        playSound: widget.settings.playSounds,
        haptic: widget.settings.hapticFeedback,
        systemSoundId: widget.settings.selectedSystemSoundId,
      );
    }
  }

  @override
  void dispose() {
    widget.manager.removeListener(_syncPulseAnimation);
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _openPresetEditor({TimerPreset? existing}) async {
    final s = widget.settings;
    final active = widget.manager.selected;

    final initSeconds = existing?.durationSeconds ?? active.totalSeconds;
    int hours = initSeconds ~/ 3600;
    int minutes = (initSeconds % 3600) ~/ 60;
    int seconds = initSeconds % 60;

    final titleCtrl = TextEditingController(
      text: existing?.title ?? '',
    );
    final noteCtrl = TextEditingController(
      text: existing?.note ?? '',
    );
    int? selectedColor = existing?.colorValue ?? s.accentColor.toARGB32();

    const colorChoices = [
      0xFFE5A448,
      0xFF38BDF8,
      0xFFF43F5E,
      0xFF27C96B,
      0xFFA78BFA,
      0xFFFB923C,
      0xFFE2E8F0,
    ];

    final saved = await showDialog<TimerPreset>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Widget numberStepper(
              String label,
              int value,
              int max,
              ValueChanged<int> onChanged,
            ) {
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: s.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: s.subtleBorderColor),
                  ),
                  child: Column(
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: s.labelColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.keyboard_arrow_up_rounded,
                            color: s.primaryTextColor),
                        onPressed: () => setModalState(
                          () => onChanged((value + 1) % (max + 1)),
                        ),
                      ),
                      Text(
                        value.toString().padLeft(2, '0'),
                        style: s.buildDigitTextStyle(26).copyWith(
                              color: s.primaryTextColor,
                              letterSpacing: 0,
                            ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: s.primaryTextColor),
                        onPressed: () => setModalState(
                          () => onChanged((value - 1 + (max + 1)) % (max + 1)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: s.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: s.subtleBorderColor),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          existing == null
                              ? 'Add New Timer'
                              : 'Edit Saved Timer',
                          style: TextStyle(
                            color: s.primaryTextColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            numberStepper('HRS', hours, 99, (v) => hours = v),
                            const SizedBox(width: 8),
                            numberStepper('MIN', minutes, 59, (v) => minutes = v),
                            const SizedBox(width: 8),
                            numberStepper('SEC', seconds, 59, (v) => seconds = v),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: titleCtrl,
                          style: TextStyle(color: s.primaryTextColor),
                          decoration: InputDecoration(
                            labelText: 'Timer name',
                            hintText: 'e.g. Tea Steep, Deep Focus, Oven',
                            labelStyle: TextStyle(color: s.labelColor),
                            hintStyle: TextStyle(
                              color: s.labelColor.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: s.backgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.accentColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: noteCtrl,
                          maxLines: 2,
                          style: TextStyle(color: s.primaryTextColor),
                          decoration: InputDecoration(
                            labelText: 'Note (shown while running)',
                            hintText: 'Add a reminder, task checklist, or note...',
                            labelStyle: TextStyle(color: s.labelColor),
                            hintStyle: TextStyle(
                              color: s.labelColor.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: s.backgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.accentColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Text(
                              'TAG',
                              style: TextStyle(
                                color: s.labelColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(width: 12),
                            for (final c in colorChoices)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () =>
                                      setModalState(() => selectedColor = c),
                                  customBorder: const CircleBorder(),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Color(c),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selectedColor == c
                                            ? Colors.white
                                            : Colors.transparent,
                                        width: 2.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(dialogContext),
                              child: Text(
                                'Cancel',
                                style: TextStyle(color: s.labelColor),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: s.accentColor,
                                foregroundColor:
                                    s.accentColor.computeLuminance() > 0.55
                                        ? const Color(0xFF141518)
                                        : Colors.white,
                              ),
                              onPressed: () {
                                final total =
                                    (hours * 3600) + (minutes * 60) + seconds;
                                if (total <= 0) return;
                                final title = titleCtrl.text.trim().isEmpty
                                    ? 'Timer'
                                    : titleCtrl.text.trim();
                                Navigator.pop(
                                  dialogContext,
                                  TimerPreset(
                                    id: existing?.id ??
                                        'preset_${DateTime.now().microsecondsSinceEpoch}',
                                    title: title,
                                    durationSeconds: total,
                                    note: noteCtrl.text.trim(),
                                    colorValue: selectedColor,
                                  ),
                                );
                              },
                              child: const Text('Add Timer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == null) return;
    if (existing == null) {
      widget.timerStore.addPreset(saved);
    } else {
      widget.timerStore.updatePreset(saved);
      widget.manager.syncPresetUpdate(saved);
    }
  }

  Future<void> _openAddParallelTimerDialog() async {
    final s = widget.settings;
    int hours = 0;
    int minutes = 10;
    int seconds = 0;
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool startImmediately = true;

    const colorChoices = [
      0xFF38BDF8,
      0xFFE5A448,
      0xFFF43F5E,
      0xFF27C96B,
      0xFFA78BFA,
      0xFFFB923C,
    ];
    int selectedColor =
        colorChoices[widget.manager.timers.length % colorChoices.length];

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Widget numberStepper(
              String label,
              int value,
              int max,
              ValueChanged<int> onChanged,
            ) {
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: s.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: s.subtleBorderColor),
                  ),
                  child: Column(
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: s.labelColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.keyboard_arrow_up_rounded,
                            color: s.primaryTextColor),
                        onPressed: () => setModalState(
                          () => onChanged((value + 1) % (max + 1)),
                        ),
                      ),
                      Text(
                        value.toString().padLeft(2, '0'),
                        style: s.buildDigitTextStyle(26).copyWith(
                              color: s.primaryTextColor,
                              letterSpacing: 0,
                            ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: s.primaryTextColor),
                        onPressed: () => setModalState(
                          () => onChanged((value - 1 + (max + 1)) % (max + 1)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: s.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(color: s.subtleBorderColor),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Add Concurrent Timer',
                          style: TextStyle(
                            color: s.primaryTextColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Runs alongside your active timers simultaneously.',
                          style: TextStyle(color: s.labelColor, fontSize: 12),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            numberStepper('HRS', hours, 99, (v) => hours = v),
                            const SizedBox(width: 8),
                            numberStepper('MIN', minutes, 59, (v) => minutes = v),
                            const SizedBox(width: 8),
                            numberStepper('SEC', seconds, 59, (v) => seconds = v),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: titleCtrl,
                          style: TextStyle(color: s.primaryTextColor),
                          decoration: InputDecoration(
                            labelText: 'Label',
                            hintText: 'e.g. Laundry, Pasta, Break',
                            labelStyle: TextStyle(color: s.labelColor),
                            hintStyle: TextStyle(
                              color: s.labelColor.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: s.backgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: noteCtrl,
                          style: TextStyle(color: s.primaryTextColor),
                          decoration: InputDecoration(
                            labelText: 'Note (optional)',
                            hintText: 'Reminder note...',
                            labelStyle: TextStyle(color: s.labelColor),
                            hintStyle: TextStyle(
                              color: s.labelColor.withValues(alpha: 0.6),
                            ),
                            filled: true,
                            fillColor: s.backgroundColor,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: s.subtleBorderColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            for (final c in colorChoices)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () =>
                                      setModalState(() => selectedColor = c),
                                  customBorder: const CircleBorder(),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Color(c),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selectedColor == c
                                            ? Colors.white
                                            : Colors.transparent,
                                        width: 2.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            const Spacer(),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Auto-start',
                                  style: TextStyle(
                                      color: s.labelColor, fontSize: 11.5),
                                ),
                                Switch(
                                  value: startImmediately,
                                  activeThumbColor: s.accentColor,
                                  onChanged: (v) => setModalState(
                                      () => startImmediately = v),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: Text('Cancel',
                                  style: TextStyle(color: s.labelColor)),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Color(selectedColor),
                                foregroundColor:
                                    Color(selectedColor).computeLuminance() >
                                            0.55
                                        ? const Color(0xFF141518)
                                        : Colors.white,
                              ),
                              onPressed: () {
                                final total =
                                    hours * 3600 + minutes * 60 + seconds;
                                if (total > 0) {
                                  Navigator.pop(dialogContext, true);
                                }
                              },
                              child: const Text('Add Timer'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (created == true) {
      final total = hours * 3600 + minutes * 60 + seconds;
      if (total > 0) {
        widget.manager.addCustomTimer(
          durationSeconds: total,
          title: titleCtrl.text.trim(),
          note: noteCtrl.text.trim(),
          color: Color(selectedColor),
          autoStart: startImmediately,
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
        );
      }
    }
  }

  Future<void> _editActiveNoteInline() async {
    final s = widget.settings;
    final active = widget.manager.selected;
    final noteCtrl = TextEditingController(text: active.note);
    final updated = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: s.surfaceColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: s.subtleBorderColor),
          ),
          title: Text(
            'Timer Note',
            style: TextStyle(
                color: s.primaryTextColor, fontWeight: FontWeight.w800),
          ),
          content: TextField(
            controller: noteCtrl,
            maxLines: 3,
            autofocus: true,
            style: TextStyle(color: s.primaryTextColor),
            decoration: InputDecoration(
              hintText: 'Write a note for this timer...',
              hintStyle: TextStyle(color: s.labelColor.withValues(alpha: 0.65)),
              filled: true,
              fillColor: s.backgroundColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: s.subtleBorderColor),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel', style: TextStyle(color: s.labelColor)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: s.accentColor),
              onPressed: () =>
                  Navigator.pop(dialogContext, noteCtrl.text.trim()),
              child: const Text('Save Note'),
            ),
          ],
        );
      },
    );

    if (updated == null) return;
    widget.manager.setNote(active.instanceId, updated);
    final activePresetId = active.presetId;
    if (activePresetId != null) {
      final matches =
          widget.timerStore.presets.where((p) => p.id == activePresetId);
      if (matches.isNotEmpty) {
        widget.timerStore.updatePreset(matches.first.copyWith(note: updated));
      }
    }
  }

  Future<void> _openQuickSetDialog() async {
    final s = widget.settings;
    final active = widget.manager.selected;
    final initSeconds = active.remainingSeconds > 0
        ? active.remainingSeconds
        : active.totalSeconds;
    int hours = initSeconds ~/ 3600;
    int minutes = (initSeconds % 3600) ~/ 60;
    int seconds = initSeconds % 60;

    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Widget col(
                String label, int val, int max, ValueChanged<int> onSet) {
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: s.labelColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.add_rounded, color: s.primaryTextColor),
                      onPressed: () =>
                          setModalState(() => onSet((val + 1) % (max + 1))),
                    ),
                    Text(
                      val.toString().padLeft(2, '0'),
                      style: s.buildDigitTextStyle(34).copyWith(
                            color: s.primaryTextColor,
                            letterSpacing: 0,
                          ),
                    ),
                    IconButton(
                      icon:
                          Icon(Icons.remove_rounded, color: s.primaryTextColor),
                      onPressed: () => setModalState(
                        () => onSet((val - 1 + (max + 1)) % (max + 1)),
                      ),
                    ),
                  ],
                ),
              );
            }

            return AlertDialog(
              backgroundColor: s.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: s.subtleBorderColor),
              ),
              title: Text(
                'Set Duration',
                style: TextStyle(
                    color: s.primaryTextColor, fontWeight: FontWeight.w800),
              ),
              content: SizedBox(
                width: 300,
                child: Row(
                  children: [
                    col('HRS', hours, 99, (v) => hours = v),
                    col('MIN', minutes, 59, (v) => minutes = v),
                    col('SEC', seconds, 59, (v) => seconds = v),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text('Cancel', style: TextStyle(color: s.labelColor)),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: s.accentColor),
                  onPressed: () {
                    final total = hours * 3600 + minutes * 60 + seconds;
                    if (total > 0) Navigator.pop(dialogContext, total);
                  },
                  child: const Text('Apply'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      widget.manager.setCustomDuration(active.instanceId, result);
    }
  }

  void _openExpandedTimer(ActiveTimer timer) {
    final s = widget.settings;
    widget.manager.selectTimer(timer.instanceId, haptic: s.hapticFeedback);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Expanded Timer',
      barrierColor: s.backgroundColor,
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) {
        return _ExpandedTimerScreen(
          settings: s,
          manager: widget.manager,
          instanceId: timer.instanceId,
          pulseAnimation: _pulseController,
          onEditNote: _editActiveNoteInline,
          onClose: () => Navigator.of(dialogContext).pop(),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.manager, widget.timerStore]),
      builder: (context, _) {
        final mgr = widget.manager;
        final active = mgr.selected;
        final hours = active.hours;
        final minutes = active.minutes;
        final seconds = active.seconds;

        final showHours = !s.autoHideZeroHours || hours > 0;
        final showMinutes =
            !s.autoHideZeroMinutes || hours > 0 || minutes > 0;
        final accent = active.color ?? s.accentColor;
        final hasMultiple = mgr.timers.length > 1;

        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final completionGlow = active.isCompleted
                ? (0.14 + 0.14 * _pulseController.value)
                : 0.0;
            return Container(
              decoration: completionGlow > 0
                  ? BoxDecoration(
                      gradient: RadialGradient(
                        radius: 0.9,
                        colors: [
                          accent.withValues(alpha: completionGlow),
                          Colors.transparent,
                        ],
                      ),
                    )
                  : null,
              child: child,
            );
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompactHeight = constraints.maxHeight < 460;

              final timerControlButtons = <Widget>[
                if (active.isCompleted)
                  _TimerMainButton(
                    icon: Icons.alarm_off_rounded,
                    label: 'Dismiss',
                    settings: s,
                    accent: const Color(0xFFF43F5E),
                    isRunning: false,
                    onTap: () => mgr.dismissCompleted(
                      active.instanceId,
                      haptic: s.hapticFeedback,
                    ),
                  ),
                _TimerChipButton(
                  icon: Icons.refresh_rounded,
                  label: 'Reset',
                  settings: s,
                  enabled: active.canReset,
                  onTap: () => mgr.reset(
                    active.instanceId,
                    playSound: s.playSounds,
                    haptic: s.hapticFeedback,
                    systemSoundId: s.selectedSystemSoundId,
                  ),
                ),
                _TimerMainButton(
                  icon: active.isCompleted
                      ? Icons.replay_rounded
                      : (active.isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded),
                  label: active.isCompleted
                      ? 'Restart'
                      : (active.isRunning
                          ? 'Pause'
                          : (active.remainingSeconds < active.totalSeconds
                              ? 'Resume'
                              : 'Start')),
                  settings: s,
                  accent: accent,
                  isRunning: active.isRunning,
                  onTap: () {
                    if (active.isCompleted) {
                      mgr.reset(
                        active.instanceId,
                        playSound: s.playSounds,
                        haptic: s.hapticFeedback,
                        systemSoundId: s.selectedSystemSoundId,
                      );
                      mgr.start(
                        active.instanceId,
                        playSound: s.playSounds,
                        haptic: s.hapticFeedback,
                      );
                    } else {
                      mgr.toggle(
                        active.instanceId,
                        playSound: s.playSounds,
                        haptic: s.hapticFeedback,
                      );
                    }
                  },
                ),
                _TimerChipButton(
                  icon: Icons.tune_rounded,
                  label: 'Set',
                  settings: s,
                  enabled: true,
                  onTap: _openQuickSetDialog,
                ),
                _TimerChipButton(
                  icon: Icons.add_rounded,
                  label: '+1m',
                  settings: s,
                  enabled: true,
                  onTap: () => mgr.addSeconds(active.instanceId, 60),
                ),
                _TimerChipButton(
                  icon: Icons.add_alarm_rounded,
                  label: 'Add Timer',
                  settings: s,
                  enabled: true,
                  onTap: _openAddParallelTimerDialog,
                ),
              ];

              final timerClockStage = Center(
                child: Tooltip(
                  message: 'Tap to set timer duration',
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (s.hapticFeedback) {
                          HapticFeedback.selectionClick();
                        }
                        _openQuickSetDialog();
                      },
                      child: FlipTimeDisplay(
                        hours: hours,
                        minutes: minutes,
                        seconds: seconds,
                        settings: s,
                        showHours: showHours,
                        showMinutes: showMinutes,
                        isBlinking: active.isRunning,
                        accentOverride: accent,
                        maxCardHeight: widget.focusMode
                            ? 380
                            : (isCompactHeight
                                ? (hasMultiple ? 140 : 175)
                                : (hasMultiple ? 225 : 275)),
                      ),
                    ),
                  ),
                ),
              );

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.focusMode ? 24 : 20,
                  vertical: isCompactHeight ? 2 : 8,
                ),
                child: Column(
                  children: [
                    // Active timer header & clickable note pill
                    if ((active.title.isNotEmpty || active.note.isNotEmpty) &&
                        !(isCompactHeight && widget.focusMode))
                      Padding(
                        padding: EdgeInsets.only(
                          top: isCompactHeight ? 0 : 2,
                          bottom: isCompactHeight ? 2 : 4,
                        ),
                        child: InkWell(
                          onTap: _editActiveNoteInline,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 640),
                            padding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: isCompactHeight ? 5 : 8,
                            ),
                            decoration: BoxDecoration(
                              color: s.surfaceColor.withValues(
                                alpha: widget.focusMode ? 0.45 : 0.92,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active.isCompleted
                                    ? accent.withValues(alpha: 0.7)
                                    : s.subtleBorderColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        active.isCompleted
                                            ? '${active.title}  ·  TIME UP'
                                            : active.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: active.isCompleted
                                              ? accent
                                              : s.primaryTextColor,
                                          fontSize:
                                              isCompactHeight ? 11.5 : 12.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                      if (active.note.isNotEmpty)
                                        Text(
                                          active.note,
                                          maxLines: isCompactHeight ? 1 : 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: s.labelColor,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (!widget.focusMode) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.edit_note_rounded,
                                    size: 17,
                                    color: s.labelColor,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Main dynamically resizing Flip Time Display
                    Expanded(
                      flex: widget.focusMode ? 1 : 5,
                      child: timerClockStage,
                    ),

                    // Progress bar for selected timer
                    Container(
                      constraints: const BoxConstraints(maxWidth: 520),
                      height: 3.5,
                      margin: EdgeInsets.only(bottom: isCompactHeight ? 8 : 12),
                      decoration: BoxDecoration(
                        color: s.subtleBorderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: active.progress,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),

                    if (!widget.focusMode) ...[
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: timerControlButtons,
                      ),

                      // Active concurrent timers strip (also shown compactly on landscape!)
                      if (hasMultiple) ...[
                        SizedBox(height: isCompactHeight ? 8 : 14),
                        Container(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!isCompactHeight)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    children: [
                                      Text(
                                        'ACTIVE (${mgr.timers.length})',
                                        style: TextStyle(
                                          color: s.labelColor,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.6,
                                        ),
                                      ),
                                      if (mgr.runningCount > 0) ...[
                                        const SizedBox(width: 8),
                                        Text(
                                          '· ${mgr.runningCount} running',
                                          style: TextStyle(
                                            color: s.accentColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                      const Spacer(),
                                      InkWell(
                                        onTap: () {
                                          if (mgr.anyRunning) {
                                            mgr.pauseAll(
                                              playSound: s.playSounds,
                                              haptic: s.hapticFeedback,
                                            );
                                          } else {
                                            mgr.resumeAll(
                                              playSound: s.playSounds,
                                              haptic: s.hapticFeedback,
                                            );
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          child: Text(
                                            mgr.anyRunning
                                                ? 'Pause all'
                                                : 'Start all',
                                            style: TextStyle(
                                              color: s.accentColor,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              SizedBox(
                                height: isCompactHeight ? 48 : 66,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: mgr.timers.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, index) {
                                    final t = mgr.timers[index];
                                    return _ActiveTimerChip(
                                      timer: t,
                                      settings: s,
                                      selected: t.instanceId == mgr.selectedId,
                                      compact: isCompactHeight,
                                      pulseValue: _pulseController.value,
                                      onSelect: () => mgr.selectTimer(
                                        t.instanceId,
                                        haptic: s.hapticFeedback,
                                      ),
                                      onToggle: () => mgr.toggle(
                                        t.instanceId,
                                        playSound: s.playSounds,
                                        haptic: s.hapticFeedback,
                                      ),
                                      onExpand: () => _openExpandedTimer(t),
                                      onClose: () => mgr.removeTimer(
                                        t.instanceId,
                                        haptic: s.hapticFeedback,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (!isCompactHeight) ...[
                        SizedBox(height: hasMultiple ? 12 : 18),

                        // Pre-saved timers tray
                        Container(
                          constraints: const BoxConstraints(maxWidth: 920),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'SAVED TIMERS',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: s.labelColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.6,
                                            ),
                                          ),
                                        ),
                                        if (constraints.maxWidth >= 430) ...[
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              s.autoStartSavedTimer
                                                  ? '· Tap to run alongside'
                                                  : '· Tap to load onto clock',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: s.labelColor
                                                    .withValues(alpha: 0.7),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 6),
                                    ),
                                    onPressed: () => _openPresetEditor(),
                                    icon: Icon(Icons.add_rounded,
                                        size: 16, color: accent),
                                    label: Text(
                                      constraints.maxWidth >= 380
                                          ? 'Add Timer'
                                          : 'Add',
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: hasMultiple ? 104 : 114,
                                child: widget.timerStore.presets.isEmpty
                                    ? Center(
                                        child: Text(
                                          'No saved timers yet. Tap "Add Timer" to create one with a note.',
                                          style: TextStyle(
                                            color: s.labelColor,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount:
                                            widget.timerStore.presets.length,
                                        separatorBuilder: (_, _) =>
                                            const SizedBox(width: 10),
                                        itemBuilder: (context, index) {
                                          final preset =
                                              widget.timerStore.presets[index];
                                          final isOpen =
                                              mgr.isPresetActive(preset.id);
                                          final isRunning =
                                              mgr.isPresetRunning(preset.id);
                                          final isCompleted =
                                              mgr.isPresetCompleted(preset.id);
                                          final tagColor =
                                              preset.tagColor ?? s.accentColor;

                                          return _PresetCard(
                                            preset: preset,
                                            settings: s,
                                            tagColor: tagColor,
                                            isSelected: isOpen,
                                            isRunning: isRunning,
                                            isCompleted: isCompleted,
                                            onTap: () => mgr.launchPreset(
                                              preset,
                                              autoStart: s.autoStartSavedTimer,
                                              playSound: s.playSounds,
                                              haptic: s.hapticFeedback,
                                            ),
                                            onEdit: () => _openPresetEditor(
                                                existing: preset),
                                            onDelete: () => widget.timerStore
                                                .deletePreset(preset.id),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ActiveTimerChip extends StatelessWidget {
  const _ActiveTimerChip({
    required this.timer,
    required this.settings,
    required this.selected,
    required this.compact,
    required this.pulseValue,
    required this.onSelect,
    required this.onToggle,
    required this.onExpand,
    required this.onClose,
  });

  final ActiveTimer timer;
  final AppSettings settings;
  final bool selected;
  final bool compact;
  final double pulseValue;
  final VoidCallback onSelect;
  final VoidCallback onToggle;
  final VoidCallback onExpand;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final tagColor = timer.color ?? s.accentColor;
    final borderColor = timer.isCompleted
        ? tagColor.withValues(alpha: 0.5 + 0.5 * pulseValue)
        : (selected
            ? tagColor.withValues(alpha: 0.85)
            : s.subtleBorderColor);

    return Material(
      color: selected
          ? Color.lerp(s.surfaceColor, tagColor, 0.16)
          : s.surfaceColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: compact ? 216 : 244,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: selected || timer.isCompleted ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(10, compact ? 4 : 6, 4, 2),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: tagColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              timer.isCompleted
                                  ? '${timer.title} · DONE'
                                  : timer.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: timer.isCompleted
                                    ? tagColor
                                    : s.primaryTextColor,
                                fontSize: compact ? 10.5 : 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              timer.formattedRemaining,
                              style: s.buildDigitTextStyle(compact ? 14 : 17).copyWith(
                                    color: timer.isRunning || timer.isCompleted
                                        ? tagColor
                                        : s.primaryTextColor
                                            .withValues(alpha: 0.85),
                                    letterSpacing: 0.5,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 26, minHeight: 26),
                        tooltip: timer.isRunning ? 'Pause' : 'Start',
                        icon: Icon(
                          timer.isCompleted
                              ? Icons.replay_rounded
                              : (timer.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded),
                          size: 17,
                          color: tagColor,
                        ),
                        onPressed: onToggle,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 26, minHeight: 26),
                        tooltip: 'Expand timer',
                        icon: Icon(
                          Icons.open_in_full_rounded,
                          size: 14.5,
                          color: s.primaryTextColor.withValues(alpha: 0.82),
                        ),
                        onPressed: onExpand,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 24, minHeight: 24),
                        tooltip: 'Dismiss',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 15,
                          color: s.labelColor,
                        ),
                        onPressed: onClose,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 3,
                width: double.infinity,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: timer.progress,
                    child: Container(color: tagColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedTimerScreen extends StatelessWidget {
  const _ExpandedTimerScreen({
    required this.settings,
    required this.manager,
    required this.instanceId,
    required this.pulseAnimation,
    required this.onEditNote,
    required this.onClose,
  });

  final AppSettings settings;
  final MultiTimerManager manager;
  final String instanceId;
  final Animation<double> pulseAnimation;
  final VoidCallback onEditNote;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return ListenableBuilder(
      listenable: Listenable.merge([s, manager]),
      builder: (context, _) {
        final match = manager.timers.where((t) => t.instanceId == instanceId);
        if (match.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          });
          return const SizedBox.shrink();
        }
        final timer = match.first;
        final accent = timer.color ?? s.accentColor;
        final showHours = !s.autoHideZeroHours || timer.hours > 0;
        final showMinutes =
            !s.autoHideZeroMinutes || timer.hours > 0 || timer.minutes > 0;

        return Material(
          color: s.backgroundColor,
          child: AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, child) {
              final completionGlow = timer.isCompleted
                  ? (0.16 + 0.16 * pulseAnimation.value)
                  : 0.0;
              return Container(
                decoration: completionGlow > 0
                    ? BoxDecoration(
                        gradient: RadialGradient(
                          radius: 0.95,
                          colors: [
                            accent.withValues(alpha: completionGlow),
                            Colors.transparent,
                          ],
                        ),
                      )
                    : null,
                child: child,
              );
            },
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: onEditNote,
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    timer.isCompleted
                                        ? '${timer.title}  ·  TIME UP'
                                        : timer.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: timer.isCompleted
                                          ? accent
                                          : s.primaryTextColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (timer.note.isNotEmpty)
                                    Text(
                                      timer.note,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: s.labelColor,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Collapse timer',
                          onPressed: onClose,
                          style: IconButton.styleFrom(
                            backgroundColor: s.surfaceColor,
                            side: BorderSide(color: s.subtleBorderColor),
                          ),
                          icon: Icon(
                            Icons.close_fullscreen_rounded,
                            color: s.primaryTextColor,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Center(
                        child: FlipTimeDisplay(
                          hours: timer.hours,
                          minutes: timer.minutes,
                          seconds: timer.seconds,
                          settings: s,
                          showHours: showHours,
                          showMinutes: showMinutes,
                          isBlinking: timer.isRunning,
                          accentOverride: accent,
                          maxCardHeight: 420,
                        ),
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(maxWidth: 640),
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: s.subtleBorderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: timer.progress,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        if (timer.isCompleted)
                          _TimerMainButton(
                            icon: Icons.alarm_off_rounded,
                            label: 'Dismiss',
                            settings: s,
                            accent: const Color(0xFFF43F5E),
                            isRunning: false,
                            onTap: () => manager.dismissCompleted(
                              timer.instanceId,
                              haptic: s.hapticFeedback,
                            ),
                          ),
                        _TimerChipButton(
                          icon: Icons.refresh_rounded,
                          label: 'Reset',
                          settings: s,
                          enabled: timer.canReset,
                          onTap: () => manager.reset(
                            timer.instanceId,
                            playSound: s.playSounds,
                            haptic: s.hapticFeedback,
                            systemSoundId: s.selectedSystemSoundId,
                          ),
                        ),
                        _TimerMainButton(
                          icon: timer.isCompleted
                              ? Icons.replay_rounded
                              : (timer.isRunning
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded),
                          label: timer.isCompleted
                              ? 'Restart'
                              : (timer.isRunning
                                  ? 'Pause'
                                  : (timer.remainingSeconds < timer.totalSeconds
                                      ? 'Resume'
                                      : 'Start')),
                          settings: s,
                          accent: accent,
                          isRunning: timer.isRunning,
                          onTap: () {
                            if (timer.isCompleted) {
                              manager.reset(
                                timer.instanceId,
                                playSound: s.playSounds,
                                haptic: s.hapticFeedback,
                                systemSoundId: s.selectedSystemSoundId,
                              );
                              manager.start(
                                timer.instanceId,
                                playSound: s.playSounds,
                                haptic: s.hapticFeedback,
                              );
                            } else {
                              manager.toggle(
                                timer.instanceId,
                                playSound: s.playSounds,
                                haptic: s.hapticFeedback,
                              );
                            }
                          },
                        ),
                        _TimerChipButton(
                          icon: Icons.add_rounded,
                          label: '+1m',
                          settings: s,
                          enabled: true,
                          onTap: () => manager.addSeconds(timer.instanceId, 60),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.settings,
    required this.tagColor,
    required this.isSelected,
    required this.isRunning,
    required this.isCompleted,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final TimerPreset preset;
  final AppSettings settings;
  final Color tagColor;
  final bool isSelected;
  final bool isRunning;
  final bool isCompleted;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Material(
      color: isSelected
          ? Color.lerp(s.surfaceColor, tagColor, 0.14)
          : s.surfaceColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 215,
          padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? tagColor.withValues(alpha: 0.72)
                  : s.subtleBorderColor,
              width: isSelected ? 1.4 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: tagColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      preset.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: s.primaryTextColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    iconSize: 17,
                    tooltip: 'Timer options',
                    color: s.surfaceColor,
                    icon: Icon(Icons.more_vert_rounded,
                        size: 16, color: s.labelColor),
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit / Note',
                            style: TextStyle(color: s.primaryTextColor)),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete',
                            style: TextStyle(color: Color(0xFFF87171))),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 1),
              Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        preset.formattedDuration,
                        style: s.buildDigitTextStyle(18).copyWith(
                              color: tagColor,
                              letterSpacing: 0.6,
                            ),
                      ),
                    ),
                  ),
                  if (isRunning || isCompleted) ...[
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: tagColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isCompleted ? 'DONE' : 'LIVE',
                        style: TextStyle(
                          color: tagColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),
              Text(
                preset.note.isEmpty
                    ? 'Tap to add a note via menu'
                    : preset.note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: preset.note.isEmpty
                      ? s.labelColor.withValues(alpha: 0.45)
                      : s.labelColor,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerMainButton extends StatelessWidget {
  const _TimerMainButton({
    required this.icon,
    required this.label,
    required this.settings,
    required this.accent,
    required this.isRunning,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final AppSettings settings;
  final Color accent;
  final bool isRunning;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = accent.computeLuminance() > 0.55
        ? const Color(0xFF141518)
        : Colors.white;
    return Material(
      color: isRunning ? settings.surfaceColor : accent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: isRunning
                ? Border.all(color: accent.withValues(alpha: 0.72), width: 1.4)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: isRunning ? accent : fg),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: isRunning ? accent : fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimerChipButton extends StatelessWidget {
  const _TimerChipButton({
    required this.icon,
    required this.label,
    required this.settings,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final AppSettings settings;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: Material(
        color: s.surfaceColor,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: s.subtleBorderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: s.primaryTextColor),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: s.primaryTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
