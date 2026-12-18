import 'package:flutter/material.dart';

/// Familias de frecuencias de la biblioteca.
enum FrequencyCategory {
  solfeggio(
    'Solfeggio',
    'Las 9 frecuencias de la escala Solfeggio, las más populares en YouTube.',
    Color(0xFF16A34A),
    Icons.spa_rounded,
  ),
  tuning('Afinación', 'Frecuencias de afinación musical.', Color(0xFF0D9488), Icons.tune_rounded),
  numerology(
    'Numerología',
    'Frecuencias "número de ángel", basadas en numerología.',
    Color(0xFFCA8A04),
    Icons.auto_awesome_rounded,
  ),
  planetary(
    'Planetarias',
    'Calculadas por Hans Cousto a partir de los ciclos de los planetas.',
    Color(0xFF4F46E5),
    Icons.public_rounded,
  ),
  brainwave(
    'Ondas cerebrales',
    'Pulsos binaurales: un tono distinto en cada oído. Requieren audífonos.',
    Color(0xFF7C3AED),
    Icons.psychology_rounded,
  ),
  rife(
    'Rife',
    'Frecuencias de listas Rife compiladas por la comunidad.',
    Color(0xFF0284C7),
    Icons.waves_rounded,
  );

  const FrequencyCategory(this.label, this.description, this.color, this.icon);

  final String label;
  final String description;
  final Color color;
  final IconData icon;
}

/// Una frecuencia de la biblioteca.
class FrequencyItem {
  const FrequencyItem({
    required this.id,
    required this.hz,
    required this.name,
    required this.category,
    required this.attributed,
    this.binaural = false,
  });

  final String id;

  /// Frecuencia del tono, o diferencia entre oídos si es binaural.
  final double hz;
  final String name;
  final FrequencyCategory category;

  /// Lo que se le atribuye popularmente (no es un efecto comprobado).
  final String attributed;

  /// Si se reproduce como pulso binaural sobre [binauralCarrierHz].
  final bool binaural;

  /// Portadora usada para los pulsos binaurales.
  static const double binauralCarrierHz = 200;

  /// Frecuencia del oído izquierdo.
  double get leftHz => binaural ? binauralCarrierHz : hz;

  /// Frecuencia del oído derecho.
  double get rightHz => binaural ? binauralCarrierHz + hz : hz;

  String get hzLabel {
    final text = hz == hz.roundToDouble() ? hz.toStringAsFixed(0) : '$hz';
    return '$text Hz';
  }
}

FrequencyItem _f(
  FrequencyCategory c,
  double hz,
  String name,
  String attributed, {
  bool binaural = false,
}) => FrequencyItem(
  id: '${c.name}-$hz',
  hz: hz,
  name: name,
  category: c,
  attributed: attributed,
  binaural: binaural,
);

const _s = FrequencyCategory.solfeggio;
const _t = FrequencyCategory.tuning;
const _n = FrequencyCategory.numerology;
const _p = FrequencyCategory.planetary;
const _b = FrequencyCategory.brainwave;
const _r = FrequencyCategory.rife;

/// Las 41 frecuencias más repetidas en videos de YouTube.
final List<FrequencyItem> frequencyLibrary = [
  _f(_s, 174, 'Solfeggio 174', 'Alivio del dolor y relajación.'),
  _f(_s, 285, 'Solfeggio 285', '"Regeneración" de tejidos.'),
  _f(_s, 396, 'Solfeggio 396', 'Liberar el miedo y la culpa.'),
  _f(_s, 417, 'Solfeggio 417', 'Facilitar el cambio y "limpiar" lo negativo.'),
  _f(_s, 528, 'Solfeggio 528', 'El "tono milagro": amor y "reparación del ADN".'),
  _f(_s, 639, 'Solfeggio 639', 'Armonía en las relaciones.'),
  _f(_s, 741, 'Solfeggio 741', '"Desintoxicación" y claridad mental.'),
  _f(_s, 852, 'Solfeggio 852', 'Intuición.'),
  _f(_s, 963, 'Solfeggio 963', '"Activar la glándula pineal" y conexión espiritual.'),
  _f(_t, 432, 'Afinación 432', 'La "afinación natural"; calma.'),
  _f(
    _t,
    440,
    'La 440 (estándar)',
    'Afinación estándar de la música (nota La). Referencia técnica.',
  ),
  _f(_n, 111, 'Ángel 111', 'Nuevos comienzos y manifestación.'),
  _f(_n, 222, 'Ángel 222', 'Equilibrio.'),
  _f(_n, 333, 'Ángel 333', 'Crecimiento y protección.'),
  _f(_n, 444, 'Ángel 444', 'Protección y estabilidad.'),
  _f(_n, 555, 'Ángel 555', 'Cambios.'),
  _f(_n, 777, 'Ángel 777', 'Suerte y espiritualidad.'),
  _f(_n, 888, 'Ángel 888', 'Abundancia y prosperidad.'),
  _f(_n, 999, 'Ángel 999', 'Cerrar ciclos.'),
  _f(_n, 1111, 'Ángel 1111', '"Despertar" y manifestación.'),
  _f(_p, 136.1, 'Om · Año terrestre', 'Meditación y centrarse.'),
  _f(_p, 126.22, 'Sol', 'Vitalidad y autoestima.'),
  _f(_p, 210.42, 'Luna', 'Emociones y ciclos.'),
  _f(_p, 141.27, 'Mercurio', 'Comunicación e intelecto.'),
  _f(_p, 221.23, 'Venus', 'Amor y belleza.'),
  _f(_p, 144.72, 'Marte', 'Energía y acción.'),
  _f(_p, 183.58, 'Júpiter', 'Expansión y abundancia.'),
  _f(_p, 147.85, 'Saturno', 'Disciplina y estructura.'),
  _f(_b, 1, 'Delta 1 Hz', 'Sueño muy profundo.', binaural: true),
  _f(_b, 2, 'Delta 2 Hz', 'Sueño profundo.', binaural: true),
  _f(_b, 3, 'Delta 3 Hz', 'Sueño sin sueños.', binaural: true),
  _f(_b, 4, 'Theta 4 Hz', 'Meditación profunda.', binaural: true),
  _f(_b, 6, 'Theta 6 Hz', 'Creatividad y meditación.', binaural: true),
  _f(
    _b,
    7.83,
    'Schumann 7.83 Hz',
    '"Frecuencia de la Tierra": conectar con la tierra.',
    binaural: true,
  ),
  _f(_b, 10, 'Alfa 10 Hz', 'Relajación.', binaural: true),
  _f(_b, 14, 'Beta 14 Hz', 'Concentración.', binaural: true),
  _f(_b, 40, 'Gamma 40 Hz', 'Enfoque y memoria.', binaural: true),
  _f(_r, 727, 'Rife 727', 'Frecuencia "general", inmunidad.'),
  _f(_r, 787, 'Rife 787', 'Frecuencia "general", inmunidad.'),
  _f(_r, 880, 'Rife 880', 'Frecuencia "general", inmunidad.'),
  _f(_r, 10000, 'Rife 10000', 'Frecuencia "general".'),
];
