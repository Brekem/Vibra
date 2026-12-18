import 'dart:async';

import 'package:flutter/material.dart';

import '../analysis/ambient_scanner.dart';
import '../analysis/session_planner.dart';
import '../data/frequencies.dart';
import 'app_theme.dart';
import 'player_scope.dart';
import 'widgets/headphones_prompt.dart';
import 'widgets/mini_player.dart';
import 'widgets/wave_visualizer.dart';

enum _Stage { intro, scanning, plan }

/// Sesión guiada: escanea el ambiente, calcula qué frecuencias faltan y
/// reproduce las 41 dando más tiempo a las más necesarias.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, this.scanner, this.scanDuration = const Duration(seconds: 30)});

  /// Permite inyectar un escáner (pruebas).
  final AmbientScanner? scanner;
  final Duration scanDuration;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  static const _durations = [30, 60, 90];

  late final AmbientScanner _scanner = widget.scanner ?? AmbientScanner();
  _Stage _stage = _Stage.intro;
  int _minutes = 60;
  SessionPlan? _plan;
  static const _tick = Duration(milliseconds: 100);
  Timer? _scanTimer;
  Duration _scanElapsed = Duration.zero;
  double _level = -120;

  @override
  void dispose() {
    _scanTimer?.cancel();
    if (_stage == _Stage.scanning) PlayerScope.read(context).engine.keepScreenOn(false);
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    final player = PlayerScope.read(context);
    await player.stop(); // Que el micrófono no capte un tono de la app.
    final ok = await _scanner.start();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sin permiso de micrófono. Puedes crear la sesión sin escanear '
            '(mismo tiempo para todas).',
          ),
        ),
      );
      return;
    }
    await player.engine.keepScreenOn(true);
    setState(() {
      _stage = _Stage.scanning;
      _scanElapsed = Duration.zero;
    });
    _scanTimer = Timer.periodic(_tick, (_) {
      if (!mounted) return;
      _scanElapsed += _tick;
      if (_scanElapsed >= widget.scanDuration) {
        _finishScan();
      } else {
        setState(() => _level = _scanner.levelDb);
      }
    });
  }

  Future<void> _finishScan() async {
    _scanTimer?.cancel();
    _scanTimer = null;
    final bands = await _scanner.stop();
    if (!mounted) return;
    await PlayerScope.read(context).engine.keepScreenOn(false);
    setState(() {
      _plan = planSession(
        items: frequencyLibrary,
        total: Duration(minutes: _minutes),
        bandDb: bands,
      );
      _stage = _Stage.plan;
    });
  }

  void _planWithoutScan() {
    setState(() {
      _plan = planSession(
        items: frequencyLibrary,
        total: Duration(minutes: _minutes),
      );
      _stage = _Stage.plan;
    });
  }

  Future<void> _begin() async {
    final plan = _plan;
    if (plan == null) return;
    final player = PlayerScope.read(context);
    await player.refreshHeadphones();
    if (!player.headphonesConnected) {
      if (!mounted) return;
      final go = await showHeadphonesPrompt(context, binaural: true);
      if (!go) return;
    }
    await player.startSession(plan);
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final active = player.session != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Sesión guiada')),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: active
              ? const _ActiveSession(key: ValueKey('active'))
              : switch (_stage) {
                  _Stage.intro => _intro(),
                  _Stage.scanning => _scanning(),
                  _Stage.plan => _planView(),
                },
        ),
      ),
    );
  }

  Widget _intro() {
    return ListView(
      key: const ValueKey('intro'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        const _Hero(),
        const SizedBox(height: 24),
        const _HowItWorks(),
        const SizedBox(height: 22),
        const Text(
          'Duración de la sesión',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
        ),
        const SizedBox(height: 10),
        SegmentedButton<int>(
          segments: [for (final m in _durations) ButtonSegment(value: m, label: Text('$m min'))],
          selected: {_minutes},
          showSelectedIcon: false,
          onSelectionChanged: (s) => setState(() => _minutes = s.first),
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: AppColors.green,
            selectedForegroundColor: Colors.white,
            foregroundColor: AppColors.greenDark,
            side: const BorderSide(color: AppColors.green),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _startScan,
          icon: const Icon(Icons.mic_rounded),
          label: const Text('Escanear mi ambiente'),
        ),
        const SizedBox(height: 6),
        TextButton(onPressed: _planWithoutScan, child: const Text('Crear sesión sin escanear')),
        const SizedBox(height: 10),
        const Text(
          'Modo hipotético: elige el orden y el tiempo según lo que falta en el '
          'sonido de tu ambiente. No hay evidencia científica de que esto tenga '
          'efectos sobre la salud.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
        ),
      ],
    );
  }

  Widget _scanning() {
    final elapsed = _scanElapsed;
    final progress = (elapsed.inMilliseconds / widget.scanDuration.inMilliseconds).clamp(0.0, 1.0);
    final left = widget.scanDuration - elapsed;
    final level = ((_level + 90) / 90).clamp(0.0, 1.0);
    return Padding(
      key: const ValueKey('scanning'),
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Spacer(),
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 10,
                    backgroundColor: AppColors.greenSoft,
                    color: AppColors.green,
                    strokeCap: StrokeCap.round,
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 100),
                  width: 90 + 60 * level,
                  height: 90 + 60 * level,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.green.withValues(alpha: 0.15 + 0.25 * level),
                  ),
                  child: const Icon(Icons.mic_rounded, color: AppColors.green, size: 44),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Escuchando tu ambiente…',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          const SizedBox(height: 8),
          Text(
            'Quédate en silencio y deja el teléfono quieto. '
            'Faltan ${left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil()} s.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.muted),
          ),
          const SizedBox(height: 6),
          Text(
            'Nivel: ${_level.toStringAsFixed(0)} dBFS',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const Spacer(),
          TextButton(onPressed: _finishScan, child: const Text('Terminar ya')),
        ],
      ),
    );
  }

  Widget _planView() {
    final plan = _plan!;
    final top = plan.steps.where((s) => s.needDb > 0).take(3).toList();
    final maxNeed = plan.steps.fold(0.0, (a, s) => s.needDb > a ? s.needDb : a);
    return Column(
      key: const ValueKey('plan'),
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.green, AppColors.greenDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu sesión · ${plan.total.inMinutes} min · ${plan.steps.length} frecuencias',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      !plan.fromScan
                          ? 'Sin datos del ambiente: todas suenan el mismo tiempo.'
                          : top.isEmpty
                          ? 'Tu ambiente está equilibrado: tiempos casi iguales.'
                          : 'Lo que más falta en tu ambiente: '
                                '${top.map((s) => s.item.hzLabel).join(', ')}. '
                                'Esas suenan primero y durante más tiempo.',
                      style: const TextStyle(color: Colors.white, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < plan.steps.length; i++)
                _StepRow(index: i, step: plan.steps[i], maxNeed: maxNeed),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
          child: Column(
            children: [
              FilledButton.icon(
                onPressed: _begin,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Comenzar sesión'),
              ),
              TextButton(
                onPressed: () => setState(() => _stage = _Stage.intro),
                child: const Text('Volver a escanear'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 110,
          height: 110,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.green, AppColors.greenDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [BoxShadow(color: Color(0x4016A34A), blurRadius: 28, offset: Offset(0, 12))],
          ),
          child: const Icon(Icons.auto_graph_rounded, color: Colors.white, size: 54),
        ),
        const SizedBox(height: 18),
        const Text(
          'Sesión guiada',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.text),
        ),
        const SizedBox(height: 6),
        const Text(
          'Las 41 frecuencias en una sesión, adaptada a tu ambiente.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (Icons.mic_rounded, 'Escanea 30 s el sonido de tu ambiente con el micrófono.'),
      (
        Icons.analytics_outlined,
        'Calcula qué frecuencias están menos presentes (las que "faltan").',
      ),
      (
        Icons.queue_music_rounded,
        'Reproduce las 41: más tiempo y primero para las que más faltan; '
            'termina con las binaurales, de la más rápida a la más lenta.',
      ),
    ];
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.greenSoft,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(color: AppColors.greenDark, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(steps[i].$1, color: AppColors.green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    steps[i].$2,
                    style: const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step, required this.maxNeed});

  final int index;
  final SessionStep step;
  final double maxNeed;

  @override
  Widget build(BuildContext context) {
    final color = step.item.category.color;
    final need = maxNeed > 0 ? (step.needDb / maxNeed).clamp(0.0, 1.0) : 0.0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${index + 1}',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            width: 8,
            height: 36,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${step.item.hzLabel} · ${step.item.name}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: step.item.binaural ? 0 : need,
                    minHeight: 4,
                    backgroundColor: AppColors.greenTint,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatRemaining(step.duration),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.text,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Vista de la sesión en curso.
class _ActiveSession extends StatelessWidget {
  const _ActiveSession({super.key});

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final plan = player.session;
    // Durante la transición de salida la sesión ya terminó.
    if (plan == null) return const SizedBox.shrink();
    final index = player.stepIndex;
    final step = plan.steps[index];
    final item = step.item;
    final next = index + 1 < plan.steps.length ? plan.steps[index + 1].item : null;
    final stepLeft = player.stepRemaining ?? Duration.zero;
    final stepProgress = step.duration.inMilliseconds == 0
        ? 1.0
        : 1 - stepLeft.inMilliseconds / step.duration.inMilliseconds;
    final total = plan.total.inMilliseconds;
    final totalProgress = total == 0
        ? 1.0
        : 1 - (player.remaining ?? Duration.zero).inMilliseconds / total;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text(
          'Paso ${index + 1} de ${plan.steps.length}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
        ),
        WaveVisualizer(item: item, playing: true, height: 200),
        Text(
          item.hzLabel,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: item.category.color,
            letterSpacing: -1,
          ),
        ),
        Text(
          '${item.name} · ${item.category.label}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
        ),
        const SizedBox(height: 6),
        Text(
          item.attributed,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        _Progress(
          label: 'Esta frecuencia',
          value: stepProgress,
          trailing: formatRemaining(stepLeft),
          color: item.category.color,
        ),
        const SizedBox(height: 12),
        _Progress(
          label: 'Sesión completa',
          value: totalProgress,
          trailing: formatRemaining(player.remaining),
          color: AppColors.green,
        ),
        if (next != null) ...[
          const SizedBox(height: 14),
          Text(
            'A continuación: ${next.hzLabel} · ${next.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
        ],
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(Icons.volume_mute_rounded, color: AppColors.muted),
            Expanded(
              child: Slider(
                value: player.volume,
                onChanged: player.setVolume,
                onChangeEnd: (_) => player.commitVolume(),
              ),
            ),
            Text('${(player.volume * 100).round()} %'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: player.stop,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  foregroundColor: AppColors.greenDark,
                  side: const BorderSide(color: AppColors.green),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Detener'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: player.skipStep,
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Siguiente'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
  });

  final String label;
  final double value;
  final String trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text),
            ),
            const Spacer(),
            Text(
              trailing,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: AppColors.greenTint,
            color: color,
          ),
        ),
      ],
    );
  }
}
