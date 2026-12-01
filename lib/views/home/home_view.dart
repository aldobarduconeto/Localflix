import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';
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
import '../../controllers/video_player_controller_service.dart';
import '../../models/media_type.dart';
import '../../models/free_streaming_model.dart';
import '../../models/live_channel_model.dart';
import '../../services/tv_input_service.dart';
import '../../utils/theme.dart';
import '../../services/pluto_website_launcher.dart';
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

class _TrafficLightButton extends StatefulWidget {
  final Color color;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _TrafficLightButton({
    required this.color,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  State<_TrafficLightButton> createState() => _TrafficLightButtonState();
}

class _TrafficLightButtonState extends State<_TrafficLightButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 18,
            height: 24,
            child: Center(
              child: MouseRegion(
                onEnter: (_) => setState(() => _isHovered = true),
                onExit: (_) => setState(() => _isHovered = false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: _isHovered
                      ? Icon(widget.icon, size: 8, color: Colors.black54)
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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

class _HomeViewState extends State<HomeView> with WindowListener {
  int _currentIndex = 0;
  bool _isSearchActive = false;
  String _searchSelectedCategory = 'Todos';
  final TextEditingController _searchFieldController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  bool _isFullscreen = false;
  bool _isSearchFocused = false;
  bool _isWindowMaximized = false;

  @override
  void initState() {
    super.initState();
    if (_isDesktopPlatform) {
      windowManager.addListener(this);
    }
    _searchFocusNode.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocusNode.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    if (_isDesktopPlatform) {
      windowManager.removeListener(this);
    }
    _searchFieldController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchQueryChanged(String val) {
    _searchDebounce?.cancel();
    final q = val.trim();
    widget.libraryController.setSearchQuery(q);
    widget.liveController.setSearchQuery(q);
    widget.streamingController.setSearchQuery(q);
    if (_currentIndex == 4) {
      widget.onlineMusicController.search(q);
    }
    setState(() {
      _isSearchActive = q.isNotEmpty;
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchFieldController.clear();
    widget.libraryController.setSearchQuery('');
    widget.liveController.setSearchQuery('');
    widget.streamingController.setSearchQuery('');
    if (_currentIndex == 4) {
      widget.onlineMusicController.search('');
    }
    setState(() {
      _isSearchActive = false;
      _searchSelectedCategory = 'Todos';
    });
  }

  Future<void> _openPlutoWebsite(
    BuildContext context, {
    String title = 'Pluto TV',
    String? url,
  }) async {
    final opened = await PlutoWebsiteLauncher.openOfficialSite(
      Navigator.of(context),
      title: title,
      url: url,
    );
    if (!context.mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A Pluto TV integrada não está disponível nesta plataforma.')),
    );
  }

  bool get _isDesktopPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  Future<void> _toggleFullScreen() async {
    if (_isDesktopPlatform) {
      final isFullscreen = await windowManager.isFullScreen();
      await windowManager.setFullScreen(!isFullscreen);
      if (mounted) {
        setState(() => _isFullscreen = !isFullscreen);
      }
      return;
    }

    final enterFullscreen = !_isFullscreen;
    await SystemChrome.setEnabledSystemUIMode(
      enterFullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    if (mounted) {
      setState(() => _isFullscreen = enterFullscreen);
    }
  }

  @override
  void onWindowEnterFullScreen() {
    if (mounted) setState(() => _isFullscreen = true);
  }

  @override
  void onWindowLeaveFullScreen() {
    if (mounted) setState(() => _isFullscreen = false);
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isWindowMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isWindowMaximized = false);
  }

  Future<void> _toggleWindowMaximize() async {
    final isMaximized = await windowManager.isMaximized();
    if (isMaximized) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
    if (mounted) {
      setState(() => _isWindowMaximized = !isMaximized);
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
      FreeStreamingView(
        streamingController: streaming,
        watchlistController: widget.watchlistController,
        videoController: video,
      ),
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
          if (_searchFieldController.text.isNotEmpty ||
              _searchFocusNode.hasFocus) {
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
              watchlistController: widget.watchlistController,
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
                      _buildUnifiedHeaderBar(context, library, video, live,
                          streaming, audio, isWidescreen),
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
                                        Expanded(
                                          child: (_isSearchActive &&
                                                  _currentIndex == 0)
                                              ? _buildInstantSearchResults(
                                                  context,
                                                  library,
                                                  video,
                                                  live,
                                                  streaming,
                                                  audio)
                                              : pages[_currentIndex],
                                        ),
                                        MiniPlayer(
                                          audioController: audio,
                                          equalizerController:
                                              widget.equalizerController,
                                          lyricsController:
                                              widget.lyricsController,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                children: [
                                  Expanded(
                                    child:
                                        (_isSearchActive && _currentIndex == 0)
                                            ? _buildInstantSearchResults(
                                                context,
                                                library,
                                                video,
                                                live,
                                                streaming,
                                                audio)
                                            : pages[_currentIndex],
                                  ),
                                  MiniPlayer(
                                    audioController: audio,
                                    equalizerController:
                                        widget.equalizerController,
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
                              color: const Color(0xFF0C0E15)
                                  .withValues(alpha: 0.94),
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
                              onTap: (index) =>
                                  setState(() => _currentIndex = index),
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
                                  activeIcon:
                                      Icon(Icons.play_circle_filled_rounded),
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

    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 680;

    final headerBar = Container(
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
                  child: const Icon(Icons.arrow_back_rounded,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
          ] else ...[
            if (_isDesktopPlatform) ...[
              Row(
                children: [
                  _TrafficLightButton(
                    color: const Color(0xFFFF5F56),
                    icon: Icons.close_rounded,
                    tooltip: 'Fechar janela',
                    onPressed: () => windowManager.close(),
                  ),
                  _TrafficLightButton(
                    color: const Color(0xFFFFBD2E),
                    icon: Icons.remove_rounded,
                    tooltip: 'Minimizar janela',
                    onPressed: () => windowManager.minimize(),
                  ),
                  _TrafficLightButton(
                    color: const Color(0xFF27C93F),
                    icon: _isWindowMaximized
                        ? Icons.fullscreen_exit_rounded
                        : Icons.open_in_full_rounded,
                    tooltip: _isWindowMaximized
                        ? 'Restaurar janela'
                        : 'Maximizar janela',
                    onPressed: _toggleWindowMaximize,
                  ),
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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

          if (_isDesktopPlatform && isWidescreen)
            const Expanded(
              child: DragToMoveArea(child: SizedBox.expand()),
            ),

          // Mobile keeps search in the header; desktop uses the sidebar field.
          if (!isWidescreen)
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isSearchFocused
                            ? AppTheme.accentCyan.withValues(alpha: 0.55)
                            : (_searchFieldController.text.isNotEmpty
                                ? AppTheme.accentCyan.withValues(alpha: 0.3)
                                : AppTheme.surfaceBorder),
                        width: _isSearchFocused ? 1.2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 14),
                        Icon(
                          Icons.search_rounded,
                          size: 18,
                          color: _isSearchFocused
                              ? AppTheme.accentCyan
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchFieldController,
                            focusNode: _searchFocusNode,
                            style: const TextStyle(
                                color: AppTheme.textPrimary, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Buscar mídia...',
                              hintStyle: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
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
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: const Icon(Icons.close_rounded,
                                    size: 16, color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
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
                  icon: const Icon(Icons.manage_search_rounded,
                      size: 19, color: AppTheme.accentCyan),
                  tooltip: 'Busca Global Universal (Ctrl+K)',
                  onPressed: () {
                    UniversalSearchView.show(
                      context,
                      libraryController: library,
                      liveController: live,
                      streamingController: streaming,
                      videoController: video,
                      audioController: audio,
                      watchlistController: widget.watchlistController,
                      initialQuery: _searchFieldController.text,
                    );
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.bookmarks_rounded,
                      size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Minha Lista',
                  onPressed: () {
                    setState(() => _currentIndex = 0);
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.cast_rounded,
                      size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Transmitir / Cast',
                  onPressed: () {
                    final cast = widget.castController ?? CastController();
                    CastDeviceSheet.show(context, cast, 'LocalFlix Hub');
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.tune_rounded,
                      size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Equalizador de Áudio',
                  onPressed: () {
                    final eq = widget.equalizerController ??
                        AudioEqualizerController();
                    AudioEqualizerSheet.show(context, eq);
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.bar_chart_rounded,
                      size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Estatísticas & Histórico',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => StatsHistoryView(
                            statsController: widget.statsController),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.add_rounded,
                      size: 20, color: Colors.white),
                  tooltip: 'Importar Mídia Local',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) =>
                            ImportMediaView(libraryController: library),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),
                _buildMacActionButton(
                  icon: const Icon(Icons.settings_outlined,
                      size: 18, color: AppTheme.textSecondary),
                  tooltip: 'Configurações',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => SettingsView(
                          permissionsController: widget.permissionsController,
                          libraryController: library,
                          statsController: widget.statsController,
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
                      _isFullscreen
                          ? Icons.fullscreen_exit_rounded
                          : Icons.fullscreen_rounded,
                      size: 19,
                      color: _isFullscreen
                          ? AppTheme.accentCyan
                          : AppTheme.textSecondary,
                    ),
                    tooltip: _isFullscreen
                        ? 'Sair da Tela Cheia (F11)'
                        : 'Tela Cheia (F11)',
                    onPressed: _toggleFullScreen,
                  ),
                ],
                ListenableBuilder(
                  listenable: widget.appUpdateController,
                  builder: (ctx, _) {
                    if (!widget.appUpdateController.hasUpdate)
                      return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _buildMacActionButton(
                        icon: const Icon(Icons.system_update_rounded,
                            size: 18, color: Colors.greenAccent),
                        tooltip: 'Nova Versão Disponível',
                        onPressed: () => UpdateDialog.show(
                            context, widget.appUpdateController),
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
                  icon: const Icon(Icons.add_rounded,
                      size: 20, color: Colors.white),
                  tooltip: 'Importar Mídia Local',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) =>
                            ImportMediaView(libraryController: library),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  tooltip: 'Mais Opções',
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  color: const Color(0xFF1B1E2D),
                  icon: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: const Icon(Icons.more_vert_rounded,
                        size: 18, color: AppTheme.textSecondary),
                  ),
                  onSelected: (val) {
                    switch (val) {
                      case 'cast':
                        final cast = widget.castController ?? CastController();
                        CastDeviceSheet.show(context, cast, 'LocalFlix Hub');
                        break;
                      case 'eq':
                        final eq = widget.equalizerController ??
                            AudioEqualizerController();
                        AudioEqualizerSheet.show(context, eq);
                        break;
                      case 'stats':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => StatsHistoryView(
                                statsController: widget.statsController),
                          ),
                        );
                        break;
                      case 'settings':
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => SettingsView(
                              permissionsController:
                                  widget.permissionsController,
                              libraryController: library,
                              statsController: widget.statsController,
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
                          Icon(Icons.cast_rounded,
                              size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Transmitir / Cast',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'eq',
                      child: Row(
                        children: [
                          Icon(Icons.tune_rounded,
                              size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Equalizador de Áudio',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'stats',
                      child: Row(
                        children: [
                          Icon(Icons.bar_chart_rounded,
                              size: 18, color: AppTheme.accentCyan),
                          SizedBox(width: 12),
                          Text('Estatísticas & Histórico',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                    PopupMenuDivider(height: 1),
                    PopupMenuItem(
                      value: 'settings',
                      child: Row(
                        children: [
                          Icon(Icons.settings_outlined,
                              size: 18, color: Colors.white70),
                          SizedBox(width: 12),
                          Text('Configurações',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                ListenableBuilder(
                  listenable: widget.appUpdateController,
                  builder: (ctx, _) {
                    if (!widget.appUpdateController.hasUpdate)
                      return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: _buildMacActionButton(
                        icon: const Icon(Icons.system_update_rounded,
                            size: 18, color: Colors.greenAccent),
                        tooltip: 'Nova Versão Disponível',
                        onPressed: () => UpdateDialog.show(
                            context, widget.appUpdateController),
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

    return headerBar;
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
      padding:
          EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20, vertical: 8),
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
          const Icon(Icons.filter_alt_rounded,
              size: 16, color: AppTheme.accentCyan),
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
              isCompact
                  ? '$totalMatches'
                  : '$totalMatches resultado${totalMatches == 1 ? '' : 's'}',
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
                    const Icon(Icons.close_rounded,
                        size: 14, color: Colors.white70),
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

  Widget _buildInstantSearchResults(
    BuildContext context,
    MediaLibraryController library,
    VideoPlayerControllerService video,
    LiveTvController live,
    FreeStreamingController streaming,
    AudioPlayerControllerService audio,
  ) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        library,
        live,
        streaming,
      ]),
      builder: (context, _) {
        final query = _searchFieldController.text.trim();
        final matchingMovies = library.filteredMovies;
        final matchingSeries = library.filteredSeries;
        final matchingChannels = live.filteredChannels;
        final matchingStreaming = streaming.filteredCatalog;
        final matchingStreamingMovies =
            matchingStreaming.where((i) => !i.isSeries).toList();
        final matchingStreamingSeries =
            matchingStreaming.where((i) => i.isSeries).toList();
        final matchingSongs = library.filteredSongs;

        final allMoviesCount =
            matchingMovies.length + matchingStreamingMovies.length;
        final allSeriesCount =
            matchingSeries.length + matchingStreamingSeries.length;
        final totalResults = allMoviesCount +
            allSeriesCount +
            matchingChannels.length +
            matchingSongs.length;

        final isNarrow = MediaQuery.of(context).size.width < 600;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category filter bar
              Container(
                height: 48,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                      width: 1,
                    ),
                  ),
                ),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _buildSearchFilterChip('Todos', totalResults),
                    _buildSearchFilterChip('Filmes', allMoviesCount),
                    _buildSearchFilterChip('Séries', allSeriesCount),
                    _buildSearchFilterChip(
                        'TV Ao Vivo', matchingChannels.length),
                    _buildSearchFilterChip(
                        'Streaming', matchingStreaming.length),
                    _buildSearchFilterChip('Músicas', matchingSongs.length),
                  ],
                ),
              ),

              // Content area
              Expanded(
                child: totalResults == 0
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.search_off_rounded,
                                  size: 36,
                                  color: Colors.white38,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Nenhum resultado para "$query"',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Verifique a digitação ou tente buscar por outros termos,\ngêneros, canais ou categorias.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: _clearSearch,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.accentCyan
                                      .withValues(alpha: 0.15),
                                  foregroundColor: AppTheme.accentCyan,
                                  elevation: 0,
                                  side: BorderSide(
                                      color: AppTheme.accentCyan
                                          .withValues(alpha: 0.4)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                                icon: const Icon(Icons.clear_rounded, size: 16),
                                label: const Text('Limpar pesquisa',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        children: [
                          // CANAIS AO VIVO
                          if ((_searchSelectedCategory == 'Todos' ||
                                  _searchSelectedCategory == 'TV Ao Vivo') &&
                              matchingChannels.isNotEmpty) ...[
                            _buildSectionHeader(
                              context,
                              title: 'Canais Ao Vivo Encontrados',
                              badge: '${matchingChannels.length} AO VIVO',
                              onSeeAll: () => setState(() => _currentIndex = 1),
                            ),
                            SizedBox(
                              height: 140,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: matchingChannels.length,
                                itemBuilder: (ctx, index) {
                                  final ch = matchingChannels[index];
                                  final provColor =
                                      _getProviderColor(ch.provider);
                                  return GestureDetector(
                                    onTap: () async {
                                      if (ch.provider == StreamProvider.plutoTv ||
                                          PlutoWebsiteLauncher.isPlutoUrl(ch.streamUrl)) {
                                        await _openPlutoWebsite(context, title: ch.name, url: ch.streamUrl);
                                        return;
                                      }
                                      video.openLiveStream(
                                        title: ch.name,
                                        streamUrl: ch.streamUrl,
                                        subtitle:
                                            '${ch.provider.displayName} • ${ch.category}',
                                      );
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (c) => LocalVideoPlayerView(
                                            videoController: video,
                                            bookmarkController:
                                                widget.bookmarkController,
                                            castController:
                                                widget.castController,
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
                                            const Color(0xFF1F2232),
                                            AppTheme.cardBackground,
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color:
                                              provColor.withValues(alpha: 0.25),
                                          width: 1,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: provColor.withValues(
                                                      alpha: 0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  ch.provider.displayName,
                                                  style: TextStyle(
                                                    color: provColor,
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.red
                                                      .withValues(alpha: 0.2),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: const Text(
                                                  'AO VIVO',
                                                  style: TextStyle(
                                                    color: Colors.redAccent,
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w800,
                                                  ),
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
                                            ),
                                          ),
                                          Text(
                                            ch.currentProgram,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 11.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // FILMES & SÉRIES STREAMING
                          if ((_searchSelectedCategory == 'Todos' ||
                                  _searchSelectedCategory == 'Streaming' ||
                                  _searchSelectedCategory == 'Filmes' ||
                                  _searchSelectedCategory == 'Séries') &&
                              matchingStreaming.isNotEmpty) ...[
                            _buildSectionHeader(
                              context,
                              title: 'Streaming Sob Demanda',
                              badge: '${matchingStreaming.length} TÍTULOS',
                              onSeeAll: () => setState(() => _currentIndex = 2),
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 16,
                              children: matchingStreaming.map((item) {
                                return SizedBox(
                                  width: isNarrow ? 140 : 160,
                                  child: MediaCard(
                                    title: item.title,
                                    subtitle:
                                        '${item.provider.displayName} • ${item.genre}',
                                    tag: item.isSeries ? 'SÉRIE' : 'FILME',
                                    posterUrl: item.posterUrl,
                                    defaultIcon: item.isSeries
                                        ? Icons.tv_rounded
                                        : Icons.local_movies_rounded,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (c) =>
                                              FreeStreamingDetailView(
                                            item: item,
                                            streamingController: streaming,
                                            watchlistController:
                                                widget.watchlistController,
                                            videoController: video,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // FILMES LOCAIS
                          if ((_searchSelectedCategory == 'Todos' ||
                                  _searchSelectedCategory == 'Filmes') &&
                              matchingMovies.isNotEmpty) ...[
                            _buildSectionHeader(
                              context,
                              title: 'Filmes Locais',
                              badge: '${matchingMovies.length}',
                              onSeeAll: () => setState(() => _currentIndex = 3),
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 16,
                              children: matchingMovies.map((m) {
                                return SizedBox(
                                  width: isNarrow ? 140 : 160,
                                  child: MediaCard(
                                    title: m.title,
                                    subtitle: m.releaseYear > 0
                                        ? '${m.releaseYear} • ${m.genre}'
                                        : m.genre,
                                    tag: 'LOCAL',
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
                                            bookmarkController:
                                                widget.bookmarkController,
                                            castController:
                                                widget.castController,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // SÉRIES LOCAIS
                          if ((_searchSelectedCategory == 'Todos' ||
                                  _searchSelectedCategory == 'Séries') &&
                              matchingSeries.isNotEmpty) ...[
                            _buildSectionHeader(
                              context,
                              title: 'Séries Locais',
                              badge: '${matchingSeries.length}',
                              onSeeAll: () => setState(() => _currentIndex = 3),
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 16,
                              children: matchingSeries.map((s) {
                                return SizedBox(
                                  width: isNarrow ? 140 : 160,
                                  child: MediaCard(
                                    title: s.title,
                                    subtitle:
                                        '${s.seasons.length} Temporadas • ${s.genre}',
                                    tag: 'SÉRIE',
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
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 24),
                          ],

                          // MÚSICAS
                          if ((_searchSelectedCategory == 'Todos' ||
                                  _searchSelectedCategory == 'Músicas') &&
                              matchingSongs.isNotEmpty) ...[
                            _buildSectionHeader(
                              context,
                              title: 'Músicas',
                              badge: '${matchingSongs.length}',
                              onSeeAll: () => setState(() => _currentIndex = 4),
                            ),
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: matchingSongs.length,
                              itemBuilder: (ctx, index) {
                                final song = matchingSongs[index];
                                return ListTile(
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppTheme.accentCyan
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.music_note_rounded,
                                        color: AppTheme.accentCyan),
                                  ),
                                  title: Text(song.title,
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 13.5)),
                                  subtitle: Text(
                                      '${song.artist} • ${song.album}',
                                      style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 11.5)),
                                  trailing: IconButton(
                                    icon: const Icon(
                                        Icons.play_circle_fill_rounded,
                                        color: AppTheme.accentCyan),
                                    onPressed: () => audio.playSingleSong(song),
                                  ),
                                  onTap: () => audio.playSingleSong(song),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchFilterChip(String label, int count) {
    final isSel = _searchSelectedCategory == label;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: isSel,
        selectedColor: AppTheme.primaryRed,
        backgroundColor: Colors.white.withValues(alpha: 0.06),
        labelStyle: TextStyle(
          color: isSel ? Colors.white : Colors.white70,
          fontSize: 11.5,
          fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isSel
                ? AppTheme.primaryRed
                : Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        onSelected: (_) => setState(() => _searchSelectedCategory = label),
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
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _isSearchFocused
                      ? AppTheme.accentCyan.withValues(alpha: 0.55)
                      : AppTheme.surfaceBorder,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  Icon(
                    Icons.search_rounded,
                    size: 17,
                    color: _isSearchFocused
                        ? AppTheme.accentCyan
                        : AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchFieldController,
                      focusNode: _searchFocusNode,
                      style: const TextStyle(
                          color: AppTheme.textPrimary, fontSize: 12),
                      decoration: const InputDecoration(
                        hintText: 'Buscar mídia...',
                        hintStyle: TextStyle(
                            color: AppTheme.textMuted, fontSize: 11.5),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: _onSearchQueryChanged,
                    ),
                  ),
                  if (_searchFieldController.text.isNotEmpty)
                    Tooltip(
                      message: 'Limpar busca',
                      child: InkWell(
                        onTap: _clearSearch,
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.close_rounded,
                              size: 15, color: AppTheme.textSecondary),
                        ),
                      ),
                    )
                  else
                    const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.settings_outlined,
                            size: 15, color: AppTheme.textSecondary),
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
                  ? AppTheme.primaryRed.withValues(alpha: 0.2)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  size: 18,
                  color: isSelected
                      ? AppTheme.primaryRedLight
                      : AppTheme.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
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
          return const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryRed));
        }

        final liveChannels = (live.searchQuery.isNotEmpty
                ? live.filteredChannels
                : live.channels)
            .take(8)
            .toList();
        final freeItems = (streaming.searchQuery.isNotEmpty
                ? streaming.filteredCatalog
                : streaming.catalog)
            .take(8)
            .toList();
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
                            if (PlutoWebsiteLauncher.isPlutoUrl(item.streamUrl)) {
                              await _openPlutoWebsite(context, title: item.title, url: item.streamUrl);
                              return;
                            }
                            await video.resumeContinueWatching(item,
                                streamingController: streaming);
                            if (context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (c) => LocalVideoPlayerView(
                                    videoController: video,
                                    bookmarkController:
                                        widget.bookmarkController,
                                    castController: widget.castController,
                                  ),
                                ),
                              );
                            }
                          },
                          onRemove: () =>
                              widget.continueWatchingController.remove(item.id),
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
                          onTap: () async {
                            if (item.extraRouteData != null) {
                              try {
                                final decoded =
                                    jsonDecode(item.extraRouteData!);
                                final savedItem = FreeStreamingModel.fromJson(
                                  Map<String, dynamic>.from(decoded as Map),
                                );
                                if (savedItem.provider == StreamProvider.plutoTv) {
                                  await _openPlutoWebsite(context, title: savedItem.title, url: savedItem.streamUrl);
                                  return;
                                }
                                await video.openFreeStreaming(savedItem);
                                if (!context.mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (c) => LocalVideoPlayerView(
                                      videoController: video,
                                      bookmarkController:
                                          widget.bookmarkController,
                                      castController: widget.castController,
                                    ),
                                  ),
                                );
                                return;
                              } catch (_) {}
                            }
                            if (item.mediaType == MediaType.movie) {
                              try {
                                final mov = library.movies
                                    .firstWhere((m) => m.id == item.mediaId);
                                video.openMovie(mov);
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (c) => LocalVideoPlayerView(
                                      videoController: video,
                                      bookmarkController:
                                          widget.bookmarkController,
                                      castController: widget.castController,
                                    ),
                                  ),
                                );
                              } catch (_) {}
                            } else if (item.mediaType == MediaType.series) {
                              try {
                                final s = library.series.firstWhere(
                                    (ser) => ser.id == item.mediaId);
                                if (s.episodes.isNotEmpty) {
                                  video.openEpisode(s, s.episodes.first);
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (c) => LocalVideoPlayerView(
                                        videoController: video,
                                        bookmarkController:
                                            widget.bookmarkController,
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
                        onTap: () async {
                          if (ch.provider == StreamProvider.plutoTv ||
                              PlutoWebsiteLauncher.isPlutoUrl(ch.streamUrl)) {
                            await _openPlutoWebsite(context, title: ch.name, url: ch.streamUrl);
                            return;
                          }
                          video.openLiveStream(
                            title: ch.name,
                            streamUrl: ch.streamUrl,
                            subtitle:
                                '${ch.provider.displayName} • ${ch.category}',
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                      child: _buildTag(
                                          ch.provider.displayName, provColor)),
                                  const SizedBox(width: 4),
                                  // Glowing Live Indicator
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 7, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: Colors.redAccent
                                            .withValues(alpha: 0.6),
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
                                                color: Colors.redAccent
                                                    .withValues(alpha: 0.8),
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
                                  const Icon(Icons.play_circle_outline,
                                      size: 12, color: AppTheme.accentCyan),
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
                        subtitle:
                            '${item.provider.displayName} • ${item.genre}',
                        tag: item.isSeries ? 'SÉRIE' : 'FILME',
                        posterUrl: item.posterUrl,
                        defaultIcon: item.isSeries
                            ? Icons.tv_rounded
                            : Icons.local_movies_rounded,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) => FreeStreamingDetailView(
                                item: item,
                                streamingController: streaming,
                                watchlistController: widget.watchlistController,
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
                          subtitle: m.releaseYear > 0
                              ? '${m.releaseYear} • ${m.genre}'
                              : m.genre,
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
                          subtitle:
                              '${s.seasons.length} Temp • ${s.totalEpisodes} Eps',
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
                            widget.audioController
                                .playSongList(songs, initialIndex: index);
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
    final hasPoster =
        heroItem.posterUrl != null && heroItem.posterUrl!.isNotEmpty;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 700;

    return Container(
      width: double.infinity,
      margin:
          EdgeInsets.symmetric(horizontal: isCompact ? 12 : 20, vertical: 12),
      constraints: BoxConstraints(minHeight: isCompact ? 220 : 270),
      decoration: BoxDecoration(
        color: const Color(0xFF131520),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.6),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // Background ambient gradient
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    provColor.withValues(alpha: 0.25),
                    const Color(0xFF141624),
                    const Color(0xFF0F111A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // Cinematic Backdrop Image on the Right Half (Seamlessly blended, NO overlapping phone cards)
          if (hasPoster)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: isCompact
                  ? (screenWidth * 0.45)
                  : (screenWidth * 0.52).clamp(320.0, 680.0),
              child: Image.network(
                heroItem.posterUrl!,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),

          // Smooth Multi-stop Left-to-Right Scrim to make text 100% readable & fade poster into background
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0F111A),
                    const Color(0xFF0F111A).withValues(alpha: 0.95),
                    const Color(0xFF0F111A).withValues(alpha: 0.70),
                    const Color(0xFF0F111A).withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.35, 0.60, 0.85, 1.0],
                ),
              ),
            ),
          ),

          // Bottom-to-Top subtle scrim
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF0F111A).withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: const [0.0, 0.5],
                ),
              ),
            ),
          ),

          // Hero Content on Left
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 18.0 : 28.0,
              vertical: isCompact ? 18.0 : 24.0,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isCompact ? (screenWidth * 0.65) : 520,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Badges Row
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: provColor.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: provColor.withValues(alpha: 0.7),
                              width: 1),
                        ),
                        child: Text(
                          heroItem.provider.displayName.toUpperCase(),
                          style: TextStyle(
                            color: provColor,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.15),
                              width: 1),
                        ),
                        child: const Text(
                          'EM DESTAQUE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      if (heroItem.genre.trim().isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            heroItem.genre,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    heroItem.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isCompact ? 22 : 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      height: 1.2,
                      shadows: const [
                        Shadow(
                            color: Colors.black87,
                            blurRadius: 14,
                            offset: Offset(0, 3)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Synopsis
                  if (heroItem.synopsis.trim().isNotEmpty) ...[
                    Text(
                      heroItem.synopsis,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else
                    const SizedBox(height: 14),

                  // Action Buttons
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TvFocusable(
                        onTap: () async {
                          if (heroItem.provider == StreamProvider.plutoTv) {
                            await _openPlutoWebsite(context, title: heroItem.title, url: heroItem.streamUrl);
                            return;
                          }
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 11),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE50914), Color(0xFFB81D24)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE50914)
                                    .withValues(alpha: 0.45),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_arrow_rounded,
                                  color: Colors.white, size: 22),
                              SizedBox(width: 6),
                              Text(
                                'Assistir Agora',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13.5,
                                  letterSpacing: 0.2,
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
                                watchlistController: widget.watchlistController,
                                videoController: video,
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 11),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.20),
                              width: 1,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: Colors.white, size: 18),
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: AppTheme.accentCyan.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                          color: AppTheme.accentCyan.withValues(alpha: 0.6),
                          width: 0.8),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                    Icon(Icons.arrow_forward_ios_rounded,
                        size: 10, color: AppTheme.accentCyan),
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
      case StreamProvider.openTv:
        return const Color(0xFF00E676);
      case StreamProvider.runtimeTv:
        return AppTheme.accentCyan;
      case StreamProvider.plexTv:
        return const Color(0xFFE5A00D);
      case StreamProvider.tubiTv:
        return const Color(0xFFFA3200);
      case StreamProvider.fastTv:
      case StreamProvider.plutoTv:
        return AppTheme.primaryRed;
      default:
        return AppTheme.primaryRed;
    }
  }
}
