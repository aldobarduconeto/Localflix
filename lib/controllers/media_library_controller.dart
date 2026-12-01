import 'dart:collection';
import 'dart:convert';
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

  List<MovieModel> _filteredMovies = [];
  List<SeriesModel> _filteredSeries = [];
  List<SongModel> _filteredSongs = [];
  List<MovieModel> _continueWatchingMovies = [];
  List<MovieModel> _favoriteMovies = [];
  List<SeriesModel> _favoriteSeries = [];
  List<SongModel> _favoriteSongs = [];

  bool _isLoading = true;
  String _searchQuery = '';

  List<MovieModel> get movies => UnmodifiableListView(_movies);
  List<SeriesModel> get seriesList => UnmodifiableListView(_seriesList);
  List<SeriesModel> get series => seriesList;
  List<SongModel> get songs => UnmodifiableListView(_songs);
  List<PlaylistModel> get playlists => UnmodifiableListView(_playlists);
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;

  // Filtered lists (memoized for O(1) instantaneous access)
  List<MovieModel> get filteredMovies => UnmodifiableListView(_filteredMovies);
  List<SeriesModel> get filteredSeries => UnmodifiableListView(_filteredSeries);
  List<SongModel> get filteredSongs => UnmodifiableListView(_filteredSongs);

  // Recents & continue watching
  List<MovieModel> get continueWatchingMovies => UnmodifiableListView(_continueWatchingMovies);
  List<MovieModel> get continueWatching => continueWatchingMovies;

  List<MovieModel> get favoriteMovies => UnmodifiableListView(_favoriteMovies);
  List<SeriesModel> get favoriteSeries => UnmodifiableListView(_favoriteSeries);
  List<SongModel> get favoriteSongs => UnmodifiableListView(_favoriteSongs);

  void _recomputeAll() {
    _continueWatchingMovies = _movies.where((m) => m.progress > 0.02 && !m.isCompleted).toList();
    _favoriteMovies = _movies.where((m) => m.isFavorite).toList();
    _favoriteSeries = _seriesList.where((s) => s.isFavorite).toList();
    _favoriteSongs = _songs.where((s) => s.isFavorite).toList();
    _recomputeFiltered();
  }

  void _recomputeFiltered() {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      _filteredMovies = _movies;
      _filteredSeries = _seriesList;
      _filteredSongs = _songs;
    } else {
      _filteredMovies = _movies
          .where((m) => m.title.toLowerCase().contains(q) || m.genre.toLowerCase().contains(q))
          .toList();
      _filteredSeries = _seriesList
          .where((s) => s.title.toLowerCase().contains(q) || s.genre.toLowerCase().contains(q))
          .toList();
      _filteredSongs = _songs
          .where((s) =>
              s.title.toLowerCase().contains(q) ||
              s.artist.toLowerCase().contains(q) ||
              s.album.toLowerCase().contains(q))
          .toList();
    }
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      
      var removedTmdbMetadata = false;
      var removedEmbeddedMedia = false;
      final moviesJson = prefs.getString(_keyMovies);
      if (moviesJson != null) {
        final List<dynamic> list = jsonDecode(moviesJson);
        _movies = list.map((e) {
          final json = Map<String, dynamic>.from(e as Map<String, dynamic>);
          final poster = json['thumbnailPath'] as String? ?? '';
          if (poster.contains('image.tmdb.org')) {
            json['thumbnailPath'] = null;
            json['genre'] = 'Geral';
            json['releaseYear'] = 0;
            json['synopsis'] = '';
            removedTmdbMetadata = true;
          }
          return MovieModel.fromJson(json);
        }).toList();
      }

      final seriesJson = prefs.getString(_keySeries);
      if (seriesJson != null) {
        final List<dynamic> list = jsonDecode(seriesJson);
        _seriesList = list.map((e) {
          final json = Map<String, dynamic>.from(e as Map<String, dynamic>);
          final poster = json['posterPath'] as String? ?? '';
          if (poster.contains('image.tmdb.org')) {
            json['posterPath'] = null;
            json['genre'] = 'Geral';
            json['releaseYear'] = 0;
            json['synopsis'] = '';
            removedTmdbMetadata = true;
          }
          final seasons = json['seasons'] as List<dynamic>? ?? const [];
          json['seasons'] = seasons.map((seasonValue) {
            final season = Map<String, dynamic>.from(seasonValue as Map<String, dynamic>);
            final episodes = season['episodes'] as List<dynamic>? ?? const [];
            season['episodes'] = episodes.map((episodeValue) {
              final episode = Map<String, dynamic>.from(episodeValue as Map<String, dynamic>);
              final thumbnail = episode['thumbnailPath'] as String? ?? '';
              if (thumbnail.contains('image.tmdb.org')) {
                episode['thumbnailPath'] = null;
                episode['synopsis'] = '';
                removedTmdbMetadata = true;
              }
              return episode;
            }).toList();
            return season;
          }).toList();
          return SeriesModel.fromJson(json);
        }).toList();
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

      bool isEmbeddedSample(String path) => path.replaceAll('\\', '/').startsWith('assets/sample/');
      final movieCount = _movies.length;
      _movies = _movies.where((movie) => !isEmbeddedSample(movie.filePath)).toList();
      removedEmbeddedMedia = removedEmbeddedMedia || _movies.length != movieCount;

      final songCount = _songs.length;
      _songs = _songs.where((song) => !isEmbeddedSample(song.filePath)).toList();
      removedEmbeddedMedia = removedEmbeddedMedia || _songs.length != songCount;

      final retainedSeries = <SeriesModel>[];
      for (final series in _seriesList) {
        final containsEmbeddedEpisodes = series.allEpisodes.any((episode) => isEmbeddedSample(episode.filePath));
        if (!containsEmbeddedEpisodes) {
          retainedSeries.add(series);
          continue;
        }
        removedEmbeddedMedia = true;
        final seasons = series.seasons.map((season) {
          return SeasonModel(
            seasonNumber: season.seasonNumber,
            title: season.title,
            episodes: season.episodes.where((episode) => !isEmbeddedSample(episode.filePath)).toList(),
          );
        }).where((season) => season.episodes.isNotEmpty).toList();
        if (seasons.isNotEmpty) {
          retainedSeries.add(series.copyWith(seasons: seasons));
        }
      }
      _seriesList = retainedSeries;

      if (removedTmdbMetadata || removedEmbeddedMedia) {
        await _saveToStorage();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar MediaLibraryController: $e');
    } finally {
      _recomputeAll();
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _recomputeFiltered();
    notifyListeners();
  }

  Future<void> _saveToStorage() async {
    _recomputeAll();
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
      withData: kIsWeb,
    );

    if (result == null || result.files.isEmpty) {
      return 0;
    }

    int count = 0;
    for (final file in result.files) {
      String? path;
      if (kIsWeb) {
        final bytes = file.bytes;
        if (bytes == null) continue;
        path = Uri.dataFromBytes(
          bytes,
          mimeType: _mimeTypeForFile(file.name, type),
        ).toString();
      } else {
        path = file.path;
      }
      if (path == null) continue;

      final fileName = kIsWeb ? file.name : p.basename(path);
      final rawName = p.basenameWithoutExtension(fileName);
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
            synopsis: 'Arquivo de vídeo local importado: $fileName',
          );
          _movies.insert(0, movie);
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
            synopsis: 'Arquivo local: $fileName',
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
          _songs.insert(0, song);
          count++;
          break;
      }
    }

    notifyListeners();
    await _saveToStorage();

    return count;
  }

  String _mimeTypeForFile(String fileName, MediaType type) {
    final ext = p.extension(fileName).toLowerCase().replaceFirst('.', '');
    switch (ext) {
      case 'mp4':
      case 'm4v':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'mov':
        return 'video/quicktime';
      case 'mkv':
        return 'video/x-matroska';
      case 'avi':
        return 'video/x-msvideo';
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'aac':
        return 'audio/aac';
      case 'flac':
        return 'audio/flac';
      case 'm4a':
        return 'audio/mp4';
      case 'ogg':
        return 'audio/ogg';
      default:
        return type == MediaType.music ? 'audio/mpeg' : 'video/mp4';
    }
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

}
