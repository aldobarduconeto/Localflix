import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/media_library_controller.dart';
import '../../models/music_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';

class PlaylistDetailView extends StatelessWidget {
  final PlaylistModel playlist;
  final MediaLibraryController libraryController;
  final AudioPlayerControllerService audioController;

  const PlaylistDetailView({
    super.key,
    required this.playlist,
    required this.libraryController,
    required this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: libraryController,
      builder: (context, _) {
        final currentPlaylist = libraryController.playlists.firstWhere(
          (p) => p.id == playlist.id,
          orElse: () => playlist,
        );

        final songs = libraryController.getSongsForPlaylist(currentPlaylist);

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: AppBar(
            title: Text(currentPlaylist.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline, color: AppTheme.accentCyan),
                tooltip: 'Adicionar Músicas',
                onPressed: () => _showAddSongsModal(context, currentPlaylist),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white70),
                onPressed: () => _confirmDelete(context, currentPlaylist),
              ),
            ],
          ),
          body: Column(
            children: [
              // Header Card
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2A1635), Color(0xFF1B1B26)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.purple.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.queue_music, size: 36, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentPlaylist.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${songs.length} faixas adicionadas',
                            style: const TextStyle(color: Colors.white54, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    if (songs.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.play_circle_fill, size: 44, color: AppTheme.accentCyan),
                        onPressed: () => audioController.playSongList(songs),
                      ),
                  ],
                ),
              ),

              // Songs List
              Expanded(
                child: songs.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.music_off_outlined, size: 50, color: Colors.white24),
                            const SizedBox(height: 12),
                            const Text('Nenhuma música nesta playlist', style: TextStyle(color: Colors.white60)),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                              icon: const Icon(Icons.add),
                              label: const Text('Adicionar Músicas'),
                              onPressed: () => _showAddSongsModal(context, currentPlaylist),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: songs.length,
                        itemBuilder: (ctx, index) {
                          final song = songs[index];
                          return ListTile(
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.cardBackground,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.music_note, color: Colors.white70, size: 18),
                            ),
                            title: Text(song.title, style: const TextStyle(color: Colors.white)),
                            subtitle: Text('${song.artist} • ${AppFormatters.formatDuration(song.duration)}',
                                style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            trailing: IconButton(
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.white38, size: 20),
                              onPressed: () {
                                libraryController.removeSongFromPlaylist(currentPlaylist.id, song.id);
                              },
                            ),
                            onTap: () {
                              audioController.playSongList(songs, initialIndex: index);
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAddSongsModal(BuildContext context, PlaylistModel playlist) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E28),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final allSongs = libraryController.songs;
        return Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Adicionar à Playlist', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: allSongs.length,
                itemBuilder: (c, idx) {
                  final s = allSongs[idx];
                  final isAlreadyAdded = playlist.songIds.contains(s.id);
                  return ListTile(
                    title: Text(s.title, style: const TextStyle(color: Colors.white)),
                    subtitle: Text(s.artist, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: isAlreadyAdded
                        ? const Icon(Icons.check, color: AppTheme.accentCyan)
                        : const Icon(Icons.add, color: Colors.white60),
                    onTap: () {
                      if (!isAlreadyAdded) {
                        libraryController.addSongToPlaylist(playlist.id, s.id);
                        Navigator.pop(ctx);
                      }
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

  void _confirmDelete(BuildContext context, PlaylistModel playlist) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Excluir Playlist?'),
        content: Text('Deseja excluir a playlist "${playlist.name}"? As músicas continuarão na biblioteca.'),
        actions: [
          TextButton(child: const Text('Cancelar', style: TextStyle(color: Colors.white60)), onPressed: () => Navigator.pop(ctx)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            child: const Text('Excluir'),
            onPressed: () {
              libraryController.deletePlaylist(playlist.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
