import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/frequencies.dart';

/// Visualización animada de la onda: anillos que pulsan y una senoidal cuya
/// densidad crece con la frecuencia. En binaurales dibuja una onda por oído.
class WaveVisualizer extends StatefulWidget {
  const WaveVisualizer({super.key, required this.item, required this.playing, this.height = 240});

  final FrequencyItem item;
  final bool playing;
  final double height;

  @override
  State<WaveVisualizer> createState() => _WaveVisualizerState();
}

class _WaveVisualizerState extends State<WaveVisualizer> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (widget.playing) _anim.repeat();
  }

  @override
  void didUpdateWidget(covariant WaveVisualizer old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!widget.playing && _anim.isAnimating) {
      _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) => CustomPaint(
            painter: _WavePainter(t: _anim.value, item: widget.item, playing: widget.playing),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.t, required this.item, required this.playing});

  final double t;
  final FrequencyItem item;
  final bool playing;

  @override
  void paint(Canvas canvas, Size size) {
    final color = item.category.color;
    final center = size.center(Offset.zero);
    final maxR = math.min(size.width, size.height) / 2;

    // Anillos concéntricos que se expanden.
    for (var i = 0; i < 4; i++) {
      final phase = playing ? (t + i / 4) % 1.0 : i / 4;
      final r = maxR * (0.35 + 0.65 * phase);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: (playing ? 0.35 : 0.12) * (1 - phase)),
      );
    }
    canvas.drawCircle(
      center,
      maxR * 0.33,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: center, radius: maxR * 0.33)),
    );

    // Onda(s) senoidal(es): más ciclos visibles cuanto más aguda la frecuencia.
    if (item.binaural) {
      _drawWave(canvas, size, item.leftHz, color, -12, 1);
      _drawWave(canvas, size, item.rightHz, color.withValues(alpha: 0.55), 12, 1.15);
    } else {
      _drawWave(canvas, size, item.hz, color, 0, 1);
    }
  }

  void _drawWave(Canvas canvas, Size size, double hz, Color color, double dy, double speed) {
    final cycles = (1.5 * (math.log(hz / 20) / math.ln2 + 1)).clamp(1.0, 14.0);
    final amp = size.height * (playing ? 0.16 : 0.06);
    final mid = size.height / 2 + dy;
    final shift = playing ? t * 2 * math.pi * 3 * speed : 0.0;
    final path = Path();
    for (var x = 0.0; x <= size.width; x += 2) {
      final u = x / size.width;
      // Envolvente para que la onda se desvanezca en los bordes.
      final env = math.sin(math.pi * u);
      final y = mid + amp * env * math.sin(2 * math.pi * cycles * u - shift);
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) =>
      old.t != t || old.playing != playing || old.item.id != item.id;
}
