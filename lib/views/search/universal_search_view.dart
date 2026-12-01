import 'package:material_ui/material_ui.dart';
import '../../controllers/watchlist_controller.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/live_tv_controller.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../models/free_streaming_model.dart';
import '../../models/live_channel_model.dart';
import '../../models/movie_model.dart';
import '../../models/music_model.dart';
import '../../models/series_model.dart';
import '../../services/pluto_website_launcher.dart';
import '../../utils/theme.dart';
import '../player/local_video_player_view.dart';
import '../streaming/free_streaming_detail_view.dart';

enum SearchCategoryFilter {
  all('Todos'),
  movies('Filmes'),
  series('Séries'),
  liveTv('TV Ao Vivo'),
  streaming('Streaming'),
  music('Músicas');

  final String label;
  const SearchCategoryFilter(this.label);
}

class UniversalSearchView extends StatefulWidget {
  final MediaLibraryController libraryController;
  final LiveTvController liveController;
  final FreeStreamingController streamingController;
  final VideoPlayerControllerService videoController;
  final AudioPlayerControllerService audioController;
  final WatchlistController watchlistController;
  final String initialQuery;

  const UniversalSearchView({
    super.key,
    required this.libraryController,
    required this.liveController,
    required this.streamingController,
    required this.videoController,
    required this.audioController,
    required this.watchlistController,
    this.initialQuery = '',
  });

  static Future<void> show(
    BuildContext context, {
    required MediaLibraryController libraryController,
    required LiveTvController liveController,
    required FreeStreamingController streamingController,
    required VideoPlayerControllerService videoController,
    required AudioPlayerControllerService audioController,
    required WatchlistController watchlistController,
    String initialQuery = '',
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (ctx) => UniversalSearchView(
        libraryController: libraryController,
        liveController: liveController,
        streamingController: streamingController,
        videoController: videoController,
        audioController: audioController,
        watchlistController: watchlistController,
        initialQuery: initialQuery,
      ),
    );
  }

  @override
  State<UniversalSearchView> createState() => _UniversalSearchViewState();
}

class _UniversalSearchViewState extends State<UniversalSearchView> {
  late TextEditingController _textController;
  SearchCategoryFilter _selectedFilter = SearchCategoryFilter.all;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _textController.text.trim().toLowerCase();

    // Filtra dados em todas as fontes
    final movies = widget.libraryController.movies.where((m) {
      if (query.isEmpty) return true;
      return m.title.toLowerCase().contains(query) || m.genre.toLowerCase().contains(query);
    }).toList();

    final series = widget.libraryController.series.where((s) {
      if (query.isEmpty) return true;
      return s.title.toLowerCase().contains(query) || s.genre.toLowerCase().contains(query);
    }).toList();

    final channels = widget.liveController.channels.where((c) {
      if (query.isEmpty) return true;
      return c.name.toLowerCase().contains(query) || c.category.toLowerCase().contains(query);
    }).toList();

    final streaming = widget.streamingController.catalog.where((st) {
      if (query.isEmpty) return true;
      return st.title.toLowerCase().contains(query) ||
          st.genre.toLowerCase().contains(query) ||
          st.provider.displayName.toLowerCase().contains(query);
    }).toList();

    final songs = widget.libraryController.songs.where((tr) {
      if (query.isEmpty) return true;
      return tr.title.toLowerCase().contains(query) || tr.artist.toLowerCase().contains(query);
    }).toList();

