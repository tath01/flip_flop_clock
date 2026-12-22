import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';
import '../models/timer_preset.dart';

class AppStorage {
  static const _settingsKey = 'flip_clock_settings_v1';
  static const _presetsKey = 'flip_clock_presets_v1';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  void loadInto({
    required AppSettings settings,
    required TimerStore timerStore,
  }) {
    final prefs = _prefs;
    if (prefs == null) return;

    final rawSettings = prefs.getString(_settingsKey);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        settings.loadFromJsonString(rawSettings);
      } catch (_) {
        // Keep defaults if persisted data is malformed.
      }
    }

    final rawPresets = prefs.getString(_presetsKey);
    if (rawPresets != null && rawPresets.isNotEmpty) {
      try {
        timerStore.loadFromJsonString(rawPresets);
      } catch (_) {
        // Keep defaults if persisted data is malformed.
      }
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_settingsKey, settings.toJsonString());
  }

  Future<void> savePresets(TimerStore timerStore) async {
    final prefs = _prefs;
    if (prefs == null) return;
    await prefs.setString(_presetsKey, timerStore.toJsonString());
  }
}
