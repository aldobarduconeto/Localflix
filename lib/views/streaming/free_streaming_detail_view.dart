import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/watchlist_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/media_type.dart';
import '../../models/free_streaming_model.dart';
import '../../models/live_channel_model.dart';
import '../../services/pluto_website_launcher.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../player/local_video_player_view.dart';

class FreeStreamingDetailView extends StatefulWidget {
  final FreeStreamingModel item;
  final FreeStreamingController streamingController;
  final WatchlistController watchlistController;
  final VideoPlayerControllerService videoController;

  const FreeStreamingDetailView({
    super.key,
    required this.item,
    required this.streamingController,
    required this.watchlistController,
    required this.videoController,
  });

  @override
  State<FreeStreamingDetailView> createState() => _FreeStreamingDetailViewState();
}

class _FreeStreamingDetailViewState extends State<FreeStreamingDetailView> {
  late FreeStreamingModel item;
  bool _loadingEpisodes = false;
  int? _selectedSeason;

  FreeStreamingController get streamingController => widget.streamingController;
  WatchlistController get watchlistController => widget.watchlistController;
  VideoPlayerControllerService get videoController => widget.videoController;

  @override
  void initState() {
    super.initState();
    item = widget.item;
    _loadEpisodes();
  }

  Future<void> _loadEpisodes() async {
    if (!item.isSeries ||
        item.episodes.isNotEmpty ||
        item.provider == StreamProvider.plutoTv) return;
    setState(() => _loadingEpisodes = true);
    final updated = await streamingController.ensureEpisodes(item);
    if (!mounted) return;
    setState(() {
      item = updated;
      _loadingEpisodes = false;
    });
  }

  List<int> get _seasons {
    final s = item.episodes.map((e) => e.seasonNumber).toSet().toList()..sort();
    return s;
  }

  List<FreeEpisodeModel> get _visibleEpisodes {
    final seasons = _seasons;
    if (seasons.isEmpty) return const [];
    final sel = _selectedSeason ?? seasons.first;
    return item.episodes.where((e) => e.seasonNumber == sel).toList()
      ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));
  }

  Future<void> _play(FreeEpisodeModel? ep) async {
    if (item.provider == StreamProvider.plutoTv) {
      final opened = await PlutoWebsiteLauncher.openOfficialSite(
        Navigator.of(context),
        title: item.title,
        url: item.streamUrl,
      );
      if (!mounted) return;
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A Pluto TV integrada não está disponível nesta plataforma.')),
        );
      }
      return;
    }
    videoController.openFreeStreaming(item, episode: ep);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => LocalVideoPlayerView(videoController: videoController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final providerColor = _getProviderColor(item.provider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: CustomScrollView(
        slivers: [
          // Banner Sliver AppBar
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.darkBackground,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (item.posterUrl != null && item.posterUrl!.isNotEmpty)
                    Image.network(
                      item.posterUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            providerColor.withValues(alpha: 0.3),
                            const Color(0xFF141419),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          item.isSeries ? Icons.tv_rounded : Icons.movie_outlined,
                          size: 90,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: 120,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppTheme.darkBackground.withValues(alpha: 0.8),
                            AppTheme.darkBackground,
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              ListenableBuilder(
                listenable: watchlistController,
                builder: (context, _) {
                  final isSaved = watchlistController.isInWatchlist(item.id);
                  return IconButton(
                    tooltip: isSaved ? 'Remover de Minha Lista' : 'Adicionar a Minha Lista',
                    icon: Icon(
                      isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: isSaved ? AppTheme.accentCyan : Colors.white,
                    ),
                    onPressed: () async {
                      final added = await watchlistController.toggleWatchlist(
                        mediaId: item.id,
                        title: item.title,
                        subtitle: [
                          item.provider.displayName,
                          if (item.genre.trim().isNotEmpty) item.genre,
                        ].join(' • '),
                        posterUrl: item.posterUrl,
                        mediaType: item.isSeries ? MediaType.series : MediaType.movie,
                        extraRouteData: jsonEncode(item.toJson()),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(added ? 'Adicionado a Minha Lista' : 'Removido de Minha Lista'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
              IconButton(
                icon: Icon(
                  item.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: item.isFavorite ? AppTheme.primaryRed : Colors.white,
                ),
                onPressed: () => streamingController.toggleFavorite(item.id),
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badges Row
                  Row(
                    children: [
                      _buildBadge(item.provider.displayName, providerColor),
                      const SizedBox(width: 8),
                      _buildFreeBadge(),
                      if (item.releaseYear > 0) ...[
                        const SizedBox(width: 8),
                        _buildBadge('${item.releaseYear}', Colors.white70),
                      ],
                      if (item.genre.trim().isNotEmpty) ...[
                        const SizedBox(width: 8),
                        _buildBadge(item.genre, AppTheme.accentCyan),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Big Play Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text(
                        item.provider == StreamProvider.plutoTv
                            ? 'Abrir no Pluto TV'
                            : item.isSeries
                            ? (item.episodes.isEmpty ? 'Assistir série' : 'Assistir Episódio ${_visibleEpisodes.isNotEmpty ? _visibleEpisodes.first.episodeNumber : 1}')
                            : 'Assistir Filme Agora',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        if (item.isSeries && item.episodes.isNotEmpty) {
                          _play(_visibleEpisodes.isNotEmpty ? _visibleEpisodes.first : item.episodes.first);
                        } else if (item.isSeries && item.streamUrl.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_loadingEpisodes
                                  ? 'Carregando episódios...'
                                  : 'Nenhum episódio disponível para esta série.'),
                            ),
                          );
                        } else {
                          _play(null);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (item.synopsis.trim().isNotEmpty) ...[
                    const Text(
                      'Sinopse',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.synopsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // Free No-Login Banner
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2836),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: AppTheme.accentCyan, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Conteúdo sob demanda oficial fornecido por ${item.provider.displayName}. Disponível em alta definição.',
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Episodes List (If Series)
                  if (item.isSeries && _loadingEpisodes) ...[
                    const SizedBox(height: 28),
                    const Center(child: CircularProgressIndicator()),
                  ],
                  if (item.isSeries && item.episodes.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Episódios Disponíveis',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          '${_seasons.length} temporada(s) • ${item.episodes.length} episódios',
                          style: const TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final s in _seasons)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('Temporada $s'),
                                selected: (_selectedSeason ?? _seasons.first) == s,
                                onSelected: (_) => setState(() => _selectedSeason = s),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._visibleEpisodes.map((ep) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBackground,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Center(
                                child: Text(
                                  '${ep.episodeNumber}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ),
                            title: Text(ep.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              '${AppFormatters.formatDuration(ep.duration)} • ${ep.synopsis}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: AppTheme.primaryRed,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                            ),
                            onTap: () => _play(ep),
                          ),
                        )),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildFreeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.6), width: 0.8),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.play_circle_outline_rounded, size: 10, color: Colors.greenAccent),
          SizedBox(width: 4),
          Text(
            'ON DEMAND',
            style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Color _getProviderColor(StreamProvider provider) {
    switch (provider) {
      case StreamProvider.openTv:
        return const Color(0xFF00E676);
      case StreamProvider.fastTv:
      case StreamProvider.plutoTv:
        return AppTheme.primaryRed;
      case StreamProvider.runtimeTv:
        return AppTheme.accentCyan;
      case StreamProvider.plexTv:
        return const Color(0xFFE5A00D);
      case StreamProvider.tubiTv:
        return const Color(0xFFFA3200);
    }
  }
}
