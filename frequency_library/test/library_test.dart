import 'package:flutter_test/flutter_test.dart';
import 'package:frequency_library/data/frequencies.dart';
import 'package:frequency_library/services/app_prefs.dart';
import 'package:frequency_library/state/player_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  test('La biblioteca tiene las 41 frecuencias, sin duplicados', () {
    expect(frequencyLibrary, hasLength(41));
    expect(frequencyLibrary.map((f) => f.id).toSet(), hasLength(41));
    final byCategory = {
      for (final c in FrequencyCategory.values)
        c: frequencyLibrary.where((f) => f.category == c).length,
    };
    expect(byCategory, {
      FrequencyCategory.solfeggio: 9,
      FrequencyCategory.tuning: 2,
      FrequencyCategory.numerology: 9,
      FrequencyCategory.planetary: 8,
      FrequencyCategory.brainwave: 9,
      FrequencyCategory.rife: 4,
    });
  });

  test('Las de ondas cerebrales son binaurales sobre 200 Hz', () {
    final schumann = frequencyLibrary.firstWhere((f) => f.hz == 7.83);
    expect(schumann.binaural, isTrue);
    expect(schumann.leftHz, 200);
    expect(schumann.rightHz, closeTo(207.83, 1e-9));
    final f528 = frequencyLibrary.firstWhere((f) => f.hz == 528);
    expect(f528.binaural, isFalse);
    expect(f528.leftHz, 528);
    expect(f528.rightHz, 528);
    // Todo lo no binaural debe ser audible (>= 20 Hz).
    for (final f in frequencyLibrary.where((f) => !f.binaural)) {
      expect(f.hz, greaterThanOrEqualTo(20));
    }
  });

  group('PlayerController', () {
    late FakeAudioEngine engine;
    late PlayerController player;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      engine = FakeAudioEngine();
      player = PlayerController(engine: engine, prefs: await AppPrefs.load());
      await player.init();
    });

    tearDown(() => player.dispose());

    test('Reproduce, cambia de frecuencia sin cortar y se detiene', () async {
      final f528 = frequencyLibrary.firstWhere((f) => f.hz == 528);
      final alpha = frequencyLibrary.firstWhere((f) => f.hz == 10);
      await player.play(f528);
      expect(player.isPlaying, isTrue);
      expect(engine.calls.first, 'start');
      expect(engine.left, 528);
      await player.play(alpha);
      expect(engine.calls, contains('update'));
      expect((engine.left, engine.right), (200, 210));
      await player.stop();
      expect(player.isPlaying, isFalse);
      expect(engine.calls, containsAll(['stop', 'service:stop']));
    });

    test('Se detiene al desconectar los audífonos', () async {
      engine.headphones = true;
      await player.refreshHeadphones();
      await player.play(frequencyLibrary.first);
      engine.onHeadphonesChanged!(false);
      await Future<void>.delayed(Duration.zero);
      expect(player.isPlaying, isFalse);
      expect(player.takeMessage(), contains('audífonos'));
    });

    test('El botón Detener de la notificación para la reproducción', () async {
      await player.play(frequencyLibrary.first);
      engine.onStopRequested!();
      await Future<void>.delayed(Duration.zero);
      expect(player.isPlaying, isFalse);
    });

    test('Favoritas, volumen y temporizador se guardan', () async {
      final item = frequencyLibrary[4];
      await player.toggleFavorite(item);
      await player.setVolume(0.5);
      await player.commitVolume();
      await player.setTimerMinutes(30);
      final prefs = await AppPrefs.load();
      expect(prefs.favorites, {item.id});
      expect(prefs.volume, 0.5);
      expect(prefs.timerMinutes, 30);
      await player.play(item);
      expect(player.remaining!.inMinutes, 29);
      await player.setTimerMinutes(0);
      expect(player.remaining, isNull);
    });
  });
}
