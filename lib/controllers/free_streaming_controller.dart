import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/free_streaming_model.dart';
import '../models/live_channel_model.dart';
import '../services/pluto_website_launcher.dart';
import '../services/stream_catalog_http_client.dart';

class FreeStreamingController extends ChangeNotifier {
  static const String _keyFavorites = 'localflix_streaming_favorites';
  static const String _keyCatalogCache =
      'localflix_cached_streaming_catalog_v7';
  static const String _keyCatalogUpdatedAt =
      'localflix_streaming_catalog_updated_at';

  List<FreeStreamingModel> _catalog = [];
  List<FreeStreamingModel> _filteredCatalog = [];
  List<String> _genres = ['Todos'];
  List<FreeStreamingModel> _featuredItems = [];
  List<FreeStreamingModel> _freeMovies = [];
  List<FreeStreamingModel> _freeSeries = [];
  List<FreeStreamingModel> _favoriteItems = [];

  bool _isLoading = false;
  bool _isRefreshing = false;
  String _searchQuery = '';
  StreamingType? _selectedType;
  StreamProvider? _selectedProvider;
  String _selectedGenre = 'Todos';
  List<String> _favoriteIds = [];
  DateTime? _lastRefreshTime;

  List<FreeStreamingModel> get catalog => UnmodifiableListView(_catalog);
  List<FreeStreamingModel> get filteredCatalog =>
      UnmodifiableListView(_filteredCatalog);
  List<String> get genres => UnmodifiableListView(_genres);
  List<FreeStreamingModel> get featuredItems =>
      UnmodifiableListView(_featuredItems);
  List<FreeStreamingModel> get freeMovies => UnmodifiableListView(_freeMovies);
  List<FreeStreamingModel> get freeSeries => UnmodifiableListView(_freeSeries);
  List<FreeStreamingModel> get favoriteItems =>
      UnmodifiableListView(_favoriteItems);

  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String get searchQuery => _searchQuery;
  StreamingType? get selectedType => _selectedType;
  StreamProvider? get selectedProvider => _selectedProvider;
  String get selectedGenre => _selectedGenre;
  DateTime? get lastRefreshTime => _lastRefreshTime;

  bool _isOnDemandItem(FreeStreamingModel item) =>
      item.id.startsWith('pluto_vod_') && !item.streamUrl.contains('/channel/');

  void _recomputeAll() {
    _featuredItems = _catalog.take(8).toList();
    _freeMovies = _catalog.where((i) => i.type == StreamingType.movie).toList();
    _freeSeries =
        _catalog.where((i) => i.type == StreamingType.series).toList();
    _favoriteItems = _catalog.where((i) => i.isFavorite).toList();

    final genreSet = <String>{
      'Todos',
      'Cinema',
      'Séries',
      'Ação',
      'Aventura',
      'Comédia',
      'Drama',
      'Ficção Científica',
      'Suspense',
      'Terror',
      'Animação',
      'Documentários',
      'Clássico',
      'Família',
      'Infantil',
      'Música',
      'Entretenimento',
    };
    for (final item in _catalog) {
      final formatted = formatGenre(item.genre);
      if (formatted.isNotEmpty &&
          !formatted.contains(':') &&
          formatted.length < 24) {
        genreSet.add(formatted);
      }
    }
    _genres = genreSet.toList();
    _recomputeFiltered();
  }

  static String formatGenre(String raw) {
    var g = raw.trim();
    if (g.isEmpty) return 'Geral';
    if (g.contains(':')) {
      final parts =
          g.split(':').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
      if (parts.length > 1) {
        final last = parts.last;
        if (last.toLowerCase() != 'movies' && last.toLowerCase() != 'general') {
          g = last;
        } else {
          g = parts.first;
        }
      }
    }
    if (g.contains('FamilyMovies')) g = 'Família';
    if (g.contains('General Movies')) g = 'Cinema';

    final lower = g.toLowerCase();
    if (lower == 'movies' || lower == 'cinema' || lower == 'filmes')
      return 'Cinema';
    if (lower == 'series' || lower == 'séries') return 'Séries';
    if (lower == 'animation' || lower == 'animação' || lower == 'anime')
      return 'Animação';
    if (lower == 'action' || lower == 'ação') return 'Ação';
    if (lower == 'adventure' || lower == 'aventura') return 'Aventura';
    if (lower == 'comedy' || lower == 'comédia') return 'Comédia';
    if (lower == 'drama') return 'Drama';
    if (lower == 'horror' || lower == 'terror') return 'Terror';
    if (lower == 'thriller' || lower == 'suspense') return 'Suspense';
    if (lower == 'sci-fi' ||
        lower == 'science fiction' ||
        lower == 'ficção científica') return 'Ficção Científica';
    if (lower == 'documentary' ||
        lower == 'documentários' ||
        lower == 'documentario') return 'Documentários';
    if (lower == 'classic' || lower == 'clássico' || lower == 'classicos')
      return 'Clássico';
    if (lower == 'kids' || lower == 'infantil' || lower == 'children')
      return 'Infantil';
    if (lower == 'family' || lower == 'família') return 'Família';
    if (lower == 'music' || lower == 'música') return 'Música';
    if (lower == 'religious' || lower == 'religioso' || lower == 'religião')
      return 'Religioso';
    if (lower == 'entertainment' || lower == 'entretenimento')
      return 'Entretenimento';
    if (lower == 'news' || lower == 'notícias') return 'Notícias';
    if (lower == 'sports' || lower == 'esportes') return 'Esportes';
    if (lower == 'culture' || lower == 'cultura') return 'Cultura';

    return g.length > 1
        ? '${g[0].toUpperCase()}${g.substring(1)}'
        : g.toUpperCase();
  }

