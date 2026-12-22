import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../models/app_settings.dart';
import '../services/system_feedback.dart';
import 'flip_time_display.dart';

class StopwatchLap {
  const StopwatchLap({
    required this.index,
    required this.split,
    required this.total,
  });

  final int index;
  final Duration split;
  final Duration total;
}

class StopwatchController extends ChangeNotifier {
  final Stopwatch _stopwatch = Stopwatch();
  final List<StopwatchLap> _laps = [];
  Duration _lastLapTotal = Duration.zero;
  Duration _elapsed = Duration.zero;

  bool get isRunning => _stopwatch.isRunning;
  Duration get elapsed => _elapsed;
  bool get hasStarted => _elapsed > Duration.zero || _stopwatch.isRunning;
  List<StopwatchLap> get laps => List.unmodifiable(_laps);

  void tick() {
    if (_stopwatch.isRunning) {
      final next = _stopwatch.elapsed;
      if (next != _elapsed) {
        _elapsed = next;
        notifyListeners();
      }
    }
  }

  void toggle({bool playSound = false, bool haptic = false}) {
    if (_stopwatch.isRunning) {
      _stopwatch.stop();
      _elapsed = _stopwatch.elapsed;
    } else {
      _stopwatch.start();
    }
    if (playSound) {
      SystemSound.play(SystemSoundType.click);
    }
    if (haptic) {
      HapticFeedback.lightImpact();
    }
    notifyListeners();
  }

  void lap({bool playSound = false, bool haptic = false}) {
    if (!hasStarted) return;
    final total = _stopwatch.elapsed;
    final split = total - _lastLapTotal;
    _lastLapTotal = total;
    _laps.insert(
      0,
      StopwatchLap(
        index: _laps.length + 1,
        split: split,
        total: total,
      ),
    );
    if (playSound) {
      SystemSound.play(SystemSoundType.click);
    }
    if (haptic) {
      SystemFeedback.vibrate(durationMs: 75);
    }
    notifyListeners();
  }

  void reset({bool playSound = false, bool haptic = false}) {
    _stopwatch.stop();
    _stopwatch.reset();
    _elapsed = Duration.zero;
    _lastLapTotal = Duration.zero;
    _laps.clear();
    if (playSound) {
      SystemSound.play(SystemSoundType.click);
    }
    if (haptic) {
      HapticFeedback.mediumImpact();
    }
    notifyListeners();
  }
}

class StopwatchView extends StatefulWidget {
  const StopwatchView({
    super.key,
    required this.settings,
    required this.controller,
    required this.focusMode,
  });

  final AppSettings settings;
  final StopwatchController controller;
  final bool focusMode;

  @override
  State<StopwatchView> createState() => _StopwatchViewState();
}

