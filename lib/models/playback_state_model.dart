enum RepeatMode {
  off,
  all,
  one,
}

enum PlayerStatus {
  idle,
  loading,
  playing,
  paused,
  completed,
  error,
}

class PlaybackStateModel {
  final PlayerStatus status;
  final Duration position;
  final Duration duration;
  final double playbackSpeed;
  final double volume;
  final RepeatMode repeatMode;
  final bool isShuffleEnabled;
  final bool isBuffering;
  final String? errorMessage;

  const PlaybackStateModel({
    this.status = PlayerStatus.idle,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.playbackSpeed = 1.0,
    this.volume = 1.0,
    this.repeatMode = RepeatMode.off,
    this.isShuffleEnabled = false,
    this.isBuffering = false,
    this.errorMessage,
  });

  bool get isPlaying => status == PlayerStatus.playing;
  bool get isLoading => status == PlayerStatus.loading || isBuffering;

  double get progress {
    if (duration.inMilliseconds == 0) return 0.0;
    final val = position.inMilliseconds / duration.inMilliseconds;
    return val.clamp(0.0, 1.0);
  }

  PlaybackStateModel copyWith({
    PlayerStatus? status,
    Duration? position,
    Duration? duration,
    double? playbackSpeed,
    double? volume,
    RepeatMode? repeatMode,
    bool? isShuffleEnabled,
    bool? isBuffering,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return PlaybackStateModel(
      status: status ?? this.status,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      volume: volume ?? this.volume,
      repeatMode: repeatMode ?? this.repeatMode,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      isBuffering: isBuffering ?? this.isBuffering,
      errorMessage: clearErrorMessage ? null : errorMessage ?? this.errorMessage,
    );
  }
}
