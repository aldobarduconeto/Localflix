import 'package:material_ui/material_ui.dart';
import '../../controllers/live_tv_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/live_channel_model.dart';
import '../../services/pluto_website_launcher.dart';
import '../../utils/theme.dart';
import '../../widgets/app_empty_state.dart';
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
                        label: 'TV Aberta',
                        isSelected: selectedProvider == StreamProvider.openTv,
                        color: const Color(0xFF00E676),
                        icon: Icons.live_tv_rounded,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.openTv),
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
                        label: 'FAST TV',
                        isSelected: selectedProvider == StreamProvider.fastTv,
                        color: AppTheme.primaryRed,
                        icon: Icons.tv,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.fastTv),
                      ),
                      const SizedBox(width: 8),
                      _buildProviderFilterChip(
                        label: 'Pluto TV',
                        isSelected: selectedProvider == StreamProvider.plutoTv,
                        color: const Color(0xFFE50914),
                        icon: Icons.ondemand_video_rounded,
                        onTap: () => liveController.setSelectedProvider(StreamProvider.plutoTv),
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
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryRed.withValues(alpha: 0.25),
                        backgroundColor: Colors.white.withValues(alpha: 0.05),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: isSelected
                                ? AppTheme.primaryRed.withValues(alpha: 0.5)
                                : Colors.white.withValues(alpha: 0.06),
                            width: 0.8,
                          ),
                        ),
                        onSelected: (_) => liveController.setSelectedCategory(cat),
                      ),
                    );
                  },
                ),
              ),

              // --- SUB-HEADER STATUS & REFRESH BAR ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Text(
                      '${channels.length} canais transmitindo agora',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    if (liveController.isRefreshing)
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
                        onTap: () => liveController.fetchChannelsFromWeb(forceRefresh: true),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.refresh_rounded, size: 14, color: AppTheme.accentCyan),
                              SizedBox(width: 4),
                              Text(
                                'Atualizar Conteúdo',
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

              // --- CHANNELS LIST WITH REFRESH INDICATOR ---
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.primaryRed,
                  backgroundColor: AppTheme.cardBackground,
                  onRefresh: () => liveController.fetchChannelsFromWeb(forceRefresh: true),
                  child: channels.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          AppEmptyState(
                            icon: Icons.tv_off_rounded,
                            title: 'Nenhum canal encontrado nesta categoria',
                            message: 'Puxe para baixo ou clique em Atualizar para sincronizar.',
                          ),
                        ],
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
                              onTap: () async {
                                if (ch.provider == StreamProvider.plutoTv ||
                                    PlutoWebsiteLauncher.isPlutoUrl(ch.streamUrl)) {
                                  final opened = await PlutoWebsiteLauncher.openOfficialSite(
                                    Navigator.of(context),
                                    title: ch.name,
                                    url: ch.streamUrl,
                                  );
                                  if (context.mounted && !opened) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('A Pluto TV integrada não está disponível nesta plataforma.')),
                                    );
                                  }
                                  return;
                                }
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
                                        ),
                                        child: ch.logoUrl != null && ch.logoUrl!.isNotEmpty
                                            ? ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: Image.network(
                                                  ch.logoUrl!,
                                                  fit: BoxFit.contain,
                                                  cacheWidth: 160,
                                                  errorBuilder: (_, __, ___) => Center(
                                                    child: Icon(
                                                      Icons.live_tv_rounded,
                                                      color: provColor,
                                                      size: 26,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : Center(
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
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryRed,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.primaryRed.withValues(alpha: 0.3),
                                              blurRadius: 6,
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: isSelected ? AppTheme.primaryRedLight : AppTheme.textSecondary),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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
