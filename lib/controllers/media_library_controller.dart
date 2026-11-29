import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_type.dart';
import '../models/movie_model.dart';
import '../models/music_model.dart';
import '../models/series_model.dart';

class MediaLibraryController extends ChangeNotifier {
  static const String _keyMovies = 'localflix_movies';
  static const String _keySeries = 'localflix_series';
  static const String _keySongs = 'localflix_songs';
  static const String _keyPlaylists = 'localflix_playlists';

  List<MovieModel> _movies = [];
  List<SeriesModel> _seriesList = [];
  List<SongModel> _songs = [];
  List<PlaylistModel> _playlists = [];

  bool _isLoading = true;
  String _searchQuery = '';

  List<MovieModel> get movies => List.unmodifiable(_movies);
  List<SeriesModel> get seriesList => List.unmodifiable(_seriesList);
  List<SeriesModel> get series => seriesList;
  List<SongModel> get songs => List.unmodifiable(_songs);
  List<PlaylistModel> get playlists => List.unmodifiable(_playlists);
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  // Filtered lists
  List<MovieModel> get filteredMovies {
    if (_searchQuery.trim().isEmpty) return _movies;
    final q = _searchQuery.toLowerCase();
    return _movies.where((m) => m.title.toLowerCase().contains(q) || m.genre.toLowerCase().contains(q)).toList();
  }

  List<SeriesModel> get filteredSeries {
    if (_searchQuery.trim().isEmpty) return _seriesList;
    final q = _searchQuery.toLowerCase();
    return _seriesList.where((s) => s.title.toLowerCase().contains(q) || s.genre.toLowerCase().contains(q)).toList();
  }

  List<SongModel> get filteredSongs {
    if (_searchQuery.trim().isEmpty) return _songs;
    final q = _searchQuery.toLowerCase();
    return _songs.where((s) =>
        s.title.toLowerCase().contains(q) ||
        s.artist.toLowerCase().contains(q) ||
        s.album.toLowerCase().contains(q)).toList();
  }

  // Recents & continue watching
  List<MovieModel> get continueWatchingMovies =>
      _movies.where((m) => m.progress > 0.02 && !m.isCompleted).toList();

  List<MovieModel> get favoriteMovies => _movies.where((m) => m.isFavorite).toList();
  List<SeriesModel> get favoriteSeries => _seriesList.where((s) => s.isFavorite).toList();
  List<SongModel> get favoriteSongs => _songs.where((s) => s.isFavorite).toList();

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      
      final moviesJson = prefs.getString(_keyMovies);
      if (moviesJson != null) {
        final List<dynamic> list = jsonDecode(moviesJson);
        _movies = list.map((e) => MovieModel.fromJson(e as Map<String, dynamic>)).toList();
      }

      final seriesJson = prefs.getString(_keySeries);
      if (seriesJson != null) {
        final List<dynamic> list = jsonDecode(seriesJson);
        _seriesList = list.map((e) => SeriesModel.fromJson(e as Map<String, dynamic>)).toList();
      }

      final songsJson = prefs.getString(_keySongs);
      if (songsJson != null) {
        final List<dynamic> list = jsonDecode(songsJson);
        _songs = list.map((e) => SongModel.fromJson(e as Map<String, dynamic>)).toList();
      }

      final playlistsJson = prefs.getString(_keyPlaylists);
      if (playlistsJson != null) {
        final List<dynamic> list = jsonDecode(playlistsJson);
        _playlists = list.map((e) => PlaylistModel.fromJson(e as Map<String, dynamic>)).toList();
      }

