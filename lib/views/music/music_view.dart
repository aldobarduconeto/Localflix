import 'package:flutter/material.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/online_music_controller.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import 'online_music_search_view.dart';
import 'playlists_view.dart';

class MusicView extends StatefulWidget {
  final MediaLibraryController libraryController;
  final AudioPlayerControllerService audioController;
  final OnlineMusicController onlineController;

  const MusicView({
    super.key,
    required this.libraryController,
    required this.audioController,
    required this.onlineController,
  });

  @override
  State<MusicView> createState() => _MusicViewState();
}

class _MusicViewState extends State<MusicView> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Sub-tabs
        Container(
          color: const Color(0xFF141419),
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.accentCyan,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: const [
              Tab(
                text: 'Spotify & Online',
                icon: Icon(Icons.travel_explore_rounded, size: 20),
              ),
              Tab(
                text: 'Músicas Locais',
                icon: Icon(Icons.library_music_rounded, size: 20),
              ),
            ],
          ),
        ),

        // Body
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Spotify & Online Search
              OnlineMusicSearchView(
                onlineController: widget.onlineController,
                audioController: widget.audioController,
              ),

              // Tab 2: Local Audio Files
              _buildLocalMusicView(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocalMusicView(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.libraryController, widget.audioController]),
      builder: (context, _) {
        final songs = widget.libraryController.filteredSongs;

        if (songs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.music_off_outlined, size: 70, color: Colors.white24),
                const SizedBox(height: 16),
                const Text(
                  'Nenhuma música local encontrada',
                  style: TextStyle(fontSize: 18, color: Colors.white70, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Importe arquivos MP3, FLAC ou WAV pelo botão (+).',
                  style: TextStyle(fontSize: 14, color: Colors.white38),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            // Play all & Shuffle bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Tocar Todas', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () {
                      widget.audioController.playSongList(songs, initialIndex: 0);
                    },
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    icon: const Icon(Icons.shuffle, size: 18),
                    label: const Text('Aleatório'),
                    onPressed: () {
                      if (!widget.audioController.playbackState.isShuffleEnabled) {
                        widget.audioController.toggleShuffle();
                      }
                      widget.audioController.playSongList(songs, initialIndex: 0);
                    },
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.queue_music, color: AppTheme.accentCyan),
                    tooltip: 'Playlists Locais',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (c) => PlaylistsView(
                            libraryController: widget.libraryController,
                            audioController: widget.audioController,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Songs List
            Expanded(
              child: ListView.builder(
                itemCount: songs.length,
                padding: const EdgeInsets.only(bottom: 80),
                itemBuilder: (context, index) {
                  final song = songs[index];
                  final isCurrent = widget.audioController.currentSong?.id == song.id;

                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                    decoration: BoxDecoration(
                      color: isCurrent ? AppTheme.surfaceColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCurrent ? AppTheme.accentCyan.withOpacity(0.2) : AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isCurrent ? Icons.volume_up_rounded : Icons.music_note_rounded,
                          color: isCurrent ? AppTheme.accentCyan : Colors.white60,
                        ),
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent ? AppTheme.accentCyan : AppTheme.textPrimary,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        '${song.artist} • ${song.album}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppFormatters.formatDuration(song.duration),
                            style: const TextStyle(color: Colors.white38, fontSize: 12),
                          ),
                          IconButton(
                            icon: Icon(
                              song.isFavorite ? Icons.favorite : Icons.favorite_border,
                              color: song.isFavorite ? AppTheme.primaryRed : Colors.white38,
                              size: 20,
                            ),
                            onPressed: () => widget.libraryController.toggleSongFavorite(song.id),
                          ),
                        ],
                      ),
                      onTap: () {
                        widget.audioController.playSongList(songs, initialIndex: index);
                      },
                    ),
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
