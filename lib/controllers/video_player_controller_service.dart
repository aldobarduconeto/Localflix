import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:fvp/fvp.dart';
import '../models/free_streaming_model.dart';
import '../models/live_channel_model.dart';
import '../models/media_type.dart';
import '../models/playback_state_model.dart';
import '../models/movie_model.dart';
import '../models/series_model.dart';
import '../models/video_resolution_model.dart';
import '../models/continue_watching_model.dart';
import '../services/hls_stream_resolver.dart';
import '../services/pluto_website_launcher.dart';
import 'continue_watching_controller.dart';
import 'free_streaming_controller.dart';
import 'media_library_controller.dart';
import 'stats_history_controller.dart';
import 'subtitle_controller.dart';
import 'sleep_timer_controller.dart';

enum VideoFitMode {
  contain,
  cover,
  fill,
}

class _VideoPlaybackSource {
  final String path;
  final bool useCustomHeaders;

  const _VideoPlaybackSource(this.path, {this.useCustomHeaders = true});
}

class VideoPlayerControllerService extends ChangeNotifier {
  final MediaLibraryController libraryController;
  final SubtitleController? subtitleController;
  final StatsHistoryController? statsController;
  final SleepTimerController? sleepTimerController;
  final ContinueWatchingController? continueWatchingController;

  VideoPlayerController? _videoPlayerController;
  PlaybackStateModel _playbackState = const PlaybackStateModel();
  
  MovieModel? _currentMovie;
  EpisodeModel? _currentEpisode;
  SeriesModel? _currentSeries;
  FreeStreamingModel? _currentFreeStreamingMedia;
  FreeEpisodeModel? _currentFreeStreamingEpisode;

  bool _isMiniPlayer = false;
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
  DateTime _lastUiUpdate = DateTime.fromMillisecondsSinceEpoch(0);
  List<_VideoPlaybackSource> _playbackFallbackSources = const [];
  int _nextPlaybackFallbackIndex = 0;
  String? _lastPlaybackError;
  bool _isRetryingPlayback = false;

