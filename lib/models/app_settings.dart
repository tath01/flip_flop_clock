import 'dart:convert';
import 'package:flutter/material.dart';

enum FlipHingeStyle { classic, rivets, hairline, seamless }

enum DigitFontStyle { cleanSans, monoTech, condensed, classicSerif, boldRounded }

enum FlipSpeed { snappy, classic, smooth }

extension FlipSpeedExt on FlipSpeed {
  String get label {
    switch (this) {
      case FlipSpeed.snappy:
        return 'Snappy';
      case FlipSpeed.classic:
        return 'Classic';
      case FlipSpeed.smooth:
        return 'Smooth';
    }
  }

  Duration get duration {
    switch (this) {
      case FlipSpeed.snappy:
        return const Duration(milliseconds: 240);
      case FlipSpeed.classic:
        return const Duration(milliseconds: 420);
      case FlipSpeed.smooth:
        return const Duration(milliseconds: 660);
    }
  }
}

extension FlipHingeStyleExt on FlipHingeStyle {
  String get label {
    switch (this) {
      case FlipHingeStyle.classic:
        return 'Classic';
      case FlipHingeStyle.rivets:
        return 'Rivets';
      case FlipHingeStyle.hairline:
        return 'Hairline';
      case FlipHingeStyle.seamless:
        return 'Seamless';
    }
  }
}

extension DigitFontStyleExt on DigitFontStyle {
  String get label {
    switch (this) {
      case DigitFontStyle.cleanSans:
        return 'Sans';
      case DigitFontStyle.monoTech:
        return 'Mono';
      case DigitFontStyle.condensed:
        return 'Display';
      case DigitFontStyle.classicSerif:
        return 'Serif';
      case DigitFontStyle.boldRounded:
        return 'Rounded';
    }
  }

  String? get fontFamily {
    switch (this) {
      case DigitFontStyle.cleanSans:
        return null;
      case DigitFontStyle.monoTech:
        return 'monospace';
      case DigitFontStyle.condensed:
        return 'Bahnschrift';
      case DigitFontStyle.classicSerif:
        return 'Georgia';
      case DigitFontStyle.boldRounded:
        return 'Trebuchet MS';
    }
  }

  List<String> get fallback {
    switch (this) {
      case DigitFontStyle.cleanSans:
        return const [
          'SF Pro Display',
          'Segoe UI',
          'Roboto',
          'Helvetica Neue',
          'sans-serif',
        ];
      case DigitFontStyle.monoTech:
        return const [
          'Menlo',
          'Roboto Mono',
          'Cascadia Mono',
          'Consolas',
          'Courier New',
          'monospace',
        ];
      case DigitFontStyle.condensed:
        return const [
          'DIN Condensed',
          'sans-serif-condensed',
          'Avenir Next Condensed',
          'Arial Narrow',
          'Segoe UI',
          'sans-serif',
        ];
      case DigitFontStyle.classicSerif:
        return const [
          'Georgia',
          'Times New Roman',
          'Noto Serif',
          'serif',
        ];
      case DigitFontStyle.boldRounded:
        return const [
          'SF Pro Rounded',
          'Avenir Next',
          'Arial Rounded MT Bold',
          'Segoe UI',
          'Roboto',
          'sans-serif',
        ];
    }
  }
}

class ClockThemePreset {
  const ClockThemePreset({
    required this.id,
    required this.name,
    required this.backgroundColor,
    required this.cardColor,
    required this.digitColor,
    required this.accentColor,
    required this.labelColor,
    required this.borderColor,
    this.digitGlow = false,
  });

  final String id;
  final String name;
  final Color backgroundColor;
  final Color cardColor;
  final Color digitColor;
  final Color accentColor;
  final Color labelColor;
  final Color borderColor;
  final bool digitGlow;
}

