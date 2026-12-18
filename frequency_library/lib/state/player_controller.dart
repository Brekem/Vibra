import 'dart:async';

import 'package:flutter/foundation.dart';

import '../analysis/session_planner.dart';
import '../data/frequencies.dart';
import '../services/app_prefs.dart';
import '../services/audio_engine.dart';

/// Estado de reproducción compartido por toda la app.
class PlayerController extends ChangeNotifier {
  PlayerController({required this.engine, required AppPrefs prefs})
    : _prefs = prefs,
      _volume = prefs.volume,
      _timerMinutes = prefs.timerMinutes,
      _favorites = prefs.favorites {
    engine.onHeadphonesChanged = _onHeadphonesChanged;
    engine.onStopRequested = stop;
  }

  /// Opciones del temporizador en minutos (0 = sin límite).
  static const timerOptions = [5, 10, 15, 30, 60, 0];

  final AudioEngine engine;
  final AppPrefs _prefs;

  FrequencyItem? _current;
  bool _playing = false;
  bool _headphones = false;
  double _volume;
  int _timerMinutes;
  DateTime? _endsAt;
  Timer? _ticker;
  final Set<String> _favorites;
  String? _message;

  SessionPlan? _session;
  int _stepIndex = 0;
  DateTime? _stepEndsAt;

  FrequencyItem? get current => _current;
  bool get isPlaying => _playing;
  bool get headphonesConnected => _headphones;
  double get volume => _volume;
  int get timerMinutes => _timerMinutes;
  Set<String> get favorites => Set.unmodifiable(_favorites);

  /// Sesión guiada en curso, o null.
  SessionPlan? get session => _playing ? _session : null;
  int get stepIndex => _stepIndex;

  /// Tiempo restante del paso actual de la sesión guiada.
  Duration? get stepRemaining {
    final end = _stepEndsAt;
    if (session == null || end == null) return null;
    final left = end.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Tiempo restante; null si el temporizador es ilimitado o no suena nada.
  /// En una sesión guiada, el tiempo restante de toda la sesión.
  Duration? get remaining {
    final plan = session;
    if (plan != null) {
      var left = stepRemaining ?? Duration.zero;
      for (var i = _stepIndex + 1; i < plan.steps.length; i++) {
        left += plan.steps[i].duration;
      }
      return left;
    }
    final end = _endsAt;
    if (!_playing || end == null) return null;
    final left = end.difference(DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  bool isFavorite(FrequencyItem item) => _favorites.contains(item.id);

  bool isCurrent(FrequencyItem item) => _current?.id == item.id;

  String? takeMessage() {
    final m = _message;
    _message = null;
    return m;
  }

  Future<void> init() async {
    _headphones = await engine.headphonesConnected();
    notifyListeners();
  }

  Future<void> refreshHeadphones() async {
    _headphones = await engine.headphonesConnected();
    notifyListeners();
  }

  void _onHeadphonesChanged(bool connected) {
    final wasConnected = _headphones;
    _headphones = connected;
    // Como los reproductores de música: al quitar los audífonos se detiene,
    // para que el tono no salga de golpe por el altavoz.
    if (wasConnected && !connected && _playing) {
      _message = 'Se desconectaron los audífonos: reproducción detenida.';
      stop();
      return;
    }
    notifyListeners();
  }

  double get _amplitude => _volume * _volume * 0.8;

  Future<void> play(FrequencyItem item) async {
    _session = null; // Reproducir una frecuencia suelta cancela la sesión guiada.
    final wasPlaying = _playing;
    _current = item;
    _playing = true;
    _restartTimer();
    if (wasPlaying) {
      await engine.update(left: item.leftHz, right: item.rightHz, amplitude: _amplitude);
    } else {
      await engine.start(left: item.leftHz, right: item.rightHz, amplitude: _amplitude);
    }
    await engine.startBackground(
      'Reproduciendo ${item.hzLabel}',
      '${item.name} · ${item.category.label}',
    );
    notifyListeners();
  }

  Future<void> togglePlay(FrequencyItem item) => _playing && isCurrent(item) ? stop() : play(item);

  Future<void> stop() async {
    if (!_playing) return;
    _playing = false;
    _session = null;
    _stepEndsAt = null;
    _endsAt = null;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
    await engine.stop();
    await engine.stopBackground();
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    notifyListeners();
    final item = _current;
    if (_playing && item != null) {
      await engine.update(left: item.leftHz, right: item.rightHz, amplitude: _amplitude);
    }
  }

  /// Guarda el volumen cuando el usuario suelta el control.
  Future<void> commitVolume() => _prefs.setVolume(_volume);

  Future<void> setTimerMinutes(int minutes) async {
    _timerMinutes = minutes;
    if (_playing && _session == null) _restartTimer();
    notifyListeners();
    await _prefs.setTimerMinutes(minutes);
  }

  void _restartTimer() {
    _ticker?.cancel();
    _endsAt = _timerMinutes == 0 ? null : DateTime.now().add(Duration(minutes: _timerMinutes));
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = remaining;
      if (left != null && left == Duration.zero) {
        stop();
      } else {
        notifyListeners();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Sesión guiada: reproduce todos los pasos del plan uno tras otro.
  // ---------------------------------------------------------------------------

  Future<void> startSession(SessionPlan plan) async {
    if (plan.steps.isEmpty) return;
    await stop();
    _session = plan;
    _stepIndex = 0;
    final item = plan.steps.first.item;
    _current = item;
    _playing = true;
    _stepEndsAt = DateTime.now().add(plan.steps.first.duration);
    _startSessionTicker();
    await engine.start(left: item.leftHz, right: item.rightHz, amplitude: _amplitude);
    await engine.startBackground(_sessionTitle, _sessionText(item));
    notifyListeners();
  }

  String get _sessionTitle => 'Sesión guiada · ${_stepIndex + 1}/${_session?.steps.length ?? 0}';

  String _sessionText(FrequencyItem item) => '${item.hzLabel} · ${item.name}';

  void _startSessionTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _onSessionTick());
  }

  Future<void> _onSessionTick() async {
    final plan = _session;
    final end = _stepEndsAt;
    if (plan == null || end == null || !_playing) return;
    if (DateTime.now().isBefore(end)) {
      notifyListeners();
      return;
    }
    await skipStep();
  }

  /// Pasa al siguiente paso de la sesión (o la termina si era el último).
  Future<void> skipStep() async {
    final plan = _session;
    if (plan == null || !_playing) return;
    if (_stepIndex + 1 >= plan.steps.length) {
      _message = 'Sesión guiada completada.';
      await stop();
      return;
    }
    _stepIndex++;
    final step = plan.steps[_stepIndex];
    _current = step.item;
    _stepEndsAt = DateTime.now().add(step.duration);
    // El motor desliza la frecuencia suavemente, sin cortes entre pasos.
    await engine.update(left: step.item.leftHz, right: step.item.rightHz, amplitude: _amplitude);
    await engine.updateBackground(_sessionTitle, _sessionText(step.item));
    notifyListeners();
  }

  Future<void> toggleFavorite(FrequencyItem item) async {
    if (!_favorites.remove(item.id)) _favorites.add(item.id);
    notifyListeners();
    await _prefs.setFavorites(_favorites);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    engine.stop();
    engine.stopBackground();
    super.dispose();
  }
}
