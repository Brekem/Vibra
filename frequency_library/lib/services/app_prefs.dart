import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias persistentes: aviso aceptado, favoritas, volumen y temporizador.
class AppPrefs {
  AppPrefs._(this._prefs);

  static const _disclaimerKey = 'disclaimer_accepted_v1';
  static const _favoritesKey = 'favorites';
  static const _volumeKey = 'volume';
  static const _timerKey = 'timer_minutes';

  final SharedPreferences _prefs;

  static Future<AppPrefs> load() async => AppPrefs._(await SharedPreferences.getInstance());

  bool get disclaimerAccepted => _prefs.getBool(_disclaimerKey) ?? false;
  Future<void> acceptDisclaimer() => _prefs.setBool(_disclaimerKey, true);

  Set<String> get favorites => (_prefs.getStringList(_favoritesKey) ?? const []).toSet();
  Future<void> setFavorites(Set<String> ids) => _prefs.setStringList(_favoritesKey, ids.toList());

  double get volume => _prefs.getDouble(_volumeKey) ?? 0.25;
  Future<void> setVolume(double v) => _prefs.setDouble(_volumeKey, v);

  /// Minutos del temporizador; 0 = sin límite.
  int get timerMinutes => _prefs.getInt(_timerKey) ?? 10;
  Future<void> setTimerMinutes(int m) => _prefs.setInt(_timerKey, m);
}
