import 'package:material_ui/material_ui.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../controllers/watchlist_controller.dart';
import '../../models/free_streaming_model.dart';
import '../../models/live_channel_model.dart';
import '../../services/pluto_website_launcher.dart';
import '../../utils/theme.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/media_card.dart';
import 'free_streaming_detail_view.dart';

class FreeStreamingView extends StatelessWidget {
  final FreeStreamingController streamingController;
  final VideoPlayerControllerService videoController;
  final WatchlistController watchlistController;

  const FreeStreamingView({
    super.key,
    required this.streamingController,
    required this.watchlistController,
    required this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: streamingController,
      builder: (context, _) {
        final items = streamingController.filteredCatalog;
        final selectedType = streamingController.selectedType;
        final selectedProvider = streamingController.selectedProvider;
        final selectedGenre = streamingController.selectedGenre;
        final catalogProviders = streamingController.catalog.map((item) => item.provider).toSet();
        final availableProviders = StreamProvider.values
            .where(catalogProviders.contains)
            .toList();

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          body: Column(
            children: [
              // Provider Filter Row
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.darkBackground,
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                      width: 1,
                    ),
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: 'Todos os Provedores',
                        isSelected: selectedProvider == null,
                        color: Colors.white,
                        onTap: () => streamingController.setSelectedProvider(null),
                      ),
                      for (final provider in availableProviders) ...[
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: provider.displayName,
                          isSelected: selectedProvider == provider,
                          color: Color(int.parse(provider.badgeColorHex.substring(2), radix: 16)),
                          onTap: () => streamingController.setSelectedProvider(provider),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Segmented Type Selector (Todos / Filmes / Séries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      _buildSegmentedTab(
                        label: 'Todos',
                        isSelected: selectedType == null,
                        onTap: () => streamingController.setSelectedType(null),
                      ),
                      _buildSegmentedTab(
                        label: 'Filmes',
                        isSelected: selectedType == StreamingType.movie,
                        onTap: () => streamingController.setSelectedType(StreamingType.movie),
                      ),
                      _buildSegmentedTab(
                        label: 'Séries',
                        isSelected: selectedType == StreamingType.series,
                        onTap: () => streamingController.setSelectedType(StreamingType.series),
                      ),
                    ],
                  ),
                ),
              ),

              // Genres Selector
              SizedBox(
                height: 44,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: streamingController.genres.length,
                  itemBuilder: (ctx, index) {
                    final genre = streamingController.genres[index];
                    final isSel = genre == selectedGenre;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          genre,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                            color: isSel ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                        selected: isSel,
                        selectedColor: AppTheme.primaryRed,
                        backgroundColor: AppTheme.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isSel ? AppTheme.primaryRed : Colors.white.withValues(alpha: 0.08),
                            width: 1,
                          ),
                        ),
                        onSelected: (_) => streamingController.setSelectedGenre(genre),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),

              // Sub-header status & refresh bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${items.length} títulos disponíveis',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (streamingController.isRefreshing)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.accentCyan,
                        ),
                      )
                    else
                      InkWell(
                        onTap: () => streamingController.fetchCatalogFromWeb(
                          forceRefresh: true,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.refresh_rounded, size: 14, color: AppTheme.accentCyan),
                              SizedBox(width: 4),
                              Text(
                                'Atualizar',
                                style: TextStyle(
                                  color: AppTheme.accentCyan,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    InkWell(
                        onTap: () async {
                          final opened = await PlutoWebsiteLauncher.openOfficialSite(
                            Navigator.of(context),
                          );
                          if (!context.mounted || opened) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('A Pluto TV integrada não está disponível nesta plataforma.'),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.open_in_new_rounded, size: 14, color: AppTheme.accentCyan),
                              SizedBox(width: 4),
                              Text(
                                'Abrir Pluto TV no app',
                                style: TextStyle(
                                  color: AppTheme.accentCyan,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Catálogo acessado no site oficial
              Expanded(
                child: items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          AppEmptyState(
                            icon: Icons.movie_filter_outlined,
                            title: 'Nenhum título encontrado',
                            message: 'Explore o catálogo e assista a filmes, séries e canais da Pluto TV nesta tela integrada.',
                          ),
                        ],
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: items.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: MediaQuery.of(context).size.width >= 1200
                              ? 6
                              : MediaQuery.of(context).size.width >= 900
                                  ? 5
                                  : MediaQuery.of(context).size.width >= 600
                                      ? 4
                                      : 2,
                          childAspectRatio: 0.70,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemBuilder: (ctx, index) {
                          final item = items[index];
                          return MediaCard(
                            width: double.infinity,
                            title: item.title,
                            subtitle: [
                              item.provider.displayName,
                              if (item.genre.trim().isNotEmpty) item.genre,
                            ].join(' • '),
                            tag: item.genre.trim().isNotEmpty ? item.genre : item.provider.displayName,
                            posterUrl: item.posterUrl,
                            defaultIcon: item.isSeries ? Icons.tv_rounded : Icons.local_movies_rounded,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (c) => FreeStreamingDetailView(
                                    item: item,
                                    streamingController: streamingController,
                                    watchlistController: watchlistController,
                                    videoController: videoController,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSegmentedTab({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryRed : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.primaryRed.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textSecondary,
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryRed.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryRed.withValues(alpha: 0.45)
                : Colors.white.withValues(alpha: 0.06),
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
