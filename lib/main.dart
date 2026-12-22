import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'models/app_settings.dart';
import 'models/timer_preset.dart';
import 'screens/flip_clock_shell.dart';
import 'storage/app_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = AppStorage();
  await storage.init();

  final settings = AppSettings();
  final timerStore = TimerStore();
  storage.loadInto(settings: settings, timerStore: timerStore);

  settings.addListener(() {
    storage.saveSettings(settings);
  });
  timerStore.addListener(() {
    storage.savePresets(timerStore);
  });

  runApp(FlipClockApp(settings: settings, timerStore: timerStore));
}

class FlipClockApp extends StatelessWidget {
  const FlipClockApp({
    super.key,
    required this.settings,
    required this.timerStore,
  });

  final AppSettings settings;
  final TimerStore timerStore;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final isLight = settings.isLightBackground;
        return MaterialApp(
          title: 'Flip Flop Clock',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: isLight ? Brightness.light : Brightness.dark,
            fontFamily:
                defaultTargetPlatform == TargetPlatform.android ? 'sans-serif' : null,
            scaffoldBackgroundColor: settings.backgroundColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.accentColor,
              brightness: isLight ? Brightness.light : Brightness.dark,
            ),
          ),
          home: FlipClockShell(
            settings: settings,
            timerStore: timerStore,
          ),
        );
      },
    );
  }
}