    final totalResults = movies.length + series.length + channels.length + streaming.length + songs.length;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: Container(
          width: 820,
          height: 640,
          decoration: BoxDecoration(
            color: const Color(0xFF10121A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.9),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: AppTheme.accentCyan.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Barra de Busca Superior
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF161824),
                  border: Border(
                    bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: AppTheme.accentCyan, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        autofocus: true,
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                        decoration: const InputDecoration(
                          hintText: 'Pesquise em Filmes, Séries, Canais, Streaming e Músicas...',
                          hintStyle: TextStyle(color: Colors.white38, fontSize: 14),
                          border: InputBorder.none,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (_textController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white60, size: 20),
                        onPressed: () => setState(() => _textController.clear()),
                      ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('ESC', style: TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),

              // Chips de Categorias
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF12141F),
                  border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
                ),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: SearchCategoryFilter.values.map((f) {
                    final isSel = _selectedFilter == f;
                    int count = 0;
                    switch (f) {
                      case SearchCategoryFilter.all:
                        count = totalResults;
                        break;
                      case SearchCategoryFilter.movies:
                        count = movies.length;
                        break;
                      case SearchCategoryFilter.series:
                        count = series.length;
                        break;
                      case SearchCategoryFilter.liveTv:
                        count = channels.length;
                        break;
                      case SearchCategoryFilter.streaming:
                        count = streaming.length;
                        break;
                      case SearchCategoryFilter.music:
                        count = songs.length;
                        break;
                    }
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${f.label} ($count)'),
                        selected: isSel,
                        selectedColor: AppTheme.accentCyan,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        labelStyle: TextStyle(
                          color: isSel ? Colors.black : Colors.white70,
                          fontSize: 12,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) => setState(() => _selectedFilter = f),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Resultados Agrupados
              Expanded(
                child: totalResults == 0
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, size: 54, color: Colors.white.withValues(alpha: 0.3)),
                            const SizedBox(height: 12),
                            const Text('Nenhum resultado encontrado.', style: TextStyle(color: Colors.white70, fontSize: 15)),
                            const SizedBox(height: 4),
                            const Text('Tente buscar por outro título, gênero, canal ou artista.', style: TextStyle(color: Colors.white38, fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if ((_selectedFilter == SearchCategoryFilter.all || _selectedFilter == SearchCategoryFilter.movies) && movies.isNotEmpty)
                            _buildSection('Filmes Locais (${movies.length})', movies.map((m) => _buildMovieTile(m)).toList()),

                          if ((_selectedFilter == SearchCategoryFilter.all || _selectedFilter == SearchCategoryFilter.series) && series.isNotEmpty)
                            _buildSection('Séries (${series.length})', series.map((s) => _buildSeriesTile(s)).toList()),

                          if ((_selectedFilter == SearchCategoryFilter.all || _selectedFilter == SearchCategoryFilter.liveTv) && channels.isNotEmpty)
                            _buildSection('Canais Ao Vivo (${channels.length})', channels.map((c) => _buildChannelTile(c)).toList()),

                          if ((_selectedFilter == SearchCategoryFilter.all || _selectedFilter == SearchCategoryFilter.streaming) && streaming.isNotEmpty)
                            _buildSection('Catálogo Streaming (${streaming.length})', streaming.map((st) => _buildStreamingTile(st)).toList()),

                          if ((_selectedFilter == SearchCategoryFilter.all || _selectedFilter == SearchCategoryFilter.music) && songs.isNotEmpty)
                            _buildSection('Músicas (${songs.length})', songs.map((sg) => _buildSongTile(sg)).toList()),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            title,
            style: const TextStyle(color: AppTheme.accentCyan, fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
          ),
        ),
        ...items,
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildMovieTile(MovieModel movie) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 38,
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFF1E2130),
          borderRadius: BorderRadius.circular(6),
        ),
        clipBehavior: Clip.antiAlias,
        child: movie.thumbnailPath != null && movie.thumbnailPath!.startsWith('http')
            ? Image.network(movie.thumbnailPath!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.movie, size: 20))
            : const Icon(Icons.movie, size: 20, color: Colors.white60),
      ),
      title: Text(movie.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${movie.genre} • ${movie.formattedDuration}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      trailing: const Icon(Icons.play_circle_outline_rounded, color: AppTheme.accentCyan, size: 26),
      onTap: () {
        Navigator.pop(context);
        widget.videoController.openMovie(movie);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => LocalVideoPlayerView(videoController: widget.videoController)),
        );
      },
    );
  }

  Widget _buildSeriesTile(SeriesModel s) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 38,
        height: 52,
        decoration: BoxDecoration(color: const Color(0xFF1E2130), borderRadius: BorderRadius.circular(6)),
        clipBehavior: Clip.antiAlias,
        child: s.posterPath != null && s.posterPath!.startsWith('http')
            ? Image.network(s.posterPath!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.tv, size: 20))
            : const Icon(Icons.tv, size: 20, color: Colors.white60),
      ),
      title: Text(s.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${s.genre} • ${s.totalEpisodes} episódios', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      trailing: const Icon(Icons.play_circle_outline_rounded, color: AppTheme.accentCyan, size: 26),
      onTap: () {
        Navigator.pop(context);
        if (s.episodes.isNotEmpty) {
          widget.videoController.openEpisode(s, s.episodes.first);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (c) => LocalVideoPlayerView(videoController: widget.videoController)),
          );
        }
      },
    );
  }

  Widget _buildChannelTile(LiveChannelModel ch) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: const Color(0xFF1E2130), borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.live_tv_rounded, size: 20, color: Colors.redAccent),
      ),
      title: Text(ch.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${ch.provider.displayName} • ${ch.category}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      trailing: const Icon(Icons.play_circle_outline_rounded, color: Colors.redAccent, size: 26),
      onTap: () async {
        if (ch.provider == StreamProvider.plutoTv ||
            PlutoWebsiteLauncher.isPlutoUrl(ch.streamUrl)) {
          final messenger = ScaffoldMessenger.of(context);
          final navigator = Navigator.of(context, rootNavigator: true);
          Navigator.pop(context);
          final opened = await PlutoWebsiteLauncher.openOfficialSite(
            navigator,
            title: ch.name,
            url: ch.streamUrl,
          );
          if (!opened) {
            messenger.showSnackBar(
              const SnackBar(content: Text('A Pluto TV integrada não está disponível nesta plataforma.')),
            );
          }
          return;
        }
        Navigator.pop(context);
        widget.videoController.openLiveStream(title: ch.name, streamUrl: ch.streamUrl, subtitle: ch.currentProgram);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (c) => LocalVideoPlayerView(videoController: widget.videoController)),
        );
      },
    );
  }

  Widget _buildStreamingTile(FreeStreamingModel st) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 38,
        height: 52,
        decoration: BoxDecoration(color: const Color(0xFF1E2130), borderRadius: BorderRadius.circular(6)),
        clipBehavior: Clip.antiAlias,
        child: st.posterUrl != null && st.posterUrl!.startsWith('http')
            ? Image.network(st.posterUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.stream, size: 20))
            : const Icon(Icons.stream, size: 20, color: Colors.white60),
      ),
      title: Text(st.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${st.provider.displayName} • ${st.genre}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white54, size: 16),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (c) => FreeStreamingDetailView(
              item: st,
              streamingController: widget.streamingController,
              watchlistController: widget.watchlistController,
              videoController: widget.videoController,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSongTile(SongModel sg) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: const Color(0xFF1E2130), borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.music_note_rounded, size: 20, color: Colors.greenAccent),
      ),
      title: Text(sg.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      subtitle: Text('${sg.artist} • ${sg.album}', style: const TextStyle(color: Colors.white54, fontSize: 11)),
      trailing: const Icon(Icons.play_circle_outline_rounded, color: Colors.greenAccent, size: 26),
      onTap: () {
        Navigator.pop(context);
        widget.audioController.playSingleSong(sg);
      },
    );
  }
}
