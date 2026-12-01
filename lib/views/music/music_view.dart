import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/online_music_controller.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../../widgets/app_empty_state.dart';
import '../library/import_media_view.dart';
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
        // Modern Pill Segmented Sub-tabs
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.darkBackground,
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.06),
                width: 1,
              ),
            ),
          ),
          child: Container(
            height: 38,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 0.8,
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppTheme.primaryRed,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryRed.withValues(alpha: 0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppTheme.textMuted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.travel_explore_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Spotify & Online'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.library_music_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Músicas Locais'),
                    ],
                  ),
                ),
              ],
            ),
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
          final hasSongs = widget.libraryController.songs.isNotEmpty;
          return AppEmptyState(
            icon: Icons.music_off_outlined,
            title: hasSongs ? 'Nenhuma música corresponde à busca' : 'Nenhuma música local encontrada',
            message: hasSongs
                ? 'Tente outro termo para encontrar uma música.'
                : 'Importe arquivos MP3, FLAC ou WAV para montar sua biblioteca.',
            action: hasSongs
                ? null
                : ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ImportMediaView(libraryController: widget.libraryController),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Importar músicas'),
                  ),
          );
        }

        return Column(
          children: [
            // Play all & Shuffle bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryRed,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                      elevation: 4,
                      shadowColor: AppTheme.primaryRed.withValues(alpha: 0.4),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Tocar Todas', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    onPressed: () {
                      widget.audioController.playSongList(songs, initialIndex: 0);
                    },
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    ),
                    icon: const Icon(Icons.shuffle_rounded, size: 18),
                    label: const Text('Aleatório', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    onPressed: () {
                      if (!widget.audioController.playbackState.isShuffleEnabled) {
                        widget.audioController.toggleShuffle();
                      }
                      widget.audioController.playSongList(songs, initialIndex: 0);
                    },
                  ),
                  const Spacer(),
                  Tooltip(
                    message: 'Playlists Locais',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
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
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          child: const Icon(Icons.queue_music_rounded, color: AppTheme.accentCyan, size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Songs List
            Expanded(
              child: ListView.builder(
                itemCount: songs.length,
                padding: const EdgeInsets.only(bottom: 80, left: 16, right: 16),
                itemBuilder: (context, index) {
                  final song = songs[index];
                  final isCurrent = widget.audioController.currentSong?.id == song.id;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppTheme.accentCyan.withValues(alpha: 0.1)
                          : AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrent
                            ? AppTheme.accentCyan.withValues(alpha: 0.4)
                            : Colors.white.withValues(alpha: 0.05),
                        width: 1,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? AppTheme.accentCyan.withValues(alpha: 0.25)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isCurrent ? Icons.volume_up_rounded : Icons.music_note_rounded,
                          color: isCurrent ? AppTheme.accentCyan : AppTheme.textSecondary,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isCurrent ? AppTheme.accentCyan : AppTheme.textPrimary,
                          fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 14,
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
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppFormatters.formatDuration(song.duration),
                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: Icon(
                              song.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: song.isFavorite ? AppTheme.primaryRed : Colors.white30,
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
