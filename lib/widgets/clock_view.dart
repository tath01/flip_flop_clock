import 'dart:async';
import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import 'flip_time_display.dart';

class ClockView extends StatefulWidget {
  const ClockView({
    super.key,
    required this.settings,
    required this.focusMode,
  });

  final AppSettings settings;
  final bool focusMode;

  @override
  State<ClockView> createState() => _ClockViewState();
}

class _ClockViewState extends State<ClockView> {
  late DateTime _now;
  Timer? _timer;

  static const _weekdays = [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ];

  static const _months = [
    'JANUARY',
    'FEBRUARY',
    'MARCH',
    'APRIL',
    'MAY',
    'JUNE',
    'JULY',
    'AUGUST',
    'SEPTEMBER',
    'OCTOBER',
    'NOVEMBER',
    'DECEMBER',
  ];

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _scheduleTick();
  }

  void _scheduleTick() {
    _timer?.cancel();
    final msUntilNextSecond = 1000 - DateTime.now().millisecond;
    _timer = Timer(Duration(milliseconds: msUntilNextSecond), () {
      if (!mounted) return;
      setState(() {
        _now = DateTime.now();
      });
      _scheduleTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    final wd = _weekdays[dt.weekday - 1];
    final mo = _months[dt.month - 1];
    return '$wd  ·  $mo ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final rawHour = _now.hour;
    final displayHour = s.use24Hour
        ? rawHour
        : (rawHour % 12 == 0 ? 12 : rawHour % 12);
    final amPm = s.use24Hour ? null : (rawHour >= 12 ? 'PM' : 'AM');

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: widget.focusMode ? 24 : 20,
        vertical: widget.focusMode ? 12 : 8,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (s.showDateInClock) ...[
            AnimatedOpacity(
              duration: const Duration(milliseconds: 260),
              opacity: widget.focusMode ? 0.55 : 0.9,
              child: Text(
                _formatDate(_now),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.labelColor,
                  fontSize: widget.focusMode ? 13 : 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.4,
                ),
              ),
            ),
            SizedBox(height: widget.focusMode ? 24 : 20),
          ],
          Expanded(
            child: Center(
              child: FlipTimeDisplay(
                hours: displayHour,
                minutes: _now.minute,
                seconds: _now.second,
                settings: s,
                showHours: true,
                showMinutes: true,
                amPmBadge: amPm,
                isBlinking: true,
                maxCardHeight: widget.focusMode ? 380 : 300,
              ),
            ),
          ),
          if (!widget.focusMode) ...[
            const SizedBox(height: 16),
            _ClockQuickBar(settings: s),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _ClockQuickBar extends StatelessWidget {
  const _ClockQuickBar({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: s.surfaceColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: s.subtleBorderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FormatPill(
            label: '24H',
            selected: s.use24Hour,
            settings: s,
            onTap: () => s.setUse24Hour(true),
          ),
          _FormatPill(
            label: '12H',
            selected: !s.use24Hour,
            settings: s,
            onTap: () => s.setUse24Hour(false),
          ),
        ],
      ),
    );
  }
}

class _FormatPill extends StatelessWidget {
  const _FormatPill({
    required this.label,
    required this.selected,
    required this.settings,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? s.accentColor.withValues(alpha: s.isLightBackground ? 0.22 : 0.20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? s.accentColor : s.labelColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }
}
