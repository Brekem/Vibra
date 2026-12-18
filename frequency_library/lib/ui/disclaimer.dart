import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Puntos del aviso legal / de salud.
const disclaimerPoints = <(IconData, String)>[
  (
    Icons.medical_services_outlined,
    'Esta app reproduce tonos de audio con fines de relajación y entretenimiento. '
        'No es un dispositivo médico: no diagnostica, trata, cura ni previene '
        'ninguna enfermedad.',
  ),
  (
    Icons.science_outlined,
    'Las descripciones de cada frecuencia son lo que se les atribuye '
        'popularmente (internet, YouTube, tradiciones). No están respaldadas '
        'por evidencia científica concluyente.',
  ),
  (
    Icons.health_and_safety_outlined,
    'No sustituye el consejo ni el tratamiento de un profesional de la salud. '
        'No dejes ningún tratamiento por usar esta app.',
  ),
  (
    Icons.warning_amber_rounded,
    'Si tienes epilepsia o antecedentes de convulsiones, usas marcapasos o '
        'implantes auditivos, o estás embarazada, consulta a tu médico antes de usarla.',
  ),
  (
    Icons.directions_car_outlined,
    'No la uses mientras conduces, manejas maquinaria o realizas tareas '
        'que requieran atención.',
  ),
  (
    Icons.hearing_outlined,
    'Usa siempre un volumen moderado. La exposición prolongada a volumen '
        'alto puede dañar tu audición.',
  ),
];

class DisclaimerList extends StatelessWidget {
  const DisclaimerList({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (icon, text) in disclaimerPoints)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.greenTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: AppColors.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.text),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> showDisclaimerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: const [
          Text(
            'Aviso importante',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.text),
          ),
          SizedBox(height: 18),
          DisclaimerList(),
        ],
      ),
    ),
  );
}
