import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/online_music_model.dart';

class OnlineMusicController extends ChangeNotifier {
  static final http.Client _sharedClient = http.Client();

  List<OnlinePlaylistModel> _curatedPlaylists = [];
  List<OnlineTrackModel> _searchResults = [];
  List<OnlinePlaylistModel> _searchedPlaylists = [];
  bool _isSearching = false;
  String _currentQuery = '';
  int _searchSessionId = 0;

  List<OnlinePlaylistModel> get curatedPlaylists => List.unmodifiable(_curatedPlaylists);
  List<OnlineTrackModel> get searchResults => List.unmodifiable(_searchResults);
  List<OnlinePlaylistModel> get searchedPlaylists => List.unmodifiable(_searchedPlaylists);
  bool get isSearching => _isSearching;
  String get currentQuery => _currentQuery;

  OnlineMusicController() {
    _loadCuratedSpotifyPlaylists();
  }

  Future<void> search(String query) async {
    final trimmed = query.trim();
    if (_currentQuery == trimmed && _searchResults.isNotEmpty) return;
    _currentQuery = trimmed;
    final sessionId = ++_searchSessionId;

    if (_currentQuery.isEmpty) {
      _searchResults = [];
      _searchedPlaylists = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    // 1. Resposta IMEDIATA (0ms de latência) filtrando o catálogo local/curado
    _filterOfflineCatalog(_currentQuery);
    final q = _currentQuery.toLowerCase();
    _searchedPlaylists = _curatedPlaylists.where((p) {
      return p.title.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q) ||
          p.tracks.any((t) => t.title.toLowerCase().contains(q) || t.artist.toLowerCase().contains(q));
    }).toList();
    _isSearching = true;
    notifyListeners();

    try {
      // 2. Busca assíncrona enriquecida na API com cancelamento de sessões antigas
      final uri = Uri.parse('https://api.deezer.com/search?q=${Uri.encodeComponent(_currentQuery)}&limit=30');
      final response = await _sharedClient.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Accept-Encoding': 'gzip, deflate, br',
          'Connection': 'keep-alive',
        },
      ).timeout(const Duration(seconds: 4));

