import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/services.dart';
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
import '../../models/media_type.dart';
import '../../models/free_streaming_model.dart';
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
import '../../controllers/continue_watching_controller.dart';
import '../../controllers/watchlist_controller.dart';
import '../../widgets/continue_watching_card.dart';
import '../../widgets/mini_video_player_overlay.dart';
import '../../widgets/desktop_keyboard_shortcuts_handler.dart';
import '../search/universal_search_view.dart';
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
  final ContinueWatchingController continueWatchingController;
  final WatchlistController watchlistController;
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
    required this.continueWatchingController,
    required this.watchlistController,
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
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  bool _isFullscreen = false;
  bool _isSearchFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchFieldController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String val) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      final q = val.trim();
      widget.libraryController.setSearchQuery(q);
      widget.liveController.setSearchQuery(q);
      widget.streamingController.setSearchQuery(q);
      if (q.isNotEmpty && _currentIndex == 4) {
        widget.onlineMusicController.search(q);
      }
      setState(() {
        _isSearchActive = q.isNotEmpty;
      });
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchFieldController.clear();
    widget.libraryController.setSearchQuery('');
    widget.liveController.setSearchQuery('');
    widget.streamingController.setSearchQuery('');
    setState(() {
      _isSearchActive = false;
    });
  }

  void _toggleFullScreen() {
    setState(() => _isFullscreen = !_isFullscreen);
    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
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

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () {
          _searchFocusNode.requestFocus();
          _searchFieldController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _searchFieldController.text.length,
          );
        },
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () {
          _searchFocusNode.requestFocus();
          _searchFieldController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _searchFieldController.text.length,
          );
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_searchFieldController.text.isNotEmpty || _searchFocusNode.hasFocus) {
            _clearSearch();
            _searchFocusNode.unfocus();
          }
        },
        const SingleActivator(LogicalKeyboardKey.f11): _toggleFullScreen,
      },
      child: DesktopKeyboardShortcutsHandler(
        videoController: video,
        audioController: audio,
        child: TvInputListener(
          videoController: video,
          audioController: audio,
          onSearchAction: () {
            UniversalSearchView.show(
              context,
              libraryController: library,
              liveController: live,
              streamingController: streaming,
              videoController: video,
              audioController: audio,
              initialQuery: _searchFieldController.text,
            );
          },
          onBackAction: () {
            if (_isSearchActive) {
              _clearSearch();
              _searchFocusNode.unfocus();
            }
          },
          child: Stack(
            children: [
              Scaffold(
                backgroundColor: AppTheme.darkBackground,
                body: SafeArea(
                  child: Column(
                    children: [
                      _buildUnifiedHeaderBar(context, library, video, live, streaming, audio, isWidescreen),
                      if (_searchFieldController.text.trim().isNotEmpty)
                        _buildActiveSearchBanner(library, live, streaming),
                      Expanded(
                        child: isWidescreen
                            ? Row(
                                children: [
                                  _buildUnifiedSidebar(context, library),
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
                              )
                            : Column(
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
                ),
                bottomNavigationBar: isWidescreen
                    ? null
                    : ClipRRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF0C0E15).withValues(alpha: 0.94),
                              border: Border(
                                top: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 1,
                                ),
                              ),
                            ),
                            child: BottomNavigationBar(
                              backgroundColor: Colors.transparent,
                              elevation: 0,
                              currentIndex: _currentIndex,
                              onTap: (index) => setState(() => _currentIndex = index),
                              items: const [
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.explore_outlined),
                                  activeIcon: Icon(Icons.explore_rounded),
                                  label: 'Início',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.live_tv_outlined),
                                  activeIcon: Icon(Icons.live_tv_rounded),
                                  label: 'Ao Vivo',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.play_circle_outline_rounded),
                                  activeIcon: Icon(Icons.play_circle_filled_rounded),
                                  label: 'Streaming',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.folder_open_outlined),
                                  activeIcon: Icon(Icons.folder_rounded),
                                  label: 'Locais',
                                ),
                                BottomNavigationBarItem(
                                  icon: Icon(Icons.music_note_outlined),
                                  activeIcon: Icon(Icons.music_note_rounded),
                                  label: 'Músicas',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),

              // Mini Player Flutuante (Picture-in-Picture)
              MiniVideoPlayerOverlay(videoController: video),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWindowDot(Color color) {
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedHeaderBar(
    BuildContext context,
    MediaLibraryController library,
    VideoPlayerControllerService video,
    LiveTvController live,
    FreeStreamingController streaming,
    AudioPlayerControllerService audio,
    bool isWidescreen,
  ) {
    const tabTitles = [
      'Início',
      'Canais Ao Vivo',
      'Streaming',
      'Biblioteca Local',
      'Músicas',
    ];

    final isMac = Platform.isMacOS;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 680;

    return Container(
      height: 58,
      padding: EdgeInsets.symmetric(horizontal: isWidescreen ? 16 : 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F111A),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // On compact mobile when search is actively focused: show back/cancel button
          if (isCompact && _isSearchFocused) ...[
            Tooltip(
              message: 'Fechar busca',
              child: InkWell(
                onTap: () {
                  _clearSearch();
                  _searchFocusNode.unfocus();
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                ),
              ),
            ),
          ] else ...[
            // Left: Native macOS traffic lights if on Mac, or App Brand
            if (isMac) ...[
              Row(
                children: [
                  _buildWindowDot(const Color(0xFFFF5F56)),
                  const SizedBox(width: 6),
                  _buildWindowDot(const Color(0xFFFFBD2E)),
                  const SizedBox(width: 6),
                  _buildWindowDot(const Color(0xFF27C93F)),
                  const SizedBox(width: 12),
                ],
              ),
            ],

            // App Brand Logo
            InkWell(
              onTap: () => setState(() => _currentIndex = 0),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryRed.withValues(alpha: 0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'LOCAL',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'FLIX',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (isWidescreen) ...[
              const SizedBox(width: 14),
              Container(
                height: 20,
                width: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              const SizedBox(width: 14),
              // Current Section Breadcrumb Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppTheme.accentCyan,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      tabTitles[_currentIndex],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(width: 12),
          ],

          // Center: Expanded / Spacious Modern Search Bar
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 38,
                  decoration: BoxDecoration(
                    color: _isSearchFocused
                        ? const Color(0xFF1B1E2D)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isSearchFocused
                          ? AppTheme.accentCyan.withValues(alpha: 0.8)
                          : (_searchFieldController.text.isNotEmpty
                              ? AppTheme.accentCyan.withValues(alpha: 0.4)
                              : Colors.white.withValues(alpha: 0.1)),
                      width: _isSearchFocused ? 1.4 : 1.0,
                    ),
                    boxShadow: _isSearchFocused
                        ? [
                            BoxShadow(
                              color: AppTheme.accentCyan.withValues(alpha: 0.15),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: _isSearchFocused ? AppTheme.accentCyan : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchFieldController,
                          focusNode: _searchFocusNode,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: isWidescreen
                                ? 'Buscar filmes, séries, canais, músicas...'
                                : 'Buscar mídia...',
                            hintStyle: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 12.5,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: _onSearchQueryChanged,
                        ),
                      ),
                      if (_searchFieldController.text.isNotEmpty) ...[
                        Tooltip(
                          message: 'Limpar busca (Esc)',
                          child: InkWell(
                            onTap: _clearSearch,
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close_rounded, size: 14, color: Colors.white70),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ] else if (isWidescreen) ...[
                        // Keyboard shortcut hint - Clicar abre a Busca Global Universal
                        GestureDetector(
                          onTap: () {
                            UniversalSearchView.show(
                              context,
                              libraryController: library,
                              liveController: live,
                              streamingController: streaming,
                              videoController: video,
                              audioController: audio,
                              initialQuery: _searchFieldController.text,
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              isMac ? '⌘K' : 'Ctrl + K',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textMuted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Right: Action Tools (Responsive)
          if (!isCompact) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMacActionButton(
                  icon: const Icon(Icons.manage_search_rounded, size: 19, color: AppTheme.accentCyan),
                  tooltip: 'Busca Global Universal (Ctrl+K)',
                  onPressed: () {
                    UniversalSearchView.show(
                      context,
                      libraryController: library,
                      liveController: live,
                      streamingController: streaming,
                      videoController: video,
                      audioController: audio,
                      initialQuery: _searchFieldController.text,
                    );
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.bookmarks_rounded, size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Minha Lista',
                  onPressed: () {
                    setState(() => _currentIndex = 0);
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.cast_rounded, size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Transmitir / Cast',
                  onPressed: () {
                    final cast = widget.castController ?? CastController();
                    CastDeviceSheet.show(context, cast, 'LocalFlix Hub');
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.tune_rounded, size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Equalizador de Áudio',
                  onPressed: () {
                    final eq = widget.equalizerController ?? AudioEqualizerController();
                    AudioEqualizerSheet.show(context, eq);
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.bar_chart_rounded, size: 18, color: AppTheme.textSecondary),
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
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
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
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.settings_outlined, size: 18, color: AppTheme.textSecondary),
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
                if (isWidescreen) ...[
                  const SizedBox(width: 6),
                  _buildMacActionButton(
                    icon: Icon(
                      _isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                      size: 19,
                      color: _isFullscreen ? AppTheme.accentCyan : AppTheme.textSecondary,
                    ),
                    tooltip: _isFullscreen ? 'Sair da Tela Cheia (F11)' : 'Tela Cheia (F11)',
                    onPressed: _toggleFullScreen,
                  ),
                ],
                ListenableBuilder(
                  listenable: widget.appUpdateController,
                  builder: (ctx, _) {
                    if (!widget.appUpdateController.hasUpdate) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _buildMacActionButton(
                        icon: const Icon(Icons.system_update_rounded, size: 18, color: Colors.greenAccent),
                        tooltip: 'Nova Versão Disponível',
                        onPressed: () => UpdateDialog.show(context, widget.appUpdateController),
                      ),
                    );
                  },
                ),
              ],
            ),
          ] else ...[
            // Compact mobile toolbar: Import + Overflow Menu (no horizontal overflow)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMacActionButton(
                  icon: const Icon(Icons.add_rounded, size: 20, color: Colors.white),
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
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: 'Mais Opções',
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  color: const Color(0xFF1B1E2D),
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: const Icon(Icons.more_vert_rounded, size: 18, color: AppTheme.textSecondary),
                  ),
                  onSelected: (val) {
                    switch (val) {
                      case 'cast':
                        final cast = widget.castController ?? CastController();
                        CastDeviceSheet.show(context, cast, 'LocalFlix Hub');
                        break;
                      case 'eq':
                        final eq = widget.equalizerController ?? AudioEqualizerController();
                        AudioEqualizerSheet.show(context, eq);
                        break;
                      case 'stats':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => StatsHistoryView(statsController: widget.statsController),
                          ),
                        );
                        break;
                      case 'settings':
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
                        break;
                    }
                  },
                  itemBuilder: (ctx) => const [
                    PopupMenuItem(
                      value: 'cast',
                      child: Row(
                        children: [
                          Icon(Icons.cast_rounded, size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Transmitir / Cast', style: TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'eq',
                      child: Row(
                        children: [
                          Icon(Icons.tune_rounded, size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Equalizador de Áudio', style: TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'stats',
                      child: Row(
                        children: [
                          Icon(Icons.bar_chart_rounded, size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Estatísticas & Histórico', style: TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuDivider(height: 1),
                    PopupMenuItem(
                      value: 'settings',
                      child: Row(
                        children: [
                          Icon(Icons.settings_outlined, size: 18, color: Colors.white70),
                          SizedBox(width: 12),
                          Text('Configurações', style: TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                ListenableBuilder(
                  listenable: widget.appUpdateController,
                  builder: (ctx, _) {
                    if (!widget.appUpdateController.hasUpdate) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: _buildMacActionButton(
                        icon: const Icon(Icons.system_update_rounded, size: 18, color: Colors.greenAccent),
                        tooltip: 'Nova Versão Disponível',
                        onPressed: () => UpdateDialog.show(context, widget.appUpdateController),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveSearchBanner(
    MediaLibraryController library,
    LiveTvController live,
    FreeStreamingController streaming,
  ) {
    final q = _searchFieldController.text.trim();
    final totalMatches = library.filteredMovies.length +
        library.filteredSeries.length +
        library.filteredSongs.length +
        live.filteredChannels.length +
        streaming.filteredCatalog.length;
    final isCompact = MediaQuery.of(context).size.width < 500;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.accentCyan.withValues(alpha: 0.09),
        border: Border(
          bottom: BorderSide(
            color: AppTheme.accentCyan.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.filter_alt_rounded, size: 16, color: AppTheme.accentCyan),
          const SizedBox(width: 8),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isCompact) ...[
                  Text(
                    'Buscando por: ',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                ],
                Flexible(
                  child: Text(
                    '"$q"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppTheme.accentCyan.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              isCompact ? '$totalMatches' : '$totalMatches resultado${totalMatches == 1 ? '' : 's'}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.accentCyan,
              ),
            ),
          ),
          const Spacer(),
          Tooltip(
            message: 'Limpar busca',
            child: InkWell(
              onTap: _clearSearch,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.close_rounded, size: 14, color: Colors.white70),
                    if (!isCompact) ...[
                      const SizedBox(width: 4),
                      const Text(
                        'Limpar busca',
                        style: TextStyle(fontSize: 11.5, color: Colors.white70),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedSidebar(
    BuildContext context,
    MediaLibraryController library,
  ) {
    return Container(
      width: 220,
      decoration: BoxDecoration(
        color: const Color(0xFF13151E),
        border: Border(
          right: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          // Navigation sections
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _buildSidebarSectionLabel('DESCUBRA'),
                _buildSidebarItem(
                  index: 0,
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  label: 'Início',
                ),
                _buildSidebarItem(
                  index: 1,
                  icon: Icons.live_tv_outlined,
                  activeIcon: Icons.live_tv_rounded,
                  label: 'Ao Vivo',
                ),
                _buildSidebarItem(
                  index: 2,
                  icon: Icons.play_circle_outline_rounded,
                  activeIcon: Icons.play_circle_filled_rounded,
                  label: 'Streaming',
                ),
                const SizedBox(height: 16),
                _buildSidebarSectionLabel('BIBLIOTECA'),
                _buildSidebarItem(
                  index: 3,
                  icon: Icons.folder_open_outlined,
                  activeIcon: Icons.folder_rounded,
                  label: 'Locais',
                ),
                _buildSidebarItem(
                  index: 4,
                  icon: Icons.music_note_outlined,
                  activeIcon: Icons.music_note_rounded,
                  label: 'Músicas',
                ),
              ],
            ),
          ),

          // Bottom Settings / Profile
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.06),
                  width: 1,
                ),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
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
                        videoController: widget.videoController,
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(8),
                hoverColor: Colors.white.withValues(alpha: 0.04),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.settings_outlined, size: 15, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Configurações',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarSectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF64748B),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _currentIndex = index),
          borderRadius: BorderRadius.circular(8),
          hoverColor: Colors.white.withValues(alpha: 0.04),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF0A84FF).withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? Border.all(
                      color: const Color(0xFF0A84FF).withValues(alpha: 0.35),
                      width: 0.8,
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 18,
                  color: isSelected ? const Color(0xFF64B5F6) : AppTheme.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMacActionButton({
    required Widget icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          hoverColor: Colors.white.withValues(alpha: 0.08),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Center(child: icon),
          ),
        ),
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
      listenable: Listenable.merge([
        library,
        live,
        streaming,
        widget.continueWatchingController,
        widget.watchlistController,
      ]),
      builder: (context, _) {
        if (library.isLoading) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.primaryRed));
        }

        final liveChannels = live.channels.take(8).toList();
        final freeItems = streaming.catalog.take(8).toList();
        final localMovies = library.filteredMovies;
        final localSeries = library.filteredSeries;
        final songs = library.filteredSongs;
        final continueWatching = library.continueWatching;
        final continueItems = widget.continueWatchingController.items;
        final watchlistItems = widget.watchlistController.items;

        final heroItem = freeItems.isNotEmpty ? freeItems.first : null;

        return RefreshIndicator(
          color: AppTheme.primaryRed,
          onRefresh: () async {
            await library.initialize();
            await live.initialize();
            await streaming.initialize();
            await widget.continueWatchingController.initialize();
            await widget.watchlistController.initialize();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Spotlight Banner
                if (heroItem != null)
                  _buildHeroBanner(context, heroItem, video),

                const SizedBox(height: 20),

                // --- SEÇÃO: CONTINUAR ASSISTINDO (MEMÓRIA DE POSIÇÃO E EPISÓDIO) ---
                if (continueItems.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Continuar Assistindo',
                    badge: '${continueItems.length} EM PROGRESSO',
                  ),
                  SizedBox(
                    height: 155,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: continueItems.length,
                      itemBuilder: (ctx, index) {
                        final item = continueItems[index];
                        return ContinueWatchingCard(
                          item: item,
                          onTap: () async {
                            await video.resumeContinueWatching(item, streamingController: streaming);
                            if (context.mounted) {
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
                            }
                          },
                          onRemove: () => widget.continueWatchingController.remove(item.id),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // --- SEÇÃO: MINHA LISTA (WATCHLIST UNIFICADA) ---
                if (watchlistItems.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    title: 'Minha Lista',
                    badge: '${watchlistItems.length} SALVOS',
                  ),
                  SizedBox(
                    height: 204,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: watchlistItems.length,
                      itemBuilder: (ctx, index) {
                        final item = watchlistItems[index];
                        return MediaCard(
                          title: item.title,
                          subtitle: item.subtitle,
                          tag: item.mediaType.name.toUpperCase(),
                          posterUrl: item.posterUrl,
                          defaultIcon: Icons.bookmark_rounded,
                          onTap: () {
                            if (item.mediaType == MediaType.movie) {
                              try {
                                final mov = library.movies.firstWhere((m) => m.id == item.mediaId);
                                video.openMovie(mov);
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
                              } catch (_) {}
                            } else if (item.mediaType == MediaType.series) {
                              try {
                                final s = library.series.firstWhere((ser) => ser.id == item.mediaId);
                                if (s.episodes.isNotEmpty) {
                                  video.openEpisode(s, s.episodes.first);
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
                                }
                              } catch (_) {}
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // --- SEÇÃO: CANAIS AO VIVO EM DESTAQUE ---
                _buildSectionHeader(
                  context,
                  title: 'Canais Ao Vivo 24h',
                  badge: 'FAST TV',
                  onSeeAll: () => setState(() => _currentIndex = 1),
                ),
                SizedBox(
                  height: 140,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: liveChannels.length,
                    itemBuilder: (ctx, index) {
                      final ch = liveChannels[index];
                      final provColor = _getProviderColor(ch.provider);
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
                          width: 220,
                          margin: const EdgeInsets.only(right: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                provColor.withValues(alpha: 0.22),
                                const Color(0xFF141622),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: provColor.withValues(alpha: 0.45),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(child: _buildTag(ch.provider.displayName, provColor)),
                                  const SizedBox(width: 4),
                                  // Glowing Live Indicator
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.redAccent.withValues(alpha: 0.6),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: Colors.redAccent,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.redAccent.withValues(alpha: 0.8),
                                                blurRadius: 4,
                                                spreadRadius: 1,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        const Text(
                                          'AO VIVO',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                ch.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.play_circle_outline, size: 12, color: AppTheme.accentCyan),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      ch.currentProgram,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // --- SEÇÃO: STREAMING EM DESTAQUE ---
                _buildSectionHeader(
                  context,
                  title: 'Catálogo Streaming',
                  badge: 'ON DEMAND',
                  onSeeAll: () => setState(() => _currentIndex = 2),
                ),
                SizedBox(
                  height: 204,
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
                    height: 204,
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
                    height: 204,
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
                    height: 204,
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
                    height: 184,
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
    FreeStreamingModel heroItem,
    VideoPlayerControllerService video,
  ) {
    final provColor = _getProviderColor(heroItem.provider);
    final hasPoster = heroItem.posterUrl != null && heroItem.posterUrl!.isNotEmpty;
    final isCompact = MediaQuery.of(context).size.width < 600;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: isCompact ? 12 : 16, vertical: 10),
      constraints: BoxConstraints(minHeight: isCompact ? 230 : 260),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          // Background ambient gradient + image
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    provColor.withValues(alpha: 0.35),
                    const Color(0xFF151726),
                    AppTheme.darkBackground,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // If poster exists, show stretched ambient backdrop on the right
          if (hasPoster)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: isCompact ? 180 : 320,
              child: Image.network(
                heroItem.posterUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),

          // Vignette scrims
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.darkBackground.withValues(alpha: 0.95),
                    AppTheme.darkBackground.withValues(alpha: 0.8),
                    AppTheme.darkBackground.withValues(alpha: isCompact ? 0.4 : 0.2),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppTheme.darkBackground.withValues(alpha: 0.85),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Right Sharp Poster Artwork (Floating) - only on wide screens
          if (hasPoster && !isCompact)
            Positioned(
              right: 20,
              top: 20,
              bottom: 20,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.7),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.network(
                  heroItem.posterUrl!,
                  width: 130,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),

          // Hero Text and CTAs
          Padding(
            padding: EdgeInsets.all(isCompact ? 16.0 : 22.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Badges row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: provColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: provColor.withValues(alpha: 0.6), width: 1),
                      ),
                      child: Text(
                        heroItem.provider.displayName.toUpperCase(),
                        style: TextStyle(
                          color: provColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'ON DEMAND • HD',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Title
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Text(
                    heroItem.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      shadows: [
                        Shadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 2)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Synopsis
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Text(
                    heroItem.synopsis,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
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
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow_rounded, color: Colors.black, size: 22),
                            SizedBox(width: 6),
                            Text(
                              'Assistir Agora',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TvFocusable(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (c) => FreeStreamingDetailView(
                              item: heroItem,
                              streamingController: widget.streamingController,
                              videoController: video,
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Detalhes',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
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
    );
  }

  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    String? badge,
    VoidCallback? onSeeAll,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                // Accent bar indicator
                Container(
                  width: 3.5,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: AppTheme.accentCyan.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.6), width: 0.8),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: AppTheme.accentCyan,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onSeeAll != null)
            TvFocusable(
              onTap: onSeeAll,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 1,
                  ),
                ),
                child: const Row(
                  children: [
                    Text(
                      'Ver Todos',
                      style: TextStyle(
                        color: AppTheme.accentCyan,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppTheme.accentCyan),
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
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
