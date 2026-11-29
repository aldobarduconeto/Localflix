import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../controllers/audio_player_controller_service.dart';
import '../controllers/video_player_controller_service.dart';

/// Serviço global que intercepta teclas de controle remoto (Android TV / FireTV),
/// Gamepads (Xbox, PlayStation, genéricos Bluetooth/USB) e teclados de computador.
class TvInputListener extends StatelessWidget {
  final Widget child;
  final VideoPlayerControllerService? videoController;
  final AudioPlayerControllerService? audioController;
  final VoidCallback? onBackAction;
  final VoidCallback? onSearchAction;

  const TvInputListener({
    super.key,
    required this.child,
    this.videoController,
    this.audioController,
    this.onBackAction,
    this.onSearchAction,
  });

  KeyEventResult _handleGlobalKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    // 1. Play / Pause Media (Botão Play/Pause do controle, Gamepad Start, Gamepad X, Barra de Espaço)
    if (key == LogicalKeyboardKey.mediaPlayPause ||
        key == LogicalKeyboardKey.mediaPlay ||
        key == LogicalKeyboardKey.mediaPause ||
        key == LogicalKeyboardKey.gameButtonStart ||
        key == LogicalKeyboardKey.gameButtonX ||
        key == LogicalKeyboardKey.space) {
      if (videoController != null && (videoController!.controller?.value.isInitialized ?? false)) {
        videoController!.togglePlayPause();
        return KeyEventResult.handled;
      } else if (audioController != null && audioController!.currentTrack != null) {
        audioController!.togglePlayPause();
        return KeyEventResult.handled;
      }
    }

    // 2. Avanço rápido / Pular 10s (Botão Fast Forward da TV, R1 / Gamepad Right Bumper)
    if (key == LogicalKeyboardKey.mediaFastForward ||
        key == LogicalKeyboardKey.gameButtonRight1) {
      if (videoController != null && (videoController!.controller?.value.isInitialized ?? false)) {
        videoController!.skipForward(10);
        return KeyEventResult.handled;
      } else if (audioController != null) {
        audioController!.skipForward(10);
        return KeyEventResult.handled;
      }
    }

    // 3. Retrocesso / Voltar 10s (Botão Rewind da TV, L1 / Gamepad Left Bumper)
    if (key == LogicalKeyboardKey.mediaRewind ||
        key == LogicalKeyboardKey.gameButtonLeft1) {
      if (videoController != null && (videoController!.controller?.value.isInitialized ?? false)) {
        videoController!.skipBackward(10);
        return KeyEventResult.handled;
      } else if (audioController != null) {
        audioController!.skipBackward(10);
        return KeyEventResult.handled;
      }
    }

    // 4. Voltar (Botão Back da TV, Escape, Gamepad B)
    if (key == LogicalKeyboardKey.gameButtonB ||
        key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack) {
      if (onBackAction != null) {
        onBackAction!();
        return KeyEventResult.handled;
      }
    }

    // 5. Pesquisa / Atalho Rápido (Gamepad Y)
    if (key == LogicalKeyboardKey.gameButtonY) {
      if (onSearchAction != null) {
        onSearchAction!();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      canRequestFocus: false, // Não rouba o foco direcional dos filhos
      skipTraversal: true,
      onKeyEvent: _handleGlobalKeyEvent,
      child: child,
    );
  }
}
