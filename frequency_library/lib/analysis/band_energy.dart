import 'dart:math' as math;
import 'dart:typed_data';

import 'fft.dart';

/// Frecuencias centrales nominales de bandas de 1/3 de octava (ISO 266).
const iso266ThirdOctave = <double>[
  20, 25, 31.5, 40, 50, 63, 80, 100, 125, 160, 200, 250, 315, 400, 500, 630, //
  800, 1000, 1250, 1600, 2000, 2500, 3150, 4000, 5000, 6300, 8000, 10000, //
  12500, 16000, 20000,
];

/// Analiza audio del micrófono y acumula la energía media por bandas de 1/3
/// de octava. En estas bandas un ruido rosa (espectro "equilibrado") es plano,
/// así que una banda por debajo de la media es una banda que "falta".
class BandEnergyAnalyzer {
  BandEnergyAnalyzer({this.sampleRate = 44100, this.fftSize = 8192, this.hopSize = 4096})
    : _fft = FFT(fftSize),
      _window = hannWindow(fftSize),
      _ring = Float64List(fftSize),
      _re = Float64List(fftSize),
      _im = Float64List(fftSize),
      _lo = Int32List(iso266ThirdOctave.length),
      _hi = Int32List(iso266ThirdOctave.length),
      _sum = Float64List(iso266ThirdOctave.length) {
    var ws = 0.0;
    for (final w in _window) {
      ws += w;
    }
    _windowSum = ws;
    final binHz = sampleRate / fftSize;
    final bins = fftSize ~/ 2;
    final edge = math.pow(2, 1 / 6).toDouble();
    for (var i = 0; i < iso266ThirdOctave.length; i++) {
      final c = iso266ThirdOctave[i];
      final lo = (c / edge / binHz).ceil().clamp(1, bins);
      final hi = (c * edge / binHz).floor().clamp(1, bins);
      _lo[i] = lo;
      _hi[i] = math.max(lo, hi);
    }
  }

  final int sampleRate;
  final int fftSize;
  final int hopSize;
  final FFT _fft;
  final Float64List _window;
  late final double _windowSum;
  final Float64List _ring;
  final Float64List _re;
  final Float64List _im;
  final Int32List _lo;
  final Int32List _hi;
  final Float64List _sum;
  int _pos = 0;
  int _filled = 0;
  int _sinceFrame = 0;
  int _frames = 0;

  /// Nivel RMS del último bloque analizado, en dBFS.
  double levelDb = -120;

  int get frames => _frames;

  void addSamples(List<double> samples) {
    for (final s in samples) {
      _ring[_pos] = s;
      _pos = (_pos + 1) % fftSize;
      if (_filled < fftSize) _filled++;
      if (++_sinceFrame >= hopSize && _filled == fftSize) {
        _sinceFrame = 0;
        _frame();
      }
    }
  }

  void _frame() {
    var mean = 0.0;
    for (final v in _ring) {
      mean += v;
    }
    mean /= fftSize;
    var sq = 0.0;
    for (var i = 0; i < fftSize; i++) {
      final s = _ring[(_pos + i) % fftSize] - mean;
      sq += s * s;
      _re[i] = s * _window[i];
      _im[i] = 0;
    }
    final rms = math.sqrt(sq / fftSize);
    levelDb = rms <= 1e-6 ? -120 : 20 * math.log(rms) / math.ln10;
    _fft.transform(_re, _im);
    for (var b = 0; b < iso266ThirdOctave.length; b++) {
      var p = 0.0;
      for (var k = _lo[b]; k <= _hi[b]; k++) {
        final amp = 2 * math.sqrt(_re[k] * _re[k] + _im[k] * _im[k]) / _windowSum;
        p += amp * amp;
      }
      _sum[b] += p;
    }
    _frames++;
  }

  /// Nivel medio de cada banda (dB), en el orden de [iso266ThirdOctave].
  List<double> get bandDb => List.generate(iso266ThirdOctave.length, (i) {
    final p = _frames == 0 ? 0.0 : _sum[i] / _frames;
    return p <= 1e-24 ? -240.0 : 10 * math.log(p) / math.ln10;
  });
}

/// Convierte bytes PCM 16 bits little-endian en muestras [-1, 1], conservando
/// el byte sobrante si un bloque llega con longitud impar.
class Pcm16Decoder {
  int? _pending;

  List<double> decode(Uint8List bytes) {
    final out = <double>[];
    var i = 0;
    if (_pending != null && bytes.isNotEmpty) {
      out.add(_sample(_pending!, bytes[0]));
      _pending = null;
      i = 1;
    }
    for (; i + 1 < bytes.length; i += 2) {
      out.add(_sample(bytes[i], bytes[i + 1]));
    }
    if (i < bytes.length) _pending = bytes[i];
    return out;
  }

  static double _sample(int lo, int hi) {
    var v = (hi << 8) | lo;
    if (v >= 0x8000) v -= 0x10000;
    return v / 32768.0;
  }
}
