import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../models/online_music_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';

class OnlinePlaylistDetailSheet extends StatelessWidget {
  final OnlinePlaylistModel playlist;
  final AudioPlayerControllerService audioController;

  const OnlinePlaylistDetailSheet({
    super.key,
    required this.playlist,
    required this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Color(0xFF141419),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                // Playlist Cover
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.5),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    playlist.coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppTheme.cardBackground,
                      child: const Icon(Icons.queue_music, color: Colors.white60, size: 40),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        playlist.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        playlist.creator,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.accentCyan,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${playlist.tracks.length} faixas gratuitas',
                        style: const TextStyle(fontSize: 12, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Play all and Shuffle buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentCyan,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 24),
                    label: const Text('Tocar Playlist', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () {
                      if (playlist.tracks.isNotEmpty) {
                        audioController.playOnlineTrack(
                          playlist.tracks.first,
                          queue: playlist.tracks,
                          initialIndex: 0,
                        );
                        Navigator.pop(context);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white12,
                    padding: const EdgeInsets.all(12),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, color: Colors.white),
                  onPressed: () {
                    if (playlist.tracks.isNotEmpty) {
                      if (!audioController.playbackState.isShuffleEnabled) {
                        audioController.toggleShuffle();
                      }
                      audioController.playOnlineTrack(
                        playlist.tracks.first,
                        queue: playlist.tracks,
                        initialIndex: 0,
                      );
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white10),

          // Tracks List
          Expanded(
            child: ListView.builder(
              itemCount: playlist.tracks.length,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemBuilder: (ctx, index) {
                final track = playlist.tracks[index];
                return ListTile(
                  leading: Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold),
                  ),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                  trailing: Text(
                    AppFormatters.formatDuration(track.duration),
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  onTap: () {
                    audioController.playOnlineTrack(
                      track,
                      queue: playlist.tracks,
                      initialIndex: index,
                    );
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
