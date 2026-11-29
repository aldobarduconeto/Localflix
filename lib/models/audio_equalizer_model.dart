class AudioEqualizerBand {
  final int index;
  final String label; // ex: '60 Hz', '230 Hz', '910 Hz', '3.6 kHz', '14 kHz'
  double gain; // dB (-12.0 até +12.0, neutro = 0.0)

  AudioEqualizerBand({
    required this.index,
    required this.label,
    this.gain = 0.0,
  });

  Map<String, dynamic> toMap() => {
        'index': index,
        'label': label,
        'gain': gain,
      };

  factory AudioEqualizerBand.fromMap(Map<String, dynamic> map) => AudioEqualizerBand(
        index: (map['index'] as num?)?.toInt() ?? 0,
        label: map['label'] as String? ?? '',
        gain: (map['gain'] as num?)?.toDouble() ?? 0.0,
      );
}

class EqualizerPreset {
  final String id;
  final String name;
  final List<double> gains; // 5 bandas: 60Hz, 230Hz, 910Hz, 3.6kHz, 14kHz

  const EqualizerPreset({
    required this.id,
    required this.name,
    required this.gains,
  });

  static const List<EqualizerPreset> standardPresets = [
    EqualizerPreset(
      id: 'flat',
      name: 'Padrão (Flat)',
      gains: [0.0, 0.0, 0.0, 0.0, 0.0],
    ),
    EqualizerPreset(
      id: 'bass_boost',
      name: 'Bass Boost (Graves Fortes)',
      gains: [7.0, 5.0, 0.0, -1.0, -2.0],
    ),
    EqualizerPreset(
      id: 'cinema',
      name: 'Cinema & Diálogo Claro',
      gains: [-2.0, 0.0, 4.0, 5.0, 2.0],
    ),
    EqualizerPreset(
      id: 'rock',
      name: 'Rock Dinâmico',
      gains: [5.0, 3.0, -1.0, 4.0, 6.0],
    ),
    EqualizerPreset(
      id: 'electronic',
      name: 'Música Eletrônica & EDM',
      gains: [6.5, 4.0, 0.0, 2.5, 5.5],
    ),
    EqualizerPreset(
      id: 'vocal',
      name: 'Voz & Podcast',
      gains: [-3.0, 0.0, 6.0, 4.0, -1.0],
    ),
  ];
}
