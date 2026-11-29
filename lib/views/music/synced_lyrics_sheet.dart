import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../../controllers/lyrics_controller.dart';
import '../../utils/theme.dart';

class SyncedLyricsSheet extends StatelessWidget {
  final LyricsController lyricsController;
  final Duration currentPosition;
  final Function(Duration) onSeek;

  const SyncedLyricsSheet({
    super.key,
    required this.lyricsController,
    required this.currentPosition,
    required this.onSeek,
  });

  static void show(
    BuildContext context, {
    required LyricsController lyricsController,
    required Duration currentPosition,
    required Function(Duration) onSeek,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => SyncedLyricsSheet(
        lyricsController: lyricsController,
        currentPosition: currentPosition,
        onSeek: onSeek,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: lyricsController,
      builder: (context, _) {
        final lyrics = lyricsController.currentLyrics;
        final currentIndex = lyricsController.currentLineIndex;

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.75,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF0F0F18).withValues(alpha: 0.96),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                // Barra de arraste
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),

                // Cabeçalho da Letra
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.mic_external_on_rounded, color: AppTheme.accentCyan, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              lyrics?.title ?? 'Letras Sincronizadas',
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        Text(
                          lyrics != null ? '${lyrics.artist} • Karaoke Mode (Tempo Real)' : 'Carregando...',
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white54),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(color: Colors.white10),

                // Conteúdo da Letra
                Expanded(
                  child: lyrics == null || lyrics.lines.isEmpty
                      ? const Center(
                          child: CircularProgressIndicator(color: AppTheme.accentCyan),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          itemCount: lyrics.lines.length,
                          itemBuilder: (context, index) {
                            final line = lyrics.lines[index];
                            final isCurrent = index == currentIndex;
                            final isPassed = index < currentIndex;

                            return InkWell(
                              onTap: () {
                                onSeek(line.timestamp);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                margin: const EdgeInsets.only(bottom: 6),
                                decoration: BoxDecoration(
                                  color: isCurrent ? AppTheme.accentCyan.withValues(alpha: 0.12) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  line.text,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: isCurrent ? 20 : 15,
                                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                    color: isCurrent
                                        ? AppTheme.accentCyan
                                        : isPassed
                                            ? Colors.white70
                                            : Colors.white30,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