  VideoPlayerControllerService({
    required this.libraryController,
    this.subtitleController,
    this.statsController,
    this.sleepTimerController,
    this.continueWatchingController,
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
  FreeStreamingModel? get currentFreeStreamingMedia => _currentFreeStreamingMedia;
  FreeEpisodeModel? get currentFreeStreamingEpisode => _currentFreeStreamingEpisode;
  VideoFitMode get fitMode => _fitMode;
  bool get areControlsVisible => _areControlsVisible;
  bool get isScreenLocked => _isScreenLocked;
  bool get isSimulatedMode => _isSimulatedMode;
  bool get isLive => _isLive;
  bool get isMiniPlayer => _isMiniPlayer;
  String? get liveSubtitle => _liveSubtitle;
  String? get currentStreamUrl => _currentStreamUrl;
  VideoResolution get currentResolution => _currentResolution;
  bool get isSwitchingResolution => _isSwitchingResolution;
  bool get isStreaming =>
      _currentStreamUrl != null || _isNetworkPath(_videoPlayerController?.dataSource ?? '');
  bool get requiresPlutoWebsite =>
      _currentFreeStreamingMedia?.provider == StreamProvider.plutoTv ||
      PlutoWebsiteLauncher.isPlutoUrl(_currentStreamUrl);

  bool _isNetworkPath(String path) {
    final lowerPath = path.trim().toLowerCase();
    return lowerPath.startsWith('http://') ||
        lowerPath.startsWith('https://') ||
        lowerPath.startsWith('rtsp://') ||
        lowerPath.startsWith('rtmp://');
  }

  void enterMiniPlayer() {
    _isMiniPlayer = true;
    _areControlsVisible = false;
    notifyListeners();
  }

  void exitMiniPlayer() {
    _isMiniPlayer = false;
    _areControlsVisible = true;
    notifyListeners();
  }

  void closeMiniPlayer() {
    _isMiniPlayer = false;
    disposeCurrent();
    notifyListeners();
  }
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

      try {
        await _initVideo(
          _currentStreamUrl!,
          initialPosition: _isLive ? Duration.zero : currentPos,
          resolution: resolution,
        );
        if (wasPlaying && _playbackState.status != PlayerStatus.error) {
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

  Future<void> retryCurrent() async {
    if (_currentMovie != null) {
      await openMovie(_currentMovie!);
    } else if (_currentSeries != null && _currentEpisode != null) {
      await openEpisode(_currentSeries!, _currentEpisode!);
    } else if (_currentStreamUrl != null) {
      await _initVideo(_currentStreamUrl!);
    }
  }

  Future<void> openMovie(MovieModel movie, {Duration? initialPosition}) async {
    _isMiniPlayer = false;
    _currentMovie = movie;
    _currentEpisode = null;
    _currentSeries = null;
    _currentFreeStreamingMedia = null;
    _currentFreeStreamingEpisode = null;
    _currentStreamUrl = _isNetworkPath(movie.filePath) ? movie.filePath : null;
    _isLive = false;
    _liveTitle = null;
    _liveSubtitle = null;
    await _initVideo(movie.filePath, initialPosition: initialPosition ?? movie.lastPosition);
  }

  Future<void> openEpisode(SeriesModel series, EpisodeModel episode, {Duration? initialPosition}) async {
    _isMiniPlayer = false;
    _currentMovie = null;
    _currentSeries = series;
    _currentEpisode = episode;
    _currentFreeStreamingMedia = null;
    _currentFreeStreamingEpisode = null;
    _currentStreamUrl = _isNetworkPath(episode.filePath) ? episode.filePath : null;
    _isLive = false;
    _liveTitle = null;
    _liveSubtitle = null;
    await _initVideo(episode.filePath, initialPosition: initialPosition ?? episode.lastPosition);
  }

  Future<void> openLiveStream({
    required String title,
    required String streamUrl,
    String? subtitle,
  }) async {
    _isMiniPlayer = false;
    _currentMovie = null;
    _currentSeries = null;
    _currentEpisode = null;
    _currentFreeStreamingMedia = null;
    _currentFreeStreamingEpisode = null;
    _currentStreamUrl = streamUrl;
    _isLive = true;
    _liveTitle = title;
    _liveSubtitle = subtitle;
    await _initVideo(streamUrl);
  }

  Future<void> openFreeStreaming(
    FreeStreamingModel media, {
    FreeEpisodeModel? episode,
    Duration initialPosition = Duration.zero,
  }) async {
    _isMiniPlayer = false;
    _currentMovie = null;
    _currentSeries = null;
    _currentEpisode = null;
    _currentFreeStreamingMedia = media;
    _currentFreeStreamingEpisode = episode;
    final url = episode != null ? episode.streamUrl : media.streamUrl;
    _currentStreamUrl = url;
    _isLive = false;
    _liveTitle = episode != null ? '${media.title} - ${episode.title}' : media.title;
    _liveSubtitle = '${media.provider.displayName} • ${media.genre}';
    await _initVideo(url, initialPosition: initialPosition);
  }

  Future<void> resumeContinueWatching(
    ContinueWatchingItem item, {
    FreeStreamingController? streamingController,
  }) async {
    // 1. Caso seja série local
    if (item.mediaType == MediaType.series && item.seriesId != null) {
      try {
        final series = libraryController.series.firstWhere((s) => s.id == item.seriesId);
        final episode = series.episodes.firstWhere(
          (e) => e.id == item.episodeId || e.episodeNumber == item.episodeNumber,
          orElse: () => series.episodes.first,
        );
        await openEpisode(series, episode, initialPosition: item.position);
        return;
      } catch (_) {}
    }

    // 2. Caso seja filme local
    if (item.mediaType == MediaType.movie) {
      try {
        final movie = libraryController.movies.firstWhere((m) => m.id == item.mediaId);
        await openMovie(movie, initialPosition: item.position);
        return;
      } catch (_) {}
    }

    // 3. Caso seja streaming sob demanda (filme ou série)
    if (streamingController != null) {
      try {
        final media = streamingController.catalog.firstWhere((m) => m.id == item.mediaId || m.id == item.seriesId);
        if (media.isSeries) {
          FreeEpisodeModel? ep;
          if (item.episodeId != null && media.episodes.isNotEmpty) {
            ep = media.episodes.firstWhere((e) => e.id == item.episodeId, orElse: () => media.episodes.first);
          }
          await openFreeStreaming(media, episode: ep, initialPosition: item.position);
        } else {
          await openFreeStreaming(media, initialPosition: item.position);
        }
        return;
      } catch (_) {}
    }

    // 4. Fallback direto por URL ou caminho de arquivo salvo
    if (item.filePath != null && item.filePath!.isNotEmpty) {
      _currentMovie = null;
      _currentSeries = null;
      _currentEpisode = null;
      _currentFreeStreamingMedia = null;
      _currentFreeStreamingEpisode = null;
      _currentStreamUrl = _isNetworkPath(item.filePath!) ? item.filePath : null;
      _liveTitle = item.title;
      _liveSubtitle = item.subtitle;
      _isLive = false;
      await _initVideo(item.filePath!, initialPosition: item.position);
    } else if (item.streamUrl != null && item.streamUrl!.isNotEmpty) {
      _currentMovie = null;
      _currentSeries = null;
      _currentEpisode = null;
      _currentFreeStreamingMedia = null;
      _currentFreeStreamingEpisode = null;
      _liveTitle = item.title;
      _liveSubtitle = item.subtitle;
      _currentStreamUrl = item.streamUrl;
      _isLive = false;
      await _initVideo(item.streamUrl!, initialPosition: item.position);
    }
  }

  Future<void> _initializeNetworkVideo(
    Uri uri, {
    required bool useCustomHeaders,
  }) async {
    // Browsers forbid custom User-Agent headers; send them only on native platforms.
    final headers = kIsWeb || !useCustomHeaders
        ? <String, String>{}
        : <String, String>{
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Accept': '*/*',
          };

    _videoPlayerController = VideoPlayerController.networkUrl(
      uri,
      httpHeaders: headers,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
    );
    try {
      await _videoPlayerController!.initialize();
    } catch (firstError) {
      if (headers.isEmpty) rethrow;
      // Some platform backends or CDNs reject custom headers: retry without them.
      try {
        await _videoPlayerController!.dispose();
      } catch (_) {}
      _videoPlayerController = VideoPlayerController.networkUrl(
        uri,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
      );
      try {
        await _videoPlayerController!.initialize();
      } catch (_) {
        rethrow;
      }
      debugPrint('Stream inicializado sem cabeçalhos customizados após fallback ($firstError).');
    }
  }

  Future<void> _initVideo(
    String path, {
    Duration initialPosition = Duration.zero,
    VideoResolution? resolution,
  }) async {
    if (_currentFreeStreamingMedia?.provider == StreamProvider.plutoTv ||
        PlutoWebsiteLauncher.isPlutoUrl(path)) {
      await disposeCurrent();
      _playbackState = _playbackState.copyWith(
        status: PlayerStatus.error,
        isBuffering: false,
        errorMessage: 'A Pluto TV deve ser reproduzida pelo site oficial.',
      );
      notifyListeners();
      return;
    }

    final candidates = <_VideoPlaybackSource>[];
    void addCandidate(String candidate) {
      final trimmedCandidate = candidate.trim();
      if (trimmedCandidate.isEmpty) return;

      final isNetwork = _isNetworkPath(trimmedCandidate);
      void addSource(bool useCustomHeaders) {
        final exists = candidates.any(
          (source) =>
              source.path == trimmedCandidate &&
              source.useCustomHeaders == useCustomHeaders,
        );
        if (!exists) {
          candidates.add(
            _VideoPlaybackSource(
              trimmedCandidate,
              useCustomHeaders: useCustomHeaders,
            ),
          );
        }
      }

      addSource(true);
      if (isNetwork && !kIsWeb) addSource(false);
    }

    void addCandidateAndFallbacks(String candidate) {
      addCandidate(candidate);
      final sanitizedCandidate = HlsStreamResolver.sanitizeStreamUrl(candidate.trim());
      addCandidate(sanitizedCandidate);
      if (sanitizedCandidate.startsWith('http://') ||
          sanitizedCandidate.startsWith('https://')) {
        for (final fallback in HlsStreamResolver.fallbackUrls(sanitizedCandidate)) {
          addCandidate(fallback);
        }
      }
    }

    final trimmedPath = path.trim();
    final isNetworkPath = _isNetworkPath(trimmedPath);
    final requestedResolution = resolution ?? _currentResolution;
    final streamPaths = isNetworkPath
        ? await HlsStreamResolver.resolveVariantUrls(
            trimmedPath,
            requestedResolution,
          )
        : <String>[trimmedPath];

    for (final streamPath in streamPaths) {
      addCandidateAndFallbacks(streamPath);
    }

    _playbackFallbackSources = candidates;
    _nextPlaybackFallbackIndex = 0;
    _lastPlaybackError = null;
    if (streamPaths.isEmpty && requestedResolution != VideoResolution.auto) {
      _lastPlaybackError =
          'Não foi possível confirmar uma variante HLS compatível com ${requestedResolution.label}; '
          'reprodução interrompida para respeitar a seleção.';
    }
    await _tryRemainingPlaybackCandidates(initialPosition);
  }

  Future<void> _tryRemainingPlaybackCandidates(Duration initialPosition) async {
    if (_isRetryingPlayback) return;
    _isRetryingPlayback = true;
    var started = false;

    try {
      while (_nextPlaybackFallbackIndex < _playbackFallbackSources.length) {
        final candidate = _playbackFallbackSources[_nextPlaybackFallbackIndex++];
        debugPrint(
          'Tentativa ${_nextPlaybackFallbackIndex}/${_playbackFallbackSources.length} '
          'para reproduzir vídeo: ${candidate.path}'
          '${candidate.useCustomHeaders ? '' : ' (sem cabeçalhos customizados)'}',
        );
        started = await _initializeVideoAttempt(candidate, initialPosition: initialPosition);
        final controller = _videoPlayerController;
        if (started && controller != null && !controller.value.hasError) {
          break;
        }
        if (controller?.value.hasError ?? false) {
          _lastPlaybackError = controller!.value.errorDescription ?? _lastPlaybackError;
        }
        started = false;
      }

      if (!started) {
        if (_playbackFallbackSources.isEmpty) {
          await disposeCurrent();
        }
        _playbackState = _playbackState.copyWith(
          status: PlayerStatus.error,
          isBuffering: false,
          errorMessage: _playbackFallbackSources.isEmpty
              ? (_lastPlaybackError ?? 'Nenhuma fonte de reprodução disponível.')
              : 'Falha na reprodução após tentar todas as alternativas disponíveis'
                  '${_lastPlaybackError == null ? '.' : ': $_lastPlaybackError'}',
        );
        notifyListeners();
      }
    } finally {
      _isRetryingPlayback = false;
    }
  }

  Future<bool> _initializeVideoAttempt(
    _VideoPlaybackSource source, {
    Duration initialPosition = Duration.zero,
  }) async {
    await disposeCurrent();
    _playbackState = _playbackState.copyWith(
      status: PlayerStatus.loading,
      isBuffering: true,
      clearErrorMessage: true,
    );
    notifyListeners();

    final trimmedPath = source.path.trim();
    if (trimmedPath.isEmpty) {
      _lastPlaybackError = 'Caminho de vídeo não fornecido.';
      return false;
    }

    try {
      final lower = trimmedPath.toLowerCase();
      final isNetworkUrl = lower.startsWith('http://') ||
          lower.startsWith('https://') ||
          lower.startsWith('rtsp://') ||
          lower.startsWith('rtmp://');

      if (isNetworkUrl) {
        await _initializeNetworkVideo(
          Uri.parse(trimmedPath),
          useCustomHeaders: source.useCustomHeaders,
        );
      } else if (trimmedPath.startsWith('assets/')) {
        bool initialized = false;

        // 1. Tentar diretamente pelo resolver do plugin de vídeo
        try {
          _videoPlayerController = VideoPlayerController.asset(trimmedPath);
          await _videoPlayerController!.initialize();
          initialized = true;
          debugPrint('Asset inicializado diretamente via VideoPlayerController.asset: $trimmedPath');
        } catch (assetErr) {
          debugPrint('Falha ao abrir asset ($trimmedPath) diretamente: $assetErr. Tentando caminho local...');
          try {
            await _videoPlayerController?.dispose();
          } catch (_) {}
          _videoPlayerController = null;
        }

        // 2. Tentar caminhos físicos no sistema de arquivos local
        if (!initialized) {
          final candidatePaths = <String>[
            trimmedPath,
            p.join(Directory.current.path, trimmedPath),
            if (!kIsWeb)
              p.join(
                p.dirname(Platform.resolvedExecutable),
                'data',
                'flutter_assets',
                trimmedPath,
              ),
          ];

          for (final cand in candidatePaths) {
            try {
              final candFile = File(cand);
              if (await candFile.exists()) {
                _videoPlayerController = VideoPlayerController.file(candFile);
                await _videoPlayerController!.initialize();
                initialized = true;
                debugPrint('Asset inicializado com sucesso via arquivo local: $cand');
                break;
              }
            } catch (candErr) {
              debugPrint('Falha ao tentar candidato de asset ($cand): $candErr');
              try {
                await _videoPlayerController?.dispose();
              } catch (_) {}
              _videoPlayerController = null;
            }
          }
        }

        // 3. Fallback infalível: extrair bytes do rootBundle para cache temporário
        if (!initialized && !kIsWeb) {
          try {
            final tempDir = await getTemporaryDirectory();
            final safeFileName = p.basename(trimmedPath);
            final cachedFile = File(p.join(tempDir.path, safeFileName));

            if (!await cachedFile.exists() || (await cachedFile.length()) == 0) {
              final byteData = await rootBundle.load(trimmedPath);
              await cachedFile.writeAsBytes(
                byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
                flush: true,
              );
            }

            _videoPlayerController = VideoPlayerController.file(cachedFile);
            await _videoPlayerController!.initialize();
            initialized = true;
            debugPrint('Asset extraído do rootBundle para cache e inicializado com sucesso: ${cachedFile.path}');
          } catch (cacheErr) {
            debugPrint('Falha ao extrair asset para cache: $cacheErr');
            try {
              await _videoPlayerController?.dispose();
            } catch (_) {}
            _videoPlayerController = null;
          }
        }

        if (!initialized) {
          throw Exception('Não foi possível carregar o arquivo de asset: $trimmedPath');
        }
      } else if (!kIsWeb && trimmedPath.startsWith('content://')) {
        _videoPlayerController = VideoPlayerController.contentUri(Uri.parse(trimmedPath));
        await _videoPlayerController!.initialize();
      } else if (kIsWeb) {
        // Web has no file system access: local paths are treated as URLs (e.g. blob:, data:).
        _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(trimmedPath));
        await _videoPlayerController!.initialize();
      } else {
        final localPath = trimmedPath.startsWith('file://')
            ? Uri.parse(trimmedPath).toFilePath()
            : trimmedPath;
        final file = File(localPath);
        if (await file.exists()) {
          _videoPlayerController = VideoPlayerController.file(file);
          await _videoPlayerController!.initialize();
        } else {
          throw Exception('Arquivo local não encontrado no disco: $localPath');
        }
      }
      _isSimulatedMode = false;

      // Posicionamento inicial
      if (!_isLive &&
          initialPosition > Duration.zero &&
          _videoPlayerController!.value.duration > Duration.zero &&
          initialPosition < _videoPlayerController!.value.duration) {
        try {
          await _videoPlayerController!.seekTo(initialPosition);
        } on PlatformException catch (e) {
          debugPrint('Não foi possível aplicar a posição inicial; iniciando do começo: $e');
        }
      }

      // Apply buffering only to network playback. Local files already read at
      // storage speed and do not benefit from extra demux buffering.
      if (!kIsWeb && _currentStreamUrl != null) {
        try {
          _videoPlayerController!.setBufferRange(
            min: _isLive ? 200 : 300,
            max: _isLive ? 5000 : 8000,
            drop: false,
          );
        } catch (_) {}
      }

      await _videoPlayerController!.play();
      _videoPlayerController!.addListener(_onVideoControllerUpdate);
      _playStartTime = DateTime.now();
      _tryAutoLoadSubtitles(trimmedPath);
      _playbackState = _playbackState.copyWith(
        status: PlayerStatus.playing,
        isBuffering: false,
        duration: _videoPlayerController!.value.duration,
        position: _videoPlayerController!.value.position,
        clearErrorMessage: true,
      );
      return true;
    } catch (e) {
      debugPrint('Falha ao inicializar player de vídeo: $e');
      _lastPlaybackError = e.toString();
      final failedController = _videoPlayerController;
      failedController?.removeListener(_onVideoControllerUpdate);
      if (failedController != null) {
        try {
          await failedController.dispose();
        } on PlatformException catch (disposeError) {
          debugPrint('Falha ao liberar controller após erro de reprodução: $disposeError');
        }
      }
      _videoPlayerController = null;

      _playbackState = _playbackState.copyWith(
        status: PlayerStatus.loading,
        isBuffering: true,
        clearErrorMessage: true,
      );
      return false;
    } finally {
      notifyListeners();
      _resetHideControlsTimer();
    }
  }

  Future<void> _tryAutoLoadSubtitles(String videoPath) async {
    if (kIsWeb || subtitleController == null) return;
    final lower = videoPath.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('assets/') ||
        lower.startsWith('data:') ||
        lower.startsWith('blob:') ||
        lower.startsWith('content://')) {
      return;
    }
    try {
      final localPath = videoPath.startsWith('file://')
          ? Uri.parse(videoPath).toFilePath()
          : videoPath;
      final srtPath = '${p.withoutExtension(localPath)}.srt';
      final vttPath = '${p.withoutExtension(localPath)}.vtt';
      if (await File(srtPath).exists()) {
        await subtitleController!.loadFromFile(srtPath);
      } else if (await File(vttPath).exists()) {
        await subtitleController!.loadFromFile(vttPath);
      }
    } catch (_) {}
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

  void _onVideoControllerUpdate() {
    if (_videoPlayerController == null) return;
    final val = _videoPlayerController!.value;

    if (val.hasError) {
      _lastPlaybackError = val.errorDescription ?? 'Erro ao processar stream de vídeo.';
      if (_nextPlaybackFallbackIndex < _playbackFallbackSources.length) {
        if (_isRetryingPlayback) return;
        _playbackState = _playbackState.copyWith(
          status: PlayerStatus.loading,
          isBuffering: true,
          clearErrorMessage: true,
        );
        notifyListeners();
        unawaited(_tryRemainingPlaybackCandidates(val.position));
        return;
      }

      _playbackState = _playbackState.copyWith(
        status: PlayerStatus.error,
        isBuffering: false,
        errorMessage: 'Falha na reprodução após tentar todas as alternativas disponíveis: '
            '$_lastPlaybackError',
      );
      notifyListeners();
      return;
    }

    PlayerStatus status = _playbackState.status;
    if (val.isPlaying) {
      status = PlayerStatus.playing;
    } else if (!_isLive && val.duration > Duration.zero && val.position >= val.duration) {
      status = PlayerStatus.completed;
    } else if (val.isBuffering && !_playbackState.isPlaying) {
      status = PlayerStatus.loading;
    } else if (!val.isPlaying && _playbackState.status != PlayerStatus.loading) {
      status = PlayerStatus.paused;
    }

    final statusChanged = status != _playbackState.status;
    final bufferingChanged = val.isBuffering != _playbackState.isBuffering;
    _playbackState = _playbackState.copyWith(
      status: status,
      isBuffering: val.isBuffering,
      position: val.position,
      duration: val.duration,
    );

    // Update subtitles
    subtitleController?.updatePosition(val.position);

    // Persist less often during playback; pause/dispose still save immediately.
    final currentSec = val.position.inSeconds;
    if (currentSec >= 30 && currentSec - _lastSavedSecond >= 30) {
      _lastSavedSecond = currentSec;
      _saveCurrentProgress();
    }

    final now = DateTime.now();
    if (statusChanged ||
        bufferingChanged ||
        now.difference(_lastUiUpdate) >= const Duration(milliseconds: 200)) {
      _lastUiUpdate = now;
      notifyListeners();
    }
  }

  void _saveCurrentProgress({bool recordStats = false}) {
    if (_currentMovie != null) {
      libraryController.updateMovieProgress(
        _currentMovie!.id,
        _playbackState.position,
        _playbackState.duration,
      );
      continueWatchingController?.saveProgress(
        mediaId: _currentMovie!.id,
        title: _currentMovie!.title,
        subtitle: _currentMovie!.genre,
        posterUrl: _currentMovie!.thumbnailPath,
        filePath: _currentMovie!.filePath,
        mediaType: MediaType.movie,
        position: _playbackState.position,
        duration: _playbackState.duration,
      );
      if (recordStats && _playStartTime != null) {
        final elapsed = DateTime.now().difference(_playStartTime!);
        statsController?.recordPlayback(
          mediaId: _currentMovie!.id,
          mediaType: MediaType.movie,
          title: _currentMovie!.title,
          subtitle: _currentMovie!.genre,
          durationPlayed: elapsed,
        );
        _playStartTime = null;
      }
    } else if (_currentSeries != null && _currentEpisode != null) {
      libraryController.updateEpisodeProgress(
        _currentSeries!.id,
        _currentEpisode!.id,
        _playbackState.position,
        _playbackState.duration,
      );
      continueWatchingController?.saveProgress(
        mediaId: _currentEpisode!.id,
        seriesId: _currentSeries!.id,
        episodeId: _currentEpisode!.id,
        seasonNumber: _currentEpisode!.seasonNumber,
        episodeNumber: _currentEpisode!.episodeNumber,
        episodeTitle: _currentEpisode!.title,
        title: _currentSeries!.title,
        subtitle: '${_currentEpisode!.formattedCode} • ${_currentEpisode!.title}',
        posterUrl: _currentSeries!.posterPath,
        filePath: _currentEpisode!.filePath,
        mediaType: MediaType.series,
        position: _playbackState.position,
        duration: _playbackState.duration,
      );
      if (recordStats && _playStartTime != null) {
        final elapsed = DateTime.now().difference(_playStartTime!);
        statsController?.recordPlayback(
          mediaId: _currentEpisode!.id,
          mediaType: MediaType.series,
          title: '${_currentSeries!.title} - ${_currentEpisode!.formattedCode}',
          subtitle: _currentEpisode!.title,
          durationPlayed: elapsed,
        );
        _playStartTime = null;
      }
    } else if (_currentFreeStreamingMedia != null) {
      continueWatchingController?.saveProgress(
        mediaId: _currentFreeStreamingEpisode?.id ?? _currentFreeStreamingMedia!.id,
        seriesId: _currentFreeStreamingMedia!.isSeries ? _currentFreeStreamingMedia!.id : null,
        episodeId: _currentFreeStreamingEpisode?.id,
        episodeNumber: _currentFreeStreamingEpisode?.episodeNumber,
        episodeTitle: _currentFreeStreamingEpisode?.title,
        title: _currentFreeStreamingMedia!.title,
        subtitle: _currentFreeStreamingEpisode != null
            ? 'Ep. ${_currentFreeStreamingEpisode!.episodeNumber}: ${_currentFreeStreamingEpisode!.title}'
            : '${_currentFreeStreamingMedia!.provider.displayName} • ${_currentFreeStreamingMedia!.genre}',
        posterUrl: _currentFreeStreamingMedia!.posterUrl,
        streamUrl: _currentStreamUrl,
        mediaType: _currentFreeStreamingMedia!.isSeries ? MediaType.series : MediaType.movie,
        position: _playbackState.position,
        duration: _playbackState.duration,
      );
    }
  }

  Future<void> play() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.playing);
      notifyListeners();
      return;
    }
    final controller = _videoPlayerController;
    if (controller != null) {
      if (_playbackState.status == PlayerStatus.completed) {
        try {
          await controller.seekTo(Duration.zero);
        } on PlatformException catch (e) {
          debugPrint('Não foi possível reiniciar o vídeo do começo: $e');
        }
      }
      try {
        await controller.play();
        _playStartTime ??= DateTime.now();
        _playbackState = _playbackState.copyWith(status: PlayerStatus.playing);
      } on PlatformException catch (e) {
        debugPrint('A plataforma não conseguiu iniciar a reprodução: $e');
        _playbackState = _playbackState.copyWith(
          status: PlayerStatus.error,
          errorMessage: 'Falha ao iniciar a reprodução: $e',
        );
      }
      notifyListeners();
    }
  }

  Future<void> pause() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.paused);
      _saveCurrentProgress(recordStats: true);
      notifyListeners();
      return;
    }
    if (_videoPlayerController != null) {
      await _videoPlayerController!.pause();
      _playbackState = _playbackState.copyWith(status: PlayerStatus.paused);
      _saveCurrentProgress(recordStats: true);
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
      await _videoPlayerController!.seekTo(clamped);
      _playbackState = _playbackState.copyWith(position: clamped);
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

  Future<void> setVolume(double volume) async {
    final clamped = volume.clamp(0.0, 1.0);
    _playbackState = _playbackState.copyWith(volume: clamped);
    if (!_isSimulatedMode && _videoPlayerController != null) {
      await _videoPlayerController!.setVolume(clamped);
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
    _saveCurrentProgress(recordStats: true);
    _lastSavedSecond = -1;

    if (_videoPlayerController != null) {
      final controller = _videoPlayerController!;
      controller.removeListener(_onVideoControllerUpdate);
      try {
        await controller.dispose();
      } on PlatformException catch (e) {
        debugPrint('Falha ao liberar controller de vídeo: $e');
      } finally {
        _videoPlayerController = null;
      }
    }

    _playbackState = const PlaybackStateModel();
  }

  @override
  void dispose() {
    disposeCurrent();
    super.dispose();
  }
}
