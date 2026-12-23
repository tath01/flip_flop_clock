import 'package:flip_clock_app/main.dart';
import 'package:flip_clock_app/models/app_settings.dart';
import 'package:flip_clock_app/models/multi_timer_manager.dart';
import 'package:flip_clock_app/models/timer_preset.dart';
import 'package:flip_clock_app/widgets/flip_card.dart';
import 'package:flip_clock_app/widgets/flip_time_display.dart';
import 'package:flip_clock_app/widgets/stopwatch_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppSettings serializes and restores customization values', () {
    final settings = AppSettings();
    settings.applyThemePreset(kThemePresets[3]);
    settings.setBorderRadius(26);
    settings.setHingeStyle(FlipHingeStyle.rivets);
    settings.setFontStyle(DigitFontStyle.monoTech);
    settings.setDigitGlow(true);
    settings.setAutoHideZeroHours(true);
    settings.setUse24Hour(false);

    final raw = settings.toJsonString();
    final restored = AppSettings()..loadFromJsonString(raw);

    expect(restored.activeThemeId, kThemePresets[3].id);
    expect(restored.borderRadius, 26);
    expect(restored.hingeStyle, FlipHingeStyle.rivets);
    expect(restored.fontStyle, DigitFontStyle.monoTech);
    expect(restored.digitGlow, isTrue);
    expect(restored.autoHideZeroHours, isTrue);
    expect(restored.use24Hour, isFalse);
  });

  test('TimerStore persists presets with notes', () {
    final store = TimerStore(initial: []);
    store.addPreset(
      const TimerPreset(
        id: 't1',
        title: 'Brew Oolong',
        durationSeconds: 210,
        note: 'First steep at 90C',
        colorValue: 0xFFE5A448,
      ),
    );
    expect(store.presets.length, 1);

    final restored = TimerStore(initial: [])
      ..loadFromJsonString(store.toJsonString());
    expect(restored.presets.single.title, 'Brew Oolong');
    expect(restored.presets.single.note, 'First steep at 90C');
    expect(restored.presets.single.formattedDuration, '03:30');
  });

  testWidgets('Minutes and seconds grow when hours disappear into background',
      (tester) async {
    final settings = AppSettings();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: FlipTimeDisplay(
              hours: 1,
              minutes: 0,
              seconds: 0,
              settings: settings,
              showHours: true,
              showMinutes: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final withHoursCards =
        tester.widgetList<FlipCard>(find.byType(FlipCard)).toList();
    expect(withHoursCards.length, 3);
    final minuteWidthWithHours = withHoursCards[1].width;

    // Now hours drop to 0 -> disappear into background
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: FlipTimeDisplay(
              hours: 0,
              minutes: 59,
              seconds: 59,
              settings: settings,
              showHours: false,
              showMinutes: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final withoutHoursCards =
        tester.widgetList<FlipCard>(find.byType(FlipCard)).toList();
    expect(withoutHoursCards.length, 2);
    final minuteWidthWithoutHours = withoutHoursCards[0].width;

    expect(minuteWidthWithoutHours, greaterThan(minuteWidthWithHours));
  });

  testWidgets('FlipClockApp navigates Clock, Stopwatch, Timer, and Customize',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings();
    final timerStore = TimerStore();

    await tester.pumpWidget(
      FlipClockApp(settings: settings, timerStore: timerStore),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Clock'), findsOneWidget);
    expect(find.text('Stopwatch'), findsOneWidget);
    expect(find.text('Timer'), findsOneWidget);

    // Mode switcher is dead-center and Customize button is pinned right
    final pillCenter =
        tester.getCenter(find.byKey(const ValueKey('mode_switcher_pill'))).dx;
    expect(pillCenter, closeTo(1280 / 2, 1.0));
    final customizeRight =
        tester.getTopRight(find.byKey(const ValueKey('customize_button'))).dx;
    expect(customizeRight, closeTo(1280 - 16, 1.0));

    // Switch to Stopwatch
    await tester.tap(find.text('Stopwatch'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Lap'), findsOneWidget);

    // Switch to Timer
    await tester.tap(find.text('Timer'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SAVED TIMERS'), findsOneWidget);
    expect(find.text('Deep Focus'), findsOneWidget);

    // Open Customize side panel
    await tester.tap(find.text('Customize'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('CURATED THEMES'), findsOneWidget);
    expect(find.text('Box'), findsOneWidget);
    expect(find.text('Numbers'), findsWidgets);
    expect(find.text('Flip Box Surface'), findsOneWidget);
  });

  testWidgets('Phone portrait layout renders without overflow across modes',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings();
    final timerStore = TimerStore();

    await tester.pumpWidget(
      FlipClockApp(settings: settings, timerStore: timerStore),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final phonePillCenter =
        tester.getCenter(find.byKey(const ValueKey('mode_switcher_pill'))).dx;
    expect(phonePillCenter, closeTo(390 / 2, 1.0));
    final phoneCustomizeRight =
        tester.getTopRight(find.byKey(const ValueKey('customize_button'))).dx;
    expect(phoneCustomizeRight, closeTo(390 - 16, 1.0));

    // Tap Stopwatch icon tab (compact mobile top bar)
    await tester.tap(find.byIcon(Icons.timer_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Start'), findsOneWidget);

    // Tap Timer icon tab
    await tester.tap(find.byIcon(Icons.hourglass_bottom_rounded));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SAVED TIMERS'), findsOneWidget);

    // Open mobile bottom sheet customize panel
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('CURATED THEMES'), findsOneWidget);
  });

  testWidgets('Phone landscape desk layout renders without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings();
    final timerStore = TimerStore();

    await tester.pumpWidget(
      FlipClockApp(settings: settings, timerStore: timerStore),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final landPillCenter =
        tester.getCenter(find.byKey(const ValueKey('mode_switcher_pill'))).dx;
    expect(landPillCenter, closeTo(844 / 2, 1.0));
    final landCustomizeRight =
        tester.getTopRight(find.byKey(const ValueKey('customize_button'))).dx;
    expect(landCustomizeRight, closeTo(844 - 16, 1.0));

    await tester.tap(find.text('Stopwatch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Start'), findsOneWidget);

    await tester.tap(find.text('Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Start'), findsOneWidget);
  });

  test('MultiTimerManager runs multiple timers concurrently', () {
    final mgr = MultiTimerManager(
      initialSeconds: 600,
      initialTitle: 'Focus',
      initialPresetId: 'p1',
    );
    addTearDown(mgr.dispose);

    mgr.start(mgr.selectedId);
    expect(mgr.runningCount, 1);

    mgr.launchPreset(
      const TimerPreset(
        id: 'p2',
        title: 'Tea',
        durationSeconds: 180,
      ),
      autoStart: true,
    );
    expect(mgr.timers.length, 2);
    expect(mgr.runningCount, 2);
    expect(mgr.selected.title, 'Tea');

    // Switching back to Focus keeps Tea running
    final focusTimer = mgr.timers.firstWhere((t) => t.title == 'Focus');
    mgr.selectTimer(focusTimer.instanceId);
    expect(mgr.selected.title, 'Focus');
    expect(mgr.runningCount, 2);

    // Pause all and resume all
    mgr.pauseAll();
    expect(mgr.runningCount, 0);
    mgr.resumeAll();
    expect(mgr.runningCount, 2);

    // Remove one timer keeps the other running
    mgr.removeTimer(focusTimer.instanceId);
    expect(mgr.timers.length, 1);
    expect(mgr.selected.title, 'Tea');
    expect(mgr.runningCount, 1);
  });

  testWidgets('TimerView displays Active strip when running multiple timers',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings();
    final timerStore = TimerStore();

    await tester.pumpWidget(
      FlipClockApp(settings: settings, timerStore: timerStore),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Tap first preset: loads onto the big clock WITHOUT auto-starting
    await tester.tap(find.text('Deep Focus'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Start'), findsOneWidget);

    // Explicitly press Start on the loaded timer
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Pause'), findsOneWidget);

    // Tap second preset: loads alongside while Deep Focus keeps running
    await tester.tap(find.text('Short Break'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('ACTIVE (2)'), findsOneWidget);
    expect(find.text('· 1 running'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);

    // Press Start on Short Break too -> now both are running
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('· 2 running'), findsOneWidget);
    expect(find.text('Pause all'), findsOneWidget);
    expect(find.text('Timer (2)'), findsOneWidget);

    // Expand one active timer into fullscreen view, then collapse back
    await tester.tap(find.byIcon(Icons.open_in_full_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.close_fullscreen_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_fullscreen_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ACTIVE (2)'), findsOneWidget);

    // Cleanly pause timers before test teardown
    await tester.tap(find.text('Pause all'));
    await tester.pump();
  });

  testWidgets('Tapping the flip clock in Timer mode opens Set Duration dialog',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settings = AppSettings();
    final timerStore = TimerStore();

    await tester.pumpWidget(
      FlipClockApp(settings: settings, timerStore: timerStore),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Tap directly on the flip clock display
    await tester.tap(find.byType(FlipTimeDisplay));
    await tester.pumpAndSettle();

    expect(find.text('Set Duration'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('Colon brighten and dim are mathematically symmetrical',
      (tester) async {
    final settings = AppSettings()..setFlipSpeed(FlipSpeed.classic); // 420ms

    Widget buildDisplay(int sec) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 400,
              child: FlipTimeDisplay(
                hours: 12,
                minutes: 30,
                seconds: sec,
                settings: settings,
                isBlinking: true,
              ),
            ),
          ),
        );

    double dotAlpha() {
      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .where((c) =>
              c.decoration is BoxDecoration &&
              (c.decoration as BoxDecoration).shape == BoxShape.circle)
          .toList();
      final color = (containers.first.decoration as BoxDecoration).color!;
      return color.a;
    }

    await tester.pumpWidget(buildDisplay(10));
    await tester.pump();

    // Trigger next second -> starts dimming from 0.20, rises smoothly over 420ms
    await tester.pumpWidget(buildDisplay(11));
    await tester.pump();
    expect(dotAlpha(), closeTo(0.20, 0.02));

    // Midpoint of rise (210ms)
    await tester.pump(const Duration(milliseconds: 210));
    final risingMid = dotAlpha();
    expect(risingMid, closeTo(0.60, 0.04));

    // Peak at exact flip completion (420ms)
    await tester.pump(const Duration(milliseconds: 210));
    expect(dotAlpha(), closeTo(1.0, 0.02));

    // Midpoint of fall (420ms + 210ms) matches midpoint of rise symmetrically!
    await tester.pump(const Duration(milliseconds: 210));
    final fallingMid = dotAlpha();
    expect(fallingMid, closeTo(risingMid, 0.03));

    // End of fall (420ms + 420ms) returns smoothly to dim (0.20)
    await tester.pump(const Duration(milliseconds: 210));
    expect(dotAlpha(), closeTo(0.20, 0.02));
  });

  test('Legacy persisted autoStartSavedTimer true migrates cleanly to false', () {
    final restored = AppSettings()
      ..loadFromJsonString('{"autoStartSavedTimer": true, "borderRadius": 24}');
    expect(restored.autoStartSavedTimer, isFalse);
    expect(restored.borderRadius, 24);
  });

  test('Timer reset plays system sound + vibrates and stopwatch lap vibrates',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.flipclock.flip_clock_app/system');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final mgr = MultiTimerManager(initialSeconds: 60, initialTitle: 'Test');
    addTearDown(mgr.dispose);
    mgr.reset(
      mgr.selectedId,
      playSound: true,
      haptic: true,
      systemSoundId: 'content://media/internal/audio/media/1',
    );
    await Future<void>.delayed(Duration.zero);
    expect(calls, contains('playSystemSound'));
    expect(calls, contains('vibrate'));

    calls.clear();
    final sw = StopwatchController();
    sw.toggle(playSound: false, haptic: false);
    sw.lap(playSound: false, haptic: true);
    await Future<void>.delayed(Duration.zero);
    expect(calls, contains('vibrate'));
    sw.reset(playSound: false, haptic: false);
  });

  test('Delimiter color persists independently and Dismiss stops alarm',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.flipclock.flip_clock_app/system');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final settings = AppSettings()
      ..setAccentColor(const Color(0xFF38BDF8))
      ..setDelimiterColor(const Color(0xFFF43F5E));
    final restored = AppSettings()..loadFromJsonString(settings.toJsonString());
    expect(restored.hasCustomDelimiterColor, isTrue);
    expect(restored.delimiterColor, const Color(0xFFF43F5E));
    expect(restored.accentColor, const Color(0xFF38BDF8));

    final mgr = MultiTimerManager(initialSeconds: 30, initialTitle: 'Alarm');
    addTearDown(mgr.dispose);
    mgr.dismissCompleted(mgr.selectedId, haptic: false);
    await Future<void>.delayed(Duration.zero);
    expect(calls, contains('stopAlarm'));
  });

  test('Reset silences ringing alarm instead of replaying sound', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.flipclock.flip_clock_app/system');
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final mgr = MultiTimerManager(initialSeconds: 1, initialTitle: 'Done');
    addTearDown(mgr.dispose);
    mgr.start(mgr.selectedId, playSound: true, haptic: false);
    await Future<void>.delayed(const Duration(milliseconds: 1150));
    mgr.syncNow(playSound: true, haptic: false);
    expect(mgr.selected.isCompleted, isTrue);

    calls.clear();
    mgr.reset(mgr.selectedId, playSound: true, haptic: false);
    await Future<void>.delayed(Duration.zero);
    expect(calls, contains('stopAlarm'));
    expect(calls, isNot(contains('playSystemSound')));
    expect(mgr.selected.isCompleted, isFalse);
  });

  test('Seconds grow when minutes fade to 00 with default settings', () {
    final settings = AppSettings();
    expect(settings.autoHideZeroHours, isTrue);
    expect(settings.autoHideZeroMinutes, isTrue);
  });

  testWidgets('Minutes fade out and seconds enlarge when minutes hit 00',
      (tester) async {
    final settings = AppSettings();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: FlipTimeDisplay(
              hours: 0,
              minutes: 1,
              seconds: 0,
              settings: settings,
              showHours: false,
              showMinutes: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final withMinutes =
        tester.widgetList<FlipCard>(find.byType(FlipCard)).toList();
    expect(withMinutes.length, 2);
    final secWidthWithMinutes = withMinutes[1].width;

    // Minutes hit 00 -> fade into background and seconds expand
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 400,
            child: FlipTimeDisplay(
              hours: 0,
              minutes: 0,
              seconds: 59,
              settings: settings,
              showHours: false,
              showMinutes: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final secondsOnly =
        tester.widgetList<FlipCard>(find.byType(FlipCard)).toList();
    expect(secondsOnly.length, 1);
    expect(secondsOnly.first.width, greaterThan(secWidthWithMinutes));
  });

  testWidgets('Running stopwatch and timer publish live notifications',
      (tester) async {
    const channel = MethodChannel('com.flipclock.flip_clock_app/system');
    final swNotifs = <Map<dynamic, dynamic>>[];
    final timerNotifs = <Map<dynamic, dynamic>>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'updateStopwatchNotification' && call.arguments is Map) {
        swNotifs.add(Map<dynamic, dynamic>.from(call.arguments as Map));
      } else if (call.method == 'updateTimerNotification' &&
          call.arguments is Map) {
        timerNotifs.add(Map<dynamic, dynamic>.from(call.arguments as Map));
      }
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      FlipClockApp(settings: AppSettings(), timerStore: TimerStore()),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Start stopwatch -> live notification shown
    await tester.tap(find.text('Stopwatch'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(swNotifs.isNotEmpty, isTrue);
    expect(swNotifs.last['show'], isTrue);
    expect(swNotifs.last['isRunning'], isTrue);

    // Reset stopwatch -> live notification cancelled
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(swNotifs.last['show'], isFalse);

    // Start timer -> live countdown notification shown
    await tester.tap(find.text('Timer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds: 150));

    expect(timerNotifs.isNotEmpty, isTrue);
    expect(timerNotifs.last['show'], isTrue);
    expect(timerNotifs.last['isRunning'], isTrue);
    expect(timerNotifs.last['remainingMs'], greaterThan(0));

    // Reset timer -> live countdown notification cancelled
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(timerNotifs.last['show'], isFalse);
  });
}
