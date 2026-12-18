import 'dart:math' as math;

import '../data/frequencies.dart';
import 'band_energy.dart';

/// Un paso de la sesión guiada.
class SessionStep {
  const SessionStep({required this.item, required this.duration, required this.needDb});

  final FrequencyItem item;
  final Duration duration;

  /// Cuántos dB está su banda por debajo de la media del ambiente (0 = no falta).
  final double needDb;
}

/// Sesión guiada: todas las frecuencias, ordenadas y con tiempo asignado.
class SessionPlan {
  const SessionPlan({required this.steps, required this.fromScan});

  final List<SessionStep> steps;

  /// false si no se pudo escanear (reparto uniforme).
  final bool fromScan;

  Duration get total => steps.fold(Duration.zero, (a, s) => a + s.duration);
}

/// Crea una sesión con todas las [items] repartidas en [total].
///
/// Con el escaneo ([bandDb], nivel por banda de 1/3 de octava) se calcula cuánto
/// "falta" cada frecuencia: los dB que su banda está por debajo de la media de
/// las bandas entre 50 Hz y 12,5 kHz (referencia de ruido rosa). La mitad del
/// tiempo se reparte por igual y la otra mitad en proporción a lo que falta;
/// las más necesarias suenan primero. Las binaurales (por debajo del rango
/// audible, sin relación con el espectro del ambiente) cierran la sesión de
/// mayor a menor frecuencia, para terminar en las más lentas.
SessionPlan planSession({
  required List<FrequencyItem> items,
  required Duration total,
  List<double>? bandDb,
}) {
  final hasScan = bandDb != null && bandDb.length == iso266ThirdOctave.length;
  double? reference;
  if (hasScan) {
    var sum = 0.0;
    var n = 0;
    for (var i = 0; i < iso266ThirdOctave.length; i++) {
      final c = iso266ThirdOctave[i];
      if (c >= 50 && c <= 12500) {
        sum += bandDb[i];
        n++;
      }
    }
    reference = sum / n;
    // Ambiente en silencio total: no hay nada que medir.
    if (bandDb.reduce(math.max) < -110) reference = null;
  }

  double need(FrequencyItem item) {
    if (reference == null || item.binaural) return 0;
    final band = _nearestBand(item.hz);
    return math.max(0, reference - bandDb![band]);
  }

  final audible = [for (final f in items.where((f) => !f.binaural)) (f, need(f))];
  audible.sort((a, b) => b.$2.compareTo(a.$2));
  final binaural = items.where((f) => f.binaural).toList()..sort((a, b) => b.hz.compareTo(a.hz));

  final totalSec = total.inSeconds;
  final n = items.length;
  final weightSum = audible.fold(0.0, (a, e) => a + e.$2);
  final base = weightSum > 0 ? totalSec * 0.5 / n : totalSec / n;
  final pool = weightSum > 0 ? totalSec - base * n : 0.0;

  final steps = <SessionStep>[];
  var assigned = 0;
  void add(FrequencyItem item, double needDb, double seconds) {
    final s = seconds.round();
    assigned += s;
    steps.add(
      SessionStep(
        item: item,
        duration: Duration(seconds: s),
        needDb: needDb,
      ),
    );
  }

  for (final (item, needDb) in audible) {
    add(item, needDb, base + (weightSum > 0 ? pool * needDb / weightSum : 0));
  }
  for (final item in binaural) {
    add(item, 0, base);
  }

  // Corrige el redondeo para que la sesión dure exactamente [total].
  if (steps.isNotEmpty && assigned != totalSec) {
    final first = steps.first;
    steps[0] = SessionStep(
      item: first.item,
      duration: first.duration + Duration(seconds: totalSec - assigned),
      needDb: first.needDb,
    );
  }
  return SessionPlan(steps: steps, fromScan: reference != null);
}

int _nearestBand(double hz) {
  var best = 0;
  var bestDist = double.infinity;
  for (var i = 0; i < iso266ThirdOctave.length; i++) {
    final d = (math.log(hz / iso266ThirdOctave[i])).abs();
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}
