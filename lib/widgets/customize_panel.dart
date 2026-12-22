import 'package:flutter/material.dart';
import '../models/app_settings.dart';
import '../services/system_feedback.dart';
import 'color_picker_dialog.dart';
import 'flip_card.dart';

class CustomizePanel extends StatefulWidget {
  const CustomizePanel({
    super.key,
    required this.settings,
    required this.onClose,
    this.showPreview = false,
  });

  final AppSettings settings;
  final VoidCallback onClose;
  final bool showPreview;

  @override
  State<CustomizePanel> createState() => _CustomizePanelState();
}

class _CustomizePanelState extends State<CustomizePanel> {
  int _tab = 0;

  static const _tabs = ['Colors', 'Box', 'Numbers', 'More'];

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: s.surfaceColor,
            border: Border(
              left: BorderSide(color: s.subtleBorderColor),
            ),
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 10, 10),
                child: Row(
                  children: [
                    Icon(Icons.palette_outlined,
                        size: 18, color: s.accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Customize',
                        style: TextStyle(
                          color: s.primaryTextColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded,
                          size: 20, color: s.labelColor),
                      onPressed: widget.onClose,
                    ),
                  ],
                ),
              ),

              if (widget.showPreview)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: s.backgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: s.subtleBorderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FlipCard(
                          value: '12',
                          width: 58,
                          height: 66,
                          settings: s,
                        ),
                        const SizedBox(width: 8),
                        FlipCard(
                          value: '45',
                          width: 58,
                          height: 66,
                          settings: s,
                        ),
                      ],
                    ),
                  ),
                ),

              // Tab switcher
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: s.backgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: s.subtleBorderColor),
                  ),
                  child: Row(
                    children: [
                      for (int i = 0; i < _tabs.length; i++)
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _tab = i),
                            borderRadius: BorderRadius.circular(9),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? s.accentColor.withValues(alpha: 0.22)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                _tabs[i],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _tab == i
                                      ? s.accentColor
                                      : s.labelColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: s.subtleBorderColor),

              // Active tab body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: switch (_tab) {
                    0 => _buildColorsTab(context, s),
                    1 => _buildBoxTab(context, s),
                    2 => _buildNumbersTab(context, s),
                    _ => _buildBehaviorTab(context, s),
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildColorsTab(BuildContext context, AppSettings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'CURATED THEMES', settings: s),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.05,
          children: [
            for (final preset in kThemePresets)
              _ThemePresetTile(
                preset: preset,
                selected: s.activeThemeId == preset.id,
                accentColor: s.accentColor,
                onTap: () => s.applyThemePreset(preset),
              ),
          ],
        ),
        const SizedBox(height: 20),
        _SectionLabel(text: 'CUSTOM PALETTE', settings: s),
        const SizedBox(height: 8),
        _ColorTile(
          label: 'Background',
          subtitle: 'Stage & canvas color',
          color: s.backgroundColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Background Color',
              initialColor: s.backgroundColor,
              settings: s,
            );
            if (c != null) s.setBackgroundColor(c);
          },
        ),
        _ColorTile(
          label: 'Accent',
          subtitle: 'Buttons & highlights',
          color: s.accentColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Accent Color',
              initialColor: s.accentColor,
              settings: s,
            );
            if (c != null) s.setAccentColor(c);
          },
        ),
        _ColorTile(
          label: 'Delimiter (Colon)',
          subtitle: 'Color of the blinking : dots',
          color: s.delimiterColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Delimiter Color',
              initialColor: s.delimiterColor,
              settings: s,
            );
            if (c != null) s.setDelimiterColor(c);
          },
        ),
        _ColorTile(
          label: 'Flip Box Surface',
          subtitle: 'Flap card background color',
          color: s.cardColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Flip Box Color',
              initialColor: s.cardColor,
              settings: s,
            );
            if (c != null) s.setCardColor(c);
          },
        ),
        _ColorTile(
          label: 'Numbers',
          subtitle: 'Digit ink color',
          color: s.digitColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Number Color',
              initialColor: s.digitColor,
              settings: s,
            );
            if (c != null) s.setDigitColor(c);
          },
        ),
        _ColorTile(
          label: 'Labels',
          subtitle: 'HRS / MIN / SEC & metadata',
          color: s.labelColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Label Color',
              initialColor: s.labelColor,
              settings: s,
            );
            if (c != null) s.setLabelColor(c);
          },
        ),
        _ColorTile(
          label: 'Box Border',
          subtitle: 'Bezel outline color',
          color: s.borderColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Border Color',
              initialColor: s.borderColor,
              settings: s,
            );
            if (c != null) s.setBorderColor(c);
          },
        ),
      ],
    );
  }

  Widget _buildBoxTab(BuildContext context, AppSettings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'HINGE STYLE', settings: s),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final style in FlipHingeStyle.values)
              _ChoiceChip(
                label: style.label,
                selected: s.hingeStyle == style,
                settings: s,
                onTap: () => s.setHingeStyle(style),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionLabel(text: 'GEOMETRY & DEPTH', settings: s),
        const SizedBox(height: 6),
        _SliderControl(
          label: 'Corner Radius',
          valueLabel: '${s.borderRadius.round()} px',
          value: s.borderRadius,
          min: 0,
          max: 32,
          settings: s,
          onChanged: s.setBorderRadius,
        ),
        _SliderControl(
          label: 'Split Line Gap',
          valueLabel: '${s.splitGap.toStringAsFixed(1)} px',
          value: s.splitGap,
          min: 0,
          max: 8,
          settings: s,
          onChanged: s.setSplitGap,
        ),
        _SliderControl(
          label: 'Border Width',
          valueLabel: '${s.borderWidth.toStringAsFixed(1)} px',
          value: s.borderWidth,
          min: 0,
          max: 4,
          settings: s,
          onChanged: s.setBorderWidth,
        ),
        _SliderControl(
          label: 'Shadow Depth',
          valueLabel: '${(s.elevation * 100).round()}%',
          value: s.elevation,
          min: 0,
          max: 1,
          settings: s,
          onChanged: s.setElevation,
        ),
        const SizedBox(height: 10),
        _SectionLabel(text: 'CARD DETAILS', settings: s),
        const SizedBox(height: 6),
        _ToggleTile(
          label: 'Side Hinge Tabs',
          subtitle: 'Mechanical pins flanking each card',
          value: s.showHingeTabs,
          settings: s,
          onChanged: s.setShowHingeTabs,
        ),
        _ToggleTile(
          label: 'Top Flap Sheen',
          subtitle: 'Subtle glass highlight on upper half',
          value: s.showGlossSheen,
          settings: s,
          onChanged: s.setShowGlossSheen,
        ),
        _ToggleTile(
          label: 'Stacked Flap Backing',
          subtitle: 'Layered card deck beneath box',
          value: s.showCardBacking,
          settings: s,
          onChanged: s.setShowCardBacking,
        ),
        const SizedBox(height: 12),
        _ColorTile(
          label: 'Flip Box Color',
          subtitle: 'Tap to pick card surface color',
          color: s.cardColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Flip Box Color',
              initialColor: s.cardColor,
              settings: s,
            );
            if (c != null) s.setCardColor(c);
          },
        ),
        _ColorTile(
          label: 'Border Color',
          subtitle: 'Bezel outline tint',
          color: s.borderColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Border Color',
              initialColor: s.borderColor,
              settings: s,
            );
            if (c != null) s.setBorderColor(c);
          },
        ),
      ],
    );
  }

  Widget _buildNumbersTab(BuildContext context, AppSettings s) {
    const weightLabels = [
      'Regular',
      'Medium',
      'SemiBold',
      'Bold',
      'ExtraBold',
      'Black',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'TYPEFACE', settings: s),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final style in DigitFontStyle.values)
              _ChoiceChip(
                label: style.label,
                selected: s.fontStyle == style,
                settings: s,
                onTap: () => s.setFontStyle(style),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionLabel(text: 'FLIP SPEED', settings: s),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sp in FlipSpeed.values)
              _ChoiceChip(
                label: sp.label,
                selected: s.flipSpeed == sp,
                settings: s,
                onTap: () => s.setFlipSpeed(sp),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _SectionLabel(text: 'TYPOGRAPHY', settings: s),
        const SizedBox(height: 6),
        _SliderControl(
          label: 'Number Weight',
          valueLabel: weightLabels[s.fontWeightIndex.clamp(0, 5)],
          value: s.fontWeightIndex.toDouble(),
          min: 0,
          max: 5,
          divisions: 5,
          settings: s,
          onChanged: (v) => s.setFontWeightIndex(v.round()),
        ),
        _SliderControl(
          label: 'Digit Size',
          valueLabel: '${(s.digitScale * 100).round()}%',
          value: s.digitScale,
          min: 0.70,
          max: 1.15,
          settings: s,
          onChanged: s.setDigitScale,
        ),
        _SliderControl(
          label: 'Letter Spacing',
          valueLabel: s.letterSpacing.toStringAsFixed(1),
          value: s.letterSpacing,
          min: -4,
          max: 8,
          settings: s,
          onChanged: s.setLetterSpacing,
        ),
        const SizedBox(height: 10),
        _ToggleTile(
          label: 'Digit Glow',
          subtitle: 'Soft luminous phosphor aura',
          value: s.digitGlow,
          settings: s,
          onChanged: s.setDigitGlow,
        ),
        if (s.digitGlow)
          _SliderControl(
            label: 'Glow Intensity',
            valueLabel: '${(s.digitGlowIntensity * 100).round()}%',
            value: s.digitGlowIntensity,
            min: 0.1,
            max: 1.0,
            settings: s,
            onChanged: s.setDigitGlowIntensity,
          ),
        const SizedBox(height: 8),
        _ColorTile(
          label: 'Number Color',
          subtitle: 'Tap to pick digit color',
          color: s.digitColor,
          settings: s,
          onTap: () async {
            final c = await ColorPickerDialog.show(
              context: context,
              title: 'Number Color',
              initialColor: s.digitColor,
              settings: s,
            );
            if (c != null) s.setDigitColor(c);
          },
        ),
      ],
    );
  }

  Widget _buildBehaviorTab(BuildContext context, AppSettings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(text: 'DYNAMIC RESIZING', settings: s),
        const SizedBox(height: 6),
        _ToggleTile(
          label: 'Auto-Hide Zero Hours',
          subtitle: 'Fade hours away & enlarge MIN / SEC when HR = 0',
          value: s.autoHideZeroHours,
          settings: s,
          onChanged: s.setAutoHideZeroHours,
        ),
        _ToggleTile(
          label: 'Auto-Hide Zero Minutes',
          subtitle: 'Enlarge SEC card alone during final minute',
          value: s.autoHideZeroMinutes,
          settings: s,
          onChanged: s.setAutoHideZeroMinutes,
        ),
        const SizedBox(height: 14),
        _SectionLabel(text: 'DISPLAY', settings: s),
        const SizedBox(height: 6),
        _ToggleTile(
          label: '24-Hour Clock',
          subtitle: 'Turn off for 12-hour with AM/PM badge',
          value: s.use24Hour,
          settings: s,
          onChanged: s.setUse24Hour,
        ),
        _ToggleTile(
          label: 'Show Date',
          subtitle: 'Weekday & date line above clock',
          value: s.showDateInClock,
          settings: s,
          onChanged: s.setShowDateInClock,
        ),
        _ToggleTile(
          label: 'Show Unit Labels',
          subtitle: 'Display HRS, MIN, SEC beneath cards',
          value: s.showLabels,
          settings: s,
          onChanged: s.setShowLabels,
        ),
        _ToggleTile(
          label: 'Show Colon Separators',
          subtitle: 'Dots between flip card groups',
          value: s.showSeparators,
          settings: s,
          onChanged: s.setShowSeparators,
        ),
        if (s.showSeparators)
          _ToggleTile(
            label: 'Blink Separators',
            subtitle: 'Gentle pulse on each second tick',
            value: s.blinkSeparators,
            settings: s,
            onChanged: s.setBlinkSeparators,
          ),
        _ToggleTile(
          label: 'Stopwatch Centiseconds',
          subtitle: 'Show hundredths chip beside seconds',
          value: s.showStopwatchCentiseconds,
          settings: s,
          onChanged: s.setShowStopwatchCentiseconds,
        ),
        const SizedBox(height: 14),
        _SectionLabel(text: 'MOBILE & FEEDBACK', settings: s),
        const SizedBox(height: 6),
        _ToggleTile(
          label: 'Keep Screen Awake',
          subtitle: 'Prevent phone from dimming while open',
          value: s.keepScreenAwake,
          settings: s,
          onChanged: s.setKeepScreenAwake,
        ),
        _ToggleTile(
          label: 'Haptic Feedback',
          subtitle: 'Vibrate on stopwatch lap, timer reset & completion',
          value: s.hapticFeedback,
          settings: s,
          onChanged: s.setHapticFeedback,
        ),
        const SizedBox(height: 14),
        _SectionLabel(text: 'TIMER & AUDIO', settings: s),
        const SizedBox(height: 6),
        _ToggleTile(
          label: 'Auto-Run Saved Timers',
          subtitle: 'Start immediately instead of loading onto the clock first',
          value: s.autoStartSavedTimer,
          settings: s,
          onChanged: s.setAutoStartSavedTimer,
        ),
          _ToggleTile(
            label: 'Sound Feedback',
            subtitle: 'Play system Clock alarm sound on timer stop & reset',
            value: s.playSounds,
            settings: s,
            onChanged: s.setPlaySounds,
          ),
        if (s.playSounds)
          _SoundPickerTile(
            settings: s,
            onTap: () => _openSystemSoundPicker(context, s),
          ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: s.primaryTextColor,
              side: BorderSide(color: s.subtleBorderColor),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: s.resetToDefaults,
            icon: const Icon(Icons.restore_rounded, size: 18),
            label: const Text(
              'Reset All Customization',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openSystemSoundPicker(
      BuildContext context, AppSettings s) async {
    final sounds = await SystemFeedback.getSystemSounds();
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            return AlertDialog(
              backgroundColor: s.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: s.subtleBorderColor),
              ),
              title: Text(
                'Clock Alarm Sound',
                style: TextStyle(
                  color: s.primaryTextColor,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SizedBox(
                width: 340,
                height: 320,
                child: ListView.separated(
                  itemCount: sounds.length,
                  separatorBuilder: (_, _) =>
                      Divider(height: 1, color: s.subtleBorderColor),
                  itemBuilder: (context, index) {
                    final sound = sounds[index];
                    final selected = s.selectedSystemSoundId == sound.id;
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected ? s.accentColor : s.labelColor,
                        size: 20,
                      ),
                      title: Text(
                        sound.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected ? s.accentColor : s.primaryTextColor,
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        sound.category,
                        style: TextStyle(color: s.labelColor, fontSize: 10.5),
                      ),
                      trailing: IconButton(
                        tooltip: 'Preview sound',
                        icon: Icon(
                          Icons.volume_up_rounded,
                          size: 19,
                          color: s.accentColor,
                        ),
                        onPressed: () {
                          SystemFeedback.playSystemSound(
                            soundId: sound.id,
                            fallbackAlert: true,
                          );
                        },
                      ),
                      onTap: () {
                        s.setSelectedSystemSound(
                          id: sound.id,
                          title: sound.title,
                        );
                        SystemFeedback.playSystemSound(
                          soundId: sound.id,
                          fallbackAlert: true,
                        );
                      },
                    );
                  },
                ),
              ),
              actions: [
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: s.accentColor),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Done'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SoundPickerTile extends StatelessWidget {
  const _SoundPickerTile({
    required this.settings,
    required this.onTap,
  });

  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: s.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: s.subtleBorderColor),
        ),
        child: Row(
          children: [
            Icon(Icons.music_note_rounded, size: 18, color: s.accentColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Alarm Sound',
                    style: TextStyle(
                      color: s.primaryTextColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    s.selectedSystemSoundTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: s.labelColor, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: s.labelColor, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text, required this.settings});
  final String text;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: settings.labelColor,
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.6,
      ),
    );
  }
}

