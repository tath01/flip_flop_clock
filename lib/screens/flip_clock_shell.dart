import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/app_settings.dart';
import '../models/multi_timer_manager.dart';
import '../models/timer_preset.dart';
import '../services/system_feedback.dart';
import '../widgets/clock_view.dart';
import '../widgets/customize_panel.dart';
import '../widgets/stopwatch_view.dart';
import '../widgets/timer_view.dart';

enum AppMode { clock, stopwatch, timer }

class FlipClockShell extends StatefulWidget {
  const FlipClockShell({
    super.key,
    required this.settings,
    required this.timerStore,
  });

  final AppSettings settings;
  final TimerStore timerStore;

  @override
  State<FlipClockShell> createState() => _FlipClockShellState();
}

class _FlipClockShellState extends State<FlipClockShell>
    with WidgetsBindingObserver {
  AppMode _mode = AppMode.clock;
  bool _focusMode = false;
  bool _desktopDrawerOpen = false;

  late final StopwatchController _stopwatchController;
  late final MultiTimerManager _timerManager;
  final FocusNode _focusNode = FocusNode();
  bool? _lastWakelock;

  // Track last pushed live-notification signature so Android's native
  // chronometer ticks smoothly without spamming IPC every frame.
  String _lastSwNotifSig = '';
  String _lastTimerNotifSig = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _stopwatchController = StopwatchController();
    final initialPreset = widget.timerStore.presets.isNotEmpty
        ? widget.timerStore.presets.firstWhere(
            (p) => p.id == 'preset_hour_handoff',
            orElse: () => widget.timerStore.presets.first,
          )
        : null;
    _timerManager = MultiTimerManager(
      initialSeconds: initialPreset?.durationSeconds ?? 3605,
      initialTitle: initialPreset?.title ?? 'Hour Sprint',
      initialNote: initialPreset?.note ?? '',
      initialPresetId: initialPreset?.id,
      initialColor: initialPreset?.tagColor,
    );
    _syncPlatformPreferences();
    widget.settings.addListener(_syncPlatformPreferences);
    _stopwatchController.addListener(_syncLiveNotifications);
    _timerManager.addListener(_syncLiveNotifications);
    SystemFeedback.attachAlarmListener(
      onAlarmDismissed: _timerManager.dismissAllCompleted,
      onLiveAction: _handleLiveAction,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _syncLiveNotifications(force: true);
    }
  }

  void _handleLiveAction(String kind, String action, String? timerId) {
    final s = widget.settings;
    if (kind == 'stopwatch') {
      if (action == 'lap') {
        _stopwatchController.lap(
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
        );
      } else if (action == 'toggle') {
        _stopwatchController.toggle(
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
        );
      } else if (action == 'reset') {
        _stopwatchController.reset(
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
        );
      }
    } else if (kind == 'timer') {
      final targetId = (timerId != null &&
              _timerManager.timers.any((t) => t.instanceId == timerId))
          ? timerId
          : _timerManager.selectedId;
      if (action == 'toggle') {
        _timerManager.toggle(
          targetId,
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
        );
      } else if (action == 'reset') {
        _timerManager.reset(
          targetId,
          playSound: s.playSounds,
          haptic: s.hapticFeedback,
          systemSoundId: s.selectedSystemSoundId,
        );
      }
    }
    _syncLiveNotifications(force: true);
  }

  void _syncLiveNotifications({bool force = false}) {
    // 1) Live Stopwatch notification
    final sw = _stopwatchController;
    final swShow = sw.hasStarted;
    final swSig = '$swShow|${sw.isRunning}|${sw.laps.length}';
    if (force || swSig != _lastSwNotifSig) {
      _lastSwNotifSig = swSig;
      SystemFeedback.updateStopwatchNotification(
        show: swShow,
        isRunning: sw.isRunning,
        elapsedMs: sw.elapsed.inMilliseconds,
        lapCount: sw.laps.length,
      );
    }

    // 2) Live Timer notification (picks selected running timer, else first running,
    // else selected paused-midway timer)
    final mgr = _timerManager;
    final runningTimers = mgr.timers.where((t) => t.isRunning).toList();
    ActiveTimer? displayTimer;
    if (runningTimers.isNotEmpty) {
      displayTimer = mgr.selected.isRunning ? mgr.selected : runningTimers.first;
    } else if (!mgr.selected.isCompleted &&
        mgr.selected.remainingSeconds < mgr.selected.totalSeconds &&
        mgr.selected.remainingSeconds > 0) {
      displayTimer = mgr.selected;
    } else {
      for (final t in mgr.timers) {
        if (!t.isCompleted &&
            t.remainingSeconds < t.totalSeconds &&
            t.remainingSeconds > 0) {
          displayTimer = t;
          break;
        }
      }
    }

    final timerShow = displayTimer != null;
    final extraRunning = runningTimers.length > 1 ? runningTimers.length - 1 : 0;
    final timerSig = timerShow
        ? 'true|${displayTimer.instanceId}|${displayTimer.isRunning}|${displayTimer.title}|${displayTimer.note}|$extraRunning'
        : 'false';
    if (force || timerSig != _lastTimerNotifSig) {
      _lastTimerNotifSig = timerSig;
      SystemFeedback.updateTimerNotification(
        show: timerShow,
        timerId: displayTimer?.instanceId,
        title: displayTimer?.title ?? 'Timer',
        note: displayTimer?.note ?? '',
        isRunning: displayTimer?.isRunning ?? false,
        remainingMs: (displayTimer?.remainingSeconds ?? 0) * 1000,
        extraRunningCount: extraRunning,
      );
    }
  }

  void _syncPlatformPreferences() {
    _syncWakelock();
    _timerManager.updateFeedbackPrefs(
      playSound: widget.settings.playSounds,
      haptic: widget.settings.hapticFeedback,
      systemSoundId: widget.settings.selectedSystemSoundId,
    );
  }

  void _syncWakelock() {
    final desired = widget.settings.keepScreenAwake || _focusMode;
    if (_lastWakelock == desired) return;
    _lastWakelock = desired;
    try {
      WakelockPlus.toggle(enable: desired).catchError((_) {});
    } catch (_) {
      // Safe no-op on platforms/tests without wakelock channel.
    }
  }

  void _toggleFocusMode() {
    setState(() => _focusMode = !_focusMode);
    _syncWakelock();
    try {
      SystemChrome.setEnabledSystemUIMode(
        _focusMode ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    } catch (_) {
      // Safe no-op outside mobile/supported platforms.
    }
    if (widget.settings.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
  }

  void _setMode(AppMode mode) {
    if (_mode == mode) return;
    setState(() => _mode = mode);
    if (widget.settings.hapticFeedback) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopwatchController.removeListener(_syncLiveNotifications);
    _timerManager.removeListener(_syncLiveNotifications);
    SystemFeedback.detachAlarmListener();
    widget.settings.removeListener(_syncPlatformPreferences);
    try {
      WakelockPlus.disable().catchError((_) {});
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {}
    _stopwatchController.dispose();
    _timerManager.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _openCustomize(bool isWide) {
    if (isWide) {
      setState(() => _desktopDrawerOpen = !_desktopDrawerOpen);
    } else {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) {
          final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
          return Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: FractionallySizedBox(
              heightFactor: 0.80,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                child: CustomizePanel(
                  settings: widget.settings,
                  showPreview: true,
                  onClose: () => Navigator.pop(sheetContext),
                ),
              ),
            ),
          );
        },
      );
    }
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null && primaryFocus != _focusNode) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.digit1) {
      setState(() => _mode = AppMode.clock);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit2) {
      setState(() => _mode = AppMode.stopwatch);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit3) {
      setState(() => _mode = AppMode.timer);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF) {
      _toggleFocusMode();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      if (_mode == AppMode.stopwatch) {
        _stopwatchController.toggle(
          playSound: widget.settings.playSounds,
          haptic: widget.settings.hapticFeedback,
        );
        return KeyEventResult.handled;
      }
      if (_mode == AppMode.timer) {
        _timerManager.toggle(
          _timerManager.selectedId,
          playSound: widget.settings.playSounds,
          haptic: widget.settings.hapticFeedback,
        );
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.keyR) {
      if (_mode == AppMode.stopwatch) {
        _stopwatchController.reset(
          playSound: widget.settings.playSounds,
          haptic: widget.settings.hapticFeedback,
        );
        return KeyEventResult.handled;
      }
      if (_mode == AppMode.timer) {
        _timerManager.reset(
          _timerManager.selectedId,
          playSound: widget.settings.playSounds,
          haptic: widget.settings.hapticFeedback,
          systemSoundId: widget.settings.selectedSystemSoundId,
        );
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.keyL && _mode == AppMode.stopwatch) {
      _stopwatchController.lap(
        playSound: widget.settings.playSounds,
        haptic: widget.settings.hapticFeedback,
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([s, _timerManager]),
      builder: (context, _) {
        final isLight = s.isLightBackground;
        final overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
          statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: s.backgroundColor,
          systemNavigationBarIconBrightness:
              isLight ? Brightness.dark : Brightness.light,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Focus(
            focusNode: _focusNode,
            autofocus: true,
            onKeyEvent: _handleKey,
            child: Scaffold(
              backgroundColor: s.backgroundColor,
              body: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;
                  final showSidePanel =
                      isWide && _desktopDrawerOpen && !_focusMode;

                  return SafeArea(
                    child: Row(
                      children: [
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            color: s.backgroundColor,
                            child: Column(
                              children: [
                                _TopBar(
                                  mode: _mode,
                                  settings: s,
                                  focusMode: _focusMode,
                                  customizeOpen: showSidePanel,
                                  activeRunningTimers:
                                      _timerManager.runningCount,
                                  completedTimers:
                                      _timerManager.completedCount,
                                  onModeChanged: _setMode,
                                  onToggleFocus: _toggleFocusMode,
                                  onToggleCustomize: () =>
                                      _openCustomize(isWide),
                                ),
                                Expanded(
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 260),
                                    child: switch (_mode) {
                                      AppMode.clock => ClockView(
                                          key: const ValueKey('mode_clock'),
                                          settings: s,
                                          focusMode: _focusMode,
                                        ),
                                      AppMode.stopwatch => StopwatchView(
                                          key:
                                              const ValueKey('mode_stopwatch'),
                                          settings: s,
                                          controller: _stopwatchController,
                                          focusMode: _focusMode,
                                        ),
                                      AppMode.timer => TimerView(
                                          key: const ValueKey('mode_timer'),
                                          settings: s,
                                          timerStore: widget.timerStore,
                                          manager: _timerManager,
                                          focusMode: _focusMode,
                                        ),
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          width: showSidePanel ? 330 : 0,
                          child: showSidePanel
                              ? ClipRect(
                                  child: OverflowBox(
                                    minWidth: 330,
                                    maxWidth: 330,
                                    alignment: Alignment.centerLeft,
                                    child: CustomizePanel(
                                      settings: s,
                                      onClose: () => setState(
                                          () => _desktopDrawerOpen = false),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.mode,
    required this.settings,
    required this.focusMode,
    required this.customizeOpen,
    required this.activeRunningTimers,
    required this.completedTimers,
    required this.onModeChanged,
    required this.onToggleFocus,
    required this.onToggleCustomize,
  });

  final AppMode mode;
  final AppSettings settings;
  final bool focusMode;
  final bool customizeOpen;
  final int activeRunningTimers;
  final int completedTimers;
  final ValueChanged<AppMode> onModeChanged;
  final VoidCallback onToggleFocus;
  final VoidCallback onToggleCustomize;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    if (focusMode) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Exit Focus Mode (F)',
              onPressed: onToggleFocus,
              icon: Icon(
                Icons.fullscreen_exit_rounded,
                color: s.labelColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          final compact = maxW < 640;
          final iconsOnlyNav = maxW < 420;
          final showBrandIcon = maxW >= 320;
          final showBrandTitle = maxW >= 820;

          final navPill = Container(
            key: const ValueKey('mode_switcher_pill'),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: s.surfaceColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: s.subtleBorderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _NavTab(
                  icon: Icons.schedule_rounded,
                  label: 'Clock',
                  compact: compact,
                  iconOnly: iconsOnlyNav,
                  selected: mode == AppMode.clock,
                  settings: s,
                  onTap: () => onModeChanged(AppMode.clock),
                ),
                _NavTab(
                  icon: Icons.timer_outlined,
                  label: 'Stopwatch',
                  compact: compact,
                  iconOnly: iconsOnlyNav,
                  selected: mode == AppMode.stopwatch,
                  settings: s,
                  onTap: () => onModeChanged(AppMode.stopwatch),
                ),
                _NavTab(
                  icon: Icons.hourglass_bottom_rounded,
                  label: 'Timer',
                  compact: compact,
                  iconOnly: iconsOnlyNav,
                  selected: mode == AppMode.timer,
                  badgeCount: activeRunningTimers,
                  hasAlert: completedTimers > 0,
                  settings: s,
                  onTap: () => onModeChanged(AppMode.timer),
                ),
              ],
            ),
          );

          final customizeButton = InkWell(
            key: const ValueKey('customize_button'),
            onTap: onToggleCustomize,
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: customizeOpen
                    ? s.accentColor.withValues(alpha: 0.20)
                    : s.surfaceColor,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: customizeOpen
                      ? s.accentColor.withValues(alpha: 0.65)
                      : s.subtleBorderColor,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.palette_outlined,
                    size: 17,
                    color: customizeOpen ? s.accentColor : s.primaryTextColor,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 6),
                    Text(
                      'Customize',
                      style: TextStyle(
                        color: customizeOpen
                            ? s.accentColor
                            : s.primaryTextColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );

          return SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (showBrandIcon)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.flip_rounded,
                            size: 20, color: s.accentColor),
                        if (showBrandTitle) ...[
                          const SizedBox(width: 8),
                          Text(
                            'Flip Flop Clock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: s.primaryTextColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Align(
                  alignment: Alignment.center,
                  child: navPill,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Focus Mode (F)',
                        visualDensity: compact
                            ? VisualDensity.compact
                            : VisualDensity.standard,
                        onPressed: onToggleFocus,
                        icon: Icon(
                          Icons.fullscreen_rounded,
                          color: s.labelColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      customizeButton,
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.label,
    required this.compact,
    required this.iconOnly,
    required this.selected,
    required this.settings,
    required this.onTap,
    this.badgeCount = 0,
    this.hasAlert = false,
  });

  final IconData icon;
  final String label;
  final bool compact;
  final bool iconOnly;
  final bool selected;
  final AppSettings settings;
  final VoidCallback onTap;
  final int badgeCount;
  final bool hasAlert;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final showText = !iconOnly && (!compact || selected);
    final showDot = hasAlert || badgeCount > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: iconOnly ? 10 : (compact ? 12 : 16),
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? s.accentColor.withValues(alpha: s.isLightBackground ? 0.22 : 0.20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? s.accentColor : s.labelColor,
                ),
                if (showDot && !selected)
                  Positioned(
                    right: -3,
                    top: -3,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: hasAlert
                            ? const Color(0xFFF43F5E)
                            : s.accentColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            if (showText) ...[
              const SizedBox(width: 6),
              Text(
                badgeCount > 1 ? '$label ($badgeCount)' : label,
                style: TextStyle(
                  color: selected ? s.accentColor : s.labelColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
