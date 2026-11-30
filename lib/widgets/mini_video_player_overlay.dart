import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../controllers/video_player_controller_service.dart';
import '../utils/theme.dart';
import '../views/player/local_video_player_view.dart';

class MiniVideoPlayerOverlay extends StatefulWidget {
  final VideoPlayerControllerService videoController;

  const MiniVideoPlayerOverlay({
    super.key,
    required this.videoController,
  });

  @override
  State<MiniVideoPlayerOverlay> createState() => _MiniVideoPlayerOverlayState();
}

class _MiniVideoPlayerOverlayState extends State<MiniVideoPlayerOverlay> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.videoController,
      builder: (context, _) {
        final vc = widget.videoController;
        final controller = vc.controller;

        if (!vc.isMiniPlayer || controller == null || !controller.value.isInitialized) {
          return const SizedBox.shrink();
        }

        final isPlaying = vc.playbackState.isPlaying;
        final progress = vc.playbackState.duration.inMilliseconds > 0
            ? vc.playbackState.position.inMilliseconds / vc.playbackState.duration.inMilliseconds
            : 0.0;

        return Positioned(
          right: 20,
          bottom: 24,
          child: MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: GestureDetector(
              onTap: () {
                vc.exitMiniPlayer();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => LocalVideoPlayerView(videoController: vc),
                  ),
                );
              },
              child: Container(
                width: 290,
                height: 165,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.accentCyan.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.8),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: AppTheme.accentCyan.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Video View
                    Center(
                      child: AspectRatio(
                        aspectRatio: controller.value.aspectRatio > 0
                            ? controller.value.aspectRatio
                            : 16 / 9,
                        child: VideoPlayer(controller),
                      ),
                    ),

                    // Hover Controls & Overlay
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _isHovered ? 1.0 : 0.0,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.7),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.85),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Header: Title & Close Button
                            Padding(
                              padding: const EdgeInsets.only(left: 10, right: 6, top: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      vc.currentTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    tooltip: 'Fechar Mini Player',
                                    onPressed: () => vc.closeMiniPlayer(),
                                  ),
                                ],
                              ),
                            ),

                            // Middle: Play/Pause and Expand
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded,
                                    color: Colors.white,
                                    size: 38,
                                  ),
                                  onPressed: () => vc.togglePlayPause(),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.fullscreen_rounded, color: Colors.white, size: 26),
                                  tooltip: 'Maximizar',
                                  onPressed: () {
                                    vc.exitMiniPlayer();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (c) => LocalVideoPlayerView(videoController: vc),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),

                            // Bottom: Progress bar
                            Container(
                              height: 3,
                              width: double.infinity,
                              color: Colors.white24,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: progress.clamp(0.0, 1.0),
                                child: Container(color: AppTheme.primaryRed),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
