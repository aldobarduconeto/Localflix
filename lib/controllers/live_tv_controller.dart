import 'dart:collection';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/live_channel_model.dart';
import '../services/hls_stream_resolver.dart';
import '../services/pluto_website_launcher.dart';
import '../services/stream_catalog_http_client.dart';

class LiveTvController extends ChangeNotifier {
  static const String _keyFavorites = 'localflix_live_favorites';
  static const String _keyChannelsCache = 'localflix_cached_live_channels_v4';
  static const String _keyChannelsUpdatedAt = 'localflix_live_channels_updated_at';
  static final RegExp _logoRegex = RegExp(r'tvg-logo="([^"]*)"');
  static final RegExp _groupRegex = RegExp(r'group-title="([^"]*)"');

  List<LiveChannelModel> _channels = [];
  List<LiveChannelModel> _filteredChannels = [];
  List<String> _categories = ['Todos'];
  List<LiveChannelModel> _favoriteChannels = [];

  bool _isLoading = false;
  bool _isRefreshing = false;
  String _searchQuery = '';
  String _selectedCategory = 'Todos';
  StreamProvider? _selectedProvider;
  List<String> _favoriteIds = [];
  DateTime? _lastRefreshTime;

  List<LiveChannelModel> get channels => UnmodifiableListView(_channels);
  List<LiveChannelModel> get filteredChannels => UnmodifiableListView(_filteredChannels);
  List<String> get categories => UnmodifiableListView(_categories);
  List<LiveChannelModel> get favoriteChannels => UnmodifiableListView(_favoriteChannels);

  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  StreamProvider? get selectedProvider => _selectedProvider;
  DateTime? get lastRefreshTime => _lastRefreshTime;

  LiveChannelModel _withSupportedPlaybackTarget(LiveChannelModel channel) {
    if (channel.provider != StreamProvider.plutoTv) return channel;
    final apiId = channel.id.startsWith('pluto_api_')
        ? channel.id.substring('pluto_api_'.length)
        : null;
    return channel.copyWith(
      streamUrl: apiId == null
          ? PlutoWebsiteLauncher.websiteUrl
          : PlutoWebsiteLauncher.liveChannelUrl(apiId),
    );
  }

  void _recomputeAll() {
    _favoriteChannels = _channels.where((c) => c.isFavorite).toList();
    final catSet = <String>{
      'Todos',
      'Filmes',
      'Séries',
      'Notícias',
      'Cultura',
      'Esportes',
      'Entretenimento',
      'Música',
      'Infantil',
    };
    for (final ch in _channels) {
      final c = ch.category.trim();
      if (c.isNotEmpty) {
        catSet.add(c);
      }
    }
    _categories = catSet.toList();
    _recomputeFiltered();
  }