const List<ClockThemePreset> kThemePresets = [
  ClockThemePreset(
    id: 'obsidian_brass',
    name: 'Obsidian Brass',
    backgroundColor: Color(0xFF0D0F12),
    cardColor: Color(0xFF1A1D23),
    digitColor: Color(0xFFF4F1E8),
    accentColor: Color(0xFFE5A448),
    labelColor: Color(0xFF8C929E),
    borderColor: Color(0xFF2B303A),
  ),
  ClockThemePreset(
    id: 'studio_matte',
    name: 'Studio Matte',
    backgroundColor: Color(0xFF0A0A0A),
    cardColor: Color(0xFF171717),
    digitColor: Color(0xFFEDEDED),
    accentColor: Color(0xFFE05A47),
    labelColor: Color(0xFF8A8A8A),
    borderColor: Color(0xFF292929),
  ),
  ClockThemePreset(
    id: 'ivory_desk',
    name: 'Ivory Desk',
    backgroundColor: Color(0xFFEEEAE1),
    cardColor: Color(0xFFFAF8F3),
    digitColor: Color(0xFF1C1B18),
    accentColor: Color(0xFFC75B33),
    labelColor: Color(0xFF6B655B),
    borderColor: Color(0xFFD6CFC2),
  ),
  ClockThemePreset(
    id: 'nordic_slate',
    name: 'Nordic Slate',
    backgroundColor: Color(0xFF0D1526),
    cardColor: Color(0xFF192640),
    digitColor: Color(0xFFE2EBF7),
    accentColor: Color(0xFF38BDF8),
    labelColor: Color(0xFF7D93B2),
    borderColor: Color(0xFF273A5C),
  ),
  ClockThemePreset(
    id: 'phosphor_crt',
    name: 'Phosphor CRT',
    backgroundColor: Color(0xFF07110C),
    cardColor: Color(0xFF0E1F16),
    digitColor: Color(0xFF63F296),
    accentColor: Color(0xFF27C96B),
    labelColor: Color(0xFF538A68),
    borderColor: Color(0xFF1A3A28),
    digitGlow: true,
  ),
  ClockThemePreset(
    id: 'retro_amber',
    name: 'Retro Amber',
    backgroundColor: Color(0xFF120C07),
    cardColor: Color(0xFF21160C),
    digitColor: Color(0xFFFFB44A),
    accentColor: Color(0xFFFF8C26),
    labelColor: Color(0xFF9C7A58),
    borderColor: Color(0xFF3B2817),
    digitGlow: true,
  ),
  ClockThemePreset(
    id: 'crimson_noir',
    name: 'Crimson Noir',
    backgroundColor: Color(0xFF120A0D),
    cardColor: Color(0xFF211218),
    digitColor: Color(0xFFFFE5EA),
    accentColor: Color(0xFFF43F5E),
    labelColor: Color(0xFFA07A84),
    borderColor: Color(0xFF3D222B),
  ),
  ClockThemePreset(
    id: 'sage_minimal',
    name: 'Sage Minimal',
    backgroundColor: Color(0xFFE5EAE4),
    cardColor: Color(0xFFF5F8F4),
    digitColor: Color(0xFF1F2E24),
    accentColor: Color(0xFF3B7A58),
    labelColor: Color(0xFF5D7164),
    borderColor: Color(0xFFC8D3C7),
  ),
];

class AppSettings extends ChangeNotifier {
  AppSettings({
    Color? backgroundColor,
    Color? cardColor,
    Color? digitColor,
    Color? accentColor,
    Color? labelColor,
    Color? borderColor,
    Color? delimiterColor,
    this._activeThemeId = 'obsidian_brass',
    this._borderRadius = 18.0,
    this._splitGap = 2.6,
    this._borderWidth = 1.0,
    this._elevation = 0.65,
    this._hingeStyle = FlipHingeStyle.classic,
    this._showHingeTabs = true,
    this._showGlossSheen = true,
    this._showCardBacking = true,
    this._fontStyle = DigitFontStyle.cleanSans,
    this._fontWeightIndex = 4,
    this._letterSpacing = -1.0,
    this._digitScale = 0.94,
    this._digitGlow = false,
    this._digitGlowIntensity = 0.45,
    this._flipSpeed = FlipSpeed.classic,
    this._use24Hour = true,
    this._showLabels = true,
    this._showSeparators = true,
    this._blinkSeparators = true,
    this._autoHideZeroHours = true,
    this._autoHideZeroMinutes = true,
    this._autoStartSavedTimer = false,
    this._playSounds = true,
    this._hapticFeedback = true,
    this._keepScreenAwake = true,
    this._selectedSystemSoundId = '',
    this._selectedSystemSoundTitle = 'Default Alarm',
    this._showStopwatchCentiseconds = true,
    this._showDateInClock = true,
  })  : _backgroundColor = backgroundColor ?? const Color(0xFF0D0F12),
        _cardColor = cardColor ?? const Color(0xFF1A1D23),
        _digitColor = digitColor ?? const Color(0xFFF4F1E8),
        _accentColor = accentColor ?? const Color(0xFFE5A448),
        _labelColor = labelColor ?? const Color(0xFF8C929E),
        _borderColor = borderColor ?? const Color(0xFF2B303A),
        _delimiterColor = delimiterColor;

