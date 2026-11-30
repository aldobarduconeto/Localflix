import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/free_streaming_model.dart';
import '../models/live_channel_model.dart';

class FreeStreamingController extends ChangeNotifier {
  static const String _keyFavorites = 'localflix_streaming_favorites';

  List<FreeStreamingModel> _catalog = [];
  bool _isLoading = false;
  String _searchQuery = '';
  StreamingType? _selectedType;
  StreamProvider? _selectedProvider;
  String _selectedGenre = 'Todos';
  List<String> _favoriteIds = [];

  List<FreeStreamingModel> get catalog => List.unmodifiable(_catalog);
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  StreamingType? get selectedType => _selectedType;
  StreamProvider? get selectedProvider => _selectedProvider;
  String get selectedGenre => _selectedGenre;

  List<String> get genres => [
        'Todos',
        'Ação',
        'Ficção Científica',
        'Suspense',
        'Comédia',
        'Terror',
        'Drama',
        'Aventura',
        'Clássico',
      ];

  List<FreeStreamingModel> get filteredCatalog {
    return _catalog.where((item) {
      if (_selectedType != null && item.type != _selectedType) {
        return false;
      }
      if (_selectedProvider != null && item.provider != _selectedProvider) {
        return false;
      }
      if (_selectedGenre != 'Todos' &&
          !item.genre.toLowerCase().contains(_selectedGenre.toLowerCase())) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = item.title.toLowerCase().contains(q);
        final matchGenre = item.genre.toLowerCase().contains(q);
        final matchSynopsis = item.synopsis.toLowerCase().contains(q);
        final matchProvider = item.provider.displayName.toLowerCase().contains(q);
        if (!matchTitle && !matchGenre && !matchSynopsis && !matchProvider) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<FreeStreamingModel> get featuredItems => _catalog.take(5).toList();
  List<FreeStreamingModel> get freeMovies =>
      _catalog.where((i) => i.type == StreamingType.movie).toList();
  List<FreeStreamingModel> get freeSeries =>
      _catalog.where((i) => i.type == StreamingType.series).toList();
  List<FreeStreamingModel> get favoriteItems =>
      _catalog.where((i) => i.isFavorite).toList();

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      _favoriteIds = prefs.getStringList(_keyFavorites) ?? [];
      _loadStreamingCatalog();
    } catch (e) {
      debugPrint('Erro ao inicializar streaming gratuito: $e');
      _loadStreamingCatalog();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedType(StreamingType? type) {
    _selectedType = type;
    notifyListeners();
  }

  void setSelectedProvider(StreamProvider? provider) {
    _selectedProvider = provider;
    notifyListeners();
  }

  void setSelectedGenre(String genre) {
    _selectedGenre = genre;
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

      notifyListeners();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_keyFavorites, _favoriteIds);
      } catch (_) {}
    }
  }

  void updateItem(FreeStreamingModel updated) {
    final idx = _catalog.indexWhere((item) => item.id == updated.id);
    if (idx != -1) {
      _catalog[idx] = updated;
      notifyListeners();
    }
  }

