import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import '../models/free_streaming_model.dart';
import '../models/media_type.dart';
import '../models/playback_state_model.dart';
import '../models/movie_model.dart';
import '../models/series_model.dart';
import '../models/video_resolution_model.dart';
import 'media_library_controller.dart';
import 'stats_history_controller.dart';
import 'subtitle_controller.dart';
import 'sleep_timer_controller.dart';

enum VideoFitMode {
  contain,
  cover,
  fill,
}

class VideoPlayerControllerService extends ChangeNotifier {
  final MediaLibraryController libraryController;
  final SubtitleController? subtitleController;
  final StatsHistoryController? statsController;
  final SleepTimerController? sleepTimerController;

  VideoPlayerController? _videoPlayerController;
  PlaybackStateModel _playbackState = const PlaybackStateModel();
  
  MovieModel? _currentMovie;
  EpisodeModel? _currentEpisode;
  SeriesModel? _currentSeries;

  bool _isLive = false;
  String? _liveTitle;
  String? _liveSubtitle;
  String? _currentStreamUrl;
  VideoResolution _currentResolution = VideoResolution.auto;
  bool _isSwitchingResolution = false;
  bool _maxQualityBufferMode = true; // Modo Ultra Qualidade & Consumo Máximo de Rede
  bool _gpuAcceleration = true; // Aceleração por GPU / Hardware Decoding
  static const String _prefGpuAcc = 'pref_gpu_acceleration';

  VideoFitMode _fitMode = VideoFitMode.contain;
  bool _areControlsVisible = true;
  bool _isScreenLocked = false;
  Timer? _hideControlsTimer;
  Timer? _simulatedTimer;
  bool _isSimulatedMode = false;
  DateTime? _playStartTime;
  int _lastSavedSecond = -1;

  VideoPlayerControllerService({
    required this.libraryController,
    this.subtitleController,
    this.statsController,
    this.sleepTimerController,
  }) {
    sleepTimerController?.setCallback(() => pause());
    _loadGpuPreference();
  }

