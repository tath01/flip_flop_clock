import 'package:flutter/material.dart';
import '../models/app_settings.dart';

class ColorPickerDialog extends StatefulWidget {
  const ColorPickerDialog({
    super.key,
    required this.title,
    required this.initialColor,
    required this.settings,
  });

  final String title;
  final Color initialColor;
  final AppSettings settings;

  static Future<Color?> show({
    required BuildContext context,
    required String title,
    required Color initialColor,
    required AppSettings settings,
  }) {
    return showDialog<Color>(
      context: context,
      builder: (_) => ColorPickerDialog(
        title: title,
        initialColor: initialColor,
        settings: settings,
      ),
    );
  }

  @override
  State<ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<ColorPickerDialog> {
  late HSVColor _hsv;
  late TextEditingController _hexCtrl;

  static const _swatches = <Color>[
    Color(0xFF0A0A0A),
    Color(0xFF0D0F12),
    Color(0xFF1A1D23),
    Color(0xFF282C34),
    Color(0xFF0D1526),
    Color(0xFF1E293B),
    Color(0xFF07110C),
    Color(0xFF0F261B),
    Color(0xFF1F120A),
    Color(0xFF211218),
    Color(0xFFE5A448),
    Color(0xFFFF8C26),
    Color(0xFFE05A47),
    Color(0xFFF43F5E),
    Color(0xFF38BDF8),
    Color(0xFF27C96B),
    Color(0xFF63F296),
    Color(0xFFA78BFA),
    Color(0xFFF4F1E8),
    Color(0xFFFAF8F3),
    Color(0xFFEEEAE1),
    Color(0xFFD6CFC2),
    Color(0xFF8C929E),
    Color(0xFF1C1B18),
  ];

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
    _hexCtrl = TextEditingController(text: _toHex(widget.initialColor));
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  String _toHex(Color c) {
    final v = c.toARGB32() & 0xFFFFFF;
    return v.toRadixString(16).toUpperCase().padLeft(6, '0');
  }

  void _setHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _hexCtrl.text = _toHex(_hsv.toColor());
    });
  }

  void _tryApplyHex(String input) {
    final cleaned = input.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) {
        setState(() {
          _hsv = HSVColor.fromColor(Color(0xFF000000 | parsed));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final current = _hsv.toColor();

    return Dialog(
      backgroundColor: s.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: s.subtleBorderColor),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: current,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          color: s.primaryTextColor,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in _swatches)
                      InkWell(
                        onTap: () => _setHsv(HSVColor.fromColor(c)),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: c.toARGB32() == current.toARGB32()
                                  ? s.accentColor
                                  : Colors.white.withValues(alpha: 0.2),
                              width:
                                  c.toARGB32() == current.toARGB32() ? 2.4 : 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                _ColorSliderRow(
                  label: 'HUE',
                  value: _hsv.hue,
                  max: 360,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFF0000),
                      Color(0xFFFFFF00),
                      Color(0xFF00FF00),
                      Color(0xFF00FFFF),
                      Color(0xFF0000FF),
                      Color(0xFFFF00FF),
                      Color(0xFFFF0000),
                    ],
                  ),
                  settings: s,
                  onChanged: (v) => _setHsv(_hsv.withHue(v)),
                ),
                const SizedBox(height: 10),
                _ColorSliderRow(
                  label: 'SAT',
                  value: _hsv.saturation,
                  max: 1,
                  gradient: LinearGradient(
                    colors: [
                      HSVColor.fromAHSV(1, _hsv.hue, 0, _hsv.value).toColor(),
                      HSVColor.fromAHSV(1, _hsv.hue, 1, _hsv.value).toColor(),
                    ],
                  ),
                  settings: s,
                  onChanged: (v) => _setHsv(_hsv.withSaturation(v)),
                ),
                const SizedBox(height: 10),
                _ColorSliderRow(
                  label: 'BRI',
                  value: _hsv.value,
                  max: 1,
                  gradient: LinearGradient(
                    colors: [
                      Colors.black,
                      HSVColor.fromAHSV(1, _hsv.hue, _hsv.saturation, 1)
                          .toColor(),
                    ],
                  ),
                  settings: s,
                  onChanged: (v) => _setHsv(_hsv.withValue(v)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _hexCtrl,
                  onChanged: _tryApplyHex,
                  style: TextStyle(
                    color: s.primaryTextColor,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                  decoration: InputDecoration(
                    prefixText: '# ',
                    prefixStyle: TextStyle(
                      color: s.labelColor,
                      fontWeight: FontWeight.w700,
                    ),
                    labelText: 'Hex Color',
                    labelStyle: TextStyle(color: s.labelColor),
                    filled: true,
                    fillColor: s.backgroundColor,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: s.subtleBorderColor),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child:
                          Text('Cancel', style: TextStyle(color: s.labelColor)),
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
                      onPressed: () => Navigator.pop(context, current),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorSliderRow extends StatelessWidget {
  const _ColorSliderRow({
    required this.label,
    required this.value,
    required this.max,
    required this.gradient,
    required this.settings,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final Gradient gradient;
  final AppSettings settings;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            label,
            style: TextStyle(
              color: settings.labelColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 0.8,
                  ),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 10,
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  thumbColor: Colors.white,
                  overlayColor: Colors.white.withValues(alpha: 0.14),
                  thumbShape:
                      const RoundSliderThumbShape(enabledThumbRadius: 8),
                ),
                child: Slider(
                  value: value.clamp(0.0, max),
                  min: 0.0,
                  max: max,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
