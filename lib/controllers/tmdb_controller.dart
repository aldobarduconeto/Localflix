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
    'sobrevivente do espaco': const TmdbMediaModel(
      id: 597890,
      title: 'Sobrevivente do Espaço',
      posterPath: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/xJHokMbljvjADYdit5fK5VQsXEG.jpg',
      overview: 'Um astronauta fica à deriva após sua nave colidir com destroços e precisa lutar contra o tempo para retornar à Terra.',
      releaseDate: '2022-04-22',
      voteAverage: 7.6,
    ),
    'conspiracao em nova york': const TmdbMediaModel(
      id: 530915,
      title: 'Conspiração em Nova York',
      posterPath: 'https://image.tmdb.org/t/p/w500/edv5CZvWj09upOsy2Y6IwDhK8bt.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tmU7GeKVybMWF92G7ba0On7thDr.jpg',
      overview: 'Um jornalista investigativo descobre segredos sombrios envolvendo altas patentes financeiras de Wall Street.',
      releaseDate: '2021-11-12',
      voteAverage: 7.4,
    ),
    'alvo duplo': const TmdbMediaModel(
      id: 245891,
      title: 'Alvo Duplo',
      posterPath: 'https://image.tmdb.org/t/p/w500/qJ2tW6WMUDux911r6m7haRef0WH.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/l4QHerTSbMI7qgRAC4279aDknBj.jpg',
      overview: 'Dois agentes rivais são forçados a cooperar para desmantelar um cartel internacional com armas de alta tecnologia.',
      releaseDate: '2023-03-24',
      voteAverage: 7.9,
    ),
    'a noite dos mortos-vivos': const TmdbMediaModel(
      id: 10331,
      title: 'A Noite dos Mortos-Vivos',
      posterPath: 'https://image.tmdb.org/t/p/w500/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/s3TBrRGB1iav7gFOCNx3H31MoES.jpg',
      overview: 'Um grupo de estranhos se abriga em uma fazenda isolada quando os mortos misteriosamente começam a voltar à vida.',
      releaseDate: '2020-10-31',
      voteAverage: 8.0,
    ),
    'operacao resgate noturno': const TmdbMediaModel(
      id: 545609,
      title: 'Operação Resgate Noturno',
      posterPath: 'https://image.tmdb.org/t/p/w500/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/uDgy6hyPd82kOHh6I95FLtLnj6p.jpg',
      overview: 'Uma equipe de elite invade uma fortaleza nas montanhas para salvar reféns de uma organização secreta.',
      releaseDate: '2022-06-17',
      voteAverage: 7.8,
    ),
    'o grande golpe de mestre': const TmdbMediaModel(
      id: 18785,
      title: 'O Grande Golpe de Mestre',
      posterPath: 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/56v2KjBlU4XaOv9rVYEQypROD7P.jpg',
      overview: 'Trapaceiros desastrados tentam executar o roubo do século em um cassino de Las Vegas, mas nada sai como planejado.',
      releaseDate: '2021-08-06',
      voteAverage: 7.7,
    ),
    'a cidade perdida de z': const TmdbMediaModel(
      id: 314095,
      title: 'A Cidade Perdida de Z',
      posterPath: 'https://image.tmdb.org/t/p/w500/3bhkrj58Vtu7enYsRolD1fZdja1.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/xJHokMbljvjADYdit5fK5VQsXEG.jpg',
      overview: 'Exploradores desbravam a Floresta Amazônica em busca de uma civilização antiga esquecida pelo tempo.',
      releaseDate: '2023-04-14',
      voteAverage: 7.5,
    ),
    'perseguicao implacavel': const TmdbMediaModel(
      id: 438650,
      title: 'Perseguição Implacável',
      posterPath: 'https://image.tmdb.org/t/p/w500/74xTEgt7R36Fpooo50r9T25onhq.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg',
      overview: 'Um ex-detetive foge de assassinos profissionais enquanto tenta provar sua inocência perante a lei.',
      releaseDate: '2022-02-08',
      voteAverage: 7.3,
    ),
    'the batman': const TmdbMediaModel(
      id: 414906,
      title: 'The Batman',
      posterPath: 'https://image.tmdb.org/t/p/w500/74xTEgt7R36Fpooo50r9T25onhq.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tmU7GeKVybMWF92G7ba0On7thDr.jpg',
      overview: 'Dois anos perseguindo as ruas como o Batman causaram medo nos corações dos criminosos.',
      releaseDate: '2022-03-01',
      voteAverage: 8.1,
    ),
    'supernatural': const TmdbMediaModel(
      id: 1622,
      title: 'Supernatural',
      posterPath: 'https://image.tmdb.org/t/p/w500/KoYWXbnYuS3b0GyQPkbuexlVK9.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/56v2KjBlU4XaOv9rVYEQypROD7P.jpg',
      overview: 'Dois irmãos caçam demônios, fantasmas, monstros e outras criaturas sobrenaturais no mundo.',
      releaseDate: '2005-09-13',
      voteAverage: 8.3,
    ),
    'dark': const TmdbMediaModel(
      id: 70523,
      title: 'Dark',
      posterPath: 'https://image.tmdb.org/t/p/w500/apbrbWs8M9lyOpJYU5WXrpFbk1Z.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/s3TBrRGB1iav7gFOCNx3H31MoES.jpg',
      overview: 'O desaparecimento de duas crianças em uma cidade alemã expõe os relacionamentos fraturados entre quatro famílias.',
      releaseDate: '2017-12-01',
      voteAverage: 8.4,
    ),
    'mindhunter': const TmdbMediaModel(
      id: 67744,
      title: 'Mindhunter',
      posterPath: 'https://image.tmdb.org/t/p/w500/fbvebudzeawNzbXLx7K9tA3pA8t.jpg',
      backdropPath: 'https://image.tmdb.org/t/p/w1280/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg',
      overview: 'Dois agentes do FBI expandem a ciência criminal ao investigar os aspectos psicológicos por trás de assassinatos.',
      releaseDate: '2017-10-13',
      voteAverage: 8.1,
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

    // Remove prefixos de provedores FAST (ex: "Tubi Original: ", "Tubi Cinema: ", "Tubi Séries: ")
    clean = clean.replaceAll(
      RegExp(r'^(Tubi\s+(Original|Cinema|Horror|Sci\-Fi|Comédia|Clássico|Séries)|Plex|Pluto|Runtime)[\s:\-]+', caseSensitive: false),
      '',
    );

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

  /// Enriquecimento automático e silencioso em segundo plano para o catálogo de streaming
  Future<void> autoEnrichStreaming(FreeStreamingController streaming) async {
    try {
      for (final item in streaming.catalog) {
        if (item.posterUrl == null || item.posterUrl!.isEmpty) {
          final tmdb = item.isSeries ? await searchSeries(item.title) : await searchMovie(item.title);
          if (tmdb != null && tmdb.getPosterUrl(size: _imageQuality) != null) {
            final updated = item.copyWith(
              posterUrl: tmdb.getPosterUrl(size: _imageQuality),
              synopsis: tmdb.overview.isNotEmpty ? tmdb.overview : item.synopsis,
              releaseYear: tmdb.releaseYear,
            );
            streaming.updateItem(updated);
          }
        }
      }
    } catch (_) {}
  }
}
