import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../player_scope.dart';

String formatRemaining(Duration? d) {
  if (d == null) return '∞';
  final m = d.inMinutes.toString().padLeft(2, '0');
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Barra inferior con la frecuencia que está sonando.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final item = player.current;
    if (item == null || !player.isPlaying) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Material(
          color: AppColors.greenDeep,
          borderRadius: BorderRadius.circular(20),
          elevation: 6,
          shadowColor: const Color(0x55000000),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  const Icon(Icons.graphic_eq_rounded, color: Color(0xFF4ADE80)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.hzLabel} · ${item.name}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Tiempo restante ${formatRemaining(player.remaining)}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Detener',
                    onPressed: player.stop,
                    icon: const Icon(Icons.stop_circle_rounded, color: Colors.white, size: 34),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
