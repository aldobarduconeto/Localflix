import 'package:material_ui/material_ui.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/online_music_controller.dart';
import '../../models/online_music_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../../widgets/tv_focusable.dart';
import 'online_playlist_detail_sheet.dart';

class OnlineMusicSearchView extends StatefulWidget {
  final OnlineMusicController onlineController;
  final AudioPlayerControllerService audioController;

  const OnlineMusicSearchView({
    super.key,
    required this.onlineController,
    required this.audioController,
  });

  @override
  State<OnlineMusicSearchView> createState() => _OnlineMusicSearchViewState();
}

class _OnlineMusicSearchViewState extends State<OnlineMusicSearchView> {
  final TextEditingController _searchFieldController = TextEditingController();

  final List<String> _quickSuggestions = [
    'Top Brasil',
    "Today's Top Hits",
    'Rock Classics',
    'Lo-Fi Beats',
    'Sertanejo',
    'Pop Internacional',
    'Ana Castela',
    'The Weeknd',
    'Coldplay',
  ];

  @override
  void dispose() {
    _searchFieldController.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    _searchFieldController.text = query;
    widget.onlineController.search(query);
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.onlineController;
    final audio = widget.audioController;

    return ListenableBuilder(
      listenable: online,
      builder: (context, _) {
        final isSearching = online.isSearching;
        final results = online.searchResults;
        final hasActiveQuery = online.currentQuery.isNotEmpty;
        final playlists = hasActiveQuery ? online.searchedPlaylists : online.curatedPlaylists;

        return Column(
          children: [
            // --- SEARCH BAR (SPOTIFY STYLE) ---
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF242434),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: TextField(
                controller: _searchFieldController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Buscar músicas, artistas ou playlists...',
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.accentCyan),
                  suffixIcon: _searchFieldController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, color: Colors.white54),
                          onPressed: () {
                            _searchFieldController.clear();
                            online.search('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                onChanged: (val) => online.search(val),
                onSubmitted: (val) => online.search(val),
              ),
            ),

            // --- QUICK SUGGESTIONS PILLS ---
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _quickSuggestions.length,
                itemBuilder: (ctx, index) {
                  final tag = _quickSuggestions[index];
                  final isCurrent = online.currentQuery.toLowerCase() == tag.toLowerCase();
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      backgroundColor: isCurrent ? AppTheme.accentCyan : const Color(0xFF1E1E2C),
                      side: BorderSide(color: isCurrent ? AppTheme.accentCyan : Colors.white12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      label: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: isCurrent ? Colors.black : Colors.white70,
                        ),
                      ),
                      onPressed: () => _performSearch(tag),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // --- CONTENT BODY ---
            Expanded(
              child: isSearching
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.accentCyan),
                    )
                  : ListView(
                      padding: const EdgeInsets.only(bottom: 90),
                      children: [
                        // Section: Curated Playlists (Spotify)
                        if (playlists.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              children: [
                                const Text(
                                  'Playlists em Destaque',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1DB954).withValues(alpha: 0.2), // Spotify Green
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFF1DB954), width: 0.8),
                                  ),
                                  child: const Text(
                                    'SPOTIFY',
                                    style: TextStyle(
                                      color: Color(0xFF1DB954),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 170,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: playlists.length,
                              itemBuilder: (ctx, index) {
                                final pl = playlists[index];
                                return Container(
                                  width: 140,
                                  margin: const EdgeInsets.only(right: 12),
                                  child: TvFocusable(
                                    onTap: () {
                                      showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (c) => OnlinePlaylistDetailSheet(
                                          playlist: pl,
                                          audioController: audio,
                                        ),
                                      );
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppTheme.cardBackground,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.white10),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                        // Cover
                                        Expanded(
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Image.network(
                                                pl.coverUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => Container(
                                                  color: const Color(0xFF2E2E3E),
                                                  child: const Icon(Icons.music_note, color: Colors.white38),
                                                ),
                                              ),
                                              Positioned(
                                                bottom: 6,
                                                right: 6,
                                                child: Container(
                                                  padding: const EdgeInsets.all(6),
                                                  decoration: const BoxDecoration(
                                                    color: AppTheme.accentCyan,
                                                    shape: BoxShape.circle,
                                                  ),
                                                  child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 16),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                pl.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                pl.creator,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 10, color: Colors.white54),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Section: Search Results / Trending Tracks
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(
                            hasActiveQuery ? 'Músicas Encontradas' : 'Em Alta no Momento',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        if (results.isEmpty && hasActiveQuery)
                          const Padding(
                            padding: EdgeInsets.all(32.0),
                            child: Center(
                              child: Text(
                                'Nenhuma música encontrada para esta busca.',
                                style: TextStyle(color: Colors.white54),
                              ),
                            ),
                          )
                        else
                          ...List.generate(
                            results.isNotEmpty ? results.length : _getDefaultTrending(online).length,
                            (index) {
                              final track = results.isNotEmpty
                                  ? results[index]
                                  : _getDefaultTrending(online)[index];
                              final isCurrent = audio.currentSong?.id == track.id;

                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isCurrent ? AppTheme.surfaceColor : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                  leading: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: track.coverUrl.isNotEmpty
                                        ? Image.network(
                                            track.coverUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => _buildFallbackIcon(),
                                          )
                                        : _buildFallbackIcon(),
                                  ),
                                  title: Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isCurrent ? AppTheme.accentCyan : Colors.white,
                                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${track.artist} • ${track.source}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        AppFormatters.formatDuration(track.duration),
                                        style: const TextStyle(color: Colors.white38, fontSize: 11),
                                      ),
                                      const SizedBox(width: 8),
                                      Icon(
                                        isCurrent ? Icons.equalizer_rounded : Icons.play_arrow_rounded,
                                        color: isCurrent ? AppTheme.accentCyan : Colors.white70,
                                        size: 24,
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    audio.playOnlineTrack(
                                      track,
                                      queue: results.isNotEmpty ? results : _getDefaultTrending(online),
                                      initialIndex: index,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  List<OnlineTrackModel> _getDefaultTrending(OnlineMusicController controller) {
    final list = <OnlineTrackModel>[];
    for (final pl in controller.curatedPlaylists) {
      list.addAll(pl.tracks);
    }
    return list;
  }

  Widget _buildFallbackIcon() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Colors.purple, AppTheme.primaryRed]),
      ),
      child: const Icon(Icons.music_note, color: Colors.white, size: 20),
    );
  }
}
