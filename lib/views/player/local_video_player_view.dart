import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../../controllers/bookmark_controller.dart';
import '../../controllers/cast_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/media_type.dart';
import '../../models/playback_state_model.dart';
import '../../services/pluto_website_launcher.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../common/sleep_timer_sheet.dart';
import 'bookmarks_sheet.dart';
import 'cast_device_sheet.dart';
import 'subtitles_sheet.dart';
import 'video_quality_sheet.dart';

class LocalVideoPlayerView extends StatefulWidget {
  final VideoPlayerControllerService videoController;
  final BookmarkController? bookmarkController;
  final CastController? castController;

  const LocalVideoPlayerView({
    super.key,
    required this.videoController,
    this.bookmarkController,
    this.castController,
  });

  @override
  State<LocalVideoPlayerView> createState() => _LocalVideoPlayerViewState();
}

class _LocalVideoPlayerViewState extends State<LocalVideoPlayerView> {
  double _volumeFeedback = 1.0;
  bool _showVolumeIndicator = false;
  double _brightnessFeedback = 0.8;
  bool _showBrightnessIndicator = false;
  double? _dragPosition;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details, double screenWidth) {
    if (widget.videoController.isScreenLocked) return;

    final isRightSide = details.globalPosition.dx > screenWidth / 2;
    final delta = -details.primaryDelta! / 250;

    if (isRightSide) {
      // Adjust volume
      setState(() {
        _volumeFeedback = (_volumeFeedback + delta).clamp(0.0, 1.0);
        _showVolumeIndicator = true;
      });
      widget.videoController.controller?.setVolume(_volumeFeedback);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _showVolumeIndicator = false);
      });
    } else {
      // Adjust brightness simulated feedback
      setState(() {
        _brightnessFeedback = (_brightnessFeedback + delta).clamp(0.1, 1.0);
        _showBrightnessIndicator = true;
      });
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _showBrightnessIndicator = false);
      });
    }
  }

  KeyEventResult _handlePlayerKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    // Toggle Play/Pause: Gamepad X, Start, MediaPlayPause, Space
    if (key == LogicalKeyboardKey.gameButtonX ||
        key == LogicalKeyboardKey.gameButtonStart ||
        key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.space) {
      widget.videoController.togglePlayPause();
      _showFloatingFeedback(
        context,
        widget.videoController.playbackState.isPlaying ? 'Pausado' : 'Reproduzindo',
        widget.videoController.playbackState.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
      );
      return KeyEventResult.handled;
    }

    // Skip Forward: Gamepad R1 / Right Bumper, MediaFastForward
    if (key == LogicalKeyboardKey.gameButtonRight1 || key == LogicalKeyboardKey.mediaFastForward) {
      widget.videoController.skipForward(10);
      _showFloatingFeedback(context, '+10s', Icons.forward_10_rounded);
      return KeyEventResult.handled;
    }

    // Skip Backward: Gamepad L1 / Left Bumper, MediaRewind
    if (key == LogicalKeyboardKey.gameButtonLeft1 || key == LogicalKeyboardKey.mediaRewind) {
      widget.videoController.skipBackward(10);
      _showFloatingFeedback(context, '-10s', Icons.replay_10_rounded);
      return KeyEventResult.handled;
    }

    // Volume adjustment via Up / Down
    if (key == LogicalKeyboardKey.arrowUp) {
      setState(() {
        _volumeFeedback = (_volumeFeedback + 0.05).clamp(0.0, 1.0);
        _showVolumeIndicator = true;
      });
      widget.videoController.controller?.setVolume(_volumeFeedback);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _showVolumeIndicator = false);
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _volumeFeedback = (_volumeFeedback - 0.05).clamp(0.0, 1.0);
        _showVolumeIndicator = true;
      });
      widget.videoController.controller?.setVolume(_volumeFeedback);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _showVolumeIndicator = false);
      });
      return KeyEventResult.handled;
    }

    // Quality sheet: Gamepad Y
    if (key == LogicalKeyboardKey.gameButtonY) {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) => VideoQualitySheet(videoController: widget.videoController),
      );
      return KeyEventResult.handled;
    }

    // Back / Exit: Gamepad B, Escape, goBack
    if (key == LogicalKeyboardKey.gameButtonB ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack) {
      widget.videoController.disposeCurrent();
      Navigator.pop(context);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final videoService = widget.videoController;
    final subtitleController = videoService.subtitleController;
    final screenWidth = MediaQuery.of(context).size.width;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && !widget.videoController.isMiniPlayer) {
          widget.videoController.disposeCurrent();
        }
      },
      child: Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: _handlePlayerKey,
        child: ListenableBuilder(
        listenable: videoService,
        builder: (context, _) {
          final state = videoService.playbackState;
          final isPlaying = state.isPlaying;
          final isLoading = state.isLoading || videoService.isSwitchingResolution;
          final isSimulated = videoService.isSimulatedMode;
          final controller = videoService.controller;
          final isLocked = videoService.isScreenLocked;

          return GestureDetector(
            onTap: () {
              if (!isLocked) {
                videoService.toggleControlsVisibility();
              }
            },
            onVerticalDragUpdate: (details) => _onVerticalDragUpdate(details, screenWidth),
            onDoubleTapDown: (details) {
              if (isLocked) return;
              if (details.globalPosition.dx < screenWidth / 2) {
                videoService.skipBackward(10);
                _showFloatingFeedback(context, '-10s', Icons.replay_10);
              } else {
                videoService.skipForward(10);
                _showFloatingFeedback(context, '+10s', Icons.forward_10);
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Video rendering surface or simulated preview
                Center(
                  child: _buildVideoSurface(videoService, controller, isSimulated, videoService.fitMode),
                ),

                // Brightness simulated overlay
                if (_brightnessFeedback < 1.0)
                  Container(
                    color: Colors.black.withValues(alpha: 1.0 - _brightnessFeedback),
                  ),

                // Subtitles Overlay
                if (subtitleController != null)
                  _buildSubtitlesOverlay(subtitleController),

                // Buffering / Loading spinner / Resolution switching indicator
                if (isLoading)
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppTheme.accentCyan,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                videoService.isSwitchingResolution
                                    ? 'Ajustando para ${videoService.currentResolution.shortLabel}...'
                                    : 'Carregando...',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Floating Volume Indicator Pill
                if (_showVolumeIndicator)
                  Positioned(
                    top: 100,
                    right: 28,
                    child: _buildPillIndicator(
                      icon: _volumeFeedback == 0 ? Icons.volume_off : Icons.volume_up,
                      label: '${(_volumeFeedback * 100).toInt()}%',
                      progress: _volumeFeedback,
                    ),
                  ),

                // Floating Brightness Indicator Pill
                if (_showBrightnessIndicator)
                  Positioned(
                    top: 100,
                    left: 28,
                    child: _buildPillIndicator(
                      icon: Icons.brightness_6,
                      label: '${(_brightnessFeedback * 100).toInt()}%',
                      progress: _brightnessFeedback,
                    ),
                  ),

                // Lock Screen Unlock Button (When Locked)
                if (isLocked)
                  Positioned(
                    top: 24,
                    left: 24,
                    child: SafeArea(
                      child: GestureDetector(
                        onTap: () => videoService.toggleScreenLock(),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.5)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lock, color: AppTheme.accentCyan, size: 18),
                                  SizedBox(width: 8),
                                  Text(
                                    'Toque para desbloquear',
                                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Modern Clean Controls Overlay HUD (When Unlocked)
                if (!isLocked)
                  AnimatedOpacity(
                    opacity: videoService.areControlsVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    child: IgnorePointer(
                      ignoring: !videoService.areControlsVisible,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Soft gradient vignettes
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 120,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.85),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            height: 140,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.9),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Interactive layout
                          SafeArea(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Modern Top Bar
                                _buildTopBar(context, videoService),

                                // Center Modern Floating Playback Controls
                                _buildCenterControls(videoService, isPlaying),

                                // Modern Bottom Control Bar & Timeline
                                _buildBottomBar(context, videoService, state),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
      ),
    ),
    );
  }

  Widget _buildPillIndicator({
    required IconData icon,
    required String label,
    required double progress,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 40,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.accentCyan),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitlesOverlay(dynamic subController) {
    return ListenableBuilder(
      listenable: subController,
      builder: (context, _) {
        final text = subController.currentSubtitleText;
        if (text == null || text.isEmpty) return const SizedBox.shrink();

        final settings = subController.settings;

        return Positioned(
          bottom: 84,
          left: 28,
          right: 28,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: settings.backgroundColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: settings.fontSize,
                  color: settings.textColor,
                  fontWeight: FontWeight.w600,
                  shadows: const [
                    Shadow(blurRadius: 6, color: Colors.black, offset: Offset(1, 1)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideoSurface(
    VideoPlayerControllerService service,
    VideoPlayerController? controller,
    bool isSimulated,
    VideoFitMode fitMode,
  ) {
    if (service.playbackState.errorMessage != null) {
      return Container(
        color: const Color(0xFF09090D),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.red.withValues(alpha: 0.15),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(Icons.error_outline_rounded, size: 54, color: Colors.redAccent),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Não foi possível reproduzir este vídeo',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  service.playbackState.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12.5),
                ),
                const SizedBox(height: 22),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: () => service.retryCurrent(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Tentar Novamente'),
                ),
                if (service.requiresPlutoWebsite) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final opened = await PlutoWebsiteLauncher.openOfficialSite(
                        Navigator.of(context),
                      );
                      if (context.mounted && !opened) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('A Pluto TV integrada não está disponível nesta plataforma.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                    label: const Text('Assistir Pluto TV dentro do app'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    if (controller != null && controller.value.isInitialized) {
      BoxFit boxFit;
      switch (fitMode) {
        case VideoFitMode.contain:
          boxFit = BoxFit.contain;
          break;
        case VideoFitMode.cover:
          boxFit = BoxFit.cover;
          break;
        case VideoFitMode.fill:
          boxFit = BoxFit.fill;
          break;
      }

      final hasValidSize = controller.value.size.width > 0 && controller.value.size.height > 0;
      final effectiveAspectRatio = controller.value.aspectRatio > 0
          ? controller.value.aspectRatio
          : (hasValidSize ? controller.value.size.width / controller.value.size.height : 16 / 9);

      final renderWidth = hasValidSize ? controller.value.size.width : (effectiveAspectRatio * 720);
      final renderHeight = hasValidSize ? controller.value.size.height : 720.0;

      return SizedBox.expand(
        child: FittedBox(
          fit: boxFit,
          child: SizedBox(
            width: renderWidth,
            height: renderHeight,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }

    // Tela de carregamento enquanto o player nativo inicializa os primeiros frames
    return Container(
      color: const Color(0xFF09090D),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppTheme.primaryRed,
              ),
            ),
            SizedBox(height: 18),
            Text(
              'Conectando e decodificando mídia...',
              style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, VideoPlayerControllerService service) {
    final resolution = service.currentResolution;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 660;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Frosted Back Button
          _buildFrostedButton(
            icon: Icons.arrow_back_rounded,
            onTap: () {
              Navigator.pop(context);
            },
          ),
          const SizedBox(width: 12),

          // Title & Live Badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    if (service.isLive) ...[
                      Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, color: Colors.white, size: 7),
                            SizedBox(width: 4),
                            Text(
                              'AO VIVO',
                              style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        service.currentTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                if (service.liveSubtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    service.liveSubtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Action tools: Responsive
          if (!isCompact) ...[
            // GPU Acceleration Badge
            if (service.gpuAcceleration)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.greenAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.memory_rounded, size: 14, color: Colors.greenAccent),
                    SizedBox(width: 3),
                    Text(
                      'GPU',
                      style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            const SizedBox(width: 6),

            // MODERN RESOLUTION SELECTOR BUTTON PILL
            GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (ctx) => VideoQualitySheet(videoController: service),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: service.isStreaming ? AppTheme.accentCyan.withValues(alpha: 0.5) : Colors.white24,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hd_rounded,
                      size: 16,
                      color: service.isStreaming ? AppTheme.accentCyan : Colors.white70,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      resolution.shortLabel,
                      style: TextStyle(
                        color: service.isStreaming ? AppTheme.accentCyan : Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Cast to Smart TV / Chromecast Button
            _buildFrostedIconButton(
              icon: widget.castController?.isCasting == true ? Icons.cast_connected_rounded : Icons.cast_rounded,
              color: widget.castController?.isCasting == true ? AppTheme.accentCyan : Colors.white,
              tooltip: 'Transmitir Tela / Cast',
              onTap: () {
                final castCtrl = widget.castController ?? CastController();
                CastDeviceSheet.show(context, castCtrl, service.currentTitle);
              },
            ),

            // Subtitles button
            if (service.subtitleController != null)
              _buildFrostedIconButton(
                icon: service.subtitleController!.hasSubtitles ? Icons.subtitles : Icons.subtitles_outlined,
                color: service.subtitleController!.hasSubtitles ? AppTheme.accentCyan : Colors.white,
                tooltip: 'Legendas (.SRT)',
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => SubtitlesSheet(subtitleController: service.subtitleController!),
                  );
                },
              ),

            // Bookmarks button
            if (widget.bookmarkController != null)
              _buildFrostedIconButton(
                icon: Icons.bookmark_border_rounded,
                color: Colors.white,
                tooltip: 'Marcadores',
                onTap: () {
                  final mediaId = service.currentMovie?.id ?? service.currentEpisode?.id ?? 'video';
                  final mediaType = service.currentMovie != null ? MediaType.movie : MediaType.series;
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => BookmarksSheet(
                      mediaId: mediaId,
                      mediaType: mediaType,
                      currentPosition: service.playbackState.position,
                      bookmarkController: widget.bookmarkController!,
                      onSeekTo: (pos) => service.seekTo(pos),
                    ),
                  );
                },
              ),

            // Sleep timer button
            if (service.sleepTimerController != null)
              _buildFrostedIconButton(
                icon: Icons.bedtime_outlined,
                color: service.sleepTimerController!.isActive ? AppTheme.accentCyan : Colors.white,
                tooltip: 'Temporizador',
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => SleepTimerSheet(sleepTimerController: service.sleepTimerController!),
                  );
                },
              ),

            // Screen lock button
            _buildFrostedIconButton(
              icon: Icons.lock_open_rounded,
              color: Colors.white,
              tooltip: 'Bloquear Tela',
              onTap: () => service.toggleScreenLock(),
            ),

            // Picture-in-Picture Mini Player button
            _buildFrostedIconButton(
              icon: Icons.picture_in_picture_alt_rounded,
              color: Colors.white,
              tooltip: 'Mini Player (PiP)',
              onTap: () {
                service.enterMiniPlayer();
                Navigator.pop(context);
              },
            ),

            // Aspect ratio mode toggle
            _buildFrostedIconButton(
              icon: service.fitMode == VideoFitMode.cover ? Icons.fullscreen_exit : Icons.fullscreen,
              color: Colors.white,
              tooltip: 'Ajuste de Tela',
              onTap: () => service.toggleFitMode(),
            ),

            // Playback speed selector popup
            PopupMenuButton<double>(
              tooltip: 'Velocidade',
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              color: const Color(0xFF1C1C26),
              icon: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24),
                ),
                child: Text(
                  '${service.playbackState.playbackSpeed}x',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              onSelected: (speed) => service.setPlaybackSpeed(speed),
              itemBuilder: (ctx) => [
                for (final speed in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
                  PopupMenuItem(
                    value: speed,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${speed}x', style: const TextStyle(color: Colors.white)),
                        if (service.playbackState.playbackSpeed == speed)
                          const Icon(Icons.check, color: AppTheme.accentCyan, size: 16),
                      ],
                    ),
                  ),
              ],
            ),
          ] else ...[
            // Compact mobile top bar: Resolution, Subtitles, Lock, and Overflow Menu (never overflows)
            GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (ctx) => VideoQualitySheet(videoController: service),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: service.isStreaming ? AppTheme.accentCyan.withValues(alpha: 0.5) : Colors.white24,
                    width: 1,
                  ),
                ),
                child: Text(
                  resolution.shortLabel,
                  style: TextStyle(
                    color: service.isStreaming ? AppTheme.accentCyan : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),

            if (service.subtitleController != null)
              _buildFrostedIconButton(
                icon: service.subtitleController!.hasSubtitles ? Icons.subtitles : Icons.subtitles_outlined,
                color: service.subtitleController!.hasSubtitles ? AppTheme.accentCyan : Colors.white,
                tooltip: 'Legendas (.SRT)',
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => SubtitlesSheet(subtitleController: service.subtitleController!),
                  );
                },
              ),

            _buildFrostedIconButton(
              icon: Icons.lock_open_rounded,
              color: Colors.white,
              tooltip: 'Bloquear Tela',
              onTap: () => service.toggleScreenLock(),
            ),

            PopupMenuButton<String>(
              tooltip: 'Mais Opções',
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              color: const Color(0xFF1C1C26),
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(Icons.more_vert_rounded, size: 18, color: Colors.white),
              ),
              onSelected: (val) {
                switch (val) {
                  case 'aspect':
                    service.toggleFitMode();
                    break;
                  case 'cast':
                    final castCtrl = widget.castController ?? CastController();
                    CastDeviceSheet.show(context, castCtrl, service.currentTitle);
                    break;
                  case 'bookmarks':
                    final mediaId = service.currentMovie?.id ?? service.currentEpisode?.id ?? 'video';
                    final mediaType = service.currentMovie != null ? MediaType.movie : MediaType.series;
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => BookmarksSheet(
                        mediaId: mediaId,
                        mediaType: mediaType,
                        currentPosition: service.playbackState.position,
                        bookmarkController: widget.bookmarkController!,
                        onSeekTo: (pos) => service.seekTo(pos),
                      ),
                    );
                    break;
                  case 'timer':
                    if (service.sleepTimerController != null) {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (ctx) => SleepTimerSheet(sleepTimerController: service.sleepTimerController!),
                      );
                    }
                    break;
                  case 'speed_05':
                    service.setPlaybackSpeed(0.5);
                    break;
                  case 'speed_10':
                    service.setPlaybackSpeed(1.0);
                    break;
                  case 'speed_125':
                    service.setPlaybackSpeed(1.25);
                    break;
                  case 'speed_15':
                    service.setPlaybackSpeed(1.5);
                    break;
                  case 'speed_20':
                    service.setPlaybackSpeed(2.0);
                    break;
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'aspect',
                  child: Row(
                    children: [
                      Icon(
                        service.fitMode == VideoFitMode.cover ? Icons.fullscreen_exit : Icons.fullscreen,
                        size: 18,
                        color: AppTheme.accentCyan,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        service.fitMode == VideoFitMode.cover ? 'Ajuste: Preencher' : 'Ajuste: Ajustar',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'cast',
                  child: Row(
                    children: [
                      Icon(Icons.cast_rounded, size: 18, color: AppTheme.accentCyan),
                      SizedBox(width: 10),
                      Text('Transmitir / Cast', style: TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
                if (widget.bookmarkController != null)
                  const PopupMenuItem(
                    value: 'bookmarks',
                    child: Row(
                      children: [
                        Icon(Icons.bookmark_border_rounded, size: 18, color: AppTheme.accentCyan),
                        SizedBox(width: 10),
                        Text('Marcadores', style: TextStyle(color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ),
                if (service.sleepTimerController != null)
                  const PopupMenuItem(
                    value: 'timer',
                    child: Row(
                      children: [
                        Icon(Icons.bedtime_outlined, size: 18, color: AppTheme.accentCyan),
                        SizedBox(width: 10),
                        Text('Temporizador', style: TextStyle(color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ),
                const PopupMenuDivider(height: 1),
                PopupMenuItem(
                  enabled: false,
                  child: Text(
                    'Velocidade Atual: ${service.playbackState.playbackSpeed}x',
                    style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const PopupMenuItem(
                  value: 'speed_10',
                  child: Text('Velocidade Normal (1.0x)', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                ),
                const PopupMenuItem(
                  value: 'speed_125',
                  child: Text('Velocidade 1.25x', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                ),
                const PopupMenuItem(
                  value: 'speed_15',
                  child: Text('Velocidade 1.5x', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                ),
                const PopupMenuItem(
                  value: 'speed_20',
                  child: Text('Velocidade 2.0x', style: TextStyle(color: Colors.white, fontSize: 12.5)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFrostedButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _buildFrostedIconButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return IconButton(
      icon: Icon(icon, color: color, size: 20),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
    );
  }

  Widget _buildCenterControls(VideoPlayerControllerService service, bool isPlaying) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Skip backward 10s
        GestureDetector(
          onTap: () => service.skipBackward(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.35),
            ),
            child: const Icon(Icons.replay_10_rounded, color: Colors.white, size: 38),
          ),
        ),
        const SizedBox(width: 36),

        // Glowing Frosted Play/Pause Center Button
        GestureDetector(
          onTap: () => service.togglePlayPause(),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryRed.withValues(alpha: 0.9),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryRed.withValues(alpha: 0.4),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: Colors.white,
              size: 46,
            ),
          ),
        ),
        const SizedBox(width: 36),

        // Skip forward 10s
        GestureDetector(
          onTap: () => service.skipForward(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.35),
            ),
            child: const Icon(Icons.forward_10_rounded, color: Colors.white, size: 38),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, VideoPlayerControllerService service, PlaybackStateModel state) {
    if (service.isLive) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Transmissão Ao Vivo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              service.liveSubtitle ?? 'FAST TV Stream',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white54, fontSize: 11.5),
            ),
          ],
        ),
      );
    }

    final posMs = state.position.inMilliseconds.toDouble();
    final durMs = state.duration.inMilliseconds.toDouble();
    final clampedPos = posMs.clamp(0.0, durMs > 0 ? durMs : 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.primaryRed,
              inactiveTrackColor: Colors.white24,
              thumbColor: AppTheme.primaryRed,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              trackHeight: 3,
            ),
            child: Slider(
              value: (_dragPosition ?? clampedPos).clamp(0.0, durMs > 0 ? durMs : 1.0),
              max: durMs > 0 ? durMs : 1.0,
              onChangeStart: (val) {
                setState(() => _dragPosition = val);
              },
              onChanged: (val) {
                setState(() => _dragPosition = val);
              },
              onChangeEnd: (val) {
                service.seekTo(Duration(milliseconds: val.toInt()));
                setState(() => _dragPosition = null);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppFormatters.formatDuration(
                    _dragPosition != null
                        ? Duration(milliseconds: _dragPosition!.toInt())
                        : state.position,
                  ),
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                Text(
                  AppFormatters.formatDuration(state.duration),
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          // Gamepad / TV Remote quick shortcut hints (only on wide screens)
          if (MediaQuery.of(context).size.width >= 640)
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sports_esports_rounded, color: AppTheme.accentCyan, size: 14),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '[A] Selecionar  •  [B] Voltar  •  [X] Play/Pause  •  [L1/R1] ±10s  •  [Y] Qualidade  •  [↑/↓] Volume',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 10, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showFloatingFeedback(BuildContext context, String text, IconData icon) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 600),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.black87,
        width: 120,
        content: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