class _StopwatchViewState extends State<StopwatchView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Ticker _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker((_) {
      widget.controller.tick();
    });
    _ticker.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.tick();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  static String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    final centis = (d.inMilliseconds.remainder(1000)) ~/ 10;
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:'
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}.${centis.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}.${centis.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final elapsed = ctrl.elapsed;
        final hours = elapsed.inHours;
        final minutes = elapsed.inMinutes.remainder(60);
        final seconds = elapsed.inSeconds.remainder(60);
        final centis = (elapsed.inMilliseconds.remainder(1000)) ~/ 10;

        final showHours = !s.autoHideZeroHours || hours > 0;
        final laps = ctrl.laps;

        Duration? fastestSplit;
        Duration? slowestSplit;
        if (laps.length >= 2) {
          fastestSplit = laps.map((l) => l.split).reduce(
                (a, b) => a < b ? a : b,
              );
          slowestSplit = laps.map((l) => l.split).reduce(
                (a, b) => a > b ? a : b,
              );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isCompactHeight = constraints.maxHeight < 460;

            final controlButtons = <Widget>[
              _ActionCircleButton(
                icon: Icons.flag_rounded,
                label: 'Lap',
                settings: s,
                enabled: ctrl.isRunning || ctrl.hasStarted,
                onTap: () => ctrl.lap(
                  playSound: s.playSounds,
                  haptic: s.hapticFeedback,
                ),
              ),
              _PrimaryActionPill(
                icon: ctrl.isRunning
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                label: ctrl.isRunning
                    ? 'Pause'
                    : (ctrl.hasStarted ? 'Resume' : 'Start'),
                settings: s,
                isActive: ctrl.isRunning,
                onTap: () => ctrl.toggle(
                  playSound: s.playSounds,
                  haptic: s.hapticFeedback,
                ),
              ),
              _ActionCircleButton(
                icon: Icons.refresh_rounded,
                label: 'Reset',
                settings: s,
                enabled: ctrl.hasStarted,
                onTap: () => ctrl.reset(
                  playSound: s.playSounds,
                  haptic: s.hapticFeedback,
                ),
              ),
            ];

            final clockDisplay = Center(
              child: FlipTimeDisplay(
                hours: hours,
                minutes: minutes,
                seconds: seconds,
                settings: s,
                showHours: showHours,
                showMinutes: true,
                isBlinking: ctrl.isRunning,
                centiseconds: s.showStopwatchCentiseconds ? centis : null,
                maxCardHeight: widget.focusMode
                    ? 340
                    : (isCompactHeight
                        ? 185
                        : (laps.isEmpty ? 280 : 220)),
              ),
            );

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.focusMode ? 24 : 20,
                vertical: isCompactHeight ? 2 : 8,
              ),
              child: Column(
                children: [
                  Expanded(
                    flex: laps.isEmpty || widget.focusMode ? 5 : 4,
                    child: clockDisplay,
                  ),
                  if (!widget.focusMode) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: controlButtons,
                    ),
                    SizedBox(height: isCompactHeight ? 8 : 16),
                    // Laps panel
                    if (laps.isNotEmpty)
                      Expanded(
                        flex: isCompactHeight ? 2 : 3,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 620),
                      decoration: BoxDecoration(
                        color: s.surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: s.subtleBorderColor),
                      ),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 64,
                                  child: Text(
                                    'LAP',
                                    style: TextStyle(
                                      color: s.labelColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'SPLIT',
                                    style: TextStyle(
                                      color: s.labelColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ),
                                Text(
                                  'TOTAL',
                                  style: TextStyle(
                                    color: s.labelColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Divider(height: 1, color: s.subtleBorderColor),
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              itemCount: laps.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                indent: 18,
                                endIndent: 18,
                                color: s.subtleBorderColor.withValues(alpha: 0.5),
                              ),
                              itemBuilder: (context, index) {
                                final lap = laps[index];
                                final isFastest = fastestSplit != null &&
                                    lap.split == fastestSplit &&
                                    fastestSplit != slowestSplit;
                                final isSlowest = slowestSplit != null &&
                                    lap.split == slowestSplit &&
                                    fastestSplit != slowestSplit;
                                final splitColor = isFastest
                                    ? const Color(0xFF34D399)
                                    : (isSlowest
                                        ? const Color(0xFFF87171)
                                        : s.primaryTextColor);

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 64,
                                        child: Text(
                                          '#${lap.index.toString().padLeft(2, '0')}',
                                          style: TextStyle(
                                            color: s.labelColor,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Text(
                                              '+${_formatDuration(lap.split)}',
                                              style: TextStyle(
                                                color: splitColor,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                            if (isFastest || isSlowest) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: splitColor
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(999),
                                                ),
                                                child: Text(
                                                  isFastest ? 'BEST' : 'SLOW',
                                                  style: TextStyle(
                                                    color: splitColor,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 0.8,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Text(
                                        _formatDuration(lap.total),
                                        style: TextStyle(
                                          color: s.primaryTextColor
                                              .withValues(alpha: 0.82),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (!isCompactHeight)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      'Press Lap while running to record split times',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: s.labelColor.withValues(alpha: 0.72),
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
          },
        );
      },
    );
  }
}

class _PrimaryActionPill extends StatelessWidget {
  const _PrimaryActionPill({
    required this.icon,
    required this.label,
    required this.settings,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final AppSettings settings;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final fg = s.accentColor.computeLuminance() > 0.55
        ? const Color(0xFF141518)
        : Colors.white;
    return Material(
      color: isActive ? s.surfaceColor : s.accentColor,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: isActive
                ? Border.all(color: s.accentColor.withValues(alpha: 0.65), width: 1.4)
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: isActive ? s.accentColor : fg),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? s.accentColor : fg,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionCircleButton extends StatelessWidget {
  const _ActionCircleButton({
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
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: s.subtleBorderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: s.primaryTextColor),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: s.primaryTextColor,
                    fontSize: 13,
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
