import 'package:material_ui/material_ui.dart';
import '../../controllers/free_streaming_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/free_streaming_model.dart';
import '../../models/live_channel_model.dart';
import '../../utils/theme.dart';
import '../../widgets/media_card.dart';
import 'free_streaming_detail_view.dart';

class FreeStreamingView extends StatelessWidget {
  final FreeStreamingController streamingController;
  final VideoPlayerControllerService videoController;

  const FreeStreamingView({
    super.key,
    required this.streamingController,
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
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Pluto TV',
                        isSelected: selectedProvider == StreamProvider.plutoTv,
                        color: AppTheme.primaryRed,
                        onTap: () => streamingController.setSelectedProvider(StreamProvider.plutoTv),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Runtime TV',
                        isSelected: selectedProvider == StreamProvider.runtimeTv,
                        color: AppTheme.accentCyan,
                        onTap: () => streamingController.setSelectedProvider(StreamProvider.runtimeTv),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Plex TV',
                        isSelected: selectedProvider == StreamProvider.plexTv,
                        color: const Color(0xFFE5A00D),
                        onTap: () => streamingController.setSelectedProvider(StreamProvider.plexTv),
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: 'Tubi TV',
                        isSelected: selectedProvider == StreamProvider.tubiTv,
                        color: const Color(0xFFFA3200),
                        onTap: () => streamingController.setSelectedProvider(StreamProvider.tubiTv),
                      ),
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
                        label: 'Filmes Grátis',
                        isSelected: selectedType == StreamingType.movie,
                        onTap: () => streamingController.setSelectedType(StreamingType.movie),
                      ),
                      _buildSegmentedTab(
                        label: 'Séries Grátis',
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
                            color: isSel ? Colors.black : AppTheme.textSecondary,
                          ),
                        ),
                        selected: isSel,
                        selectedColor: AppTheme.accentCyan,
                        backgroundColor: AppTheme.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isSel ? AppTheme.accentCyan : Colors.white.withValues(alpha: 0.08),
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

              // Items Grid
              Expanded(
                child: items.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.movie_filter_outlined, size: 60, color: Colors.white24),
                            SizedBox(height: 12),
                            Text('Nenhum título encontrado', style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold)),
                            SizedBox(height: 6),
                            Text('Tente ajustar o gênero ou provedor.', style: TextStyle(color: Colors.white38, fontSize: 13)),
                          ],
                        ),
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
                            subtitle: '${item.provider.displayName} • ${item.genre}',
                            tag: item.isSeries ? 'SÉRIE' : 'FILME',
                            posterUrl: item.posterUrl,
                            defaultIcon: item.isSeries ? Icons.tv_rounded : Icons.local_movies_rounded,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (c) => FreeStreamingDetailView(
                                    item: item,
                                    streamingController: streamingController,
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
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            gradient: isSelected ? AppTheme.primaryGradient : null,
            borderRadius: BorderRadius.circular(9),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.primaryRed.withValues(alpha: 0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : AppTheme.textMuted,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.2) : AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
