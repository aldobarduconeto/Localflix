import 'package:material_ui/material_ui.dart';
import '../../controllers/app_update_controller.dart';
import '../../controllers/audio_equalizer_controller.dart';
import '../../controllers/audio_player_controller_service.dart';
import '../../controllers/bookmark_controller.dart';
import '../../controllers/cast_controller.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/live_tv_controller.dart';
import '../../controllers/lyrics_controller.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/online_music_controller.dart';
import '../../controllers/permissions_controller.dart';
import '../../controllers/stats_history_controller.dart';
import '../../controllers/tmdb_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/live_channel_model.dart';
import '../../services/tv_input_service.dart';
import '../../utils/theme.dart';
import '../../widgets/media_card.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/tv_focusable.dart';
import '../common/update_dialog.dart';
import '../library/import_media_view.dart';
import '../live/live_tv_view.dart';
import '../movies/movie_detail_view.dart';
import '../music/audio_equalizer_sheet.dart';
import '../music/music_view.dart';
import '../player/cast_device_sheet.dart';
import '../player/local_video_player_view.dart';
import '../series/series_detail_view.dart';
import '../settings/settings_view.dart';
import '../stats/stats_history_view.dart';
import '../streaming/free_streaming_detail_view.dart';
import '../streaming/free_streaming_view.dart';
import 'local_media_library_tab.dart';

class HomeView extends StatefulWidget {
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;
  final AudioPlayerControllerService audioController;
  final StatsHistoryController statsController;
  final BookmarkController bookmarkController;
  final PermissionsController permissionsController;
  final LiveTvController liveController;
  final FreeStreamingController streamingController;
  final OnlineMusicController onlineMusicController;
  final TmdbController tmdbController;
  final AppUpdateController appUpdateController;
  final AudioEqualizerController? equalizerController;
  final CastController? castController;
  final LyricsController? lyricsController;

  const HomeView({
    super.key,
    required this.libraryController,
    required this.videoController,
    required this.audioController,
    required this.statsController,
    required this.bookmarkController,
    required this.permissionsController,
    required this.liveController,
    required this.streamingController,
    required this.onlineMusicController,
    required this.tmdbController,
    required this.appUpdateController,
    this.equalizerController,
    this.castController,
    this.lyricsController,
  });

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  int _currentIndex = 0;
  bool _isSearchActive = false;
  final TextEditingController _searchFieldController = TextEditingController();

