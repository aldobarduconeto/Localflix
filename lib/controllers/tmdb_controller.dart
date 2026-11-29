import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/tmdb_media_model.dart';
import 'free_streaming_controller.dart';
import 'media_library_controller.dart';

class TmdbController extends ChangeNotifier {
  static const String _defaultApiKey = '84143010490b0704b19ae97eed4f297a';
  static const String _prefApiKey = 'tmdb_api_key';
  static const String _prefAutoFetch = 'tmdb_auto_fetch';
  static const String _prefImageQuality = 'tmdb_image_quality';

  String _apiKey = _defaultApiKey;
  bool _isAutoFetchEnabled = true;
  String _imageQuality = 'w500';
  bool _isLoading = false;
  double _batchProgress = 0.0;
  String _batchStatus = '';

  String get apiKey => _apiKey;
  bool get isAutoFetchEnabled => _isAutoFetchEnabled;
  String get imageQuality => _imageQuality;
  bool get isLoading => _isLoading;
  double get batchProgress => _batchProgress;
  String get batchStatus => _batchStatus;
  bool get isCustomKeyConfigured => _apiKey.isNotEmpty && _apiKey != _defaultApiKey;

  // Dicionário offline pré-carregado com pôsteres oficiais do TMDB para garantir funcionamento
  // perfeito mesmo sem conexão externa no sandbox ou quando a chave atingir limite de cota.
  static final Map<String, TmdbMediaModel> _offlineTmdbCache = {
    'interestelar': const TmdbMediaModel(
      id: 157336,
      title: 'Interestelar',
      posterPath: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/xJHokMbljvjADYdit5fK5VQsXEG.jpg',
      overview: 'As reservas naturais da Terra estão chegando ao fim e um grupo de astronautas recebe a missão de verificar possíveis planetas para receberem a população mundial.',
      releaseDate: '2014-11-05',
      voteAverage: 8.6,
    ),
    'interstellar': const TmdbMediaModel(
      id: 157336,
      title: 'Interestelar',
      posterPath: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/xJHokMbljvjADYdit5fK5VQsXEG.jpg',
      overview: 'As reservas naturais da Terra estão chegando ao fim.',
      releaseDate: '2014-11-05',
      voteAverage: 8.6,
    ),
    'o poderoso chefão': const TmdbMediaModel(
      id: 238,
      title: 'O Poderoso Chefão',
      posterPath: 'https://image.tmdb.org/t/p/w500/oJagOzBu9Rdd9FuSuBHioajQvrk.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tmU7GeKVybMWF92G7ba0On7thDr.jpg',
      overview: 'Uma família mafiosa luta para estabelecer sua supremacia nos Estados Unidos depois da Segunda Guerra Mundial.',
      releaseDate: '1972-03-14',
      voteAverage: 8.7,
    ),
    'matrix': const TmdbMediaModel(
      id: 603,
      title: 'Matrix',
      posterPath: 'https://image.tmdb.org/t/p/w500/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/l4QHerTSbMI7qgRAC4279aDknBj.jpg',
      overview: 'Um jovem programador é atormentado por estranhos pesadelos nos quais sempre está conectado por cabos a um imenso sistema de computadores do futuro.',
      releaseDate: '1999-03-30',
      voteAverage: 8.2,
    ),
    'a origem': const TmdbMediaModel(
      id: 27205,
      title: 'A Origem',
      posterPath: 'https://image.tmdb.org/t/p/w500/9gk7adHYeDvHkCSEqAvQNLV5Uge.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/s3TBrRGB1iav7gFOCNx3H31MoES.jpg',
      overview: 'Dom Cobb é um ladrão com a rara habilidade de roubar segredos do inconsciente, no momento em que a mente está mais vulnerável.',
      releaseDate: '2010-07-15',
      voteAverage: 8.4,
    ),
    'stranger things': const TmdbMediaModel(
      id: 66732,
      title: 'Stranger Things',
      posterPath: 'https://image.tmdb.org/t/p/w500/49WJfeN0moxb9IPfGn8AIqMGskD.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/56v2KjBlU4XaOv9rVYEQypROD7P.jpg',
      overview: 'Quando um garoto desaparece, a cidade toda se mobiliza para encontrá-lo. Conforme as buscas avançam, um mistério sobre experimentos secretos é revelado.',
      releaseDate: '2016-07-15',
      voteAverage: 8.6,
    ),
    'breaking bad': const TmdbMediaModel(
      id: 1396,
      title: 'Breaking Bad: A Química do Mal',
      posterPath: 'https://image.tmdb.org/t/p/w500/ztkUQFLlC19CCMYHW9o1zWhJRNq.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg',
      overview: 'Um professor do ensino médio com câncer terminal se junta a um ex-aluno para fabricar metanfetamina de alta pureza.',
      releaseDate: '2008-01-20',
      voteAverage: 8.9,
    ),
    'the last of us': const TmdbMediaModel(
      id: 100088,
      title: 'The Last of Us',
      posterPath: 'https://image.tmdb.org/t/p/w500/uKvVjHNqB5VmOrdxqAt2V7JMrRI.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/uDgy6hyPd82kOHh6I95FLtLnj6p.jpg',
      overview: 'Vinte anos após uma infecção de fungos dizimar a humanidade, Joel é contratado para contrabandear Ellie para fora de uma zona de quarentena.',
      releaseDate: '2023-01-15',
      voteAverage: 8.7,
    ),
  };

