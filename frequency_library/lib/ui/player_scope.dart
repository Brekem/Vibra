import 'package:flutter/widgets.dart';

import '../state/player_controller.dart';

/// Hace accesible el [PlayerController] a todo el árbol de widgets.
class PlayerScope extends InheritedNotifier<PlayerController> {
  const PlayerScope({super.key, required PlayerController controller, required super.child})
    : super(notifier: controller);

  static PlayerController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayerScope>()!.notifier!;

  /// Acceso sin suscribirse a cambios (para callbacks).
  static PlayerController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlayerScope>()!.notifier!;
}
