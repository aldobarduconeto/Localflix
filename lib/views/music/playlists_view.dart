import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/media_library_controller.dart';
import '../../utils/theme.dart';
import 'playlist_detail_view.dart';

class PlaylistsView extends StatelessWidget {
  final MediaLibraryController libraryController;
  final AudioPlayerControllerService audioController;

  const PlaylistsView({
    super.key,
    required this.libraryController,
    required this.audioController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: libraryController,
      builder: (context, _) {
        final playlists = libraryController.playlists;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          appBar: AppBar(
            title: const Text('Minhas Playlists'),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_box_outlined, color: AppTheme.accentCyan),
                tooltip: 'Nova Playlist',
                onPressed: () => _showCreatePlaylistDialog(context),
              ),
            ],
          ),
          body: playlists.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.queue_music, size: 70, color: Colors.white24),
                      const SizedBox(height: 16),
                      const Text('Nenhuma playlist criada',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white70)),
                      const SizedBox(height: 8),
                      const Text('Organize suas músicas favoritas em listas personalizadas.',
                          style: TextStyle(color: Colors.white38)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
                        icon: const Icon(Icons.add),
                        label: const Text('Criar Primeira Playlist'),
                        onPressed: () => _showCreatePlaylistDialog(context),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: playlists.length,
                  itemBuilder: (ctx, index) {
                    final pl = playlists[index];
                    final count = pl.songIds.length;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.purple, AppTheme.primaryRed],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.playlist_play, color: Colors.white, size: 28),
                        ),
                        title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text('$count faixa(s)', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white38),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => PlaylistDetailView(
                                playlist: pl,
                                libraryController: libraryController,
                                audioController: audioController,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Nova Playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Nome da playlist (ex: Melhores do Rock)',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(child: const Text('Cancelar', style: TextStyle(color: Colors.white60)), onPressed: () => Navigator.pop(ctx)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            child: const Text('Criar'),
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                libraryController.createPlaylist(controller.text.trim());
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }
}
