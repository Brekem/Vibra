import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'band_energy.dart';

/// Escucha el ambiente con el micrófono y mide la energía por bandas.
class AmbientScanner {
  AmbientScanner({AudioRecorder? recorder}) : _recorderOverride = recorder;

  static const int sampleRate = 44100;

  final AudioRecorder? _recorderOverride;
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _sub;
  BandEnergyAnalyzer? _analyzer;
  final _decoder = Pcm16Decoder();

  /// Nivel actual del micrófono en dBFS (para el medidor).
  double get levelDb => _analyzer?.levelDb ?? -120;

  /// Empieza a escuchar. Devuelve false si no hay permiso de micrófono.
  Future<bool> start() async {
    final recorder = _recorder ??= _recorderOverride ?? AudioRecorder();
    if (!await recorder.hasPermission()) return false;
    _analyzer = BandEnergyAnalyzer(sampleRate: sampleRate);
    final stream = await recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
        autoGain: false,
        echoCancel: false,
        noiseSuppress: false,
        audioInterruption: AudioInterruptionMode.none,
        androidConfig: AndroidRecordConfig(
          // Fuente sin control automático de ganancia ni supresión de ruido.
          audioSource: AndroidAudioSource.voiceRecognition,
          manageBluetooth: false,
        ),
      ),
    );
    _sub = stream.listen((bytes) => _analyzer?.addSamples(_decoder.decode(bytes)));
    return true;
  }

  /// Deja de escuchar y devuelve el nivel medio por banda (null sin datos).
  Future<List<double>?> stop() async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _recorder?.stop();
    } catch (_) {
      // Ya estaba detenido.
    }
    final analyzer = _analyzer;
    _analyzer = null;
    if (analyzer == null || analyzer.frames == 0) return null;
    return analyzer.bandDb;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder?.dispose();
  }
}
