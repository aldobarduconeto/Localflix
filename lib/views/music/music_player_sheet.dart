import 'dart:ui';
import 'package:material_ui/material_ui.dart' hide RepeatMode;
import '../../controllers/audio_equalizer_controller.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/lyrics_controller.dart';
import '../../models/playback_state_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../common/sleep_timer_sheet.dart';
import 'audio_equalizer_sheet.dart';
import 'synced_lyrics_sheet.dart';

class MusicPlayerSheet extends StatelessWidget {
  final AudioPlayerControllerService audioController;
  final AudioEqualizerController? equalizerController;
  final LyricsController? lyricsController;

  const MusicPlayerSheet({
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
        if (song == null) {
          return const SizedBox.shrink();
        }

        final state = audioController.playbackState;
        final isPlaying = state.isPlaying;
        final hasCoverImage = song.coverArtPath != null && song.coverArtPath!.startsWith('http');

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Container(
              height: MediaQuery.of(context).size.height * 0.94,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF1E1E2C).withValues(alpha: 0.92),
                    const Color(0xFF0F0F16).withValues(alpha: 0.97),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Column(
                children: [
                  // --- TOP BAR: DRAG HANDLE & ACTIONS ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32, color: Colors.white70),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Column(
                          children: [
                            Container(
                              width: 36,
                              height: 4,
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Text(
                              song.genre.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.accentCyan,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            // Botão Equalizador Pro
                            IconButton(
                              icon: const Icon(Icons.graphic_eq_rounded, color: AppTheme.accentCyan),
                              tooltip: 'Equalizador de Áudio',
                              onPressed: () {
                                final eq = equalizerController ?? AudioEqualizerController();
                                AudioEqualizerSheet.show(context, eq);
                              },
                            ),
                            // Botão Letras Karaoke
                            IconButton(
                              icon: const Icon(Icons.mic_external_on_rounded, color: Colors.white70),
                              tooltip: 'Letras da Música (Karaoke)',
                              onPressed: () {
                                final lyricsCtrl = lyricsController ?? LyricsController();
                                lyricsCtrl.fetchLyrics(trackTitle: song.title, artist: song.artist);
                                SyncedLyricsSheet.show(
                                  context,
                                  lyricsController: lyricsCtrl,
                                  currentPosition: state.position,
                                  onSeek: (pos) => audioController.seekTo(pos),
                                );
                              },
                            ),
                            if (audioController.sleepTimerController != null)
                              IconButton(
                                icon: Icon(
                                  Icons.bedtime_outlined,
                                  color: audioController.sleepTimerController!.isActive
                                      ? AppTheme.accentCyan
                                      : Colors.white60,
                                ),
                                tooltip: 'Temporizador',
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    backgroundColor: Colors.transparent,
                                    builder: (ctx) => SleepTimerSheet(
                                      sleepTimerController: audioController.sleepTimerController!,
                                    ),
                                  );
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.queue_music_rounded, color: Colors.white70),
                              tooltip: 'Fila',
                              onPressed: () => _showQueueModal(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 1),

                  // --- ARTWORK DISPLAY (CLEAN GLASS COVER) ---
                  Center(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentCyan.withValues(alpha: 0.2),
                            blurRadius: 36,
                            spreadRadius: -4,
                            offset: const Offset(0, 12),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.6),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: hasCoverImage
                            ? Image.network(
                                song.coverArtPath!,
                                fit: BoxFit.cover,
                                errorBuilder: (ctx, err, stack) => _buildDefaultDiscArtwork(),
                              )
                            : _buildDefaultDiscArtwork(),
                      ),
                    ),
                  ),

                  const Spacer(flex: 1),

                  // --- TITLE, ARTIST & BADGE ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${song.artist}${song.album.isNotEmpty ? " • ${song.album}" : ""}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.white.withValues(alpha: 0.65),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.white10,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      '320K',
                                      style: TextStyle(
                                        color: AppTheme.accentCyan,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // --- CLEAN PROGRESS SLIDER ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: AppTheme.accentCyan,
                            inactiveTrackColor: Colors.white12,
                            thumbColor: Colors.white,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                            trackHeight: 3,
                          ),
                          child: Slider(
                            value: state.position.inMilliseconds.toDouble().clamp(
                                  0.0,
                                  state.duration.inMilliseconds.toDouble() > 0
                                      ? state.duration.inMilliseconds.toDouble()
                                      : 1.0,
                                ),
                            max: state.duration.inMilliseconds.toDouble() > 0
                                ? state.duration.inMilliseconds.toDouble()
                                : 1.0,
                            onChanged: (val) {
                              audioController.seekTo(Duration(milliseconds: val.toInt()));
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                AppFormatters.formatDuration(state.position),
                                style: const TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w500),
                              ),
                              Text(
                                AppFormatters.formatDuration(state.duration),
                                style: const TextStyle(fontSize: 12, color: Colors.white54, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // --- MODERN PLAYBACK CONTROLS ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Shuffle
                        IconButton(
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: state.isShuffleEnabled ? AppTheme.accentCyan : Colors.white30,
                            size: 26,
                          ),
                          tooltip: 'Aleatório',
                          onPressed: () => audioController.toggleShuffle(),
                        ),
                        // Previous
                        IconButton(
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                          onPressed: () => audioController.previous(),
                        ),
                        // Big Play / Pause (Glassmorphism circle)
                        GestureDetector(
                          onTap: () => audioController.togglePlayPause(),
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00E5FF), Color(0xFF0072FF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.accentCyan.withValues(alpha: 0.4),
                                  blurRadius: 20,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Icon(
                              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: Colors.black,
                              size: 42,
                            ),
                          ),
                        ),
                        // Next
                        IconButton(
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                          onPressed: () => audioController.next(),
                        ),
                        // Repeat mode
                        IconButton(
                          icon: Icon(
                            state.repeatMode == RepeatMode.one
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color: state.repeatMode != RepeatMode.off ? AppTheme.accentCyan : Colors.white30,
                            size: 26,
                          ),
                          tooltip: 'Repetir',
                          onPressed: () => audioController.toggleRepeatMode(),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 1),

                  // --- CLEAN VOLUME CONTROL ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.volume_mute_rounded, size: 18, color: Colors.white38),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: Colors.white54,
                              inactiveTrackColor: Colors.white12,
                              thumbColor: Colors.white,
                              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                              trackHeight: 2,
                            ),
                            child: Slider(
                              value: state.volume,
                              onChanged: (v) => audioController.setVolume(v),
                            ),
                          ),
                        ),
                        const Icon(Icons.volume_up_rounded, size: 18, color: Colors.white54),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDefaultDiscArtwork() {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          colors: [
            Color(0xFF2A2A3C),
            Color(0xFF161622),
            Colors.black,
          ],
        ),
      ),
      child: Center(
        child: Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [AppTheme.primaryRed, Colors.purpleAccent],
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryRed.withValues(alpha: 0.5),
                blurRadius: 20,
              ),
            ],
          ),
          child: const Icon(
            Icons.music_note_rounded,
            size: 40,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _showQueueModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final queue = audioController.queue;
        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Fila de Reprodução',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: queue.length,
                itemBuilder: (ctx, index) {
                  final s = queue[index];
                  final isCurrent = index == audioController.currentIndex;
                  return ListTile(
                    leading: isCurrent
                        ? const Icon(Icons.equalizer_rounded, color: AppTheme.accentCyan)
                        : Text('${index + 1}', style: const TextStyle(color: Colors.white54)),
                    title: Text(
                      s.title,
                      style: TextStyle(
                        color: isCurrent ? AppTheme.accentCyan : Colors.white,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(s.artist, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    onTap: () {
                      audioController.playSongList(queue, initialIndex: index);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