  Color _backgroundColor;
  Color _cardColor;
  Color _digitColor;
  Color _accentColor;
  Color _labelColor;
  Color _borderColor;
  Color? _delimiterColor;
  String _activeThemeId;

  // Flip box
  double _borderRadius;
  double _splitGap;
  double _borderWidth;
  double _elevation;
  FlipHingeStyle _hingeStyle;
  bool _showHingeTabs;
  bool _showGlossSheen;
  bool _showCardBacking;

  // Numbers
  DigitFontStyle _fontStyle;
  int _fontWeightIndex; // 0..5 -> w400..w900
  double _letterSpacing;
  double _digitScale;
  bool _digitGlow;
  double _digitGlowIntensity;
  FlipSpeed _flipSpeed;

  // Behavior
  bool _use24Hour;
  bool _showLabels;
  bool _showSeparators;
  bool _blinkSeparators;
  bool _autoHideZeroHours;
  bool _autoHideZeroMinutes;
  bool _autoStartSavedTimer;
  bool _playSounds;
  bool _hapticFeedback;
  bool _keepScreenAwake;
  String _selectedSystemSoundId;
  String _selectedSystemSoundTitle;
  bool _showStopwatchCentiseconds;
  bool _showDateInClock;

  // Getters
  Color get backgroundColor => _backgroundColor;
  Color get cardColor => _cardColor;
  Color get digitColor => _digitColor;
  Color get accentColor => _accentColor;
  Color get labelColor => _labelColor;
  Color get borderColor => _borderColor;
  Color get delimiterColor => _delimiterColor ?? _accentColor;
  bool get hasCustomDelimiterColor => _delimiterColor != null;
  String get activeThemeId => _activeThemeId;

  double get borderRadius => _borderRadius;
  double get splitGap => _splitGap;
  double get borderWidth => _borderWidth;
  double get elevation => _elevation;
  FlipHingeStyle get hingeStyle => _hingeStyle;
  bool get showHingeTabs => _showHingeTabs;
  bool get showGlossSheen => _showGlossSheen;
  bool get showCardBacking => _showCardBacking;

  DigitFontStyle get fontStyle => _fontStyle;
  int get fontWeightIndex => _fontWeightIndex;
  double get letterSpacing => _letterSpacing;
  double get digitScale => _digitScale;
  bool get digitGlow => _digitGlow;
  double get digitGlowIntensity => _digitGlowIntensity;
  FlipSpeed get flipSpeed => _flipSpeed;

  bool get use24Hour => _use24Hour;
  bool get showLabels => _showLabels;
  bool get showSeparators => _showSeparators;
  bool get blinkSeparators => _blinkSeparators;
  bool get autoHideZeroHours => _autoHideZeroHours;
  bool get autoHideZeroMinutes => _autoHideZeroMinutes;
  bool get autoStartSavedTimer => _autoStartSavedTimer;
  bool get playSounds => _playSounds;
  bool get hapticFeedback => _hapticFeedback;
  bool get keepScreenAwake => _keepScreenAwake;
  String get selectedSystemSoundId => _selectedSystemSoundId;
  String get selectedSystemSoundTitle => _selectedSystemSoundTitle;
  bool get showStopwatchCentiseconds => _showStopwatchCentiseconds;
  bool get showDateInClock => _showDateInClock;

  bool get isLightBackground => _backgroundColor.computeLuminance() > 0.5;

  Color get surfaceColor => isLightBackground
      ? Color.lerp(_backgroundColor, Colors.white, 0.55)!
      : Color.lerp(_backgroundColor, Colors.white, 0.06)!;

  Color get subtleBorderColor => isLightBackground
      ? Colors.black.withValues(alpha: 0.10)
      : Colors.white.withValues(alpha: 0.10);

