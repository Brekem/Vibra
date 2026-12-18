import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/app_prefs.dart';
import 'services/audio_engine.dart';
import 'state/player_controller.dart';
import 'ui/app_theme.dart';
import 'ui/home_screen.dart';
import 'ui/onboarding_screen.dart';
import 'ui/player_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await AppPrefs.load();
  final player = PlayerController(engine: AudioEngine(), prefs: prefs);
  await player.init();
  runApp(FrequencyLibraryApp(prefs: prefs, player: player));
}

class FrequencyLibraryApp extends StatelessWidget {
  const FrequencyLibraryApp({super.key, required this.prefs, required this.player});

  final AppPrefs prefs;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return PlayerScope(
      controller: player,
      child: MaterialApp(
        title: 'Frequency Library',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: prefs.disclaimerAccepted ? const HomeScreen() : OnboardingScreen(prefs: prefs),
      ),
    );
  }
}