      // If storage is totally empty, load initial demonstrative catalog
      if (_movies.isEmpty && _seriesList.isEmpty && _songs.isEmpty) {
        loadSampleData();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar MediaLibraryController: $e');
      if (_movies.isEmpty && _seriesList.isEmpty && _songs.isEmpty) {
        loadSampleData();
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyMovies, jsonEncode(_movies.map((m) => m.toJson()).toList()));
      await prefs.setString(_keySeries, jsonEncode(_seriesList.map((s) => s.toJson()).toList()));
      await prefs.setString(_keySongs, jsonEncode(_songs.map((s) => s.toJson()).toList()));
      await prefs.setString(_keyPlaylists, jsonEncode(_playlists.map((p) => p.toJson()).toList()));
    } catch (e) {
      debugPrint('Erro ao salvar no SharedPreferences: $e');
    }
  }

  // --- MOVIES ---
  Future<void> addMovie(MovieModel movie) async {
    _movies.insert(0, movie);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> updateMovieProgress(String movieId, Duration position, Duration totalDuration) async {
    final idx = _movies.indexWhere((m) => m.id == movieId);
    if (idx != -1) {
      final current = _movies[idx];
      _movies[idx] = current.copyWith(
        lastPosition: position,
        duration: totalDuration > Duration.zero ? totalDuration : current.duration,
      );
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> toggleMovieFavorite(String movieId) async {
    final idx = _movies.indexWhere((m) => m.id == movieId);
    if (idx != -1) {
      _movies[idx] = _movies[idx].copyWith(isFavorite: !_movies[idx].isFavorite);
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> deleteMovie(String movieId) async {
    _movies.removeWhere((m) => m.id == movieId);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> updateMovie(MovieModel movie) async {
    final idx = _movies.indexWhere((m) => m.id == movie.id);
    if (idx != -1) {
      _movies[idx] = movie;
      notifyListeners();
      await _saveToStorage();
    }
  }

  // --- SERIES ---
  Future<void> addSeries(SeriesModel series) async {
    _seriesList.insert(0, series);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> updateEpisodeProgress(String seriesId, String episodeId, Duration position, Duration totalDuration) async {
    final sIdx = _seriesList.indexWhere((s) => s.id == seriesId);
    if (sIdx == -1) return;

    final currentSeries = _seriesList[sIdx];
    final updatedSeasons = currentSeries.seasons.map((season) {
      final updatedEpisodes = season.episodes.map((ep) {
        if (ep.id == episodeId) {
          return ep.copyWith(
            lastPosition: position,
            duration: totalDuration > Duration.zero ? totalDuration : ep.duration,
          );
        }
        return ep;
      }).toList();
      return SeasonModel(
        seasonNumber: season.seasonNumber,
        title: season.title,
        episodes: updatedEpisodes,
      );
    }).toList();

    _seriesList[sIdx] = currentSeries.copyWith(seasons: updatedSeasons);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> toggleSeriesFavorite(String seriesId) async {
    final idx = _seriesList.indexWhere((s) => s.id == seriesId);
    if (idx != -1) {
      _seriesList[idx] = _seriesList[idx].copyWith(isFavorite: !_seriesList[idx].isFavorite);
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> deleteSeries(String seriesId) async {
    _seriesList.removeWhere((s) => s.id == seriesId);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> updateSeries(SeriesModel series) async {
    final idx = _seriesList.indexWhere((s) => s.id == series.id);
    if (idx != -1) {
      _seriesList[idx] = series;
      notifyListeners();
      await _saveToStorage();
    }
  }

  // --- SONGS ---
  Future<void> addSong(SongModel song) async {
    _songs.insert(0, song);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> toggleSongFavorite(String songId) async {
    final idx = _songs.indexWhere((s) => s.id == songId);
    if (idx != -1) {
      _songs[idx] = _songs[idx].copyWith(isFavorite: !_songs[idx].isFavorite);
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> deleteSong(String songId) async {
    _songs.removeWhere((s) => s.id == songId);
    notifyListeners();
    await _saveToStorage();
  }

  // --- PLAYLISTS ---
  Future<void> createPlaylist(String name) async {
    final playlist = PlaylistModel(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isNotEmpty ? name.trim() : 'Minha Playlist',
      songIds: [],
      createdAt: DateTime.now(),
    );
    _playlists.add(playlist);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx != -1) {
      final current = _playlists[idx];
      if (!current.songIds.contains(songId)) {
        final updatedIds = List<String>.from(current.songIds)..add(songId);
        _playlists[idx] = current.copyWith(songIds: updatedIds);
        notifyListeners();
        await _saveToStorage();
      }
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx != -1) {
      final current = _playlists[idx];
      final updatedIds = List<String>.from(current.songIds)..remove(songId);
      _playlists[idx] = current.copyWith(songIds: updatedIds);
      notifyListeners();
      await _saveToStorage();
    }
  }

  List<SongModel> getSongsForPlaylist(PlaylistModel playlist) {
    return _songs.where((s) => playlist.songIds.contains(s.id)).toList();
  }

  // --- EDIT METADATA ---
  Future<void> updateMovieMetadata(
    String id, {
    String? title,
    String? genre,
    int? releaseYear,
    String? synopsis,
  }) async {
    final idx = _movies.indexWhere((m) => m.id == id);
    if (idx != -1) {
      final m = _movies[idx];
      _movies[idx] = m.copyWith(
        title: title ?? m.title,
        genre: genre ?? m.genre,
        releaseYear: releaseYear ?? m.releaseYear,
        synopsis: synopsis ?? m.synopsis,
      );
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> updateSeriesMetadata(
    String id, {
    String? title,
    String? genre,
    int? releaseYear,
    String? synopsis,
  }) async {
    final idx = _seriesList.indexWhere((s) => s.id == id);
    if (idx != -1) {
      final s = _seriesList[idx];
      _seriesList[idx] = s.copyWith(
        title: title ?? s.title,
        genre: genre ?? s.genre,
        releaseYear: releaseYear ?? s.releaseYear,
        synopsis: synopsis ?? s.synopsis,
      );
      notifyListeners();
      await _saveToStorage();
    }
  }

  Future<void> updateSongMetadata(
    String id, {
    String? title,
    String? artist,
    String? album,
    String? genre,
  }) async {
    final idx = _songs.indexWhere((s) => s.id == id);
    if (idx != -1) {
      final s = _songs[idx];
      _songs[idx] = s.copyWith(
        title: title ?? s.title,
        artist: artist ?? s.artist,
        album: album ?? s.album,
        genre: genre ?? s.genre,
      );
      notifyListeners();
      await _saveToStorage();
    }
  }

  // --- LOCAL FILE PICKER INTEGRATION ---
  Future<int> pickAndImportMedia({required MediaType type}) async {
    List<String> allowedExtensions;
    FileType fileType = FileType.custom;

    switch (type) {
      case MediaType.movie:
      case MediaType.series:
        allowedExtensions = ['mp4', 'mkv', 'avi', 'mov', 'webm', 'm4v'];
        break;
      case MediaType.music:
        allowedExtensions = ['mp3', 'wav', 'aac', 'flac', 'm4a', 'ogg'];
        break;
    }

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: fileType,
      allowedExtensions: allowedExtensions,
    );

    if (result == null || result.files.isEmpty) {
      return 0;
    }

    int count = 0;
    for (final file in result.files) {
      final path = file.path;
      if (path == null) continue;

      final rawName = p.basenameWithoutExtension(path);
      final size = file.size;

      switch (type) {
        case MediaType.movie:
          final movie = MovieModel(
            id: 'movie_${DateTime.now().millisecondsSinceEpoch}_$count',
            title: _cleanTitle(rawName),
            filePath: path,
            fileSizeBytes: size,
            dateAdded: DateTime.now(),
            genre: 'Importado',
            releaseYear: DateTime.now().year,
            synopsis: 'Arquivo de vídeo local importado: ${p.basename(path)}',
          );
          await addMovie(movie);
          count++;
          break;

        case MediaType.series:
          // Try parsing S01E01 or similar from filename
          final parsed = _parseSeriesEpisode(rawName);
          final seriesTitle = parsed['seriesTitle'] as String;
          final seasonNum = parsed['season'] as int;
          final epNum = parsed['episode'] as int;

          // Check if series already exists
          final existingIdx = _seriesList.indexWhere(
            (s) => s.title.toLowerCase() == seriesTitle.toLowerCase(),
          );

          final episode = EpisodeModel(
            id: 'ep_${DateTime.now().millisecondsSinceEpoch}_$count',
            seriesId: '',
            seasonNumber: seasonNum,
            episodeNumber: epNum,
            title: 'Episódio $epNum',
            filePath: path,
            synopsis: 'Arquivo local: ${p.basename(path)}',
          );

          if (existingIdx != -1) {
            final series = _seriesList[existingIdx];
            final updatedSeasons = List<SeasonModel>.from(series.seasons);
            final sIdx = updatedSeasons.indexWhere((s) => s.seasonNumber == seasonNum);

            if (sIdx != -1) {
              final episodes = List<EpisodeModel>.from(updatedSeasons[sIdx].episodes);
              episodes.add(episode.copyWith(seriesId: series.id));
              episodes.sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
              updatedSeasons[sIdx] = SeasonModel(
                seasonNumber: seasonNum,
                title: updatedSeasons[sIdx].title,
                episodes: episodes,
              );
            } else {
              updatedSeasons.add(SeasonModel(
                seasonNumber: seasonNum,
                title: 'Temporada $seasonNum',
                episodes: [episode.copyWith(seriesId: series.id)],
              ));
              updatedSeasons.sort((a, b) => a.seasonNumber.compareTo(b.seasonNumber));
            }

            _seriesList[existingIdx] = series.copyWith(seasons: updatedSeasons);
          } else {
            final seriesId = 'series_${DateTime.now().millisecondsSinceEpoch}_$count';
            final newSeries = SeriesModel(
              id: seriesId,
              title: seriesTitle,
              genre: 'Importado',
              releaseYear: DateTime.now().year,
              synopsis: 'Série importada a partir de arquivos locais.',
              dateAdded: DateTime.now(),
              seasons: [
                SeasonModel(
                  seasonNumber: seasonNum,
                  title: 'Temporada $seasonNum',
                  episodes: [episode.copyWith(seriesId: seriesId)],
                )
              ],
            );
            _seriesList.insert(0, newSeries);
          }
          count++;
          break;

        case MediaType.music:
          final song = SongModel(
            id: 'song_${DateTime.now().millisecondsSinceEpoch}_$count',
            title: _cleanTitle(rawName),
            artist: 'Local Artist',
            album: 'Local Album',
            filePath: path,
            fileSizeBytes: size,
            dateAdded: DateTime.now(),
          );
          await addSong(song);
          count++;
          break;
      }
    }

    if (type == MediaType.series) {
      notifyListeners();
      await _saveToStorage();
    }

    return count;
  }

  String _cleanTitle(String raw) {
    return raw
        .replaceAll('.', ' ')
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .trim();
  }

  Map<String, dynamic> _parseSeriesEpisode(String fileName) {
    final regex = RegExp(r'(.*?)[sS](\d{1,2})[eE](\d{1,2})', caseSensitive: false);
    final match = regex.firstMatch(fileName);
    if (match != null) {
      final name = match.group(1)?.replaceAll('.', ' ').replaceAll('_', ' ').trim();
      final season = int.tryParse(match.group(2) ?? '1') ?? 1;
      final ep = int.tryParse(match.group(3) ?? '1') ?? 1;
      return {
        'seriesTitle': (name != null && name.isNotEmpty) ? name : 'Série Importada',
        'season': season,
        'episode': ep,
      };
    }
    return {
      'seriesTitle': _cleanTitle(fileName),
      'season': 1,
      'episode': 1,
    };
  }

  void loadSampleData() {
    _movies = [
      MovieModel(
        id: 'sample_mov_1',
        title: 'Interestelar dos Sonhos',
        filePath: 'assets/sample/sample_video.mp4',
        duration: const Duration(hours: 2, minutes: 49),
        lastPosition: const Duration(minutes: 42),
        genre: 'Ficção Científica',
        releaseYear: 2024,
        synopsis: 'Uma jornada exploratória fascinante através do cosmos e do tempo.',
        dateAdded: DateTime.now().subtract(const Duration(days: 2)),
        isFavorite: true,
      ),
      MovieModel(
        id: 'sample_mov_2',
        title: 'Cyber City: Aurora 2099',
        filePath: 'assets/sample/sample_video.mp4',
        duration: const Duration(hours: 1, minutes: 54),
        lastPosition: Duration.zero,
        genre: 'Ação / Cyberpunk',
        releaseYear: 2025,
        synopsis: 'Em uma metrópole futurista submersa em neon, um detetive descobre uma IA renegada.',
        dateAdded: DateTime.now().subtract(const Duration(days: 5)),
      ),
      MovieModel(
        id: 'sample_mov_3',
        title: 'O Enigma do Vale Perdido',
        filePath: 'assets/sample/sample_video.mp4',
        duration: const Duration(hours: 2, minutes: 10),
        lastPosition: const Duration(minutes: 90),
        genre: 'Aventura / Mistério',
        releaseYear: 2023,
        synopsis: 'Arqueólogos encontram ruínas misteriosas escondidas nas florestas mais densas do mundo.',
        dateAdded: DateTime.now().subtract(const Duration(days: 10)),
      ),
    ];

    _seriesList = [
      SeriesModel(
        id: 'sample_ser_1',
        title: 'Sombra Digital',
        genre: 'Suspense Tecnológico',
        releaseYear: 2024,
        synopsis: 'Especialistas em segurança cibernética enfrentam conspirações globais no submundo da internet.',
        dateAdded: DateTime.now().subtract(const Duration(days: 4)),
        isFavorite: true,
        seasons: [
          SeasonModel(
            seasonNumber: 1,
            title: 'Temporada 1',
            episodes: [
              EpisodeModel(
                id: 'ser1_s1_e1',
                seriesId: 'sample_ser_1',
                seasonNumber: 1,
                episodeNumber: 1,
                title: 'O Primeiro Byte',
                filePath: 'assets/sample/sample_video.mp4',
                duration: const Duration(minutes: 52),
                lastPosition: const Duration(minutes: 52),
                synopsis: 'Um ataque hacker inédito paralisa o sistema financeiro da capital.',
              ),
              EpisodeModel(
                id: 'ser1_s1_e2',
                seriesId: 'sample_ser_1',
                seasonNumber: 1,
                episodeNumber: 2,
                title: 'Protocolo Fantasma',
                filePath: 'assets/sample/sample_video.mp4',
                duration: const Duration(minutes: 48),
                lastPosition: const Duration(minutes: 18),
                synopsis: 'A equipe descobre rastros digitais que apontam para dentro da própria corporação.',
              ),
              EpisodeModel(
                id: 'ser1_s1_e3',
                seriesId: 'sample_ser_1',
                seasonNumber: 1,
                episodeNumber: 3,
                title: 'Chave Criptográfica',
                filePath: 'assets/sample/sample_video.mp4',
                duration: const Duration(minutes: 50),
                lastPosition: Duration.zero,
                synopsis: 'Uma corrida contra o tempo para decifrar a chave mestre antes do próximo ataque.',
              ),
            ],
          ),
        ],
      ),
      SeriesModel(
        id: 'sample_ser_2',
        title: 'Crônicas do Espaço Profundo',
        genre: 'Ficção Científica',
        releaseYear: 2023,
        synopsis: 'A tripulação da nave Orion viaja para os confins do universo em busca de um novo lar.',
        dateAdded: DateTime.now().subtract(const Duration(days: 8)),
        seasons: [
          SeasonModel(
            seasonNumber: 1,
            title: 'Temporada 1',
            episodes: [
              EpisodeModel(
                id: 'ser2_s1_e1',
                seriesId: 'sample_ser_2',
                seasonNumber: 1,
                episodeNumber: 1,
                title: 'Decolagem Silenciosa',
                filePath: 'assets/sample/sample_video.mp4',
                duration: const Duration(minutes: 60),
                lastPosition: Duration.zero,
                synopsis: 'A despedida da Terra rumo ao desconhecido interestelar.',
              ),
            ],
          ),
        ],
      ),
    ];

    _songs = [
      SongModel(
        id: 'sample_mus_1',
        title: 'Midnight Synthwave Journey',
        artist: 'Neon Horizon',
        album: 'Retrograde Dreams',
        filePath: 'assets/sample/sample_audio.mp3',
        duration: const Duration(minutes: 3, seconds: 45),
        genre: 'Synthwave',
        year: 2024,
        dateAdded: DateTime.now().subtract(const Duration(days: 1)),
        isFavorite: true,
      ),
      SongModel(
        id: 'sample_mus_2',
        title: 'Acoustic Rain & Coffee',
        artist: 'Luna Morales',
        album: 'Quiet Hours',
        filePath: 'assets/sample/sample_audio.mp3',
        duration: const Duration(minutes: 4, seconds: 12),
        genre: 'Lo-Fi / Indie',
        year: 2024,
        dateAdded: DateTime.now().subtract(const Duration(days: 3)),
        isFavorite: true,
      ),
      SongModel(
        id: 'sample_mus_3',
        title: 'Cosmic Beats & Pulses',
        artist: 'Astral Echo',
        album: 'Nebula',
        filePath: 'assets/sample/sample_audio.mp3',
        duration: const Duration(minutes: 5, seconds: 02),
        genre: 'Electronic',
        year: 2023,
        dateAdded: DateTime.now().subtract(const Duration(days: 7)),
      ),
    ];

    notifyListeners();
    _saveToStorage();
  }
}
