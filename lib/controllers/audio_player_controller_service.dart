import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_type.dart';
import '../models/music_model.dart';
import '../models/online_music_model.dart';
import '../models/playback_state_model.dart';
import '../models/user_playlist_model.dart';
import 'sleep_timer_controller.dart';
import 'stats_history_controller.dart';

class AudioPlayerControllerService extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final StatsHistoryController? statsController;
  final SleepTimerController? sleepTimerController;
  static const String _keyPlaylists = 'localflix_user_playlists';

  List<SongModel> _queue = [];
  int _currentIndex = -1;
  List<UserPlaylistModel> _userPlaylists = [];

  PlaybackStateModel _playbackState = const PlaybackStateModel();
  Timer? _simulatedTimer;
  bool _isSimulatedMode = false;
  DateTime? _playStartTime;
  StreamSubscription? _playerStateSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;

  AudioPlayerControllerService({
    this.statsController,
    this.sleepTimerController,
  }) {
    _initListeners();
    sleepTimerController?.setCallback(() => pause());
    loadUserPlaylists();
  }

  List<SongModel> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  SongModel? get currentSong => (_currentIndex >= 0 && _currentIndex < _queue.length) ? _queue[_currentIndex] : null;
  SongModel? get currentTrack => currentSong;
  PlaybackStateModel get playbackState => _playbackState;
  bool get hasCurrentSong => currentSong != null;
  List<UserPlaylistModel> get userPlaylists => List.unmodifiable(_userPlaylists);

  // --- CONTROLE DE FILA (QUEUE) ---

  void addToQueue(SongModel song) {
    _queue.add(song);
    notifyListeners();
  }

  void playNextInQueue(SongModel song) {
    if (_queue.isEmpty) {
      playSingleSong(song);
      return;
    }
    _queue.insert(_currentIndex + 1, song);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    if (index == _currentIndex) {
      next();
    }
    _queue.removeAt(index);
    if (index < _currentIndex) {
      _currentIndex--;
    }
    notifyListeners();
  }

  void clearQueue() {
    _queue.clear();
    _currentIndex = -1;
    pause();
    notifyListeners();
  }

  // --- GERENCIADOR DE PLAYLISTS PERSONALIZADAS ---
  Future<void> loadUserPlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyPlaylists);
      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw);
        _userPlaylists = list
            .map((e) => UserPlaylistModel.fromJson(e as Map<String, dynamic>))
            .toList();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<UserPlaylistModel> createPlaylist(String name, {String? description}) async {
    final playlist = UserPlaylistModel(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty ? 'Nova Playlist' : name.trim(),
      description: description,
      createdAt: DateTime.now(),
      songIds: [],
    );
    _userPlaylists.insert(0, playlist);
    notifyListeners();
    await _savePlaylists();
    return playlist;
  }

  Future<void> deletePlaylist(String playlistId) async {
    _userPlaylists.removeWhere((pl) => pl.id == playlistId);
    notifyListeners();
    await _savePlaylists();
  }

  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    final idx = _userPlaylists.indexWhere((pl) => pl.id == playlistId);
    if (idx != -1) {
      final pl = _userPlaylists[idx];
      if (!pl.songIds.contains(songId)) {
        _userPlaylists[idx] = pl.copyWith(songIds: [...pl.songIds, songId]);
        notifyListeners();
        await _savePlaylists();
      }
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final idx = _userPlaylists.indexWhere((pl) => pl.id == playlistId);
    if (idx != -1) {
      final pl = _userPlaylists[idx];
      final updated = List<String>.from(pl.songIds)..remove(songId);
      _userPlaylists[idx] = pl.copyWith(songIds: updated);
      notifyListeners();
      await _savePlaylists();
    }
  }

  Future<void> _savePlaylists() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_userPlaylists.map((pl) => pl.toJson()).toList());
      await prefs.setString(_keyPlaylists, raw);
    } catch (_) {}
  }

  void _initListeners() {
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      PlayerStatus status;
      switch (state) {
        case PlayerState.playing:
          status = PlayerStatus.playing;
          break;
        case PlayerState.paused:
          status = PlayerStatus.paused;
          break;
        case PlayerState.completed:
          status = PlayerStatus.completed;
          _onSongCompleted();
          break;
        case PlayerState.stopped:
          status = PlayerStatus.idle;
          break;
        case PlayerState.disposed:
          status = PlayerStatus.idle;
          break;
      }
      _playbackState = _playbackState.copyWith(status: status);
      notifyListeners();
    });

    _positionSubscription = _audioPlayer.onPositionChanged.listen((pos) {
      _playbackState = _playbackState.copyWith(position: pos);
      notifyListeners();
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((dur) {
      if (dur > Duration.zero) {
        _playbackState = _playbackState.copyWith(duration: dur);
        notifyListeners();
      }
    });
  }

  Future<void> playSongList(List<SongModel> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;
    _queue = List.from(songs);
    _currentIndex = initialIndex.clamp(0, _queue.length - 1);
    await _playCurrent();
  }

  Future<void> playOnlineTrack(
    OnlineTrackModel track, {
    List<OnlineTrackModel>? queue,
    int initialIndex = 0,
  }) async {
    final list = queue ?? [track];
    final songs = list.map((t) => SongModel(
          id: t.id,
          title: t.title,
          artist: t.artist,
          album: t.album,
          filePath: t.streamUrl,
          coverArtPath: t.coverUrl,
          duration: t.duration,
          genre: t.source,
          dateAdded: DateTime.now(),
          isFavorite: t.isFavorite,
        )).toList();

    await playSongList(songs, initialIndex: initialIndex);
  }

  Future<void> playSingleSong(SongModel song) async {
    _queue = [song];
    _currentIndex = 0;
    await _playCurrent();
  }

  Future<void> playSong(SongModel song) => playSingleSong(song);

  Future<void> _playCurrent() async {
    final song = currentSong;
    if (song == null) return;

    _simulatedTimer?.cancel();
    _recordAudioStats();
    _playStartTime = DateTime.now();
    _playbackState = _playbackState.copyWith(
      status: PlayerStatus.loading,
      position: Duration.zero,
      duration: song.duration > Duration.zero ? song.duration : const Duration(minutes: 3, seconds: 30),
      errorMessage: null,
    );
    notifyListeners();

    try {
      if (song.filePath.startsWith('http://') || song.filePath.startsWith('https://')) {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(song.filePath));
        _isSimulatedMode = false;
      } else if (song.filePath.startsWith('assets/')) {
        await _audioPlayer.stop();
        await _audioPlayer.play(AssetSource(song.filePath.replaceFirst('assets/', '')));
        _isSimulatedMode = false;
      } else {
        final file = File(song.filePath);
        if (await file.exists()) {
          await _audioPlayer.stop();
          await _audioPlayer.play(DeviceFileSource(song.filePath));
          _isSimulatedMode = false;
        } else {
          // File does not exist on disk, fallback to simulated audio
          _enableSimulatedAudio(song);
          return;
        }
      }
    } catch (e) {
      debugPrint('Falha ao tocar áudio nativo ($e). Ativando simulação.');
      _enableSimulatedAudio(song);
    }
  }

  void _enableSimulatedAudio(SongModel song) {
    _isSimulatedMode = true;
    final dur = song.duration > Duration.zero ? song.duration : const Duration(minutes: 3, seconds: 40);
    _playbackState = _playbackState.copyWith(
      status: PlayerStatus.playing,
      position: Duration.zero,
      duration: dur,
      errorMessage: null,
    );
    notifyListeners();

    _simulatedTimer?.cancel();
    _simulatedTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_playbackState.isPlaying) {
        final next = _playbackState.position + const Duration(seconds: 1);
        if (next >= _playbackState.duration) {
          _onSongCompleted();
        } else {
          _playbackState = _playbackState.copyWith(position: next);
          notifyListeners();
        }
      }
    });
  }

  void _onSongCompleted() {
    if (_playbackState.repeatMode == RepeatMode.one) {
      seekTo(Duration.zero);
      play();
    } else {
      next();
    }
  }

  Future<void> play() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.playing);
      notifyListeners();
      return;
    }
    await _audioPlayer.resume();
  }

  Future<void> pause() async {
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(status: PlayerStatus.paused);
      notifyListeners();
      return;
    }
    await _audioPlayer.pause();
  }

  Future<void> togglePlayPause() async {
    if (_playbackState.isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seekTo(Duration position) async {
    final maxDur = _playbackState.duration;
    final clamped = position < Duration.zero ? Duration.zero : (position > maxDur ? maxDur : position);
    if (_isSimulatedMode) {
      _playbackState = _playbackState.copyWith(position: clamped);
      notifyListeners();
      return;
    }
    await _audioPlayer.seek(clamped);
  }

  Future<void> skipForward([dynamic step = 10]) async {
    final Duration d = step is Duration ? step : Duration(seconds: (step as num).toInt());
    await seekTo(_playbackState.position + d);
  }

  Future<void> skipBackward([dynamic step = 10]) async {
    final Duration d = step is Duration ? step : Duration(seconds: (step as num).toInt());
    await seekTo(_playbackState.position - d);
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_playbackState.isShuffleEnabled && _queue.length > 1) {
      final random = Random();
      int nextIdx = random.nextInt(_queue.length);
      while (nextIdx == _currentIndex) {
        nextIdx = random.nextInt(_queue.length);
      }
      _currentIndex = nextIdx;
      await _playCurrent();
      return;
    }

    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      await _playCurrent();
    } else {
      if (_playbackState.repeatMode == RepeatMode.all) {
        _currentIndex = 0;
        await _playCurrent();
      } else {
        await pause();
        await seekTo(Duration.zero);
      }
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    // If more than 3 seconds in, restart current song
    if (_playbackState.position.inSeconds > 3) {
      await seekTo(Duration.zero);
      return;
    }

    if (_currentIndex > 0) {
      _currentIndex--;
      await _playCurrent();
    } else {
      if (_playbackState.repeatMode == RepeatMode.all) {
        _currentIndex = _queue.length - 1;
        await _playCurrent();
      } else {
        await seekTo(Duration.zero);
      }
    }
  }

  void toggleShuffle() {
    _playbackState = _playbackState.copyWith(
      isShuffleEnabled: !_playbackState.isShuffleEnabled,
    );
    notifyListeners();
  }

  void toggleRepeatMode() {
    RepeatMode nextMode;
    switch (_playbackState.repeatMode) {
      case RepeatMode.off:
        nextMode = RepeatMode.all;
        break;
      case RepeatMode.all:
        nextMode = RepeatMode.one;
        break;
      case RepeatMode.one:
        nextMode = RepeatMode.off;
        break;
    }
    _playbackState = _playbackState.copyWith(repeatMode: nextMode);
    notifyListeners();
  }

  Future<void> setVolume(double volume) async {
    _playbackState = _playbackState.copyWith(volume: volume.clamp(0.0, 1.0));
    await _audioPlayer.setVolume(_playbackState.volume);
    notifyListeners();
  }

  void _recordAudioStats() {
    final song = currentSong;
    if (song != null && _playStartTime != null) {
      final elapsed = DateTime.now().difference(_playStartTime!);
      if (elapsed.inSeconds > 2) {
        statsController?.recordPlayback(
          mediaId: song.id,
          mediaType: MediaType.music,
          title: song.title,
          subtitle: song.artist,
          durationPlayed: elapsed,
        );
      }
    }
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _recordAudioStats();
    _simulatedTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