  Color get primaryTextColor =>
      isLightBackground ? const Color(0xFF1A1B1E) : const Color(0xFFF3F4F6);

  FontWeight get fontWeight {
    const weights = [
      FontWeight.w400,
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
      FontWeight.w800,
      FontWeight.w900,
    ];
    return weights[_fontWeightIndex.clamp(0, weights.length - 1)];
  }

  TextStyle buildDigitTextStyle(double fontSize) {
    return TextStyle(
      color: _digitColor,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontFamily: _fontStyle.fontFamily,
      fontFamilyFallback: _fontStyle.fallback,
      letterSpacing: _letterSpacing,
      height: 1.0,
      fontFeatures: const [FontFeature.tabularFigures()],
      shadows: _digitGlow
          ? [
              Shadow(
                color: _digitColor.withValues(
                  alpha: (0.65 * _digitGlowIntensity).clamp(0.0, 0.9),
                ),
                blurRadius: 18 * _digitGlowIntensity,
              ),
              Shadow(
                color: _accentColor.withValues(
                  alpha: (0.40 * _digitGlowIntensity).clamp(0.0, 0.7),
                ),
                blurRadius: 34 * _digitGlowIntensity,
              ),
            ]
          : null,
    );
  }

  void applyThemePreset(ClockThemePreset preset) {
    _activeThemeId = preset.id;
    _backgroundColor = preset.backgroundColor;
    _cardColor = preset.cardColor;
    _digitColor = preset.digitColor;
    _accentColor = preset.accentColor;
    _labelColor = preset.labelColor;
    _borderColor = preset.borderColor;
    _delimiterColor = null;
    _digitGlow = preset.digitGlow;
    notifyListeners();
  }

