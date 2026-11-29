import 'package:material_ui/material_ui.dart';
import '../../controllers/subtitle_controller.dart';
import '../../utils/theme.dart';

class SubtitlesSheet extends StatelessWidget {
  final SubtitleController subtitleController;

  const SubtitlesSheet({super.key, required this.subtitleController});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: subtitleController,
      builder: (context, _) {
        final settings = subtitleController.settings;
        final hasSubs = subtitleController.hasSubtitles;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xFF1B1B26),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Legendas Locais (.SRT / .VTT)',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Subtitle load status
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  children: [
                    Icon(
                      hasSubs ? Icons.subtitles : Icons.subtitles_off,
                      color: hasSubs ? AppTheme.accentCyan : Colors.white38,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hasSubs
                                ? (subtitleController.loadedSubtitleFileName ?? 'Legenda Carregada')
                                : 'Nenhuma legenda carregada',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          Text(
                            hasSubs
                                ? '${subtitleController.subtitles.length} linhas de diálogo'
                                : 'Selecione um arquivo .srt ou .vtt',
                            style: const TextStyle(fontSize: 12, color: Colors.white54),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                      icon: const Icon(Icons.folder_open, size: 16),
                      label: const Text('Carregar', style: TextStyle(fontSize: 12)),
                      onPressed: () async {
                        final ok = await subtitleController.pickAndLoadSubtitleFile();
                        if (context.mounted && ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Legenda carregada com sucesso!')),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),

              if (hasSubs) ...[
                const SizedBox(height: 16),

                // Toggle visibility
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppTheme.accentCyan,
                  title: const Text('Exibir legendas na tela', style: TextStyle(color: Colors.white)),
                  value: settings.isEnabled,
                  onChanged: (v) => subtitleController.toggleEnabled(),
                ),

                const Divider(color: Colors.white10),

                // Font size slider
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tamanho da Fonte:', style: TextStyle(color: Colors.white70)),
                    Text('${settings.fontSize.toInt()} px', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                Slider(
                  value: settings.fontSize,
                  min: 14.0,
                  max: 30.0,
                  activeColor: AppTheme.accentCyan,
                  onChanged: (val) => subtitleController.setFontSize(val),
                ),

                const SizedBox(height: 8),

                // Sync delay adjust
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Ajuste de Sincronia:', style: TextStyle(color: Colors.white70)),
                    Text(
                      '${settings.syncOffsetMs > 0 ? "+" : ""}${settings.syncOffsetMs} ms',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: settings.syncOffsetMs != 0 ? AppTheme.accentCyan : Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildOffsetButton('-500ms', () => subtitleController.adjustSyncOffset(-500)),
                    _buildOffsetButton('-100ms', () => subtitleController.adjustSyncOffset(-100)),
                    _buildOffsetButton('0ms', () => subtitleController.resetSyncOffset()),
                    _buildOffsetButton('+100ms', () => subtitleController.adjustSyncOffset(100)),
                    _buildOffsetButton('+500ms', () => subtitleController.adjustSyncOffset(500)),
                  ],
                ),
              ],
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOffsetButton(String label, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: const BorderSide(color: Colors.white24),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}
