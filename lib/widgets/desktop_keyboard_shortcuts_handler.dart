import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../controllers/video_player_controller_service.dart';
import '../controllers/audio_player_controller_service.dart';
import '../utils/theme.dart';

class DesktopKeyboardShortcutsHandler extends StatefulWidget {
  final Widget child;
  final VideoPlayerControllerService? videoController;
  final AudioPlayerControllerService? audioController;
  final VoidCallback? onToggleFullscreen;

  const DesktopKeyboardShortcutsHandler({
    super.key,
    required this.child,
    this.videoController,
    this.audioController,
    this.onToggleFullscreen,
  });

  @override
  State<DesktopKeyboardShortcutsHandler> createState() => _DesktopKeyboardShortcutsHandlerState();
}

class _DesktopKeyboardShortcutsHandlerState extends State<DesktopKeyboardShortcutsHandler> {
  final FocusNode _focusNode = FocusNode();
  String? _hudMessage;
  IconData? _hudIcon;
  Timer? _hudTimer;

  @override
  void dispose() {
    _hudTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _showHud(String message, IconData icon) {
    _hudTimer?.cancel();
    setState(() {
      _hudMessage = message;
      _hudIcon = icon;
    });
    _hudTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() {
          _hudMessage = null;
          _hudIcon = null;
        });
      }
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final vc = widget.videoController;
    final ac = widget.audioController;
    final hasVideo = vc != null && vc.controller != null && vc.controller!.value.isInitialized;

    // 1. ESPAÇO: Play / Pause
    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (hasVideo) {
        vc.togglePlayPause();
        _showHud(
          vc.playbackState.isPlaying ? 'Pausado' : 'Reproduzindo',
          vc.playbackState.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        );
        return KeyEventResult.handled;
      } else if (ac != null && ac.hasCurrentSong) {
        ac.togglePlayPause();
        _showHud(
          ac.playbackState.isPlaying ? 'Pausado' : 'Reproduzindo',
          ac.playbackState.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        );
        return KeyEventResult.handled;
      }
    }

    // 2. SETAS DIREITA / ESQUERDA: Pular 10s
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      if (hasVideo) {
        vc.skipForward(10);
        _showHud('+10s', Icons.fast_forward_rounded);
        return KeyEventResult.handled;
      } else if (ac != null && ac.hasCurrentSong) {
        ac.skipForward(10);
        _showHud('+10s', Icons.fast_forward_rounded);
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      if (hasVideo) {
        vc.skipBackward(10);
        _showHud('-10s', Icons.fast_rewind_rounded);
        return KeyEventResult.handled;
      } else if (ac != null && ac.hasCurrentSong) {
        ac.skipBackward(10);
        _showHud('-10s', Icons.fast_rewind_rounded);
        return KeyEventResult.handled;
      }
    }

    // 3. SETAS CIMA / BAIXO: Volume
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (hasVideo) {
        final newVol = (vc.playbackState.volume + 0.10).clamp(0.0, 1.0);
        vc.setVolume(newVol);
        _showHud('Volume: ${(newVol * 100).toInt()}%', Icons.volume_up_rounded);
        return KeyEventResult.handled;
      } else if (ac != null) {
        final newVol = (ac.playbackState.volume + 0.10).clamp(0.0, 1.0);
        ac.setVolume(newVol);
        _showHud('Volume: ${(newVol * 100).toInt()}%', Icons.volume_up_rounded);
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (hasVideo) {
        final newVol = (vc.playbackState.volume - 0.10).clamp(0.0, 1.0);
        vc.setVolume(newVol);
        _showHud('Volume: ${(newVol * 100).toInt()}%', Icons.volume_down_rounded);
        return KeyEventResult.handled;
      } else if (ac != null) {
        final newVol = (ac.playbackState.volume - 0.10).clamp(0.0, 1.0);
        ac.setVolume(newVol);
        _showHud('Volume: ${(newVol * 100).toInt()}%', Icons.volume_down_rounded);
        return KeyEventResult.handled;
      }
    }

    // 4. TECLA F: Fullscreen
    if (event.logicalKey == LogicalKeyboardKey.keyF) {
      if (widget.onToggleFullscreen != null) {
        widget.onToggleFullscreen!();
      } else if (hasVideo) {
        vc.toggleFitMode();
        _showHud('Modo de Tela: ${vc.fitMode.name.toUpperCase()}', Icons.fullscreen_rounded);
      }
      return KeyEventResult.handled;
    }

    // 5. TECLA M: Mudo
    if (event.logicalKey == LogicalKeyboardKey.keyM) {
      if (hasVideo) {
        final isMuted = vc.playbackState.volume > 0;
        vc.setVolume(isMuted ? 0.0 : 1.0);
        _showHud(isMuted ? 'Mudo' : 'Som Ativado', isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded);
        return KeyEventResult.handled;
      } else if (ac != null) {
        final isMuted = ac.playbackState.volume > 0;
        ac.setVolume(isMuted ? 0.0 : 1.0);
        _showHud(isMuted ? 'Mudo' : 'Som Ativado', isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded);
        return KeyEventResult.handled;
      }
    }

    // 6. TECLAS [ e ]: Velocidade de reprodução (0.5x até 2.0x)
    if (event.logicalKey == LogicalKeyboardKey.bracketRight) {
      if (hasVideo) {
        const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
        final cur = vc.playbackState.playbackSpeed;
        final next = speeds.firstWhere((s) => s > cur, orElse: () => 2.0);
        vc.setPlaybackSpeed(next);
        _showHud('${next}x Velocidade', Icons.speed_rounded);
        return KeyEventResult.handled;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.bracketLeft) {
      if (hasVideo) {
        const speeds = [2.0, 1.5, 1.25, 1.0, 0.75, 0.5];
        final cur = vc.playbackState.playbackSpeed;
        final prev = speeds.firstWhere((s) => s < cur, orElse: () => 0.5);
        vc.setPlaybackSpeed(prev);
        _showHud('${prev}x Velocidade', Icons.speed_rounded);
        return KeyEventResult.handled;
      }
    }

    // 7. TECLA N: Próxima faixa / Próximo episódio
    if (event.logicalKey == LogicalKeyboardKey.keyN) {
      if (ac != null && ac.hasCurrentSong) {
        ac.next();
        _showHud('Próxima Faixa', Icons.skip_next_rounded);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Stack(
        children: [
          widget.child,

          // HUD Toast Overlay
          if (_hudMessage != null)
            Positioned(
              top: 50,
              left: 0,
              right: 0,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 150),
                  opacity: _hudMessage != null ? 1.0 : 0.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131522).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.6), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.6),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_hudIcon != null) ...[
                          Icon(_hudIcon, color: AppTheme.accentCyan, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          _hudMessage!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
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
}