      // Se outra busca foi iniciada enquanto esta aguardava, descarta resultado desatualizado
      if (sessionId != _searchSessionId) return;

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final List<dynamic> list = data['data'] ?? [];
        if (list.isNotEmpty && sessionId == _searchSessionId) {
          _searchResults = list.map((json) {
            return OnlineTrackModel(
              id: json['id']?.toString() ?? '',
              title: json['title'] as String? ?? 'Sem Título',
              artist: (json['artist'] is Map) ? (json['artist']['name'] ?? 'Artista') : 'Artista',
              album: (json['album'] is Map) ? (json['album']['title'] ?? '') : '',
              coverUrl: (json['album'] is Map) ? (json['album']['cover_medium'] ?? '') : '',
              streamUrl: json['preview'] as String? ?? '',
              duration: Duration(seconds: json['duration'] is int ? json['duration'] as int : 30),
              source: 'Spotify / Deezer Open API',
            );
          }).toList();
        }
      }
    } catch (_) {
      // Mantém os resultados offline já carregados com 0ms de latência
    } finally {
      if (sessionId == _searchSessionId) {
        _isSearching = false;
        notifyListeners();
      }
    }
  }

  void _filterOfflineCatalog(String query) {
    final q = query.toLowerCase();
    final allTracks = <OnlineTrackModel>[];
    for (final pl in _curatedPlaylists) {
      allTracks.addAll(pl.tracks);
    }
    _searchResults = allTracks.where((t) {
      return t.title.toLowerCase().contains(q) ||
          t.artist.toLowerCase().contains(q) ||
          t.album.toLowerCase().contains(q);
    }).toList();
  }

  void _loadCuratedSpotifyPlaylists() {
    _curatedPlaylists = [
      // PLAYLIST 1: Top Brasil (Spotify Hits)
      const OnlinePlaylistModel(
        id: 'spot_pl_top_brasil',
        title: 'Top 50 Brasil (Spotify)',
        description: 'As faixas mais tocadas no Brasil em alta no Spotify.',
        coverUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=500',
        creator: 'Spotify Brasil',
        tracks: [
          OnlineTrackModel(
            id: 'top_br_1',
            title: 'Nosso Quadro',
            artist: 'Ana Castela',
            album: 'Boiadeira Internacional',
            coverUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/05/27/audio_1808fbf07a.mp3?filename=summer-walk-112242.mp3',
            duration: Duration(minutes: 2, seconds: 53),
            source: 'Spotify Top Brasil',
          ),
          OnlineTrackModel(
            id: 'top_br_2',
            title: 'Leão',
            artist: 'Marília Mendonça',
            album: 'Decretos Reais',
            coverUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/03/15/audio_c8b417c822.mp3?filename=chill-abstract-intention-12099.mp3',
            duration: Duration(minutes: 2, seconds: 46),
            source: 'Spotify Top Brasil',
          ),
          OnlineTrackModel(
            id: 'top_br_3',
            title: 'Erro Gostoso',
            artist: 'Simone Mendes',
            album: 'Cintilante',
            coverUrl: 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/01/18/audio_d0a13f69d2.mp3?filename=lofi-study-112191.mp3',
            duration: Duration(minutes: 3, seconds: 08),
            source: 'Spotify Top Brasil',
          ),
          OnlineTrackModel(
            id: 'top_br_4',
            title: 'Lapada Dela',
            artist: 'Menos É Mais & Matheus Fernandes',
            album: 'Confia',
            coverUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/10/14/audio_9939f77cb7.mp3?filename=tuesday-glitch-122413.mp3',
            duration: Duration(minutes: 2, seconds: 35),
            source: 'Spotify Top Brasil',
          ),
        ],
      ),

      // PLAYLIST 2: Today's Top Hits (Spotify Global)
      const OnlinePlaylistModel(
        id: 'spot_pl_top_hits',
        title: "Today's Top Hits (Spotify)",
        description: 'Os maiores lançamentos e hits mundiais do momento.',
        coverUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=500',
        creator: 'Spotify Global',
        tracks: [
          OnlineTrackModel(
            id: 'top_hit_1',
            title: 'Blinding Lights',
            artist: 'The Weeknd',
            album: 'After Hours',
            coverUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/11/06/audio_031804c818.mp3?filename=electronic-future-beats-117997.mp3',
            duration: Duration(minutes: 3, seconds: 20),
            source: "Today's Top Hits",
          ),
          OnlineTrackModel(
            id: 'top_hit_2',
            title: 'As It Was',
            artist: 'Harry Styles',
            album: "Harry's House",
            coverUrl: 'https://images.unsplash.com/photo-1493225457124-a3eb161ffa5f?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/05/27/audio_1808fbf07a.mp3?filename=summer-walk-112242.mp3',
            duration: Duration(minutes: 2, seconds: 47),
            source: "Today's Top Hits",
          ),
          OnlineTrackModel(
            id: 'top_hit_3',
            title: 'Flowers',
            artist: 'Miley Cyrus',
            album: 'Endless Summer Vacation',
            coverUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/03/15/audio_c8b417c822.mp3?filename=chill-abstract-intention-12099.mp3',
            duration: Duration(minutes: 3, seconds: 20),
            source: "Today's Top Hits",
          ),
        ],
      ),

      // PLAYLIST 3: Rock Classics & Anthems
      const OnlinePlaylistModel(
        id: 'spot_pl_rock',
        title: 'Rock Classics (Spotify)',
        description: 'Guitarras lendárias e os maiores hinos do Rock.',
        coverUrl: 'https://images.unsplash.com/photo-1498038432885-c6f3f1b912ee?w=500',
        creator: 'Spotify Rock',
        tracks: [
          OnlineTrackModel(
            id: 'rock_1',
            title: 'Bohemian Rhapsody',
            artist: 'Queen',
            album: 'A Night at the Opera',
            coverUrl: 'https://images.unsplash.com/photo-1498038432885-c6f3f1b912ee?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/01/18/audio_d0a13f69d2.mp3?filename=lofi-study-112191.mp3',
            duration: Duration(minutes: 5, seconds: 55),
            source: 'Spotify Rock',
          ),
          OnlineTrackModel(
            id: 'rock_2',
            title: "Sweet Child O' Mine",
            artist: "Guns N' Roses",
            album: 'Appetite for Destruction',
            coverUrl: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/10/14/audio_9939f77cb7.mp3?filename=tuesday-glitch-122413.mp3',
            duration: Duration(minutes: 5, seconds: 56),
            source: 'Spotify Rock',
          ),
        ],
      ),

      // PLAYLIST 4: Lo-Fi Beats & Chill
      const OnlinePlaylistModel(
        id: 'spot_pl_lofi',
        title: 'Lo-Fi Beats (Foco & Estudo)',
        description: 'Batidas relaxantes e instrumentais para concentração.',
        coverUrl: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?w=500',
        creator: 'Spotify Lo-Fi',
        tracks: [
          OnlineTrackModel(
            id: 'lofi_1',
            title: 'Midnight Coffee & Rain',
            artist: 'Lo-Fi Chilled Beats',
            album: 'Quiet Nights Vol. 1',
            coverUrl: 'https://images.unsplash.com/photo-1518609878373-06d740f60d8b?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/01/18/audio_d0a13f69d2.mp3?filename=lofi-study-112191.mp3',
            duration: Duration(minutes: 2, seconds: 40),
            source: 'Spotify Lo-Fi',
          ),
          OnlineTrackModel(
            id: 'lofi_2',
            title: 'Tokyo Sunset Glow',
            artist: 'Chillhop Beats',
            album: 'Nostalgia',
            coverUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=500',
            streamUrl: 'https://cdn.pixabay.com/download/audio/2022/05/27/audio_1808fbf07a.mp3?filename=summer-walk-112242.mp3',
            duration: Duration(minutes: 3, seconds: 12),
            source: 'Spotify Lo-Fi',
          ),
        ],
      ),
    ];
  }
}
