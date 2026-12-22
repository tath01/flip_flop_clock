import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'flip_card.dart';

/// Displays HH : MM : SS flip-flop cards with smooth animated collapsing &
/// dynamic resizing when leading zero units (e.g. hours on a timer) disappear
/// into the background so remaining units expand to fill the stage.
class FlipTimeDisplay extends StatefulWidget {
  const FlipTimeDisplay({
    super.key,
    required this.hours,
    required this.minutes,
    required this.seconds,
    required this.settings,
    this.showHours = true,
    this.showMinutes = true,
    this.hourLabel = 'HRS',
    this.minuteLabel = 'MIN',
    this.secondLabel = 'SEC',
    this.amPmBadge,
    this.blinkOn = true,
    this.isBlinking = true,
    this.accentOverride,
    this.centiseconds,
    this.maxCardHeight = 320.0,
  });

  final int hours;
  final int minutes;
  final int seconds;
  final AppSettings settings;
  final bool showHours;
  final bool showMinutes;
  final String hourLabel;
  final String minuteLabel;
  final String secondLabel;
  final String? amPmBadge;
  final bool blinkOn;
  final bool isBlinking;
  final Color? accentOverride;
  final int? centiseconds;
  final double maxCardHeight;

  @override
  State<FlipTimeDisplay> createState() => _FlipTimeDisplayState();
}

