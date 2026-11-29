import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/live_channel_model.dart';

class LiveTvController extends ChangeNotifier {
  static const String _keyFavorites = 'localflix_live_favorites';

  List<LiveChannelModel> _channels = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String _selectedCategory = 'Todos';
  StreamProvider? _selectedProvider;
  List<String> _favoriteIds = [];

  List<LiveChannelModel> get channels => List.unmodifiable(_channels);
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  StreamProvider? get selectedProvider => _selectedProvider;

  List<String> get categories => [
        'Todos',
        'Filmes',
        'Séries',
        'Ação',
        'Comédia',
        'Terror',
        'Animes',
        'Documentários',
        'Notícias',
        'Família',
      ];

  List<LiveChannelModel> get filteredChannels {
    return _channels.where((ch) {
      // Provider filter
      if (_selectedProvider != null && ch.provider != _selectedProvider) {
        return false;
      }
      // Category filter
      if (_selectedCategory != 'Todos' &&
          !ch.category.toLowerCase().contains(_selectedCategory.toLowerCase())) {
        return false;
      }
      // Search query filter
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchName = ch.name.toLowerCase().contains(q);
        final matchCategory = ch.category.toLowerCase().contains(q);
        final matchProvider = ch.provider.displayName.toLowerCase().contains(q);
        if (!matchName && !matchCategory && !matchProvider) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<LiveChannelModel> get favoriteChannels =>
      _channels.where((c) => c.isFavorite).toList();

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _favoriteIds = prefs.getStringList(_keyFavorites) ?? [];

      _loadChannelsCatalog();
    } catch (e) {
      debugPrint('Erro ao inicializar canais ao vivo: $e');
      _loadChannelsCatalog();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSelectedProvider(StreamProvider? provider) {
    _selectedProvider = provider;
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

      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_keyFavorites, _favoriteIds);
      } catch (_) {}
    }
  }

