import 'package:flutter/services.dart';

/// Puente con el motor de audio nativo (ver MainActivity.kt): tonos senoidales
/// estéreo, servicio en segundo plano y detección de audífonos.
class AudioEngine {
  static const _channel = MethodChannel('com.brekem.frequency_library/audio');

  void Function(bool connected)? onHeadphonesChanged;
  void Function()? onStopRequested;

  AudioEngine() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'headphonesChanged':
          onHeadphonesChanged?.call(call.arguments == true);
        case 'stopRequested':
          onStopRequested?.call();
      }
    });
  }

  Future<void> start({required double left, required double right, required double amplitude}) =>
      _invoke('start', {'left': left, 'right': right, 'amplitude': amplitude});

  Future<void> update({required double left, required double right, required double amplitude}) =>
      _invoke('update', {'left': left, 'right': right, 'amplitude': amplitude});

  Future<void> stop() => _invoke('stop');

  Future<bool> headphonesConnected() async {
    try {
      return await _channel.invokeMethod<bool>('headphonesConnected') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> startBackground(String title, String text) =>
      _invoke('startService', {'title': title, 'text': text});

  /// Cambia el texto de la notificación sin reiniciar el servicio.
  Future<void> updateBackground(String title, String text) =>
      _invoke('updateService', {'title': title, 'text': text});

  Future<void> stopBackground() => _invoke('stopService');

  /// Mantiene la pantalla encendida (p. ej. mientras se escanea).
  Future<void> keepScreenOn(bool on) => _invoke('keepScreenOn', {'on': on});

  Future<void> _invoke(String method, [Map<String, Object?>? args]) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Sin implementación nativa (pruebas).
    }
  }
}