  void setBackgroundColor(Color color) {
    _backgroundColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setCardColor(Color color) {
    _cardColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setDigitColor(Color color) {
    _digitColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setAccentColor(Color color) {
    _accentColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setLabelColor(Color color) {
    _labelColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setBorderColor(Color color) {
    _borderColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setDelimiterColor(Color color) {
    _delimiterColor = color;
    _activeThemeId = 'custom';
    notifyListeners();
  }

  void setBorderRadius(double value) {
    _borderRadius = value.clamp(0.0, 32.0);
    notifyListeners();
  }

  void setSplitGap(double value) {
    _splitGap = value.clamp(0.0, 8.0);
    notifyListeners();
  }

  void setBorderWidth(double value) {
    _borderWidth = value.clamp(0.0, 4.0);
    notifyListeners();
  }

  void setElevation(double value) {
    _elevation = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  void setHingeStyle(FlipHingeStyle value) {
    _hingeStyle = value;
    notifyListeners();
  }

  void setShowHingeTabs(bool value) {
    _showHingeTabs = value;
    notifyListeners();
  }

  void setShowGlossSheen(bool value) {
    _showGlossSheen = value;
    notifyListeners();
  }

  void setShowCardBacking(bool value) {
    _showCardBacking = value;
    notifyListeners();
  }

  void setFontStyle(DigitFontStyle value) {
    _fontStyle = value;
    notifyListeners();
  }

  void setFontWeightIndex(int value) {
    _fontWeightIndex = value.clamp(0, 5);
    notifyListeners();
  }

  void setLetterSpacing(double value) {
    _letterSpacing = value.clamp(-4.0, 8.0);
    notifyListeners();
  }

  void setDigitScale(double value) {
    _digitScale = value.clamp(0.70, 1.15);
    notifyListeners();
  }

  void setDigitGlow(bool value) {
    _digitGlow = value;
    notifyListeners();
  }

  void setDigitGlowIntensity(double value) {
    _digitGlowIntensity = value.clamp(0.1, 1.0);
    notifyListeners();
  }

  void setFlipSpeed(FlipSpeed value) {
    _flipSpeed = value;
    notifyListeners();
  }

  void setUse24Hour(bool value) {
    _use24Hour = value;
    notifyListeners();
  }

  void setShowLabels(bool value) {
    _showLabels = value;
    notifyListeners();
  }

  void setShowSeparators(bool value) {
    _showSeparators = value;
    notifyListeners();
  }

  void setBlinkSeparators(bool value) {
    _blinkSeparators = value;
    notifyListeners();
  }

  void setAutoHideZeroHours(bool value) {
    _autoHideZeroHours = value;
    notifyListeners();
  }

  void setAutoHideZeroMinutes(bool value) {
    _autoHideZeroMinutes = value;
    notifyListeners();
  }

  void setAutoStartSavedTimer(bool value) {
    _autoStartSavedTimer = value;
    notifyListeners();
  }

  void setPlaySounds(bool value) {
    _playSounds = value;
    notifyListeners();
  }

  void setHapticFeedback(bool value) {
    _hapticFeedback = value;
    notifyListeners();
  }

  void setKeepScreenAwake(bool value) {
    _keepScreenAwake = value;
    notifyListeners();
  }

  void setSelectedSystemSound({required String id, required String title}) {
    _selectedSystemSoundId = id;
    _selectedSystemSoundTitle = title;
    notifyListeners();
  }

  void setShowStopwatchCentiseconds(bool value) {
    _showStopwatchCentiseconds = value;
    notifyListeners();
  }

  void setShowDateInClock(bool value) {
    _showDateInClock = value;
    notifyListeners();
  }

  void resetToDefaults() {
    applyThemePreset(kThemePresets.first);
    _borderRadius = 18.0;
    _splitGap = 2.6;
    _borderWidth = 1.0;
    _elevation = 0.65;
    _hingeStyle = FlipHingeStyle.classic;
    _showHingeTabs = true;
    _showGlossSheen = true;
    _showCardBacking = true;
    _fontStyle = DigitFontStyle.cleanSans;
    _fontWeightIndex = 4;
    _letterSpacing = -1.0;
    _digitScale = 0.94;
    _digitGlow = false;
    _digitGlowIntensity = 0.45;
    _flipSpeed = FlipSpeed.classic;
    _use24Hour = true;
    _showLabels = true;
    _showSeparators = true;
    _blinkSeparators = true;
    _autoHideZeroHours = true;
    _autoHideZeroMinutes = true;
    _autoStartSavedTimer = false;
    _playSounds = true;
    _hapticFeedback = true;
    _keepScreenAwake = true;
    _selectedSystemSoundId = '';
    _selectedSystemSoundTitle = 'Default Alarm';
    _showStopwatchCentiseconds = true;
    _showDateInClock = true;
    notifyListeners();
  }

  Map<String, dynamic> toJson() {
    return {
      'backgroundColor': _backgroundColor.toARGB32(),
      'cardColor': _cardColor.toARGB32(),
      'digitColor': _digitColor.toARGB32(),
      'accentColor': _accentColor.toARGB32(),
      'labelColor': _labelColor.toARGB32(),
      'borderColor': _borderColor.toARGB32(),
      'delimiterColor': _delimiterColor?.toARGB32(),
      'activeThemeId': _activeThemeId,
      'borderRadius': _borderRadius,
      'splitGap': _splitGap,
      'borderWidth': _borderWidth,
      'elevation': _elevation,
      'hingeStyle': _hingeStyle.index,
      'showHingeTabs': _showHingeTabs,
      'showGlossSheen': _showGlossSheen,
      'showCardBacking': _showCardBacking,
      'fontStyle': _fontStyle.index,
      'fontWeightIndex': _fontWeightIndex,
      'letterSpacing': _letterSpacing,
      'digitScale': _digitScale,
      'digitGlow': _digitGlow,
      'digitGlowIntensity': _digitGlowIntensity,
      'flipSpeed': _flipSpeed.index,
      'use24Hour': _use24Hour,
      'showLabels': _showLabels,
      'showSeparators': _showSeparators,
      'blinkSeparators': _blinkSeparators,
      'autoHideZeroHours': _autoHideZeroHours,
      'autoHideZeroMinutesV2': _autoHideZeroMinutes,
      'autoStartSavedTimerV2': _autoStartSavedTimer,
      'playSounds': _playSounds,
      'hapticFeedback': _hapticFeedback,
      'keepScreenAwake': _keepScreenAwake,
      'selectedSystemSoundId': _selectedSystemSoundId,
      'selectedSystemSoundTitle': _selectedSystemSoundTitle,
      'showStopwatchCentiseconds': _showStopwatchCentiseconds,
      'showDateInClock': _showDateInClock,
    };
  }

  void loadFromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    Color readColor(String key, Color fallback) {
      final v = map[key];
      return v is int ? Color(v) : fallback;
    }

    T readEnum<T extends Enum>(String key, List<T> values, T fallback) {
      final v = map[key];
      if (v is int && v >= 0 && v < values.length) return values[v];
      return fallback;
    }

    _backgroundColor = readColor('backgroundColor', _backgroundColor);
    _cardColor = readColor('cardColor', _cardColor);
    _digitColor = readColor('digitColor', _digitColor);
    _accentColor = readColor('accentColor', _accentColor);
    _labelColor = readColor('labelColor', _labelColor);
    _borderColor = readColor('borderColor', _borderColor);
    final rawDelimiter = map['delimiterColor'];
    _delimiterColor = rawDelimiter is int ? Color(rawDelimiter) : null;
    _activeThemeId = (map['activeThemeId'] as String?) ?? _activeThemeId;

    _borderRadius = (map['borderRadius'] as num?)?.toDouble() ?? _borderRadius;
    _splitGap = (map['splitGap'] as num?)?.toDouble() ?? _splitGap;
    _borderWidth = (map['borderWidth'] as num?)?.toDouble() ?? _borderWidth;
    _elevation = (map['elevation'] as num?)?.toDouble() ?? _elevation;
    _hingeStyle = readEnum('hingeStyle', FlipHingeStyle.values, _hingeStyle);
    _showHingeTabs = (map['showHingeTabs'] as bool?) ?? _showHingeTabs;
    _showGlossSheen = (map['showGlossSheen'] as bool?) ?? _showGlossSheen;
    _showCardBacking = (map['showCardBacking'] as bool?) ?? _showCardBacking;

    _fontStyle = readEnum('fontStyle', DigitFontStyle.values, _fontStyle);
    _fontWeightIndex = (map['fontWeightIndex'] as int?) ?? _fontWeightIndex;
    _letterSpacing = (map['letterSpacing'] as num?)?.toDouble() ?? _letterSpacing;
    _digitScale = (map['digitScale'] as num?)?.toDouble() ?? _digitScale;
    _digitGlow = (map['digitGlow'] as bool?) ?? _digitGlow;
    _digitGlowIntensity =
        (map['digitGlowIntensity'] as num?)?.toDouble() ?? _digitGlowIntensity;
    _flipSpeed = readEnum('flipSpeed', FlipSpeed.values, _flipSpeed);

    _use24Hour = (map['use24Hour'] as bool?) ?? _use24Hour;
    _showLabels = (map['showLabels'] as bool?) ?? _showLabels;
    _showSeparators = (map['showSeparators'] as bool?) ?? _showSeparators;
    _blinkSeparators = (map['blinkSeparators'] as bool?) ?? _blinkSeparators;
    _autoHideZeroHours = (map['autoHideZeroHours'] as bool?) ?? _autoHideZeroHours;
    // Use V2 key so existing persisted `false` values migrate to auto-hide true
    // without wiping user theme customizations.
    _autoHideZeroMinutes = (map['autoHideZeroMinutesV2'] as bool?) ?? true;
    // Use a new key so previously persisted `true` values from older builds
    // migrate cleanly to load-first (false) without wiping theme customizations.
    _autoStartSavedTimer = (map['autoStartSavedTimerV2'] as bool?) ?? false;
    _playSounds = (map['playSounds'] as bool?) ?? _playSounds;
    _hapticFeedback = (map['hapticFeedback'] as bool?) ?? _hapticFeedback;
    _keepScreenAwake = (map['keepScreenAwake'] as bool?) ?? _keepScreenAwake;
    _selectedSystemSoundId =
        (map['selectedSystemSoundId'] as String?) ?? _selectedSystemSoundId;
    _selectedSystemSoundTitle = (map['selectedSystemSoundTitle'] as String?) ??
        _selectedSystemSoundTitle;
    _showStopwatchCentiseconds =
        (map['showStopwatchCentiseconds'] as bool?) ?? _showStopwatchCentiseconds;
    _showDateInClock = (map['showDateInClock'] as bool?) ?? _showDateInClock;
    notifyListeners();
  }

  String toJsonString() => jsonEncode(toJson());
}
