import 'package:flutter/material.dart';

import '../../data/frequencies.dart';
import '../app_theme.dart';
import '../player_scope.dart';
import 'headphones_prompt.dart';

class FrequencyTile extends StatelessWidget {
  const FrequencyTile({super.key, required this.item, required this.onOpen});

  final FrequencyItem item;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final active = player.isCurrent(item) && player.isPlaying;
    final color = item.category.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: active ? color.withValues(alpha: 0.08) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: active ? color : AppColors.border, width: active ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Hero(
                  tag: 'hz-${item.id}',
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [color, Color.lerp(color, Colors.black, 0.35)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: FittedBox(
                        child: Text(
                          item.hz == item.hz.roundToDouble()
                              ? item.hz.toStringAsFixed(0)
                              : '${item.hz}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                          if (item.binaural) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.headphones_rounded, size: 16, color: color),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.attributed,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.3),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: player.isFavorite(item) ? 'Quitar de favoritas' : 'Añadir a favoritas',
                  onPressed: () => player.toggleFavorite(item),
                  icon: Icon(
                    player.isFavorite(item) ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: player.isFavorite(item) ? const Color(0xFFF59E0B) : AppColors.muted,
                  ),
                ),
                IconButton.filled(
                  tooltip: active ? 'Detener' : 'Reproducir ${item.hzLabel}',
                  style: IconButton.styleFrom(backgroundColor: color),
                  onPressed: () => playWithHeadphonesCheck(context, item),
                  icon: Icon(active ? Icons.stop_rounded : Icons.play_arrow_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