  void _recomputeFiltered() {
    final q = _searchQuery.trim().toLowerCase();
    _filteredCatalog = _catalog.where((item) {
      if (_selectedType != null && item.type != _selectedType) {
        return false;
      }
      if (_selectedProvider != null && item.provider != _selectedProvider) {
        return false;
      }
      if (_selectedGenre != 'Todos') {
        final itemFmt = formatGenre(item.genre).toLowerCase();
        final selLower = _selectedGenre.toLowerCase();
        if (itemFmt != selLower &&
            !item.genre.toLowerCase().contains(selLower)) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchGenre = item.genre.toLowerCase().contains(q);
        final matchSynopsis = item.synopsis.toLowerCase().contains(q);
        final matchProvider =
            item.provider.displayName.toLowerCase().contains(q);
        if (!matchTitle && !matchGenre && !matchSynopsis && !matchProvider) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _favoriteIds = prefs.getStringList(_keyFavorites) ?? [];
      final updatedAt = prefs.getInt(_keyCatalogUpdatedAt);
      if (updatedAt != null) {
        _lastRefreshTime = DateTime.fromMillisecondsSinceEpoch(updatedAt);
      }
      // 1. Carrega do cache local para resposta imediata
      final cachedJson = prefs.getString(_keyCatalogCache);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(cachedJson);
          var cacheNeedsRewrite = false;
          final loaded = decoded
              .map((item) => FreeStreamingModel.fromJson(item as Map<String, dynamic>))
              .where(_isOnDemandItem)
              .map((item) {
                final playbackTarget = item.copyWith(
                  streamUrl: PlutoWebsiteLauncher.vodUrl(
                    item.id.substring('pluto_vod_'.length),
                    isSeries: item.isSeries,
                  ),
                  isFavorite: _favoriteIds.contains(item.id),
                );
                cacheNeedsRewrite = cacheNeedsRewrite ||
                    playbackTarget.streamUrl != item.streamUrl;
                return playbackTarget;
              })
              .toList();

          _catalog = loaded;
          if (loaded.length != decoded.length || cacheNeedsRewrite) {
            await prefs.setString(
              _keyCatalogCache,
              jsonEncode(loaded.map((item) => item.toJson()).toList()),
            );
          }
        } catch (_) {
          _loadStreamingCatalog();
        }
      } else {
        _loadStreamingCatalog();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar streaming gratuito: $e');
      _loadStreamingCatalog();
    } finally {
      _recomputeAll();
      _isLoading = false;
      notifyListeners();
    }

  }
  /// Recarrega os metadados do catálogo público Pluto; reprodução segue no site.
  Future<void> fetchCatalogFromWeb({bool forceRefresh = false}) async {
    if (_isRefreshing) return;
    if (!forceRefresh &&
        _lastRefreshTime != null &&
        DateTime.now().difference(_lastRefreshTime!) <
            const Duration(minutes: 15)) {
      return;
    }
    _isRefreshing = true;
    notifyListeners();
    try {
      final client = http.Client();
      try {
        final fetched = await _extractPlutoTvVod(client);
        final seenIds = <String>{};
        final updated = fetched
            .where(_isOnDemandItem)
            .where((item) => seenIds.add(item.id))
            .map((item) => item.copyWith(
                  isFavorite: _favoriteIds.contains(item.id),
                ))
            .toList();
        if (updated.isEmpty) return;

        _catalog = updated;
        _recomputeAll();
        _lastRefreshTime = DateTime.now();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          _keyCatalogCache,
          jsonEncode(_catalog.map((item) => item.toJson()).toList()),
        );
        await prefs.setInt(
          _keyCatalogUpdatedAt,
          _lastRefreshTime!.millisecondsSinceEpoch,
        );
      } finally {
        client.close();
      }
    } catch (error) {
      debugPrint('Erro ao carregar catálogo Pluto TV: $error');
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<List<FreeStreamingModel>> _extractPlutoTvVod(
    http.Client client,
  ) async {
    final firstPage = await _fetchPlutoVodPage(client, 1);
    if (firstPage == null) return const [];
    final pages = <Map<String, dynamic>>[firstPage];
    final totalPages = (firstPage['totalPages'] as num?)?.toInt() ?? 1;

    var nextPage = 2;
    while (nextPage <= totalPages) {
      final pageNumbers = <int>[];
      for (var count = 0; count < 4 && nextPage <= totalPages; count++) {
        pageNumbers.add(nextPage++);
      }
      final batch = await Future.wait(
        pageNumbers.map((page) => _fetchPlutoVodPage(client, page)),
      );
      pages.addAll(batch.whereType<Map<String, dynamic>>());
    }

    final items = <FreeStreamingModel>[];
    final seenIds = <String>{};
    for (final page in pages) {
      for (final category in (page['categories'] as List? ?? const [])) {
        if (category is! Map) continue;
        final categoryName = category['name']?.toString() ?? 'Cinema';
        for (final entry in (category['items'] as List? ?? const [])) {
          if (entry is! Map) continue;
          final id = entry['_id']?.toString() ?? '';
          final title = entry['name']?.toString() ?? '';
          if (id.isEmpty || title.isEmpty || !seenIds.add(id)) continue;

          final isSeries = entry['type']?.toString().toLowerCase() == 'series';
          final covers = entry['covers'];
          final poster = covers is List && covers.isNotEmpty && covers.first is Map
              ? (covers.first as Map)['url']?.toString()
              : (entry['featuredImage'] is Map
                  ? entry['featuredImage']['path']?.toString()
                  : null);
          items.add(FreeStreamingModel(
            id: 'pluto_vod_$id',
            title: title,
            type: isSeries ? StreamingType.series : StreamingType.movie,
            provider: StreamProvider.plutoTv,
            streamUrl: PlutoWebsiteLauncher.vodUrl(id, isSeries: isSeries),
            posterUrl: poster,
            genre: entry['genre']?.toString() ?? categoryName,
            releaseYear: (entry['year'] as num?)?.toInt() ??
                (entry['releaseYear'] as num?)?.toInt() ?? 0,
            duration: Duration(
              milliseconds: (entry['duration'] as num?)?.toInt() ?? 0,
            ),
            synopsis: entry['description']?.toString() ??
                entry['summary']?.toString() ?? '',
          ));
        }
      }
    }
    return items;
  }

  Future<Map<String, dynamic>?> _fetchPlutoVodPage(
    http.Client client,
    int page,
  ) async {
    try {
      final response = await StreamCatalogHttpClient.get(
        client,
        Uri.parse(
          'https://api.pluto.tv/v3/vod/categories'
          '?includeItems=true&deviceType=web&page=$page',
        ),
        accept: 'application/json',
      );
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (error) {
      debugPrint('Falha ao consultar catálogo Pluto, página $page: $error');
      return null;
    }
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _recomputeFiltered();
    notifyListeners();
  }

  void setSelectedType(StreamingType? type) {
    if (_selectedType == type) return;
    _selectedType = type;
    _recomputeFiltered();
    notifyListeners();
  }

  void setSelectedProvider(StreamProvider? provider) {
    if (_selectedProvider == provider) return;
    _selectedProvider = provider;
    _recomputeFiltered();
    notifyListeners();
  }

  void setSelectedGenre(String genre) {
    if (_selectedGenre == genre) return;
    _selectedGenre = genre;
    _recomputeFiltered();
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final idx = _catalog.indexWhere((item) => item.id == id);
    if (idx != -1) {
      final current = _catalog[idx];
      final newFav = !current.isFavorite;
      _catalog[idx] = current.copyWith(isFavorite: newFav);

      if (newFav) {
        if (!_favoriteIds.contains(id)) _favoriteIds.add(id);
      } else {
        _favoriteIds.remove(id);
      }

      _recomputeAll();
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_keyFavorites, _favoriteIds);
      } catch (_) {}
    }
  }

  /// Builds a basic episode only for non-Pluto providers that already expose a
  /// public stream URL. Pluto TV series are played on the official website.
  Future<FreeStreamingModel> ensureEpisodes(FreeStreamingModel item) {
    if (!item.isSeries ||
        item.episodes.isNotEmpty ||
        item.provider == StreamProvider.plutoTv ||
        item.streamUrl.isEmpty) {
      return Future.value(item);
    }
    final updated = item.copyWith(episodes: [
      FreeEpisodeModel(
        id: '${item.id}_s1e1',
        episodeNumber: 1,
        title: item.title,
        streamUrl: item.streamUrl,
        duration: item.duration,
        synopsis: item.synopsis,
      ),
    ]);
    updateItem(updated);
    return Future.value(updated);
  }

  void updateItem(FreeStreamingModel updated) {
    final idx = _catalog.indexWhere((item) => item.id == updated.id);
    if (idx != -1) {
      _catalog[idx] = updated;
      _recomputeAll();
      notifyListeners();
    }
  }

  void _loadStreamingCatalog() {
    _catalog = [];
    _recomputeAll();
  }
}