  @override
  void dispose() {
    _searchFieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.libraryController;
    final video = widget.videoController;
    final audio = widget.audioController;
    final live = widget.liveController;
    final streaming = widget.streamingController;

    final pages = [
      _buildDashboard(context, library, video, live, streaming),
      LiveTvView(liveController: live, videoController: video),
      FreeStreamingView(streamingController: streaming, videoController: video),
      LocalMediaLibraryTab(libraryController: library, videoController: video),
      MusicView(
        libraryController: library,
        audioController: audio,
        onlineController: widget.onlineMusicController,
      ),
    ];

    final isWidescreen = MediaQuery.of(context).size.width >= 720;

    return TvInputListener(
      videoController: video,
      audioController: audio,
      onSearchAction: () {
        setState(() {
          _isSearchActive = !_isSearchActive;
          if (!_isSearchActive) {
            _searchFieldController.clear();
            library.setSearchQuery('');
            live.setSearchQuery('');
            streaming.setSearchQuery('');
          }
        });
      },
      onBackAction: () {
        if (_isSearchActive) {
          setState(() {
            _isSearchActive = false;
            _searchFieldController.clear();
            library.setSearchQuery('');
            live.setSearchQuery('');
            streaming.setSearchQuery('');
          });
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.darkBackground,
        appBar: AppBar(
          title: _isSearchActive
              ? TextField(
                  controller: _searchFieldController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Pesquisar canais, filmes, séries...',
                    hintStyle: TextStyle(color: Colors.white38),
                    border: InputBorder.none,
                  ),
                  onChanged: (val) {
                    library.setSearchQuery(val);
                    live.setSearchQuery(val);
                    streaming.setSearchQuery(val);
                  },
                )
              : Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'LOCAL',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'FLIX',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        letterSpacing: 1.5,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    if (isWidescreen) ...[
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accentCyan.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.4)),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.tv_rounded, size: 14, color: AppTheme.accentCyan),
                            SizedBox(width: 6),
                            Text(
                              'MODO TV & GAMEPAD ATIVO',
                              style: TextStyle(
                                color: AppTheme.accentCyan,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
          actions: [
            IconButton(
              icon: Icon(_isSearchActive ? Icons.close : Icons.search, color: Colors.white),
              onPressed: () {
                setState(() {
                  _isSearchActive = !_isSearchActive;
                  if (!_isSearchActive) {
                    _searchFieldController.clear();
                    library.setSearchQuery('');
                    live.setSearchQuery('');
                    streaming.setSearchQuery('');
                  }
                });
              },
            ),
            IconButton(
              icon: const Icon(Icons.cast_rounded, color: Colors.white70),
              tooltip: 'Transmitir / Cast',
              onPressed: () {
                final cast = widget.castController ?? CastController();
                CastDeviceSheet.show(context, cast, 'LocalFlix Hub');
              },
            ),
            IconButton(
              icon: const Icon(Icons.graphic_eq_rounded, color: AppTheme.accentCyan),
              tooltip: 'Equalizador de Áudio',
              onPressed: () {
                final eq = widget.equalizerController ?? AudioEqualizerController();
                AudioEqualizerSheet.show(context, eq);
              },
            ),
            IconButton(
              icon: const Icon(Icons.bar_chart_rounded, color: Colors.white70),
              tooltip: 'Estatísticas & Histórico',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => StatsHistoryView(statsController: widget.statsController),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.add_to_photos_rounded, color: AppTheme.accentCyan),
              tooltip: 'Importar Mídia Local',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ImportMediaView(libraryController: library),
                  ),
                );
              },
            ),
            ListenableBuilder(
              listenable: widget.appUpdateController,
              builder: (ctx, _) {
                if (!widget.appUpdateController.hasUpdate) return const SizedBox.shrink();
                return IconButton(
                  icon: const Badge(
                    backgroundColor: Colors.greenAccent,
                    child: Icon(Icons.system_update_rounded, color: AppTheme.accentCyan),
                  ),
                  tooltip: 'Nova Versão Disponível',
                  onPressed: () => UpdateDialog.show(context, widget.appUpdateController),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined, color: Colors.white70),
              tooltip: 'Configurações',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => SettingsView(
                      permissionsController: widget.permissionsController,
                      libraryController: library,
                      statsController: widget.statsController,
                      tmdbController: widget.tmdbController,
                      streamingController: widget.streamingController,
                      appUpdateController: widget.appUpdateController,
                      videoController: video,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: Row(
          children: [
            if (isWidescreen) _buildTvNavigationRail(context, audio),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: pages[_currentIndex]),
                  MiniPlayer(
                    audioController: audio,
                    equalizerController: widget.equalizerController,
                    lyricsController: widget.lyricsController,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: isWidescreen
            ? null
            : BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) => setState(() => _currentIndex = index),
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_filled),
                    label: 'Início',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.live_tv_rounded),
                    activeIcon: Icon(Icons.live_tv),
                    label: 'Ao Vivo',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.stream_rounded),
                    activeIcon: Icon(Icons.stream),
                    label: 'Streaming',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.folder_copy_outlined),
                    activeIcon: Icon(Icons.folder_copy),
                    label: 'Locais',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.music_note_outlined),
                    activeIcon: Icon(Icons.music_note),
                    label: 'Músicas',
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTvNavigationRail(BuildContext context, AudioPlayerControllerService audio) {
    final navItems = [
      (Icons.home_filled, 'Início'),
      (Icons.live_tv_rounded, 'Ao Vivo'),
      (Icons.stream_rounded, 'Streaming'),
      (Icons.folder_copy_rounded, 'Locais'),
      (Icons.music_note_rounded, 'Músicas'),
    ];

    return Container(
      width: 100,
      decoration: BoxDecoration(
        color: const Color(0xFF13131A),
        border: Border(
          right: BorderSide(color: Colors.white.withValues(alpha: 0.08), width: 1),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          for (int i = 0; i < navItems.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: TvFocusable(
                onTap: () => setState(() => _currentIndex = i),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: _currentIndex == i ? AppTheme.primaryRed.withValues(alpha: 0.18) : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: _currentIndex == i ? Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.6)) : null,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        navItems[i].$1,
                        color: _currentIndex == i ? AppTheme.primaryRed : Colors.white60,
                        size: 26,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        navItems[i].$2,
                        style: TextStyle(
                          color: _currentIndex == i ? Colors.white : Colors.white60,
                          fontSize: 11,
                          fontWeight: _currentIndex == i ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TvFocusable(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => SettingsView(
                      permissionsController: widget.permissionsController,
                      libraryController: widget.libraryController,
                      statsController: widget.statsController,
                      tmdbController: widget.tmdbController,
                      streamingController: widget.streamingController,
                      appUpdateController: widget.appUpdateController,
                      videoController: widget.videoController,
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.settings_outlined, color: Colors.white70, size: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context,
    MediaLibraryController library,
    VideoPlayerControllerService video,
    LiveTvController live,
    FreeStreamingController streaming,
  ) {
    return ListenableBuilder(
      listenable: Listenable.merge([library, live, streaming]),
      builder: (context, _) {
        if (library.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primaryRed));
        }

        final continueWatching = library.continueWatchingMovies;
        final liveChannels = live.channels.take(8).toList();
        final freeItems = streaming.catalog.take(8).toList();
        final localMovies = library.filteredMovies;
        final localSeries = library.filteredSeries;
        final songs = library.filteredSongs;

        final heroItem = freeItems.isNotEmpty ? freeItems.first : null;

        return RefreshIndicator(
          color: AppTheme.primaryRed,
          onRefresh: () async {
            await library.initialize();
            await live.initialize();
            await streaming.initialize();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Banner
                if (heroItem != null)
                  _buildHeroBanner(context, heroItem, video),

                const SizedBox(height: 16),

                // --- SEÇÃO: CANAIS AO VIVO EM DESTAQUE (Pluto TV, Runtime, Plex, Tubi TV) ---
                _buildSectionHeader(
                  context,
                  title: 'Canais Ao Vivo 24h (Sem Login)',
                  badge: 'FAST TV',
                  onSeeAll: () => setState(() => _currentIndex = 1),
                ),
                SizedBox(
                  height: 130,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: liveChannels.length,
                    itemBuilder: (ctx, index) {
                      final ch = liveChannels[index];
                      return GestureDetector(
                        onTap: () {
                          video.openLiveStream(
                            title: ch.name,
                            streamUrl: ch.streamUrl,
                            subtitle: '${ch.provider.displayName} • ${ch.category}',
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => LocalVideoPlayerView(
                                videoController: video,
                                bookmarkController: widget.bookmarkController,
                                castController: widget.castController,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 200,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _getProviderColor(ch.provider).withValues(alpha: 0.25),
                                const Color(0xFF1B1B26),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _getProviderColor(ch.provider).withValues(alpha: 0.4),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildTag(ch.provider.displayName, _getProviderColor(ch.provider)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryRed,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text('AO VIVO', style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              Text(
                                ch.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Text(
                                ch.currentProgram,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // --- SEÇÃO: STREAMING GRÁTIS EM DESTAQUE (Filmes e Séries VOD) ---
                _buildSectionHeader(
                  context,
                  title: 'Streaming Grátis Sem Login',
                  badge: '100% GRÁTIS',
                  onSeeAll: () => setState(() => _currentIndex = 2),
                ),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: freeItems.length,
                    itemBuilder: (ctx, index) {
                      final item = freeItems[index];
                      return MediaCard(
                        title: item.title,
                        subtitle: '${item.provider.displayName} • ${item.genre}',
                        tag: item.isSeries ? 'SÉRIE' : 'FILME',
                        posterUrl: item.posterUrl,
                        defaultIcon: item.isSeries ? Icons.tv_rounded : Icons.local_movies_rounded,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => FreeStreamingDetailView(
                                item: item,
                                streamingController: streaming,
                                videoController: video,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // --- SEÇÃO: CONTINUAR ASSISTINDO (LOCAL) ---
                if (continueWatching.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Continuar Assistindo (Local)',
                    onSeeAll: () => setState(() => _currentIndex = 3),
                  ),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: continueWatching.length,
                      itemBuilder: (ctx, index) {
                        final m = continueWatching[index];
                        return MediaCard(
                          title: m.title,
                          subtitle: '${m.releaseYear} • ${m.genre}',
                          tag: 'Continuar',
                          posterUrl: m.thumbnailPath,
                          progress: m.progress,
                          defaultIcon: Icons.movie_outlined,
                          onTap: () {
                            video.openMovie(m);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => LocalVideoPlayerView(
                                  videoController: video,
                                  bookmarkController: widget.bookmarkController,
                                  castController: widget.castController,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // --- SEÇÃO: FILMES LOCAIS ---
                if (localMovies.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Filmes Locais do Dispositivo',
                    onSeeAll: () => setState(() => _currentIndex = 3),
                  ),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: localMovies.length,
                      itemBuilder: (ctx, index) {
                        final m = localMovies[index];
                        return MediaCard(
                          title: m.title,
                          subtitle: m.genre,
                          posterUrl: m.thumbnailPath,
                          progress: m.progress,
                          defaultIcon: Icons.movie_outlined,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => MovieDetailView(
                                  movie: m,
                                  libraryController: library,
                                  videoController: video,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // --- SEÇÃO: SÉRIES LOCAIS ---
                if (localSeries.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Séries Locais & Temporadas',
                    onSeeAll: () => setState(() => _currentIndex = 3),
                  ),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: localSeries.length,
                      itemBuilder: (ctx, index) {
                        final s = localSeries[index];
                        return MediaCard(
                          title: s.title,
                          subtitle: '${s.seasons.length} Temp • ${s.totalEpisodes} Eps',
                          posterUrl: s.posterPath,
                          defaultIcon: Icons.tv_rounded,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (c) => SeriesDetailView(
                                  series: s,
                                  libraryController: library,
                                  videoController: video,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // --- SEÇÃO: MÚSICAS ---
                if (songs.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Músicas Locais Recentes',
                    onSeeAll: () => setState(() => _currentIndex = 4),
                  ),
                  SizedBox(
                    height: 180,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: songs.length,
                      itemBuilder: (ctx, index) {
                        final song = songs[index];
                        return MediaCard(
                          title: song.title,
                          subtitle: song.artist,
                          defaultIcon: Icons.music_note_rounded,
                          onTap: () {
                            widget.audioController.playSongList(songs, initialIndex: index);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    dynamic heroItem,
    VideoPlayerControllerService video,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF8B0000), Color(0xFF1B1B28)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.play_circle_fill_rounded,
              size: 200,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          if (heroItem.posterUrl != null && heroItem.posterUrl!.isNotEmpty)
            Positioned(
              right: 16,
              top: 16,
              bottom: 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  heroItem.posterUrl!,
                  width: 110,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${heroItem.provider.displayName.toUpperCase()} • SEM LOGIN',
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  heroItem.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  heroItem.synopsis,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                TvFocusable(
                  onTap: () {
                    video.openFreeStreaming(heroItem);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => LocalVideoPlayerView(
                          videoController: video,
                          bookmarkController: widget.bookmarkController,
                          castController: widget.castController,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow_rounded, color: Colors.black, size: 22),
                        SizedBox(width: 6),
                        Text(
                          'Assistir Agora Grátis',
                          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    String? badge,
    required VoidCallback onSeeAll,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              if (badge != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: AppTheme.accentCyan, width: 0.5),
                  ),
                  child: Text(badge, style: const TextStyle(color: AppTheme.accentCyan, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
          TvFocusable(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(6),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Text('Ver Todos', style: TextStyle(color: AppTheme.accentCyan, fontSize: 12)),
                  SizedBox(width: 2),
                  Icon(Icons.arrow_forward_ios, size: 10, color: AppTheme.accentCyan),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Color _getProviderColor(StreamProvider provider) {
    switch (provider) {
      case StreamProvider.plutoTv:
        return AppTheme.primaryRed;
      case StreamProvider.runtimeTv:
        return AppTheme.accentCyan;
      case StreamProvider.plexTv:
        return const Color(0xFFE5A00D);
      case StreamProvider.tubiTv:
        return const Color(0xFFFA3200);
    }
  }
}