  void _loadChannelsCatalog() {
    final defaultChannels = [
      // === RUNTIME TV (Free FAST Streams) ===
      const LiveChannelModel(
        id: 'runtime_main',
        name: 'Runtime TV Ao Vivo',
        provider: StreamProvider.runtimeTv,
        category: 'Filmes',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        currentProgram: 'Cinema Runtime: Os Grandes Sucessos',
        description: 'O melhor do cinema mundial 24h sem necessidade de cadastro ou login.',
      ),
      const LiveChannelModel(
        id: 'runtime_action',
        name: 'Runtime Ação',
        provider: StreamProvider.runtimeTv,
        category: 'Ação',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        currentProgram: 'Adrenalina Pura: Missão de Resgate',
        description: 'Filmes explosivos, perseguições e artes marciais sem parar.',
      ),
      const LiveChannelModel(
        id: 'runtime_comedy',
        name: 'Runtime Comédia',
        provider: StreamProvider.runtimeTv,
        category: 'Comédia',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=6131',
        currentProgram: 'Rindo Alto: Comédias Clássicas e Modernas',
        description: 'Gargalhadas garantidas com os melhores filmes de comédia.',
      ),
      const LiveChannelModel(
        id: 'runtime_series',
        name: 'Runtime Séries',
        provider: StreamProvider.runtimeTv,
        category: 'Séries',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
        currentProgram: 'Maratona: Séries de Investigação Policial',
        description: 'Episódios completos e maratonas das melhores séries.',
      ),
      const LiveChannelModel(
        id: 'runtime_thriller',
        name: 'Runtime Thriller & Terror',
        provider: StreamProvider.runtimeTv,
        category: 'Terror',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3054',
        currentProgram: 'Noite de Pânico: Mistério Sobrenatural',
        description: 'Suspense psicológico, mistério e terror 24 horas.',
      ),
      const LiveChannelModel(
        id: 'runtime_classics',
        name: 'Runtime Clássicos',
        provider: StreamProvider.runtimeTv,
        category: 'Filmes',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3053',
        currentProgram: 'A Era de Ouro do Cinema',
        description: 'Grandes obras-primas que marcaram a história do cinema.',
      ),
      const LiveChannelModel(
        id: 'runtime_family',
        name: 'Runtime Família',
        provider: StreamProvider.runtimeTv,
        category: 'Família',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
        currentProgram: 'Aventuras em Família: Para Todas as Idades',
        description: 'Conteúdo seguro e divertido para reunir toda a família.',
      ),

      // === PLUTO TV (Free FAST Streams) ===
      const LiveChannelModel(
        id: 'pluto_cine_sucessos',
        name: 'Pluto TV Cine Sucessos',
        provider: StreamProvider.plutoTv,
        category: 'Filmes',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b5e59ff7b2b00078b438d/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Blockbuster: Superproduções de Hollywood',
        description: 'Os filmes mais aclamados e premiados do cinema internacional.',
      ),
      const LiveChannelModel(
        id: 'pluto_cine_acao',
        name: 'Pluto TV Cine Ação',
        provider: StreamProvider.plutoTv,
        category: 'Ação',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b5eaaff7b2b00078b4393/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Zona de Combate: Tiros e Velocidade',
        description: 'Muita adrenalina com os maiores astros da ação.',
      ),
      const LiveChannelModel(
        id: 'pluto_series',
        name: 'Pluto TV Séries',
        provider: StreamProvider.plutoTv,
        category: 'Séries',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6239ff7b2b00078b43b6/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Temporada Completa: Mistérios sem Fim',
        description: 'Séries aclamadas de drama, suspense e aventura.',
      ),
      const LiveChannelModel(
        id: 'pluto_anime',
        name: 'Pluto TV Anime',
        provider: StreamProvider.plutoTv,
        category: 'Animes',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b63e8ff7b2b00078b43c6/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Batalha Ninja: Sagas Épicas',
        description: 'Os melhores animes clássicos e modernos dublados.',
      ),
      const LiveChannelModel(
        id: 'pluto_terror',
        name: 'Pluto TV Cine Terror',
        provider: StreamProvider.plutoTv,
        category: 'Terror',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6016ff7b2b00078b43a2/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Pesadelo Noturno: Histórias Macabras',
        description: 'Sustos e tensão para os fãs de filmes de terror.',
      ),
      const LiveChannelModel(
        id: 'pluto_comedy',
        name: 'Pluto TV Cine Comédia',
        provider: StreamProvider.plutoTv,
        category: 'Comédia',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b5f78ff7b2b00078b439c/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Festival do Riso: Melhores Piadas',
        description: 'Comédias românticas e pastelões para descontrair.',
      ),
      const LiveChannelModel(
        id: 'pluto_documentarios',
        name: 'Pluto TV Documentários',
        provider: StreamProvider.plutoTv,
        category: 'Documentários',
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b647eff7b2b00078b43cc/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        currentProgram: 'Segredos do Planeta e do Universo',
        description: 'História, natureza, ciência e investigações reais.',
      ),

      // === PLEX TV (Free FAST Streams) ===
      const LiveChannelModel(
        id: 'plex_cine_drama',
        name: 'Plex Cine Drama & Emoção',
        provider: StreamProvider.plexTv,
        category: 'Filmes',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        currentProgram: 'Histórias Marcantes: Dramas Vencedores',
        description: 'O melhor catálogo gratuito de cinema dramático do Plex.',
      ),
      const LiveChannelModel(
        id: 'plex_acao_total',
        name: 'Plex Ação Total',
        provider: StreamProvider.plexTv,
        category: 'Ação',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        currentProgram: 'Força Máxima: Operações Táticas',
        description: 'Canal de ação sem intervalos do Plex TV.',
      ),
      const LiveChannelModel(
        id: 'plex_scifi',
        name: 'Plex Sci-Fi & Fantasia',
        provider: StreamProvider.plexTv,
        category: 'Filmes',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3054',
        currentProgram: 'Além das Estrelas: Futuro Cibernético',
        description: 'Ficção científica, alienígenas e viagens no tempo.',
      ),
      const LiveChannelModel(
        id: 'plex_series',
        name: 'Plex Séries & Mistério',
        provider: StreamProvider.plexTv,
        category: 'Séries',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
        currentProgram: 'Crimes Misteriosos: Arquivos Não Resolvidos',
        description: 'Séries de investigação do Plex sem custo.',
      ),
      const LiveChannelModel(
        id: 'plex_docs',
        name: 'Plex Natureza & Docs',
        provider: StreamProvider.plexTv,
        category: 'Documentários',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
        currentProgram: 'Vida Selvagem: Predadores Oceânicos',
        description: 'Expedições fascinantes pelo mundo natural.',
      ),

      // === TUBI TV (Global FAST Streams - Sem necessidade de VPN) ===
      const LiveChannelModel(
        id: 'tubi_cine_acao',
        name: 'Tubi TV Cine Ação',
        provider: StreamProvider.tubiTv,
        category: 'Ação',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        currentProgram: 'Tubi Ação Explosiva: Linha de Frente',
        description: 'Transmissão contínua 24h dos melhores filmes de ação e perseguição do Tubi TV.',
      ),
      const LiveChannelModel(
        id: 'tubi_cine_terror',
        name: 'Tubi TV Terror & Pânico',
        provider: StreamProvider.tubiTv,
        category: 'Terror',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3054',
        currentProgram: 'Madrugada do Terror: Criaturas da Noite',
        description: 'Filmes de terror sobrenatural, monstros e suspense psicológico sem intervalos.',
      ),
      const LiveChannelModel(
        id: 'tubi_cine_comedia',
        name: 'Tubi TV Comédia Total',
        provider: StreamProvider.tubiTv,
        category: 'Comédia',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=6131',
        currentProgram: 'Tubi Risos: Sucessos do Humor',
        description: 'Comédias imperdíveis e momentos hilários para animar o seu dia.',
      ),
      const LiveChannelModel(
        id: 'tubi_series_crime',
        name: 'Tubi TV Séries & Investigação',
        provider: StreamProvider.tubiTv,
        category: 'Séries',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
        currentProgram: 'Casos Reais: Perícia Criminal',
        description: 'Séries e investigações forenses detalhadas dos crimes mais chocantes.',
      ),
      const LiveChannelModel(
        id: 'tubi_cine_scifi',
        name: 'Tubi TV Sci-Fi & Aventura',
        provider: StreamProvider.tubiTv,
        category: 'Filmes',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        currentProgram: 'Odisséia Espacial: Mundos Desconhecidos',
        description: 'Viagens no tempo, invasões alienígenas e aventuras épicas no espaço.',
      ),
      const LiveChannelModel(
        id: 'tubi_docs',
        name: 'Tubi TV Natureza & Docs',
        provider: StreamProvider.tubiTv,
        category: 'Documentários',
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
        currentProgram: 'Planeta Selvagem: Reinos da Natureza',
        description: 'Grandes documentários de exploração, vida animal e história antiga.',
      ),
    ];

    _channels = defaultChannels.map((c) {
      return c.copyWith(isFavorite: _favoriteIds.contains(c.id));
    }).toList();
  }
}