  TmdbController() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apiKey = prefs.getString(_prefApiKey) ?? _defaultApiKey;
      _isAutoFetchEnabled = prefs.getBool(_prefAutoFetch) ?? true;
      _imageQuality = prefs.getString(_prefImageQuality) ?? 'w500';
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setApiKey(String newKey) async {
    _apiKey = newKey.trim().isEmpty ? _defaultApiKey : newKey.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefApiKey, _apiKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setAutoFetch(bool enabled) async {
    _isAutoFetchEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefAutoFetch, enabled);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setImageQuality(String quality) async {
    _imageQuality = quality;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefImageQuality, quality);
    } catch (_) {}
    notifyListeners();
  }

  /// Limpa nomes de arquivos e títulos brutos de tags como '1080p', 'BluRay', 'x264', '.mp4'
  String cleanMediaTitle(String rawTitle) {
    String clean = rawTitle;

    // Remove extensão
    clean = clean.replaceAll(RegExp(r'\.(mp4|mkv|avi|mov|wmv|flv|webm)$', caseSensitive: false), '');

    // Remove tags compostas que contêm hífens/pontos antes de substituir separadores
    final compositeNoise = RegExp(
      r'\b(web[\s\.\-_]*dl|web[\s\.\-_]*rip|pt[\s\.\-_]*br|dvd[\s\.\-_]*rip|bd[\s\.\-_]*rip)\b',
      caseSensitive: false,
    );
    clean = clean.replaceAll(compositeNoise, ' ');

    // Substitui separadores comuns por espaço
    clean = clean.replaceAll(RegExp(r'[\._\-]'), ' ');

    // Remove tags de resolução e codecs individuais
    final noiseRegex = RegExp(
      r'\b(1080p|720p|480p|2160p|4k|bluray|bdrip|webdl|webrip|h264|x264|hevc|x265|aac|dvdrip|yify|rarbg|dual|dublado|legendado|multi)\b',
      caseSensitive: false,
    );
    clean = clean.replaceAll(noiseRegex, ' ');

    // Remove padrão de temporada e episódio (ex: S01E02)
    clean = clean.replaceAll(RegExp(r'\bS\d+E\d+\b', caseSensitive: false), ' ');
    clean = clean.replaceAll(RegExp(r'\bTemporada \d+\b', caseSensitive: false), ' ');

    // Remove múltiplos espaços
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();

    return clean.isEmpty ? rawTitle : clean;
  }

  /// Busca metadados e pôster de filme no TMDB
  Future<TmdbMediaModel?> searchMovie(String title) async {
    final clean = cleanMediaTitle(title);
    final keyLower = clean.toLowerCase();

    // 1. Tenta cache offline imediato
    if (_offlineTmdbCache.containsKey(keyLower)) {
      return _offlineTmdbCache[keyLower];
    }

    for (final entry in _offlineTmdbCache.entries) {
      if (keyLower.contains(entry.key) || entry.key.contains(keyLower)) {
        return entry.value;
      }
    }

    // 2. Consulta API online do TMDB
    try {
      final url = Uri.parse(
        'https://api.themoviedb.org/3/search/movie?api_key=$_apiKey&query=${Uri.encodeComponent(clean)}&language=pt-BR&page=1',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>?;
        if (results != null && results.isNotEmpty) {
          final model = TmdbMediaModel.fromJson(results[0] as Map<String, dynamic>);
          _offlineTmdbCache[keyLower] = model;
          return model;
        }
      }
    } catch (_) {}

    return null;
  }

  /// Busca metadados e pôster de série no TMDB
  Future<TmdbMediaModel?> searchSeries(String title) async {
    final clean = cleanMediaTitle(title);
    final keyLower = clean.toLowerCase();

    if (_offlineTmdbCache.containsKey(keyLower)) {
      return _offlineTmdbCache[keyLower];
    }

    for (final entry in _offlineTmdbCache.entries) {
      if (keyLower.contains(entry.key) || entry.key.contains(keyLower)) {
        return entry.value;
      }
    }

    try {
      final url = Uri.parse(
        'https://api.themoviedb.org/3/search/tv?api_key=$_apiKey&query=${Uri.encodeComponent(clean)}&language=pt-BR&page=1',
      );
      final response = await http.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final results = data['results'] as List<dynamic>?;
        if (results != null && results.isNotEmpty) {
          final model = TmdbMediaModel.fromJson(results[0] as Map<String, dynamic>);
          _offlineTmdbCache[keyLower] = model;
          return model;
        }
      }
    } catch (_) {}

    return null;
  }

  /// Enriquecimento em lote de todo o catálogo local e streaming
  Future<void> syncAllMedia(
    MediaLibraryController library,
    FreeStreamingController streaming,
  ) async {
    _isLoading = true;
    _batchProgress = 0.0;
    _batchStatus = 'Iniciando busca de capas no TMDB...';
    notifyListeners();

    try {
      final total = library.movies.length + library.series.length + streaming.catalog.length;
      if (total == 0) {
        _batchStatus = 'Nenhuma mídia encontrada para atualizar.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      int current = 0;

      // 1. Filmes Locais
      for (final movie in library.movies) {
        current++;
        _batchProgress = current / total;
        _batchStatus = 'Buscando capa TMDB para: ${movie.title}...';
        notifyListeners();

        final tmdb = await searchMovie(movie.title);
        if (tmdb != null && tmdb.getPosterUrl(size: _imageQuality) != null) {
          final updated = movie.copyWith(
            thumbnailPath: tmdb.getPosterUrl(size: _imageQuality),
            synopsis: tmdb.overview.isNotEmpty ? tmdb.overview : movie.synopsis,
            releaseYear: tmdb.releaseYear,
          );
          await library.updateMovie(updated);
        }
        await Future.delayed(const Duration(milliseconds: 150));
      }

      // 2. Séries Locais
      for (final series in library.series) {
        current++;
        _batchProgress = current / total;
        _batchStatus = 'Buscando capa TMDB para série: ${series.title}...';
        notifyListeners();

        final tmdb = await searchSeries(series.title);
        if (tmdb != null && tmdb.getPosterUrl(size: _imageQuality) != null) {
          final updated = series.copyWith(
            posterPath: tmdb.getPosterUrl(size: _imageQuality),
            synopsis: tmdb.overview.isNotEmpty ? tmdb.overview : series.synopsis,
            releaseYear: tmdb.releaseYear,
          );
          await library.updateSeries(updated);
        }
        await Future.delayed(const Duration(milliseconds: 150));
      }

      // 3. Catálogo de Streaming Sob Demanda
      for (final item in streaming.catalog) {
        current++;
        _batchProgress = current / total;
        _batchStatus = 'Buscando capa TMDB para: ${item.title}...';
        notifyListeners();

        final tmdb = item.isSeries ? await searchSeries(item.title) : await searchMovie(item.title);
        if (tmdb != null && tmdb.getPosterUrl(size: _imageQuality) != null) {
          final updated = item.copyWith(
            posterUrl: tmdb.getPosterUrl(size: _imageQuality),
            synopsis: tmdb.overview.isNotEmpty ? tmdb.overview : item.synopsis,
            releaseYear: tmdb.releaseYear,
          );
          streaming.updateItem(updated);
        }
        await Future.delayed(const Duration(milliseconds: 150));
      }

      _batchProgress = 1.0;
      _batchStatus = 'Sincronização concluída! Capas do TMDB aplicadas.';
    } catch (e) {
      _batchStatus = 'Erro durante a sincronização: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