class _FlipTimeDisplayState extends State<FlipTimeDisplay>
    with TickerProviderStateMixin {
  late AnimationController _hoursController;
  late AnimationController _minutesController;
  late AnimationController _colonController;
  late Animation<double> _hoursCurve;
  late Animation<double> _minutesCurve;
  late Animation<double> _colonPulse;
  Timer? _colonDelayTimer;

  @override
  void initState() {
    super.initState();
    _hoursController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
      value: widget.showHours ? 1.0 : 0.0,
    );
    _minutesController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
      value: widget.showMinutes ? 1.0 : 0.0,
    );
    // Single atomic pulse: 0.0 -> 0.5 rises 0->1, 0.5 -> 1.0 falls 1->0.
    // Value 0.5 rests steadily at brightest (1.0) when paused/not blinking.
    _colonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 840),
      value: 0.5,
    );
    _hoursCurve = CurvedAnimation(
      parent: _hoursController,
      curve: Curves.easeInOutCubic,
    );
    _minutesCurve = CurvedAnimation(
      parent: _minutesController,
      curve: Curves.easeInOutCubic,
    );
    _colonPulse = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_colonController);
  }

  void _cancelBlinkTimers() {
    _colonDelayTimer?.cancel();
    _colonDelayTimer = null;
  }

  /// Symmetric 1000ms blink pulse phase-locked to each flip:
  /// rises from dim -> brightest (1.0) over `halfMs` so it peaks at the exact
  /// moment the flip completes, then dims from brightest -> dim over the exact
  /// same `halfMs` in one continuous animation with zero lag or jump.
  void _triggerSynchronizedBlink() {
    _cancelBlinkTimers();
    if (!widget.isBlinking ||
        !widget.settings.blinkSeparators ||
        !widget.settings.showSeparators) {
      _colonController.value = 0.5;
      return;
    }

    final flipMs = widget.settings.flipSpeed.duration.inMilliseconds;
    final halfMs = math.min(flipMs, 1000 - flipMs).clamp(180, 480);
    final delayMs = math.max(0, flipMs - halfMs);

    _colonController.duration = Duration(milliseconds: halfMs * 2);
    _colonController.stop();
    _colonController.value = 0.0;

    if (delayMs == 0) {
      _colonController.forward(from: 0.0);
    } else {
      _colonDelayTimer = Timer(Duration(milliseconds: delayMs), () {
        if (!mounted) return;
        _colonController.forward(from: 0.0);
      });
    }
  }

  @override
  void didUpdateWidget(covariant FlipTimeDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showHours != oldWidget.showHours) {
      if (widget.showHours) {
        _hoursController.forward();
      } else {
        _hoursController.reverse();
      }
    }
    if (widget.showMinutes != oldWidget.showMinutes) {
      if (widget.showMinutes) {
        _minutesController.forward();
      } else {
        _minutesController.reverse();
      }
    }

    final blinkEnabled = widget.isBlinking &&
        widget.settings.blinkSeparators &&
        widget.settings.showSeparators;
    if (!blinkEnabled) {
      _cancelBlinkTimers();
      _colonController.stop();
      _colonController.value = 0.5;
    } else if (widget.seconds != oldWidget.seconds ||
        widget.minutes != oldWidget.minutes ||
        widget.hours != oldWidget.hours) {
      _triggerSynchronizedBlink();
    }
  }

  @override
  void dispose() {
    _cancelBlinkTimers();
    _hoursController.dispose();
    _minutesController.dispose();
    _colonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final accent = widget.accentOverride ?? s.accentColor;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite ? constraints.maxWidth : 720.0;
        final labelSpace = (s.showLabels && widget.maxCardHeight >= 72) ? 34.0 : 4.0;
        final backingSpace = (s.showCardBacking && widget.maxCardHeight >= 72) ? 10.0 : 0.0;
        final minClamp = math.min(60.0, widget.maxCardHeight);
        final maxH = (constraints.maxHeight.isFinite
                ? constraints.maxHeight - labelSpace - backingSpace
                : widget.maxCardHeight)
            .clamp(minClamp, widget.maxCardHeight);

        return AnimatedBuilder(
          animation: Listenable.merge([_hoursCurve, _minutesCurve]),
          builder: (context, _) {
            final hF = _hoursCurve.value;
            final mF = _minutesCurve.value;
            final visibleCards = hF + mF + 1.0; // smoothly 3 -> 2 -> 1
            final visibleSeps = s.showSeparators ? (hF + mF) : 0.0;
            final sepGapFactor = s.showSeparators ? 0.24 : 0.09;

            final effectiveUnits = visibleCards + visibleSeps * sepGapFactor;
            // Aspect ratio widens slightly when only 1 card is shown so single seconds card feels monumental
            final cardAspect = 0.88 + (3.0 - visibleCards).clamp(0.0, 2.0) * 0.14;

            final rawWidthBySpace = (maxW * 0.94) / math.max(1.0, effectiveUnits);
            final rawWidthByHeight = maxH * cardAspect;
            final cardW = math.min(rawWidthBySpace, rawWidthByHeight).clamp(24.0, 440.0);
            final cardH = (cardW / cardAspect).clamp(28.0, maxH);
            final sepW = s.showSeparators ? cardW * 0.24 : cardW * 0.09;

            final hText = widget.hours.toString().padLeft(2, '0');
            final mText = widget.minutes.toString().padLeft(2, '0');
            final sText = widget.seconds.toString().padLeft(2, '0');

            Widget buildCollapsibleUnit({
              required double factor,
              required Widget card,
              required bool includeSeparator,
            }) {
              if (factor <= 0.002) {
                return const SizedBox.shrink();
              }
              final slotW = cardW * factor + (includeSeparator ? sepW * factor : 0.0);
              final opacity = Curves.easeOut.transform(factor.clamp(0.0, 1.0));
              final scale = 0.64 + 0.36 * factor;
              final recedeY = -22.0 * (1.0 - factor);

              return SizedBox(
                width: slotW,
                height: cardH + labelSpace,
                child: ClipRect(
                  clipBehavior: Clip.none,
                  child: OverflowBox(
                    maxWidth: cardW + (includeSeparator ? sepW : 0.0),
                    minWidth: 0,
                    maxHeight: cardH + labelSpace,
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: opacity,
                      child: Transform.translate(
                        offset: Offset(0, recedeY),
                        child: Transform.scale(
                          scale: scale,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.only(bottom: labelSpace * 0.72),
                                child: card,
                              ),
                              if (includeSeparator)
                                Padding(
                                  padding:
                                      EdgeInsets.only(bottom: labelSpace * 0.72),
                                  child: _FlipSeparator(
                                    width: sepW,
                                    height: cardH,
                                    visible: s.showSeparators,
                                    brightness: _colonPulse,
                                    color: s.hasCustomDelimiterColor
                                        ? s.delimiterColor
                                        : accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            final mainRow = Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                buildCollapsibleUnit(
                  factor: hF,
                  includeSeparator: true,
                  card: FlipCard(
                    value: hText,
                    width: cardW,
                    height: cardH,
                    settings: s,
                    label: widget.hourLabel,
                    badge: widget.amPmBadge,
                    accentOverride: accent,
                  ),
                ),
                buildCollapsibleUnit(
                  factor: mF,
                  includeSeparator: true,
                  card: FlipCard(
                    value: mText,
                    width: cardW,
                    height: cardH,
                    settings: s,
                    label: widget.minuteLabel,
                    badge: hF <= 0.05 ? widget.amPmBadge : null,
                    accentOverride: accent,
                  ),
                ),
                SizedBox(
                  height: cardH + labelSpace,
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: labelSpace * 0.72),
                      child: FlipCard(
                        value: sText,
                        width: cardW,
                        height: cardH,
                        settings: s,
                        label: widget.secondLabel,
                        accentOverride: accent,
                      ),
                    ),
                  ),
                ),
                if (widget.centiseconds != null)
                  Padding(
                    padding: EdgeInsets.only(
                      left: math.max(8.0, cardW * 0.07),
                      top: cardH * 0.28,
                      bottom: labelSpace * 0.72,
                    ),
                    child: _CentisecondsChip(
                      value: widget.centiseconds!,
                      height: (cardH * 0.36).clamp(32.0, 92.0),
                      settings: s,
                      accent: accent,
                    ),
                  ),
              ],
            );

            return Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: mainRow,
              ),
            );
          },
        );
      },
    );
  }
}

