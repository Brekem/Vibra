import 'package:flutter/material.dart';

import '../data/frequencies.dart';
import '../state/player_controller.dart';
import 'app_theme.dart';
import 'disclaimer.dart';
import 'player_scope.dart';
import 'widgets/headphones_prompt.dart';
import 'widgets/mini_player.dart';
import 'widgets/wave_visualizer.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key, required this.item});

  final FrequencyItem item;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final playing = player.isPlaying && player.isCurrent(item);
    final color = item.category.color;

    return Scaffold(
      appBar: AppBar(
        title: Text(item.category.label),
        actions: [
          IconButton(
            tooltip: player.isFavorite(item) ? 'Quitar de favoritas' : 'Añadir a favoritas',
            onPressed: () => player.toggleFavorite(item),
            icon: Icon(
              player.isFavorite(item) ? Icons.star_rounded : Icons.star_outline_rounded,
              color: player.isFavorite(item) ? const Color(0xFFF59E0B) : null,
            ),
          ),
          IconButton(
            tooltip: 'Aviso importante',
            onPressed: () => showDisclaimerSheet(context),
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            WaveVisualizer(item: item, playing: playing, height: 220),
            Center(
              child: Hero(
                tag: 'hz-${item.id}',
                child: Material(
                  type: MaterialType.transparency,
                  child: Text(
                    item.hzLabel,
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                      color: color,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            if (item.binaural) ...[
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.headphones_rounded, size: 18, color: color),
                      const SizedBox(width: 8),
                      Text(
                        'Binaural · Izq ${item.leftHz.toStringAsFixed(0)} Hz · '
                        'Der ${item.rightHz.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '')} Hz',
                        style: TextStyle(color: color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.greenTint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SE LE ATRIBUYE',
                    style: TextStyle(
                      fontSize: 11.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.attributed,
                    style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.text),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Creencia popular, sin evidencia científica concluyente.',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _SectionLabel('Temporizador'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in PlayerController.timerOptions)
                  ChoiceChip(
                    label: Text(m == 0 ? 'Sin límite' : '$m min'),
                    selected: player.timerMinutes == m,
                    onSelected: (_) => player.setTimerMinutes(m),
                    showCheckmark: false,
                    selectedColor: color,
                    labelStyle: TextStyle(
                      color: player.timerMinutes == m ? Colors.white : AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: player.timerMinutes == m ? color : AppColors.border),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel('Volumen'),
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
                SizedBox(
                  width: 44,
                  child: Text(
                    '${(player.volume * 100).round()} %',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: _PlayButton(
                playing: playing,
                color: color,
                onPressed: () => playWithHeadphonesCheck(context, item),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              playing
                  ? 'Tiempo restante ${formatRemaining(player.remaining)}'
                  : player.headphonesConnected
                  ? 'Audífonos conectados'
                  : 'Ponte tus audífonos antes de reproducir',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: playing || player.headphonesConnected ? AppColors.muted : AppColors.warning,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
  );
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.playing, required this.color, required this.onPressed});

  final bool playing;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 92,
      height: 92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.35)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: playing ? 0.55 : 0.3),
            blurRadius: playing ? 32 : 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Icon(
            playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 52,
            semanticLabel: playing ? 'Detener' : 'Reproducir',
          ),
        ),
      ),
    );
  }
}
