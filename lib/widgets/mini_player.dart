import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import '../controllers/audio_equalizer_controller.dart';
import '../controllers/audio_player_controller_service.dart';
import '../controllers/lyrics_controller.dart';
import '../utils/theme.dart';
import '../views/music/music_player_sheet.dart';

class MiniPlayer extends StatelessWidget {
  final AudioPlayerControllerService audioController;
  final AudioEqualizerController? equalizerController;
  final LyricsController? lyricsController;

  const MiniPlayer({
    super.key,
    required this.audioController,
    this.equalizerController,
    this.lyricsController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: audioController,
      builder: (context, _) {
        final song = audioController.currentSong;
        if (song == null) return const SizedBox.shrink();

        final isPlaying = audioController.playbackState.isPlaying;
        final progress = audioController.playbackState.progress;
        final hasCoverImage = song.coverArtPath != null && song.coverArtPath!.startsWith('http');

        return GestureDetector(
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => MusicPlayerSheet(
                audioController: audioController,
                equalizerController: equalizerController,
                lyricsController: lyricsController,
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2C).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentCyan),
                      minHeight: 2.5,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          // Album Art Box
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasCoverImage
                                ? Image.network(
                                    song.coverArtPath!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _buildFallbackArt(),
                                  )
                                : _buildFallbackArt(),
                          ),
                          const SizedBox(width: 12),
                          // Title & Artist
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Play/Pause button
                          IconButton(
                            icon: Icon(
                              isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                              color: AppTheme.accentCyan,
                              size: 36,
                            ),
                            onPressed: () => audioController.togglePlayPause(),
                          ),
                          // Next button
                          IconButton(
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white70,
                              size: 28,
                            ),
                            onPressed: () => audioController.next(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFallbackArt() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.accentCyan, Colors.blueAccent],
        ),
      ),
      child: const Icon(Icons.music_note_rounded, color: Colors.black, size: 22),
    );
  }
}