class _ThemePresetTile extends StatelessWidget {
  const _ThemePresetTile({
    required this.preset,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  final ClockThemePreset preset;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: preset.backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? accentColor
                : preset.borderColor.withValues(alpha: 0.9),
            width: selected ? 2.0 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: preset.cardColor,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: preset.borderColor, width: 0.8),
              ),
              alignment: Alignment.center,
              child: Text(
                '09',
                style: TextStyle(
                  color: preset.digitColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preset.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: preset.digitColor,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: preset.accentColor,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(width: 3),
                      Container(
                        width: 10,
                        height: 4,
                        decoration: BoxDecoration(
                          color: preset.digitColor.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorTile extends StatelessWidget {
  const _ColorTile({
    required this.label,
    required this.subtitle,
    required this.color,
    required this.settings,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final Color color;
  final AppSettings settings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hex =
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: settings.isLightBackground
                      ? Colors.black.withValues(alpha: 0.18)
                      : Colors.white.withValues(alpha: 0.22),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: settings.primaryTextColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: settings.labelColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              hex,
              style: TextStyle(
                color: settings.labelColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.settings,
    required this.onTap,
    this.fontFamily,
    this.fontFallback,
  });

  final String label;
  final bool selected;
  final AppSettings settings;
  final VoidCallback onTap;
  final String? fontFamily;
  final List<String>? fontFallback;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? s.accentColor.withValues(alpha: 0.20)
              : s.backgroundColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? s.accentColor : s.subtleBorderColor,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? s.accentColor : s.primaryTextColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFamily: fontFamily,
            fontFamilyFallback: fontFallback,
          ),
        ),
      ),
    );
  }
}

class _SliderControl extends StatelessWidget {
  const _SliderControl({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.settings,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final AppSettings settings;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: s.primaryTextColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                valueLabel,
                style: TextStyle(
                  color: s.accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: s.accentColor,
              inactiveTrackColor: s.subtleBorderColor,
              thumbColor: s.accentColor,
              overlayColor: s.accentColor.withValues(alpha: 0.16),
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.settings,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final AppSettings settings;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: s.primaryTextColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: s.labelColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              activeThumbColor: s.accentColor,
              activeTrackColor: s.accentColor.withValues(alpha: 0.35),
              inactiveThumbColor: s.labelColor,
              inactiveTrackColor: s.backgroundColor,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