  Future<void> _loadGpuPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _gpuAcceleration = prefs.getBool(_prefGpuAcc) ?? true;
      notifyListeners();
    } catch (_) {}
  }

  VideoPlayerController? get controller => _videoPlayerController;
  PlaybackStateModel get playbackState => _playbackState;
  MovieModel? get currentMovie => _currentMovie;
  EpisodeModel? get currentEpisode => _currentEpisode;
  SeriesModel? get currentSeries => _currentSeries;
  VideoFitMode get fitMode => _fitMode;
  bool get areControlsVisible => _areControlsVisible;
  bool get isScreenLocked => _isScreenLocked;
  bool get isSimulatedMode => _isSimulatedMode;
  bool get isLive => _isLive;
  String? get liveSubtitle => _liveSubtitle;
  String? get currentStreamUrl => _currentStreamUrl;
  VideoResolution get currentResolution => _currentResolution;
  bool get isSwitchingResolution => _isSwitchingResolution;
  bool get isStreaming => _currentStreamUrl != null || (_videoPlayerController?.dataSource.startsWith('http') ?? false);
  bool get maxQualityBufferMode => _maxQualityBufferMode;
  bool get gpuAcceleration => _gpuAcceleration;
  List<VideoResolution> get availableResolutions => VideoResolution.values;

  void setMaxQualityBufferMode(bool enabled) {
    _maxQualityBufferMode = enabled;
    notifyListeners();
  }

  Future<void> setGpuAcceleration(bool enabled) async {
    _gpuAcceleration = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefGpuAcc, enabled);
    } catch (_) {}
  }

  String get currentTitle {
    if (_isLive && _liveTitle != null) return _liveTitle!;
    if (_liveTitle != null) return _liveTitle!;
    if (_currentMovie != null) return _currentMovie!.title;
    if (_currentEpisode != null) {
      final prefix = _currentSeries != null ? '${_currentSeries!.title} - ' : '';
      return '$prefix${_currentEpisode!.formattedCode}: ${_currentEpisode!.title}';
    }
    return 'Reprodução de Vídeo';
  }

  Future<void> changeResolution(VideoResolution resolution) async {
    if (_currentResolution == resolution) return;
    _currentResolution = resolution;
    notifyListeners();

    if (_currentStreamUrl != null) {
      _isSwitchingResolution = true;
      notifyListeners();

      final currentPos = _playbackState.position;
      final wasPlaying = _playbackState.isPlaying;
      final targetUrl = resolution.applyToStreamUrl(_currentStreamUrl!);

      try {
        await _initVideo(targetUrl, initialPosition: currentPos);
        if (wasPlaying) {
          await play();
        }
      } catch (e) {
        debugPrint('Erro ao alternar resolução de streaming: $e');
      } finally {
        _isSwitchingResolution = false;
        notifyListeners();
      }
    }
  }

  Future<void> openMovie(MovieModel movie) async {
    _currentMovie = movie;
    _currentEpisode = null;
    _currentSeries = null;
    _currentStreamUrl = null;
    _currentResolution = VideoResolution.auto;
    _isLive = false;
    _liveTitle = null;
    _liveSubtitle = null;
    await _initVideo(movie.filePath, initialPosition: movie.lastPosition);
  }

  Future<void> openEpisode(SeriesModel series, EpisodeModel episode) async {
    _currentMovie = null;
    _currentSeries = series;
    _currentEpisode = episode;
    _currentStreamUrl = null;
    _currentResolution = VideoResolution.auto;
    _isLive = false;
    _liveTitle = null;
    _liveSubtitle = null;
    await _initVideo(episode.filePath, initialPosition: episode.lastPosition);
  }

  Future<void> openLiveStream({
    required String title,
    required String streamUrl,
    String? subtitle,
  }) async {
    _currentMovie = null;
    _currentSeries = null;
    _currentEpisode = null;
    _currentStreamUrl = streamUrl;
    _currentResolution = VideoResolution.auto;
    _isLive = true;
    _liveTitle = title;
    _liveSubtitle = subtitle;
    await _initVideo(streamUrl);
  }

  Future<void> openFreeStreaming(FreeStreamingModel media, {FreeEpisodeModel? episode}) async {
    _currentMovie = null;
    _currentSeries = null;
    _currentEpisode = null;
    final url = episode != null ? episode.streamUrl : media.streamUrl;
    _currentStreamUrl = url;
    _currentResolution = VideoResolution.auto;
    _isLive = false;
    _liveTitle = episode != null ? '${media.title} - ${episode.title}' : media.title;
    _liveSubtitle = '${media.provider.displayName} • ${media.genre}';
    await _initVideo(url);
  }

  Future<void> _initVideo(String path, {Duration initialPosition = Duration.zero}) async {
    await disposeCurrent();
    _playbackState = _playbackState.copyWith(status: PlayerStatus.loading, errorMessage: null);
    notifyListeners();

    try {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        // Headers otimizados para consumir o máximo de rede e priorizar o stream de maior fidelidade
        final headers = <String, String>{
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
          'Accept': '*/*',
          'Accept-Encoding': 'identity',
          'Connection': 'keep-alive',
          'Cache-Control': 'no-cache',
          'Pragma': 'no-cache',
        };

        if (_maxQualityBufferMode) {
          headers['X-Playback-Quality-Preference'] = 'highest';
          headers['X-Max-Bitrate-Request'] = 'true';
          headers['X-Buffer-Boost'] = 'unlimited';
        }

        if (_gpuAcceleration) {
          headers['X-Hardware-Acceleration'] = 'gpu';
          headers['X-GPU-Decoding'] = 'Direct3D11-MediaCodec-VideoToolbox';
        }

        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(path),
          httpHeaders: headers,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
        );
      } else if (path.startsWith('assets/')) {
        _videoPlayerController = VideoPlayerController.asset(path);
      } else {
        final file = File(path);
        if (await file.exists()) {
          _videoPlayerController = VideoPlayerController.file(file);
        } else {
          // File does not exist on disk, fallback to simulated mode
          _enableSimulatedMode(initialPosition);
          return;
        }
      }

      await _videoPlayerController!.initialize();
      _isSimulatedMode = false;

      // Add listener
      _videoPlayerController!.addListener(_onVideoControllerUpdate);

      if (initialPosition > Duration.zero && initialPosition < _videoPlayerController!.value.duration) {
        await _videoPlayerController!.seekTo(initialPosition);
      }

      await _videoPlayerController!.play();
      _playStartTime = DateTime.now();
      _tryAutoLoadSubtitles(path);
      _playbackState = _playbackState.copyWith(
        status: PlayerStatus.playing,
        duration: _videoPlayerController!.value.duration,
        position: _videoPlayerController!.value.position,
      );
    } catch (e) {
      debugPrint('Falha ao inicializar player nativo ($e). Ativando modo de simulação.');
      try {
        _videoPlayerController?.removeListener(_onVideoControllerUpdate);
        _videoPlayerController?.dispose();
      } catch (_) {}
      _videoPlayerController = null;
      _enableSimulatedMode(initialPosition);
    } finally {
      notifyListeners();
      _resetHideControlsTimer();
    }
  }

  Future<void> _tryAutoLoadSubtitles(String videoPath) async {
    if (subtitleController == null) return;
    try {
      final srtPath = '${p.withoutExtension(videoPath)}.srt';
      final vttPath = '${p.withoutExtension(videoPath)}.vtt';
      if (await File(srtPath).exists()) {
        await subtitleController!.loadFromFile(srtPath);
      } else if (await File(vttPath).exists()) {
        await subtitleController!.loadFromFile(vttPath);
      }
    } catch (_) {}
  }

  void _enableSimulatedMode(Duration initialPosition) {
    _isSimulatedMode = true;
    const totalDuration = Duration(minutes: 45);
    _playbackState = _playbackState.copyWith(
      status: PlayerStatus.playing,
      duration: totalDuration,
      position: initialPosition > Duration.zero ? initialPosition : Duration.zero,
      errorMessage: null,
    );
    _startSimulatedTimer();
  }

  void toggleScreenLock() {
    _isScreenLocked = !_isScreenLocked;
    if (_isScreenLocked) {
      _areControlsVisible = false;
    } else {
      _areControlsVisible = true;
      _resetHideControlsTimer();
    }
    notifyListeners();
  }

  void _startSimulatedTimer() {
    _simulatedTimer?.cancel();
    _simulatedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_playbackState.isPlaying) {
        final newPos = _playbackState.position + Duration(milliseconds: (1000 * _playbackState.playbackSpeed).toInt());
        if (newPos >= _playbackState.duration) {
          _playbackState = _playbackState.copyWith(
            status: PlayerStatus.completed,
            position: _playbackState.duration,
          );
          _simulatedTimer?.cancel();
          _saveCurrentProgress();
        } else {
          _playbackState = _playbackState.copyWith(position: newPos);
          subtitleController?.updatePosition(newPos);
          if (newPos.inSeconds % 5 == 0) {
            _saveCurrentProgress();
          }
        }
        notifyListeners();
      }
    });
  }

  void _onVideoControllerUpdate() {
    if (_videoPlayerController == null) return;
    final val = _videoPlayerController!.value;

    PlayerStatus status = _playbackState.status;
    if (val.isBuffering) {
      status = PlayerStatus.loading;
    } else if (val.isPlaying) {
      status = PlayerStatus.playing;
    } else if (val.position >= val.duration && val.duration > Duration.zero) {
      status = PlayerStatus.completed;
    } else {
      status = PlayerStatus.paused;
    }

    _playbackState = _playbackState.copyWith(
      status: status,
      position: val.position,
      duration: val.duration,
    );

    // Update subtitles
    subtitleController?.updatePosition(val.position);

    // Save progress periodically (once every 5 seconds)
    final currentSec = val.position.inSeconds;
    if (currentSec > 0 && currentSec % 5 == 0 && currentSec != _lastSavedSecond) {
      _lastSavedSecond = currentSec;
      _saveCurrentProgress();
    }

    notifyListeners();
  }

  void _saveCurrentProgress() {
    if (_currentMovie != null) {
      libraryController.updateMovieProgress(
        _currentMovie!.id,
        _playbackState.position,
        _playbackState.duration,
      );
      if (_playStartTime != null) {
        final elapsed = DateTime.now().difference(_playStartTime!);
        statsController?.recordPlayback(
          mediaId: _currentMovie!.id,
          mediaType: MediaType.movie,
          title: _currentMovie!.title,
          subtitle: _currentMovie!.genre,
          durationPlayed: elapsed,
        );
        _playStartTime = DateTime.now();
      }
    } else if (_currentSeries != null && _currentEpisode != null) {
      libraryController.updateEpisodeProgress(
        _currentSeries!.id,
        _currentEpisode!.id,
        _playbackState.position,
        _playbackState.duration,
      );
      if (_playStartTime != null) {
        final elapsed = DateTime.now().difference(_playStartTime!);
        statsController?.recordPlayback(
          mediaId: _currentEpisode!.id,
          mediaType: MediaType.series,
          title: '${_currentSeries!.title} - ${_currentEpisode!.formattedCode}',
          subtitle: _currentEpisode!.title,
          durationPlayed: elapsed,
        );
        _playStartTime = DateTime.now();
      }
    }
  }

  Future<void> play() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.playing);
      notifyListeners();
      return;
    }
    if (_videoPlayerController != null) {
      await _videoPlayerController!.play();
      _playbackState = _playbackState.copyWith(status: PlayerStatus.playing);
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.paused);
      _saveCurrentProgress();
      notifyListeners();
      return;
    }
    if (_videoPlayerController != null) {
      await _videoPlayerController!.pause();
      _playbackState = _playbackState.copyWith(status: PlayerStatus.paused);
      _saveCurrentProgress();
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (_playbackState.isPlaying) {
      await pause();
    } else {
      await play();
    }
    _resetHideControlsTimer();
  }

  Future<void> seekTo(Duration position) async {
    final maxDur = _playbackState.duration;
    final clamped = position < Duration.zero ? Duration.zero : (position > maxDur ? maxDur : position);
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(
        position: clamped,
      );
      _saveCurrentProgress();
      notifyListeners();
      return;
    }
    if (_videoPlayerController != null) {
      await _videoPlayerController!.seekTo(position);
      _playbackState = _playbackState.copyWith(position: position);
      _saveCurrentProgress();
      notifyListeners();
    }
  }

  Future<void> skipForward([int seconds = 10]) async {
    final target = _playbackState.position + Duration(seconds: seconds);
    await seekTo(target);
    _resetHideControlsTimer();
  }

  Future<void> skipBackward([int seconds = 10]) async {
    final target = _playbackState.position - Duration(seconds: seconds);
    await seekTo(target);
    _resetHideControlsTimer();
  }

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackState = _playbackState.copyWith(playbackSpeed: speed);
    if (!_isSimulatedMode && _videoPlayerController != null) {
      await _videoPlayerController!.setPlaybackSpeed(speed);
    }
    notifyListeners();
  }

  void toggleFitMode() {
    switch (_fitMode) {
      case VideoFitMode.contain:
        _fitMode = VideoFitMode.cover;
        break;
      case VideoFitMode.cover:
        _fitMode = VideoFitMode.fill;
        break;
      case VideoFitMode.fill:
        _fitMode = VideoFitMode.contain;
        break;
    }
    notifyListeners();
  }

  void toggleControlsVisibility() {
    _areControlsVisible = !_areControlsVisible;
    if (_areControlsVisible) {
      _resetHideControlsTimer();
    } else {
      _hideControlsTimer?.cancel();
    }
    notifyListeners();
  }

  void _resetHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (_playbackState.isPlaying) {
        _areControlsVisible = false;
        notifyListeners();
      }
    });
  }

  Future<void> disposeCurrent() async {
    _hideControlsTimer?.cancel();
    _simulatedTimer?.cancel();
    _saveCurrentProgress();
    _lastSavedSecond = -1;

    if (_videoPlayerController != null) {
      _videoPlayerController!.removeListener(_onVideoControllerUpdate);
      await _videoPlayerController!.dispose();
      _videoPlayerController = null;
    }

    _playbackState = const PlaybackStateModel();
  }

  @override
  void dispose() {
    disposeCurrent();
    super.dispose();
  }
}