  void _loadStreamingCatalog() {
    final defaultCatalog = [
      // === FILMES: RUNTIME TV ===
      const FreeStreamingModel(
        id: 'runtime_mov_1',
        title: 'Sobrevivente do Espaço',
        type: StreamingType.movie,
        provider: StreamProvider.runtimeTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
        genre: 'Ficção Científica',
        releaseYear: 2022,
        duration: Duration(hours: 1, minutes: 48),
        synopsis: 'Um astronauta fica à deriva após sua nave colidir com destroços e precisa lutar contra o tempo para retornar à Terra.',
      ),
      const FreeStreamingModel(
        id: 'runtime_mov_2',
        title: 'Conspiração em Nova York',
        type: StreamingType.movie,
        provider: StreamProvider.runtimeTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3054',
        posterUrl: 'https://image.tmdb.org/t/p/w500/edv5CZvWj09upOsy2Y6IwDhK8bt.jpg',
        genre: 'Suspense',
        releaseYear: 2021,
        duration: Duration(hours: 1, minutes: 35),
        synopsis: 'Um jornalista investigativo descobre segredos sombrios envolvendo altas patentes financeiras de Wall Street.',
      ),
      const FreeStreamingModel(
        id: 'runtime_mov_3',
        title: 'Alvo Duplo',
        type: StreamingType.movie,
        provider: StreamProvider.runtimeTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        posterUrl: 'https://image.tmdb.org/t/p/w500/qJ2tW6WMUDux911r6m7haRef0WH.jpg',
        genre: 'Ação',
        releaseYear: 2023,
        duration: Duration(hours: 1, minutes: 52),
        synopsis: 'Dois agentes rivais são forçados a cooperar para desmantelar um cartel internacional com armas de alta tecnologia.',
      ),

      // === FILMES: PLUTO TV ===
      const FreeStreamingModel(
        id: 'pluto_mov_1',
        title: 'A Noite dos Mortos-Vivos',
        type: StreamingType.movie,
        provider: StreamProvider.plutoTv,
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6016ff7b2b00078b43a2/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        posterUrl: 'https://image.tmdb.org/t/p/w500/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg',
        genre: 'Terror',
        releaseYear: 2020,
        duration: Duration(hours: 1, minutes: 36),
        synopsis: 'Um grupo de estranhos se abriga em uma fazenda isolada quando os mortos misteriosamente começam a voltar à vida.',
      ),
      const FreeStreamingModel(
        id: 'pluto_mov_2',
        title: 'Operação Resgate Noturno',
        type: StreamingType.movie,
        provider: StreamProvider.plutoTv,
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b5eaaff7b2b00078b4393/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        posterUrl: 'https://image.tmdb.org/t/p/w500/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg',
        genre: 'Ação',
        releaseYear: 2022,
        duration: Duration(hours: 1, minutes: 44),
        synopsis: 'Uma equipe de elite invade uma fortaleza nas montanhas para salvar reféns de uma organização secreta.',
      ),
      const FreeStreamingModel(
        id: 'pluto_mov_3',
        title: 'O Grande Golpe de Mestre',
        type: StreamingType.movie,
        provider: StreamProvider.plutoTv,
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b5f78ff7b2b00078b439c/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        posterUrl: 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
        genre: 'Comédia',
        releaseYear: 2021,
        duration: Duration(hours: 1, minutes: 40),
        synopsis: 'Trapaceiros desastrados tentam executar o roubo do século em um cassino de Las Vegas, mas nada sai como planejado.',
      ),

      // === FILMES: PLEX TV ===
      const FreeStreamingModel(
        id: 'plex_mov_1',
        title: 'A Cidade Perdida de Z',
        type: StreamingType.movie,
        provider: StreamProvider.plexTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        posterUrl: 'https://image.tmdb.org/t/p/w500/3bhkrj58Vtu7enYsRolD1fZdja1.jpg',
        genre: 'Aventura',
        releaseYear: 2023,
        duration: Duration(hours: 2, minutes: 12),
        synopsis: 'Exploradores desbravam a Floresta Amazônica em busca de uma civilização antiga esquecida pelo tempo.',
      ),
      const FreeStreamingModel(
        id: 'plex_mov_2',
        title: 'Perseguição Implacável',
        type: StreamingType.movie,
        provider: StreamProvider.plexTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/74xTEgt7R36Fpooo50r9T25onhq.jpg',
        genre: 'Suspense',
        releaseYear: 2022,
        duration: Duration(hours: 1, minutes: 42),
        synopsis: 'Um ex-detetive foge de assassinos profissionais enquanto tenta provar sua inocência perante a lei.',
      ),

      // === FILMES: TUBI TV (Global FAST & VOD CDN - Sem restrição de VPN) ===
      const FreeStreamingModel(
        id: 'tubi_mov_1',
        title: 'Tubi Original: Resgate Crítico',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/or06FN3Dka5tukK1e9sl16pB3iy.jpg',
        genre: 'Ação',
        releaseYear: 2023,
        duration: Duration(hours: 1, minutes: 48),
        synopsis: 'Uma unidade de operações táticas especiais é despachada para infiltrar uma fortaleza inimiga e resgatar reféns de alto valor em tempo recorde.',
      ),
      const FreeStreamingModel(
        id: 'tubi_mov_2',
        title: 'Tubi Cinema: Emboscada Fatal',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=2152',
        posterUrl: 'https://image.tmdb.org/t/p/w500/1wY4psJ5NVEhCuOYRO2j9BMHGAn.jpg',
        genre: 'Suspense',
        releaseYear: 2022,
        duration: Duration(hours: 1, minutes: 42),
        synopsis: 'Um ex-detetive da homicídios descobre uma rede de corrupção policial ao ser incriminado por um assassinato que não cometeu.',
      ),
      const FreeStreamingModel(
        id: 'tubi_mov_3',
        title: 'Tubi Horror: O Manicômio Sombrio',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3054',
        posterUrl: 'https://image.tmdb.org/t/p/w500/49WJfeN0moxb9IPfGn8AIqMGskD.jpg',
        genre: 'Terror',
        releaseYear: 2021,
        duration: Duration(hours: 1, minutes: 36),
        synopsis: 'Um grupo de estudantes de parapsicologia passa a noite em um hospital psiquiátrico abandonado e desperta presenças aterrorizantes.',
      ),
      const FreeStreamingModel(
        id: 'tubi_mov_4',
        title: 'Tubi Sci-Fi: Projeto Ômega',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
        genre: 'Ficção Científica',
        releaseYear: 2023,
        duration: Duration(hours: 2, minutes: 05),
        synopsis: 'No ano de 2084, cientistas descobrem um sinal encriptado originado de uma lua de Júpiter que pode alterar o destino da humanidade.',
      ),
      const FreeStreamingModel(
        id: 'tubi_mov_5',
        title: 'Tubi Comédia: Golpistas em Férias',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=6131',
        posterUrl: 'https://image.tmdb.org/t/p/w500/d5NXSklXo0qyIYkgV94XAgMIckC.jpg',
        genre: 'Comédia',
        releaseYear: 2022,
        duration: Duration(hours: 1, minutes: 34),
        synopsis: 'Dois vigaristas atrapalhados fingem ser milionários em um resort caribenho para tentar dar o golpe perfeito.',
      ),
      const FreeStreamingModel(
        id: 'tubi_mov_6',
        title: 'Tubi Clássico: O Vingador das Sombras',
        type: StreamingType.movie,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3053',
        posterUrl: 'https://image.tmdb.org/t/p/w500/74xTEgt7R36Fpooo50r9T25onhq.jpg',
        genre: 'Clássico',
        releaseYear: 2020,
        duration: Duration(hours: 1, minutes: 40),
        synopsis: 'Um vigilante mascarado protege os cidadãos oprimidos em uma cidade dominada por sindicatos do crime organizado.',
      ),

      // === SÉRIES: RUNTIME TV ===
      const FreeStreamingModel(
        id: 'runtime_ser_1',
        title: 'Arquivo Sobrenatural',
        type: StreamingType.series,
        provider: StreamProvider.runtimeTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
        posterUrl: 'https://image.tmdb.org/t/p/w500/KoYWXbnYuS3b0GyQPkbuexlVK9.jpg',
        genre: 'Suspense',
        releaseYear: 2023,
        synopsis: 'Investigadores documentam fenômenos paranormais inexplicáveis relatados em cidades pacatas.',
        episodes: [
          FreeEpisodeModel(
            id: 'rt_s1_e1',
            episodeNumber: 1,
            title: 'A Casa da Colina Misteriosa',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 48),
            synopsis: 'A equipe investiga luzes misteriosas e ruídos estranhos em uma mansão abandonada.',
          ),
          FreeEpisodeModel(
            id: 'rt_s1_e2',
            episodeNumber: 2,
            title: 'Sombra no Espelho',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 45),
            synopsis: 'Relatos de visões em um antigo museu despertam o interesse dos pesquisadores.',
          ),
          FreeEpisodeModel(
            id: 'rt_s1_e3',
            episodeNumber: 3,
            title: 'O Chamado da Meia-Noite',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 50),
            synopsis: 'Uma transmissão de rádio dos anos 70 começa a ser retransmitida sem transmissor visível.',
          ),
        ],
      ),
      const FreeStreamingModel(
        id: 'runtime_ser_2',
        title: 'Cidade do Crime: Patrulha Noturna',
        type: StreamingType.series,
        provider: StreamProvider.runtimeTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/ztkUQFLlC19CCMYHW9o1zWhJRNq.jpg',
        genre: 'Ação',
        releaseYear: 2022,
        synopsis: 'A rotina intensa de policiais que patrulham as ruas mais perigosas da metrópole.',
        episodes: [
          FreeEpisodeModel(
            id: 'rt_s2_e1',
            episodeNumber: 1,
            title: 'Código Vermelho',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
            duration: Duration(minutes: 42),
            synopsis: 'Uma perseguição em alta velocidade bloqueia a principal avenida da capital.',
          ),
          FreeEpisodeModel(
            id: 'rt_s2_e2',
            episodeNumber: 2,
            title: 'Na Linha de Fogo',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
            duration: Duration(minutes: 44),
            synopsis: 'Os agentes cercam um depósito de carga roubada na zona portuária.',
          ),
        ],
      ),

      // === SÉRIES: PLUTO TV ===
      const FreeStreamingModel(
        id: 'pluto_ser_1',
        title: 'Viagem ao Desconhecido',
        type: StreamingType.series,
        provider: StreamProvider.plutoTv,
        streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6239ff7b2b00078b43b6/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
        posterUrl: 'https://image.tmdb.org/t/p/w500/49WJfeN0moxb9IPfGn8AIqMGskD.jpg',
        genre: 'Ficção Científica',
        releaseYear: 2023,
        synopsis: 'Cientistas abrem um portal para uma dimensão paralela e descobrem formas de vida inteligentes.',
        episodes: [
          FreeEpisodeModel(
            id: 'pl_s1_e1',
            episodeNumber: 1,
            title: 'A Fenda Quântica',
            streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6239ff7b2b00078b43b6/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
            duration: Duration(minutes: 52),
            synopsis: 'O acelerador de partículas produz uma anomalia sem precedentes no laboratório.',
          ),
          FreeEpisodeModel(
            id: 'pl_s1_e2',
            episodeNumber: 2,
            title: 'O Outro Lado',
            streamUrl: 'https://cfd-v4-service-channel-stitcher-use1-1.prd.pluto.tv/stitch/hls/channel/5f1b6239ff7b2b00078b43b6/master.m3u8?advertisingId=&appName=web&appVersion=unknown&deviceType=web',
            duration: Duration(minutes: 50),
            synopsis: 'A primeira sonda tripulada adentra o portal e envia sinais surpreendentes.',
          ),
        ],
      ),

      // === SÉRIES: PLEX TV ===
      const FreeStreamingModel(
        id: 'plex_ser_1',
        title: 'Mistérios da História Antiga',
        type: StreamingType.series,
        provider: StreamProvider.plexTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
        posterUrl: 'https://image.tmdb.org/t/p/w500/uKvVjHNqB5VmOrdxqAt2V7JMrRI.jpg',
        genre: 'Aventura',
        releaseYear: 2023,
        synopsis: 'Documentários fascinantes sobre civilizações perdidas, pirâmides e monumentos megalíticos.',
        episodes: [
          FreeEpisodeModel(
            id: 'px_s1_e1',
            episodeNumber: 1,
            title: 'As Tumbas Esquecidas do Egito',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
            duration: Duration(minutes: 55),
            synopsis: 'Arqueólogos usam tecnologia de radar para mapear passagens secretas no Vale dos Reis.',
          ),
        ],
      ),

      // === SÉRIES: TUBI TV (Global FAST & VOD CDN - Sem restrição de VPN) ===
      const FreeStreamingModel(
        id: 'tubi_ser_1',
        title: 'Tubi Séries: Arquivos Secretos do Crime',
        type: StreamingType.series,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
        posterUrl: 'https://image.tmdb.org/t/p/w500/ztkUQFLlC19CCMYHW9o1zWhJRNq.jpg',
        genre: 'Suspense',
        releaseYear: 2023,
        synopsis: 'Série documental policial investigando os crimes mais intrigantes, misteriosos e complexos já registrados.',
        episodes: [
          FreeEpisodeModel(
            id: 'tb_s1_e1',
            episodeNumber: 1,
            title: 'O Enigma do Cofre Noturno',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 48),
            synopsis: 'Investigadores reconstituem o roubo milionário a um banco de segurança máxima sem disparar alarmes.',
          ),
          FreeEpisodeModel(
            id: 'tb_s1_e2',
            episodeNumber: 2,
            title: 'Pegadas na Neve',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 50),
            synopsis: 'Um desaparecimento em uma estação de esqui isolada revela segredos de família mantidos por décadas.',
          ),
          FreeEpisodeModel(
            id: 'tb_s1_e3',
            episodeNumber: 3,
            title: 'O Falso Testemunho',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3434',
            duration: Duration(minutes: 46),
            synopsis: 'Peritos forenses utilizam nova tecnologia balística para reexaminar um caso arquivado há vinte anos.',
          ),
        ],
      ),
      const FreeStreamingModel(
        id: 'tubi_ser_2',
        title: 'Tubi Séries: Força Tática 911',
        type: StreamingType.series,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
        posterUrl: 'https://image.tmdb.org/t/p/w500/uKvVjHNqB5VmOrdxqAt2V7JMrRI.jpg',
        genre: 'Ação',
        releaseYear: 2022,
        synopsis: 'Acompanhe as operações intensas e arriscadas de socorristas, policiais e negociadores de crises extremas.',
        episodes: [
          FreeEpisodeModel(
            id: 'tb_s2_e1',
            episodeNumber: 1,
            title: 'Chamado de Emergência: Alerta Máximo',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
            duration: Duration(minutes: 44),
            synopsis: 'Uma perseguição intensa paralisa a rodovia interestadual após um assalto com reféns.',
          ),
          FreeEpisodeModel(
            id: 'tb_s2_e2',
            episodeNumber: 2,
            title: 'Sob Fogo Cruzado',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=3058',
            duration: Duration(minutes: 43),
            synopsis: 'A equipe de resgate entra em uma zona de contenção para salvar vítimas de um desmoronamento estrutural.',
          ),
        ],
      ),
      const FreeStreamingModel(
        id: 'tubi_ser_3',
        title: 'Tubi Séries: Enigmas da Terra e do Cosmos',
        type: StreamingType.series,
        provider: StreamProvider.tubiTv,
        streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
        posterUrl: 'https://image.tmdb.org/t/p/w500/gEU2QniE6E77NI6lCU6MxlNBvIx.jpg',
        genre: 'Ficção Científica',
        releaseYear: 2023,
        synopsis: 'Explorando fenômenos astronômicos impressionantes, buracos negros e mistérios não explicados do planeta Terra.',
        episodes: [
          FreeEpisodeModel(
            id: 'tb_s3_e1',
            episodeNumber: 1,
            title: 'Além do Cinturão de Asteroides',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
            duration: Duration(minutes: 52),
            synopsis: 'Sondas espaciais avançadas registram imagens espetaculares de luas oceânicas geladas.',
          ),
          FreeEpisodeModel(
            id: 'tb_s3_e2',
            episodeNumber: 2,
            title: 'As Profundezas dos Oceanos',
            streamUrl: 'https://stream.ads.ottera.tv/playlist.m3u8?network_id=4647',
            duration: Duration(minutes: 54),
            synopsis: 'Submersíveis exploram fossas abissais e encontram ecossistemas que desafiam as leis biológicas.',
          ),
        ],
      ),
    ];

    _catalog = defaultCatalog.map((item) {
      return item.copyWith(isFavorite: _favoriteIds.contains(item.id));
    }).toList();
  }
}