class _FlipSeparator extends StatelessWidget {
  const _FlipSeparator({
    required this.width,
    required this.height,
    required this.visible,
    required this.brightness,
    required this.color,
  });

  final double width;
  final double height;
  final bool visible;
  final Animation<double> brightness;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (!visible) return SizedBox(width: width);
    final dotSize = (height * 0.09).clamp(5.0, 18.0);
    return SizedBox(
      width: width,
      height: height,
      child: AnimatedBuilder(
        animation: brightness,
        builder: (context, _) {
          final t = brightness.value.clamp(0.0, 1.0);
          final opacity = lerpDouble(0.20, 1.0, t)!;
          final glowAlpha = lerpDouble(0.15, 0.72, t)!;
          final glowBlur = dotSize * lerpDouble(0.6, 1.55, t)!;

          final dot = Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: color.withValues(alpha: opacity),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: glowAlpha),
                  blurRadius: glowBlur,
                ),
              ],
            ),
          );

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              dot,
              SizedBox(height: height * 0.16),
              dot,
            ],
          );
        },
      ),
    );
  }
}

class _CentisecondsChip extends StatelessWidget {
  const _CentisecondsChip({
    required this.value,
    required this.height,
    required this.settings,
    required this.accent,
  });

  final int value;
  final double height;
  final AppSettings settings;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    final text = value.toString().padLeft(2, '0');
    final width = height * 1.12;
    final radius = math.min(s.borderRadius * 0.55, 12.0);
    final isLightCard = s.cardColor.computeLuminance() > 0.55;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: s.cardColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: s.borderWidth > 0 ? s.borderColor : Colors.transparent,
          width: math.max(0.8, s.borderWidth * 0.8),
        ),
        boxShadow: s.elevation > 0.05
            ? [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: (isLightCard ? 0.14 : 0.4) * s.elevation),
                  blurRadius: 10 * s.elevation,
                  offset: Offset(0, 4 * s.elevation),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Container(
                height: 1.2,
                color: Colors.black.withValues(alpha: isLightCard ? 0.16 : 0.65),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                text,
                style: s.buildDigitTextStyle(height * 0.56).copyWith(
                      color: accent,
                      letterSpacing: 0,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
