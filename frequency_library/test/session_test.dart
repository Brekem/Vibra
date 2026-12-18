import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frequency_library/analysis/ambient_scanner.dart';
import 'package:frequency_library/analysis/band_energy.dart';
import 'package:frequency_library/analysis/session_planner.dart';
import 'package:frequency_library/data/frequencies.dart';
import 'package:frequency_library/services/app_prefs.dart';
import 'package:frequency_library/state/player_controller.dart';
import 'package:frequency_library/ui/app_theme.dart';
import 'package:frequency_library/ui/player_scope.dart';
import 'package:frequency_library/ui/session_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Ambiente "equilibrado" (plano en 1/3 de octava) con un hueco en 528 Hz.
List<double> bandsWithGapAt(double hz, {double gapDb = 30}) {
  final i = iso266ThirdOctave.indexOf(500); // banda ISO más cercana a 528 Hz
  assert(hz > 445 && hz < 561);
  return [for (var b = 0; b < iso266ThirdOctave.length; b++) b == i ? -60 - gapDb : -60];
}

class FakeScanner implements AmbientScanner {
  FakeScanner(this.bands);
  final List<double>? bands;

  @override
  double get levelDb => -40;

  @override
  Future<bool> start() async => true;

  @override
  Future<List<double>?> stop() async => bands;

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('planSession', () {
    test('Incluye las 41 y dura exactamente lo pedido', () {
      for (final minutes in [30, 60, 90]) {
        final plan = planSession(
          items: frequencyLibrary,
          total: Duration(minutes: minutes),
          bandDb: bandsWithGapAt(528),
        );
        expect(plan.steps, hasLength(41));
        expect(plan.steps.map((s) => s.item.id).toSet(), hasLength(41));
        expect(plan.total, Duration(minutes: minutes));
      }
    });

    test('Lo que falta en el ambiente suena primero y más tiempo', () {
      final plan = planSession(
        items: frequencyLibrary,
        total: const Duration(minutes: 60),
        bandDb: bandsWithGapAt(528),
      );
      expect(plan.fromScan, isTrue);
      // Solo falta la banda de 500 Hz (447–562 Hz): 528 Hz y 555 Hz.
      final first = plan.steps.first;
      expect(first.item.hz, anyOf(528, 555));
      expect(first.needDb, greaterThan(25));
      final f528 = plan.steps.firstWhere((s) => s.item.hz == 528);
      final f174 = plan.steps.firstWhere((s) => s.item.hz == 174);
      expect(f528.duration, greaterThan(f174.duration * 5));
    });

    test('Las binaurales cierran la sesión, de la más rápida a la más lenta', () {
      final plan = planSession(
        items: frequencyLibrary,
        total: const Duration(minutes: 60),
        bandDb: bandsWithGapAt(528),
      );
      final tail = plan.steps.skip(32).map((s) => s.item.hz).toList();
      expect(tail, [40, 14, 10, 7.83, 6, 4, 3, 2, 1]);
      expect(plan.steps.take(32).any((s) => s.item.binaural), isFalse);
    });

    test('Sin escaneo o en silencio total: mismo tiempo para todas', () {
      for (final bands in [null, List.filled(iso266ThirdOctave.length, -240.0)]) {
        final plan = planSession(
          items: frequencyLibrary,
          total: const Duration(minutes: 41),
          bandDb: bands,
        );
        expect(plan.fromScan, isFalse);
        expect(plan.steps.every((s) => s.duration == const Duration(minutes: 1)), isTrue);
      }
    });
  });

  group('Reproducción de la sesión', () {
    late FakeAudioEngine engine;
    late PlayerController player;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      engine = FakeAudioEngine();
      player = PlayerController(engine: engine, prefs: await AppPrefs.load());
    });

    tearDown(() => player.dispose());

    SessionPlan shortPlan() => SessionPlan(
      fromScan: true,
      steps: [
        for (final hz in [528.0, 432.0])
          SessionStep(
            item: frequencyLibrary.firstWhere((f) => f.hz == hz),
            duration: const Duration(seconds: 1),
            needDb: 0,
          ),
      ],
    );

    test('Avanza paso a paso sin cortar el audio y termina sola', () async {
      await player.startSession(shortPlan());
      expect(player.session, isNotNull);
      expect(engine.left, 528);
      expect(player.remaining!.inMilliseconds, greaterThan(1500));

      await Future<void>.delayed(const Duration(milliseconds: 2100));
      expect(player.stepIndex, 1);
      expect(engine.left, 432);
      expect(engine.calls, contains('update'));
      expect(engine.calls.where((c) => c == 'start'), hasLength(1));
      expect(engine.calls, contains('notify:Sesión guiada · 2/2'));

      await Future<void>.delayed(const Duration(milliseconds: 1500));
      expect(player.isPlaying, isFalse);
      expect(player.session, isNull);
      expect(player.takeMessage(), 'Sesión guiada completada.');
    });

    test('Reproducir una frecuencia suelta cancela la sesión', () async {
      await player.startSession(shortPlan());
      await player.play(frequencyLibrary.first);
      expect(player.session, isNull);
      expect(player.isPlaying, isTrue);
    });
  });

  testWidgets('Pantalla: escanear, ver el plan y comenzar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final engine = FakeAudioEngine()..headphones = true;
    final player = PlayerController(engine: engine, prefs: await AppPrefs.load());
    await player.init();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      PlayerScope(
        controller: player,
        child: MaterialApp(
          theme: buildTheme(),
          home: SessionScreen(
            scanner: FakeScanner(bandsWithGapAt(528)),
            scanDuration: const Duration(milliseconds: 300),
          ),
        ),
      ),
    );
    expect(find.text('Sesión guiada'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Escanear mi ambiente'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Escanear mi ambiente'));
    await tester.pump();
    expect(find.text('Escuchando tu ambiente…'), findsOneWidget);
    expect(engine.calls, contains('screen:true'));

    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tu sesión · 60 min · 41 frecuencias'), findsOneWidget);
    expect(find.textContaining('Lo que más falta en tu ambiente'), findsOneWidget);
    expect(engine.calls, contains('screen:false'));

    await tester.tap(find.text('Comenzar sesión'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(player.session, isNotNull);
    expect(find.text('Paso 1 de 41'), findsOneWidget);

    await player.stop();
    await tester.pumpAndSettle();
    player.dispose();
  });
}
