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
        final hasCoverImage = song.coverArtPath != null && song.coverArtPath!.isNotEmpty;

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
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF131522).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPlaying
                    ? AppTheme.accentCyan.withValues(alpha: 0.35)
                    : Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: isPlaying
                      ? AppTheme.accentCyan.withValues(alpha: 0.15)
                      : Colors.black.withValues(alpha: 0.5),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sleek Progress Line
                    Container(
                      height: 2.5,
                      color: Colors.white.withValues(alpha: 0.08),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: AppTheme.accentCyanGradient,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          // Album Art Box with subtle shadow
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.5),
                                  blurRadius: 6,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: hasCoverImage && song.coverArtPath!.startsWith('http')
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
                                Row(
                                  children: [
                                    if (isPlaying) ...[
                                      const Icon(Icons.graphic_eq_rounded, color: AppTheme.accentCyan, size: 14),
                                      const SizedBox(width: 5),
                                    ],
                                    Expanded(
                                      child: Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          letterSpacing: 0.2,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textSecondary,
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
                              size: 38,
                            ),
                            onPressed: () => audioController.togglePlayPause(),
                          ),
                          // Next button
                          IconButton(
                            icon: const Icon(
                              Icons.skip_next_rounded,
                              color: Colors.white70,
                              size: 26,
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
          colors: [Color(0xFF00E5FF), Color(0xFF0077B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.music_note_rounded, color: Colors.white, size: 24),
    );
  }
}
