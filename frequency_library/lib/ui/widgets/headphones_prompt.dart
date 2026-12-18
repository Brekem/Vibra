import 'package:flutter/material.dart';

import '../../data/frequencies.dart';
import '../app_theme.dart';
import '../player_scope.dart';

/// Pide al usuario que se ponga los audífonos. Devuelve true si continúa.
Future<bool> showHeadphonesPrompt(BuildContext context, {bool binaural = false}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HeadphonesBadge(size: 88),
            const SizedBox(height: 18),
            const Text(
              'Ponte tus audífonos',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
            ),
            const SizedBox(height: 8),
            Text(
              binaural
                  ? 'Esta frecuencia es binaural: cada oído recibe un tono distinto, '
                        'así que solo funciona con audífonos.'
                  : 'Escucharás mejor las frecuencias con audífonos. '
                        'Empieza con el volumen bajo.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.muted),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.headphones_rounded),
              label: const Text('Ya me los puse'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

/// Reproduce o detiene [item]; si no hay audífonos detectados, primero lo pide.
Future<void> playWithHeadphonesCheck(BuildContext context, FrequencyItem item) async {
  final player = PlayerScope.read(context);
  if (player.isPlaying && player.isCurrent(item)) {
    await player.stop();
    return;
  }
  await player.refreshHeadphones();
  if (!player.headphonesConnected) {
    if (!context.mounted) return;
    final go = await showHeadphonesPrompt(context, binaural: item.binaural);
    if (!go) return;
  }
  await player.play(item);
}

class HeadphonesBadge extends StatelessWidget {
  const HeadphonesBadge({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.green, AppColors.greenDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: Color(0x4016A34A), blurRadius: 24, offset: Offset(0, 10))],
      ),
      child: Icon(Icons.headphones_rounded, color: Colors.white, size: size * 0.5),
    );
  }
}

/// Banda que indica si hay audífonos conectados.
class HeadphonesStatus extends StatelessWidget {
  const HeadphonesStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final connected = PlayerScope.of(context).headphonesConnected;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: connected ? AppColors.greenTint : AppColors.warningSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            connected ? Icons.headphones_rounded : Icons.headset_off_rounded,
            color: connected ? AppColors.green : AppColors.warning,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              connected
                  ? 'Audífonos conectados. ¡Listo para escuchar!'
                  : 'Ponte tus audífonos para escuchar las frecuencias.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: connected ? AppColors.greenDark : AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
