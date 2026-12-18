import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frequency_library/main.dart';
import 'package:frequency_library/services/app_prefs.dart';
import 'package:frequency_library/state/player_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  testWidgets('Aviso obligatorio, pantalla de audífonos y biblioteca', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await AppPrefs.load();
    final engine = FakeAudioEngine();
    final player = PlayerController(engine: engine, prefs: prefs);
    await tester.pumpWidget(FrequencyLibraryApp(prefs: prefs, player: player));

    // 1. Aviso: el botón está desactivado hasta marcar la casilla.
    expect(find.text('Antes de empezar'), findsOneWidget);
    final accept = find.widgetWithText(FilledButton, 'Aceptar y continuar');
    expect(tester.widget<FilledButton>(accept).onPressed, isNull);
    await tester.tap(find.text('He leído y entiendo este aviso'));
    await tester.pump();
    expect(tester.widget<FilledButton>(accept).onPressed, isNotNull);
    await tester.tap(accept);
    await tester.pumpAndSettle();
    expect(prefs.disclaimerAccepted, isTrue);

    // 2. Ponte los audífonos.
    expect(find.text('Ponte tus audífonos'), findsOneWidget);
    await tester.tap(find.text('Empezar'));
    await tester.pumpAndSettle();

    // 3. Biblioteca.
    expect(find.text('Frequency Library'), findsWidgets);
    expect(find.text('Sesión guiada'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Solfeggio 174'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Solfeggio 174'), findsOneWidget);

    // Sin audífonos, al reproducir pide ponérselos.
    await tester.tap(find.byTooltip('Reproducir 174 Hz'));
    await tester.pumpAndSettle();
    expect(find.text('Ya me los puse'), findsOneWidget);
    await tester.tap(find.text('Ya me los puse'));
    await tester.pumpAndSettle();
    expect(player.isPlaying, isTrue);
    expect(engine.left, 174);
    expect(find.textContaining('Tiempo restante'), findsOneWidget);

    await player.stop();
    await tester.pumpAndSettle();
    player.dispose();
  });

  testWidgets('Si ya aceptó el aviso entra directo a la biblioteca', (tester) async {
    SharedPreferences.setMockInitialValues({'disclaimer_accepted_v1': true});
    final prefs = await AppPrefs.load();
    final player = PlayerController(engine: FakeAudioEngine(), prefs: prefs);
    await tester.pumpWidget(FrequencyLibraryApp(prefs: prefs, player: player));
    expect(find.text('Antes de empezar'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Solfeggio 174'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Solfeggio 174'), findsOneWidget);
    player.dispose();
  });
}