  void _recomputeFiltered() {
    final q = _searchQuery.trim().toLowerCase();
    _filteredChannels = _channels.where((ch) {
      // Filtro de Provedor
      if (_selectedProvider != null && ch.provider != _selectedProvider) {
        return false;
      }
      // Filtro de Categoria
      if (_selectedCategory != 'Todos' &&
          !ch.category.toLowerCase().contains(_selectedCategory.toLowerCase())) {
        return false;
      }
      // Filtro de Busca
      if (q.isNotEmpty) {
        final matchName = ch.name.toLowerCase().contains(q);
        final matchCategory = ch.category.toLowerCase().contains(q);
        final matchProvider = ch.provider.displayName.toLowerCase().contains(q);
        final matchProg = ch.currentProgram.toLowerCase().contains(q);
        if (!matchName && !matchCategory && !matchProvider && !matchProg) {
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
      final updatedAt = prefs.getInt(_keyChannelsUpdatedAt);
      if (updatedAt != null) {
        _lastRefreshTime = DateTime.fromMillisecondsSinceEpoch(updatedAt);
      }

      // 1. Carrega imediatamente do cache local para que a interface abra instantaneamente
      final cachedJson = prefs.getString(_keyChannelsCache);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final List decoded = jsonDecode(cachedJson);
          var cacheNeedsRewrite = false;
          final loaded = decoded.map((item) {
            final channel = LiveChannelModel.fromJson(item as Map<String, dynamic>);
            final playbackTarget = _withSupportedPlaybackTarget(channel);
            if (playbackTarget.streamUrl != channel.streamUrl) {
              cacheNeedsRewrite = true;
            }
            return playbackTarget.copyWith(
              isFavorite: _favoriteIds.contains(channel.id),
            );
          }).toList();

          // Garante que canais curados (como Pluto TV) estejam presentes mesmo com cache anterior
          final existingIds = {for (final ch in loaded) ch.id};
          final curated = _getCuratedFastChannels();
          for (final cur in curated) {
            if (!existingIds.contains(cur.id)) {
              loaded.add(cur.copyWith(isFavorite: _favoriteIds.contains(cur.id)));
            }
          }
          _channels = loaded;
          if (cacheNeedsRewrite) {
            await prefs.setString(
              _keyChannelsCache,
              jsonEncode(loaded.map((channel) => channel.toJson()).toList()),
            );
          }
        } catch (_) {
          _loadChannelsCatalog();
        }
      } else {
        _loadChannelsCatalog();
      }
    } catch (e) {
      debugPrint('Erro ao carregar cache de canais: $e');
      _loadChannelsCatalog();
    } finally {
      _recomputeAll();
      _isLoading = false;
      notifyListeners();
    }

    // Reaproveita o cache e consulta as fontes online apenas quando ele vencer.
    fetchChannelsFromWeb();
  }

  /// Extrai forçadamente todos os canais abertos e FAST públicos em paralelo
  Future<void> fetchChannelsFromWeb({bool forceRefresh = false}) async {
    if (_isRefreshing) return;
    if (!forceRefresh &&
        _lastRefreshTime != null &&
        DateTime.now().difference(_lastRefreshTime!) < const Duration(minutes: 15)) {
      return;
    }
    _isRefreshing = true;
    notifyListeners();

    try {
      final client = http.Client();
      final extractedChannels = <LiveChannelModel>[];
      var successfulSources = 0;

      const endpoints = [
        'https://i.mjh.nz/PlutoTV/br.m3u8',
        'https://raw.githubusercontent.com/iptv-org/iptv/master/streams/br_pluto.m3u',
        'https://iptv-org.github.io/iptv/countries/br.m3u',
        'https://iptv-org.github.io/iptv/categories/movies.m3u',
        'https://iptv-org.github.io/iptv/categories/series.m3u',
        'https://iptv-org.github.io/iptv/categories/animation.m3u',
        'https://iptv-org.github.io/iptv/categories/documentary.m3u',
        'https://iptv-org.github.io/iptv/categories/news.m3u',
        'https://iptv-org.github.io/iptv/categories/sports.m3u',
        'https://iptv-org.github.io/iptv/categories/entertainment.m3u',
        'https://iptv-org.github.io/iptv/categories/music.m3u',
        'https://iptv-org.github.io/iptv/categories/comedy.m3u',
        'https://iptv-org.github.io/iptv/categories/kids.m3u',
      ];

      final requests = endpoints.map((url) async {
        try {
          final res = await StreamCatalogHttpClient.get(client, Uri.parse(url));
          if (res.statusCode == 200) {
            successfulSources++;
            return _parseM3UContent(res.body);
          }
        } catch (e) {
          debugPrint('Aviso ao extrair grade de $url: $e');
        }
        return <LiveChannelModel>[];
      });

      final plutoApi = _extractPlutoChannelsDirect(client).then((channels) {
        if (channels.isNotEmpty) successfulSources++;
        return channels;
      });
      final results = await Future.wait([...requests, plutoApi]);
      client.close();

      for (final list in results) {
        extractedChannels.addAll(list);
      }

      // 2. Mescla com os canais FAST curados de transmissão contínua 24h
      final curated = _getCuratedFastChannels();
      final combined = <LiveChannelModel>[];
      final seenNames = <String>{};
      final seenUrls = <String>{};

      // Curados no topo com prioridade
      for (final cur in curated) {
        seenNames.add(cur.name.toLowerCase().trim());
        seenUrls.add(cur.streamUrl);
        combined.add(_withSupportedPlaybackTarget(
          cur.copyWith(isFavorite: _favoriteIds.contains(cur.id)),
        ));
      }

      // Adiciona todos os canais extraídos da internet sem duplicatas
      for (final ch in extractedChannels) {
        final normName = ch.name.toLowerCase().trim();
        final dedupeUrl = ch.provider == StreamProvider.plutoTv
            ? 'pluto:${ch.id}'
            : ch.streamUrl;
        if (!seenNames.contains(normName) && !seenUrls.contains(dedupeUrl)) {
          seenNames.add(normName);
          seenUrls.add(dedupeUrl);
          combined.add(_withSupportedPlaybackTarget(
            ch.copyWith(isFavorite: _favoriteIds.contains(ch.id)),
          ));
        }
      }

      // Preserve feed entries from cache when one upstream source is unavailable.
      if (successfulSources < endpoints.length + 1) {
        for (final ch in _channels) {
          final normName = ch.name.toLowerCase().trim();
          if (!seenNames.contains(normName) && !seenUrls.contains(ch.streamUrl)) {
            seenNames.add(normName);
            seenUrls.add(ch.streamUrl);
            combined.add(_withSupportedPlaybackTarget(
              ch.copyWith(isFavorite: _favoriteIds.contains(ch.id)),
            ));
          }
        }
      }

      if (combined.isNotEmpty) {
        _channels = combined;
        _recomputeAll();
        _lastRefreshTime = DateTime.now();

        // Salva cache no SharedPreferences para acesso offline instantâneo
        try {
          final prefs = await SharedPreferences.getInstance();
          final jsonString = jsonEncode(_channels.map((c) => c.toJson()).toList());
          await prefs.setString(_keyChannelsCache, jsonString);
          await prefs.setInt(_keyChannelsUpdatedAt, _lastRefreshTime!.millisecondsSinceEpoch);
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Erro geral na extração forçada de canais: $e');
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// Carrega metadados públicos dos canais Pluto; o player usa o site oficial.
  Future<List<LiveChannelModel>> _extractPlutoChannelsDirect(
    http.Client client,
  ) async {
    final channels = <LiveChannelModel>[];
    try {
      final response = await StreamCatalogHttpClient.get(
        client,
        Uri.parse('https://api.pluto.tv/v2/channels'),
        accept: 'application/json',
      );
      if (response.statusCode != 200) return channels;
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return channels;
      for (final entry in decoded) {
        if (entry is! Map) continue;
        final id = entry['_id']?.toString() ?? '';
        final name = entry['name']?.toString() ?? '';
        if (id.isEmpty || name.isEmpty) continue;

        final images = entry['images'];
        final logo = entry['colorLogoPNG'] is Map
            ? entry['colorLogoPNG']['path']?.toString()
            : (images is List && images.isNotEmpty && images.first is Map
                ? images.first['url']?.toString()
                : null);
        final category = _mapGroupToCategory(
          entry['category']?.toString() ?? 'Filmes',
        );
        channels.add(LiveChannelModel(
          id: 'pluto_api_$id',
          name: name.toLowerCase().contains('pluto') ? name : 'Pluto TV $name',
          streamUrl: PlutoWebsiteLauncher.liveChannelUrl(id),
          provider: StreamProvider.plutoTv,
          category: category,
          logoUrl: logo,
          currentProgram: 'Transmissão ao vivo • $category',
          description: entry['summary']?.toString() ??
              'Canal oficial Pluto TV.',
        ));
      }
    } catch (error) {
      debugPrint('Falha ao consultar canais Pluto: $error');
    }
    return channels;
  }

  /// Parser do padrão M3U / EXTINF com metadados
  List<LiveChannelModel> _parseM3UContent(String content) {
    final lines = content.split('\n');
    final list = <LiveChannelModel>[];
    String currentName = '';
    String currentLogo = '';
    String currentGroup = '';

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.startsWith('#EXTINF:')) {
        final logoMatch = _logoRegex.firstMatch(line);
        currentLogo = logoMatch != null ? logoMatch.group(1)! : '';

        final groupMatch = _groupRegex.firstMatch(line);
        currentGroup = groupMatch != null ? groupMatch.group(1)! : '';

        final commaIdx = line.lastIndexOf(',');
        if (commaIdx != -1) {
          currentName = line.substring(commaIdx + 1).trim();
        } else {
          currentName = 'Canal Aberto';
        }

        // Limpa sufixos de resolução do título: (720p), (1080p), (480p)
        currentName = currentName
            .replaceAll(RegExp(r'\s*\(\d+p\)', caseSensitive: false), '')
            .replaceAll(RegExp(r'\s*\[Not 24/7\]', caseSensitive: false), '')
            .trim();
      } else if (line.isNotEmpty && !line.startsWith('#')) {
        if (currentName.isNotEmpty &&
            (line.startsWith('http://') || line.startsWith('https://'))) {
          // Filtra links inválidos mas aceita Pluto TV oficial e transmissões FAST
          final isInvalidStream = line.contains('jmp2.uk/plu-');

          if (!isInvalidStream) {
            final category = _mapGroupToCategory(currentGroup);
            final sanitizedUrl = HlsStreamResolver.sanitizeStreamUrl(line);
            final channelId = 'live_${list.length}_${currentName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_').toLowerCase()}';

            final lowerName = currentName.toLowerCase();
            final lowerUrl = line.toLowerCase();
            StreamProvider prov = category == 'Filmes' || category == 'Séries' || category == 'Animação'
                ? StreamProvider.fastTv
                : StreamProvider.openTv;

            if (lowerUrl.contains('tubi') || lowerName.contains('tubi')) {
              prov = StreamProvider.tubiTv;
            } else if (lowerUrl.contains('pluto') || lowerName.contains('pluto')) {
              prov = StreamProvider.plutoTv;
            } else if (lowerUrl.contains('plex') || lowerName.contains('plex')) {
              prov = StreamProvider.plexTv;
            } else if (lowerUrl.contains('runtime') || lowerName.contains('runtime') || lowerUrl.contains('ottera')) {
              prov = StreamProvider.runtimeTv;
            } else if (lowerUrl.contains('fast') || lowerName.contains('fast')) {
              prov = StreamProvider.fastTv;
            }

            list.add(
              LiveChannelModel(
                id: channelId,
                name: currentName,
                streamUrl: sanitizedUrl,
                provider: prov,
                category: category,
                logoUrl: currentLogo.isNotEmpty ? currentLogo : null,
                currentProgram: 'Transmissão Ao Vivo • $category',
                description: 'Transmissão contínua 24h em alta definição.',
                isFavorite: _favoriteIds.contains(channelId),
              ),
            );
          }
        }
        currentName = '';
        currentLogo = '';
        currentGroup = '';
      }
    }
    return list;
  }

  String _mapGroupToCategory(String rawGroup) {
    final lower = rawGroup.toLowerCase();
    if (lower.contains('movie') || lower.contains('filme') || lower.contains('cinema')) {
      return 'Filmes';
    }
    if (lower.contains('series') || lower.contains('série') || lower.contains('classic')) {
      return 'Séries';
    }
    if (lower.contains('news') || lower.contains('notícia') || lower.contains('jornal')) {
      return 'Notícias';
    }
    if (lower.contains('culture') || lower.contains('cultura') || lower.contains('education') || lower.contains('educação') || lower.contains('documentary')) {
      return 'Cultura';
    }
    if (lower.contains('sport') || lower.contains('esporte') || lower.contains('outdoor')) {
      return 'Esportes';
    }
    if (lower.contains('music') || lower.contains('música') || lower.contains('shows')) {
      return 'Música';
    }
    if (lower.contains('kid') || lower.contains('animation') || lower.contains('infantil') || lower.contains('família')) {
      return 'Infantil';
    }
    return 'Entretenimento';
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _recomputeFiltered();
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    _recomputeFiltered();
    notifyListeners();
  }

  void setSelectedProvider(StreamProvider? provider) {
    if (_selectedProvider == provider) return;
    _selectedProvider = provider;
    _recomputeFiltered();
    notifyListeners();
  }

  Future<void> toggleFavorite(String channelId) async {
    final idx = _channels.indexWhere((c) => c.id == channelId);
    if (idx != -1) {
      final current = _channels[idx];
      final newFav = !current.isFavorite;
      _channels[idx] = current.copyWith(isFavorite: newFav);

      if (newFav) {
        if (!_favoriteIds.contains(channelId)) _favoriteIds.add(channelId);
      } else {
        _favoriteIds.remove(channelId);
      }

      _recomputeAll();
      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_keyFavorites, _favoriteIds);
      } catch (_) {}
    }
  }

  void _loadChannelsCatalog() {
    final defaultChannels = _getCuratedFastChannels();
    _channels = defaultChannels.map((c) {
      return c.copyWith(isFavorite: _favoriteIds.contains(c.id));
    }).toList();
    _recomputeAll();
  }

  List<LiveChannelModel> _getCuratedFastChannels() {
    return [
      const LiveChannelModel(
        id: 'live_akamai_pro',
        name: 'Akamai Live Ultra HD',
        provider: StreamProvider.runtimeTv,
        category: 'Esportes',
        logoUrl: 'https://i.imgur.com/KgetM8j.png',
        streamUrl: 'https://cph-p2p-msl.akamaized.net/hls/live/2000341/test/master.m3u8',
        currentProgram: 'Adrenalina Pura: Cinema e Esportes 24h',
        description: 'Transmissão esportiva e de ação internacional com fluxo adaptativo Ultra HD 60fps.',
      ),
      const LiveChannelModel(
        id: 'live_mais_um',
        name: '+MaisUm TV Cinema',
        provider: StreamProvider.fastTv,
        category: 'Filmes',
        logoUrl: 'https://i.ibb.co/ZRDvqJcf/Logo-Mais-Um-original-sem-fundo.png',
        streamUrl: 'https://stream.ichibansys.com:3230/hybrid/play.m3u8',
        currentProgram: 'Sessão Cinema & Maratonas de Filmes',
        description: 'Canal de filmes, maratonas de séries e entretenimento contínuo sem cortes.',
      ),
      const LiveChannelModel(
        id: 'live_tve_rs',
        name: 'TVE RS Brasil',
        provider: StreamProvider.openTv,
        category: 'Cultura',
        logoUrl: 'https://i.imgur.com/Ivnk7A6.png',
        streamUrl: 'https://streaming.procergs.com.br:8443/tve/stve/playlist.m3u8',
        currentProgram: 'Programação Cultural & Cinema Regional',
        description: 'Emissora pública brasileira transmitindo documentários, jornalismo e entretenimento cultural.',
      ),
      const LiveChannelModel(
        id: 'live_amazon_sat',
        name: 'Amazon Sat Natureza',
        provider: StreamProvider.openTv,
        category: 'Cultura',
        logoUrl: 'https://i.imgur.com/7rjCS5i.png',
        streamUrl: 'https://amazonsat.brasilstream.com.br/hls/amazonsat/index.m3u8',
        currentProgram: 'Expedição Amazônia: Vida Selvagem',
        description: 'Grandes documentários de exploração, florestas, biodiversidade e culturas da Amazônia.',
      ),
      const LiveChannelModel(
        id: 'live_adesso_tv',
        name: 'Adesso TV Brasil',
        provider: StreamProvider.openTv,
        category: 'Entretenimento',
        logoUrl: 'https://i.imgur.com/KgetM8j.png',
        streamUrl: 'https://cdn.jmvstream.com/w/LVW-9715/LVW9715_12B26T62tm/playlist.m3u8',
        currentProgram: 'Variedades, Notícias & Cinema Regional',
        description: 'Transmissão 24h de notícias, música e programas especiais.',
      ),
      const LiveChannelModel(
        id: 'live_tvcom_maceio',
        name: 'TVCOM Brasil Notícias',
        provider: StreamProvider.openTv,
        category: 'Notícias',
        logoUrl: 'https://i.imgur.com/Ht4jCab.png',
        streamUrl: 'https://srv5.zcast.com.br/tvcommaceio/tvcommaceio/playlist.m3u8',
        currentProgram: 'Jornal Brasil & Variedades 24h',
        description: 'Cobertura jornalística completa em tempo real, reportagens e variedades.',
      ),
      const LiveChannelModel(
        id: 'live_tv_itape',
        name: 'TV Itapé Cultura & Filmes',
        provider: StreamProvider.openTv,
        category: 'Infantil',
        logoUrl: 'https://i.imgur.com/dWA9y2J.png',
        streamUrl: 'https://stream01.msolutionbrasil.com.br/hls/tvitape/live.m3u8',
        currentProgram: 'Festival da Família: Desenhos e Comédias',
        description: 'Conteúdo seguro e educativo para reunir toda a família com comédias e animações.',
      ),
      const LiveChannelModel(
        id: 'live_runtime_main',
        name: 'Runtime Cinema Mundial',
        provider: StreamProvider.runtimeTv,
        category: 'Filmes',
        logoUrl: 'https://i.imgur.com/Pvid2iH.png',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        currentProgram: 'Grandes Sucessos do Cinema',
        description: 'O melhor do cinema mundial 24h sem necessidade de cadastro ou login.',
      ),
      const LiveChannelModel(
        id: 'live_tears_of_steel',
        name: 'Cine Sci-Fi & Fantasia',
        provider: StreamProvider.tubiTv,
        category: 'Filmes',
        logoUrl: 'https://i.imgur.com/34iY98j.png',
        streamUrl: 'https://demo.unified-streaming.com/k8s/features/stable/video/tears-of-steel/tears-of-steel.ism/.m3u8',
        currentProgram: 'Noite de Ficção Científica: Guerras Futuristas',
        description: 'Viagens no tempo, cibernética, invasões alienígenas e aventuras épicas no espaço.',
      ),
      const LiveChannelModel(
        id: 'live_apple_showcase',
        name: 'Apple HLS Showcase',
        provider: StreamProvider.plexTv,
        category: 'Séries',
        logoUrl: 'https://i.imgur.com/f89U3AD.png',
        streamUrl: 'https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8',
        currentProgram: 'Maratona: Séries em Alta Fidelidade',
        description: 'Transmissão experimental multi-bitrate de alta fidelidade com áudio surround.',
      ),

      // === PLUTO TV (Canais Oficiais 24h) ===
      const LiveChannelModel(
        id: 'pluto_cine_sucessos',
        name: 'Pluto TV Cine Sucessos',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Blockbuster: Superproduções de Hollywood',
        description: 'Os filmes mais aclamados e premiados do cinema internacional 24h sem cortes.',
      ),
      const LiveChannelModel(
        id: 'pluto_cine_acao',
        name: 'Pluto TV Cine Ação',
        provider: StreamProvider.plutoTv,
        category: 'Ação',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Zona de Combate: Tiros e Velocidade',
        description: 'Muita adrenalina com os maiores astros e clássicos da ação mundial.',
      ),
      const LiveChannelModel(
        id: 'pluto_series',
        name: 'Pluto TV Séries',
        provider: StreamProvider.plutoTv,
        category: 'Séries',
        logoUrl: 'https://images.pluto.tv/channels/5f1b6239ff7b2b00078b43b6/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Temporada Completa: Mistérios sem Fim',
        description: 'Séries aclamadas de drama, suspense e investigação criminal.',
      ),
      const LiveChannelModel(
        id: 'pluto_anime',
        name: 'Pluto TV Anime',
        provider: StreamProvider.plutoTv,
        category: 'Infantil',
        logoUrl: 'https://images.pluto.tv/channels/5f1b63e8ff7b2b00078b43c6/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Batalha Ninja: Sagas Épicas',
        description: 'Os melhores animes clássicos e modernos dublados para todas as idades.',
      ),
      const LiveChannelModel(
        id: 'pluto_terror',
        name: 'Pluto TV Cine Terror',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        logoUrl: 'https://images.pluto.tv/channels/5f1b6016ff7b2b00078b43a2/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Pesadelo Noturno: Histórias Macabras',
        description: 'Sustos, criaturas lendárias e tensão para os fãs de cinema de horror.',
      ),
      const LiveChannelModel(
        id: 'pluto_comedy',
        name: 'Pluto TV Cine Comédia',
        provider: StreamProvider.plutoTv,
        category: 'Comédia',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5f78ff7b2b00078b439c/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Festival do Riso: Melhores Piadas',
        description: 'Comédias românticas, pastelões e séries de humor para descontrair.',
      ),
      const LiveChannelModel(
        id: 'pluto_documentarios',
        name: 'Pluto TV Documentários',
        provider: StreamProvider.plutoTv,
        category: 'Cultura',
        logoUrl: 'https://images.pluto.tv/channels/5f1b647eff7b2b00078b43cc/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Segredos do Planeta e do Universo',
        description: 'História mundial, natureza, exploração espacial e investigações científicas.',
      ),
      const LiveChannelModel(
        id: 'pluto_suspense',
        name: 'Pluto TV Cine Suspense',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Mente Criminosa: Reviravoltas no Cinema',
        description: 'Filmes eletrizantes de mistério policial e suspense psicológico.',
      ),
      const LiveChannelModel(
        id: 'pluto_scifi',
        name: 'Pluto TV Ficção Científica',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Mundos Distantes: Cibernética e Espaço',
        description: 'Invasões alienígenas, viagens no tempo e distopias futuristas.',
      ),
      const LiveChannelModel(
        id: 'pluto_natureza',
        name: 'Pluto TV Natureza & Vida Selvagem',
        provider: StreamProvider.plutoTv,
        category: 'Cultura',
        logoUrl: 'https://images.pluto.tv/channels/5f1b647eff7b2b00078b43cc/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Reino Animal: Predadores das Savanas',
        description: 'Expedições pelos habitats mais selvagens e intocados da Terra.',
      ),
      const LiveChannelModel(
        id: 'pluto_investigacao',
        name: 'Pluto TV Investigação Criminal',
        provider: StreamProvider.plutoTv,
        category: 'Séries',
        logoUrl: 'https://images.pluto.tv/channels/5f1b6239ff7b2b00078b43b6/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Casos Reais: Arquivos Forenses',
        description: 'Peritos e detetives reconstituem os maiores enigmas criminais da história.',
      ),
      const LiveChannelModel(
        id: 'pluto_retro',
        name: 'Pluto TV Retrô & Clássicos',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Nostalgia de Ouro: Décadas de 80 e 90',
        description: 'Filmes e séries clássicas inesquecíveis que marcaram gerações.',
      ),
      const LiveChannelModel(
        id: 'pluto_desenhos',
        name: 'Pluto TV Desenhos Animados',
        provider: StreamProvider.plutoTv,
        category: 'Infantil',
        logoUrl: 'https://images.pluto.tv/channels/5f1b63e8ff7b2b00078b43c6/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Maratona Kids: Aventuras e Risadas',
        description: 'Desenhos divertidos e educativos para toda a família 24 horas por dia.',
      ),
      const LiveChannelModel(
        id: 'pluto_mtv',
        name: 'Pluto TV MTV Hits & Shows',
        provider: StreamProvider.plutoTv,
        category: 'Música',
        logoUrl: 'https://images.pluto.tv/channels/5f1b5eaaff7b2b00078b4393/colorLogoPNG.png',
        streamUrl: PlutoWebsiteLauncher.websiteUrl,
        currentProgram: 'Top Hits: Clipes e Reality Shows',
        description: 'Música sem parar, apresentações ao vivo e os maiores realities da cultura pop.',
      ),
    ];
  }
}
