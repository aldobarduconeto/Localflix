import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_equalizer_controller.dart';
import '../../utils/theme.dart';

class AudioEqualizerSheet extends StatelessWidget {
  final AudioEqualizerController equalizerController;

  const AudioEqualizerSheet({
    super.key,
    required this.equalizerController,
  });

  static void show(BuildContext context, AudioEqualizerController controller) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => AudioEqualizerSheet(equalizerController: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: equalizerController,
      builder: (context, _) {
        final eq = equalizerController;

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF14141E).withValues(alpha: 0.92),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: Colors.white12),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- CABEÇALHO & SWITCH ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.accentCyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.graphic_eq_rounded, color: AppTheme.accentCyan, size: 22),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Equalizador de Áudio Pro',
                                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '5 Bandas, Bass Boost & Surround 3D',
                                style: TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Switch(
                        activeThumbColor: AppTheme.accentCyan,
                        value: eq.enabled,
                        onChanged: (val) => eq.setEnabled(val),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white10),

                  // --- PRESETS RÁPIDOS ---
                  const Text(
                    'Predefinições de Som',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: eq.presets.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final preset = eq.presets[index];
                        final isSelected = eq.selectedPresetId == preset.id;

                        return ChoiceChip(
                          label: Text(
                            preset.name,
                            style: TextStyle(
                              color: isSelected ? Colors.black : Colors.white70,
                              fontSize: 11,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: AppTheme.accentCyan,
                          backgroundColor: const Color(0xFF222232),
                          onSelected: eq.enabled ? (_) => eq.applyPreset(preset.id) : null,
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- 5 BANDAS GRÁFICAS ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: eq.bands.map((band) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${band.gain > 0 ? "+" : ""}${band.gain.toStringAsFixed(1)} dB',
                            style: TextStyle(
                              color: eq.enabled ? AppTheme.accentCyan : Colors.white30,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 130,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: SliderTheme(
                                data: SliderThemeData(
                                  trackHeight: 3,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                                  activeTrackColor: AppTheme.accentCyan,
                                  inactiveTrackColor: Colors.white12,
                                  thumbColor: eq.enabled ? Colors.white : Colors.white38,
                                ),
                                child: Slider(
                                  value: band.gain,
                                  min: -12.0,
                                  max: 12.0,
                                  onChanged: eq.enabled ? (val) => eq.setBandGain(band.index, val) : null,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            band.label,
                            style: const TextStyle(color: Colors.white54, fontSize: 11),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Colors.white10),

                  // --- SLIDERS ADICIONAIS: BASS BOOST & SURROUND ---
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Bass Boost', style: TextStyle(color: Colors.white, fontSize: 12)),
                                Text('${(eq.bassBoost * 100).toInt()}%', style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11)),
                              ],
                            ),
                            Slider(
                              activeColor: AppTheme.accentCyan,
                              value: eq.bassBoost,
                              min: 0.0,
                              max: 1.0,
                              onChanged: eq.enabled ? (val) => eq.setBassBoost(val) : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Surround 3D', style: TextStyle(color: Colors.white, fontSize: 12)),
                                Text('${(eq.virtualizer * 100).toInt()}%', style: const TextStyle(color: AppTheme.accentCyan, fontSize: 11)),
                              ],
                            ),
                            Slider(
                              activeColor: AppTheme.accentCyan,
                              value: eq.virtualizer,
                              min: 0.0,
                              max: 1.0,
                              onChanged: eq.enabled ? (val) => eq.setVirtualizer(val) : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // --- BOTÃO REDEFINIR ---
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.restore_rounded, size: 16, color: Colors.white54),
                      label: const Text('Redefinir Equalizador (Flat)', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      onPressed: eq.enabled ? () => eq.resetToFlat() : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
