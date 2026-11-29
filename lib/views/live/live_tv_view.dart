import 'package:material_ui/material_ui.dart';
import '../../controllers/live_tv_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/live_channel_model.dart';
import '../../utils/theme.dart';
import '../../widgets/tv_focusable.dart';
import '../player/local_video_player_view.dart';

class LiveTvView extends StatelessWidget {
  final LiveTvController liveController;
  final VideoPlayerControllerService videoController;

  const LiveTvView({
    super.key,
    required this.liveController,
    required this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: liveController,
      builder: (context, _) {
        final channels = liveController.filteredChannels;
        final selectedProvider = liveController.selectedProvider;
        final selectedCat = liveController.selectedCategory;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          body: Column(
            children: [
              // --- PROVIDER FILTER ROW ---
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
                      _buildProviderFilterChip(
                        label: 'Todos os Provedores',
                        isSelected: selectedProvider == null,
                        color: Colors.white,
                        onTap: () => liveController.setSelectedProvider(null),
                      ),
                      const SizedBox(width: 8),
                      _buildProviderFilterChip(
                        label: 'Pluto TV',
                        isSelected: selectedProvider == StreamProvider.plutoTv,
                        color: AppTheme.primaryRed,
                        icon: Icons.tv,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.plutoTv),
                      ),
                      const SizedBox(width: 8),
                      _buildProviderFilterChip(
                        label: 'Runtime TV',
                        isSelected: selectedProvider == StreamProvider.runtimeTv,
                        color: AppTheme.accentCyan,
                        icon: Icons.play_arrow_rounded,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.runtimeTv),
                      ),
                      const SizedBox(width: 8),
                      _buildProviderFilterChip(
                        label: 'Plex TV',
                        isSelected: selectedProvider == StreamProvider.plexTv,
                        color: const Color(0xFFE5A00D),
                        icon: Icons.video_collection_outlined,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.plexTv),
                      ),
                      const SizedBox(width: 8),
                      _buildProviderFilterChip(
                        label: 'Tubi TV',
                        isSelected: selectedProvider == StreamProvider.tubiTv,
                        color: const Color(0xFFFA3200),
                        icon: Icons.movie_filter_outlined,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.tubiTv),
                      ),
                    ],
                  ),
                ),
              ),

              // --- CATEGORY FILTER CHIPS ---
              SizedBox(
                height: 48,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: liveController.categories.length,
                  itemBuilder: (ctx, index) {
                    final cat = liveController.categories[index];
                    final isSelected = cat == selectedCat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          cat,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                            color: isSelected ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryRed,
                        backgroundColor: AppTheme.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppTheme.primaryRed
                                : Colors.white.withValues(alpha: 0.08),
                            width: 1,
                          ),
                        ),
                        onSelected: (_) => liveController.setSelectedCategory(cat),
                      ),
                    );
                  },
                ),
              ),

              // --- CHANNELS LIST ---
              Expanded(
                child: channels.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.tv_off_rounded, size: 60, color: Colors.white24),
                            SizedBox(height: 12),
                            Text(
                              'Nenhum canal encontrado nesta categoria',
                              style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Tente alterar os filtros de provedor ou categoria.',
                              style: TextStyle(color: Colors.white38, fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: channels.length,
                        itemBuilder: (ctx, index) {
                          final ch = channels[index];
                          final provColor = _getProviderColor(ch.provider);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: TvFocusable(
                              onTap: () {
                                videoController.openLiveStream(
                                  title: ch.name,
                                  streamUrl: ch.streamUrl,
                                  subtitle: '${ch.provider.displayName} • ${ch.category}',
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (c) => LocalVideoPlayerView(videoController: videoController),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppTheme.cardBackground,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.07),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      // Channel Avatar / Logo box
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              provColor.withValues(alpha: 0.25),
                                              provColor.withValues(alpha: 0.08),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: provColor.withValues(alpha: 0.45),
                                            width: 1.2,
                                          ),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            Icons.live_tv_rounded,
                                            color: provColor,
                                            size: 26,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),

                                      // Channel Info
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                _buildBadge(ch.provider.displayName, provColor),
                                                const SizedBox(width: 6),
                                                _buildLiveBadge(),
                                              ],
                                            ),
                                            const SizedBox(height: 5),
                                            Text(
                                              ch.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5,
                                                letterSpacing: 0.2,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                const Icon(Icons.play_circle_outline, size: 12, color: AppTheme.accentCyan),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    ch.currentProgram,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: AppTheme.textSecondary,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Action Favorite & Play
                                      IconButton(
                                        icon: Icon(
                                          ch.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                                          color: ch.isFavorite ? Colors.amber : Colors.white30,
                                          size: 24,
                                        ),
                                        onPressed: () => liveController.toggleFavorite(ch.id),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.primaryGradient,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primaryRed.withValues(alpha: 0.45),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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

  Widget _buildProviderFilterChip({
    required String label,
    required bool isSelected,
    required Color color,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: isSelected ? color : AppTheme.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildLiveBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppTheme.primaryRed.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.redAccent,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.redAccent.withValues(alpha: 0.8),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Text(
            'AO VIVO',
            style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 0.4),
          ),
        ],
      ),
    );
  }

  Color _getProviderColor(StreamProvider provider) {
    switch (provider) {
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
