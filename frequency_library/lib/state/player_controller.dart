import 'dart:async';

import 'package:flutter/foundation.dart';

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

  FrequencyItem? get current => _current;
  bool get isPlaying => _playing;
  bool get headphonesConnected => _headphones;
  double get volume => _volume;
  int get timerMinutes => _timerMinutes;
  Set<String> get favorites => Set.unmodifiable(_favorites);

  /// Tiempo restante; null si el temporizador es ilimitado o no suena nada.
  Duration? get remaining {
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
    if (_playing) _restartTimer();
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
