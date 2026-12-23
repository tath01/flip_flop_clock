import 'package:flutter/services.dart';

class SystemSoundOption {
  const SystemSoundOption({
    required this.id,
    required this.title,
    required this.category,
  });

  final String id;
  final String title;
  final String category;

  static const SystemSoundOption systemDefault = SystemSoundOption(
    id: '',
    title: 'Default Alarm',
    category: 'Alarm',
  );

  static const List<SystemSoundOption> fallbackList = [
    systemDefault,
    SystemSoundOption(
      id: 'flutter_alert',
      title: 'System Alert',
      category: 'Default',
    ),
    SystemSoundOption(
      id: 'flutter_click',
      title: 'System Click',
      category: 'Default',
    ),
  ];
}

class SystemFeedback {
  SystemFeedback._();

  static const MethodChannel _channel =
      MethodChannel('com.flipclock.flip_clock_app/system');

  static VoidCallback? _onAlarmDismissed;
  static void Function(String kind, String action, String? timerId)?
      _onLiveAction;
  static bool _handlerRegistered = false;

  static void attachAlarmListener({
    required VoidCallback onAlarmDismissed,
    void Function(String kind, String action, String? timerId)? onLiveAction,
  }) {
    _onAlarmDismissed = onAlarmDismissed;
    _onLiveAction = onLiveAction;
    if (_handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmDismissed') {
        _onAlarmDismissed?.call();
      } else if (call.method == 'onLiveAction' && call.arguments is Map) {
        final args = call.arguments as Map;
        final kind = args['kind']?.toString() ?? '';
        final action = args['action']?.toString() ?? '';
        final timerId = args['timerId']?.toString();
        if (kind.isNotEmpty && action.isNotEmpty) {
          _onLiveAction?.call(kind, action, timerId);
        }
      }
    });
  }

  static void detachAlarmListener() {
    _onAlarmDismissed = null;
    _onLiveAction = null;
  }

  static Future<List<SystemSoundOption>> getSystemSounds() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getSystemSounds');
      if (raw == null || raw.isEmpty) {
        return SystemSoundOption.fallbackList;
      }
      final result = <SystemSoundOption>[SystemSoundOption.systemDefault];
      for (final item in raw) {
        if (item is Map) {
          final id = item['id']?.toString() ?? '';
          final title = item['title']?.toString() ?? 'Sound';
          final category = item['category']?.toString() ?? 'System';
          if (id.isNotEmpty) {
            result.add(
              SystemSoundOption(id: id, title: title, category: category),
            );
          }
        }
      }
      return result.length > 1 ? result : SystemSoundOption.fallbackList;
    } catch (_) {
      return SystemSoundOption.fallbackList;
    }
  }

  static Future<void> playSystemSound({
    String? soundId,
    bool fallbackAlert = true,
    bool loop = false,
  }) async {
    if (soundId == 'flutter_click') {
      await SystemSound.play(SystemSoundType.click);
      return;
    }
    if (soundId == 'flutter_alert') {
      await SystemSound.play(SystemSoundType.alert);
      return;
    }
    try {
      final played = await _channel.invokeMethod<bool>(
        'playSystemSound',
        {'id': soundId ?? '', 'loop': loop},
      );
      if (played == true) return;
    } catch (_) {
      // Fall back to Flutter's built-in system sound below.
    }
    await SystemSound.play(
      fallbackAlert ? SystemSoundType.alert : SystemSoundType.click,
    );
  }

  static Future<void> showAlarmNotification({
    required String title,
    required String body,
  }) async {
    try {
      await _channel.invokeMethod<bool>(
        'showAlarmNotification',
        {'title': title, 'body': body},
      );
    } catch (_) {
      // Safe no-op on platforms/tests without native channel.
    }
  }

  static Future<void> stopAlarm() async {
    try {
      await _channel.invokeMethod<bool>('stopAlarm');
    } catch (_) {
      // Safe no-op on platforms/tests without native channel.
    }
  }

  static Future<void> updateStopwatchNotification({
    required bool show,
    bool isRunning = false,
    int elapsedMs = 0,
    int lapCount = 0,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateStopwatchNotification', {
        'show': show,
        'isRunning': isRunning,
        'elapsedMs': elapsedMs,
        'lapCount': lapCount,
      });
    } catch (_) {
      // Safe no-op on platforms/tests without native channel.
    }
  }

  static Future<void> updateTimerNotification({
    required bool show,
    String? timerId,
    String title = 'Timer',
    String note = '',
    bool isRunning = false,
    int remainingMs = 0,
    int extraRunningCount = 0,
  }) async {
    try {
      await _channel.invokeMethod<bool>('updateTimerNotification', {
        'show': show,
        'timerId': timerId,
        'title': title,
        'note': note,
        'isRunning': isRunning,
        'remainingMs': remainingMs,
        'extraRunningCount': extraRunningCount,
      });
    } catch (_) {
      // Safe no-op on platforms/tests without native channel.
    }
  }

  static Future<void> vibrate({int durationMs = 90}) async {
    try {
      final didVibrate = await _channel.invokeMethod<bool>(
        'vibrate',
        {'durationMs': durationMs},
      );
      if (didVibrate == true) return;
    } catch (_) {
      // Fall back to HapticFeedback below.
    }
    if (durationMs >= 140) {
      await HapticFeedback.heavyImpact();
    } else if (durationMs >= 70) {
      await HapticFeedback.mediumImpact();
    } else {
      await HapticFeedback.lightImpact();
    }
  }
}
