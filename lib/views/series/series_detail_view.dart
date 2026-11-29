import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/series_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../common/edit_metadata_dialog.dart';
import '../player/local_video_player_view.dart';

class SeriesDetailView extends StatefulWidget {
  final SeriesModel series;
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;

  const SeriesDetailView({
    super.key,
    required this.series,
    required this.libraryController,
    required this.videoController,
  });

  @override
  State<SeriesDetailView> createState() => _SeriesDetailViewState();
}

class _SeriesDetailViewState extends State<SeriesDetailView> {
  int _selectedSeasonIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.libraryController,
      builder: (context, _) {
        // Fetch fresh series from library
        final sList = widget.libraryController.seriesList;
        final currentSeries = sList.firstWhere(
          (s) => s.id == widget.series.id,
          orElse: () => widget.series,
        );

        final seasons = currentSeries.seasons;
        final selectedSeason = (seasons.isNotEmpty && _selectedSeasonIndex < seasons.length)
            ? seasons[_selectedSeasonIndex]
            : null;

        return Scaffold(
          backgroundColor: AppTheme.darkBackground,
          body: CustomScrollView(
            slivers: [
              // Banner Header
              SliverAppBar(
                expandedHeight: 260,
                pinned: true,
                backgroundColor: AppTheme.darkBackground,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (currentSeries.posterPath != null && currentSeries.posterPath!.isNotEmpty)
                        currentSeries.posterPath!.startsWith('http')
                            ? Image.network(
                                currentSeries.posterPath!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                              )
                            : Image.file(
                                File(currentSeries.posterPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                              )
                      else
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF1A2634), Color(0xFF141419)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.tv_rounded,
                              size: 90,
                              color: Colors.white.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        height: 100,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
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
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Colors.white70),
                    tooltip: 'Editar Informações',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => EditMetadataDialog(
                          currentTitle: currentSeries.title,
                          currentGenre: currentSeries.genre,
                          currentYear: currentSeries.releaseYear,
                          currentSynopsis: currentSeries.synopsis,
                          onSave: (title, genre, year, synopsis) {
                            widget.libraryController.updateSeriesMetadata(
                              currentSeries.id,
                              title: title,
                              genre: genre,
                              releaseYear: year,
                              synopsis: synopsis,
                            );
                          },
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      currentSeries.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: currentSeries.isFavorite ? AppTheme.primaryRed : Colors.white,
                    ),
                    onPressed: () => widget.libraryController.toggleSeriesFavorite(currentSeries.id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white70),
                    onPressed: () => _confirmDelete(context, currentSeries),
                  ),
                ],
              ),

              // Series Info & Next Episode Button
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentSeries.title,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Row(
                        children: [
                          _buildBadge('${currentSeries.releaseYear}'),
                          const SizedBox(width: 8),
                          _buildBadge('${currentSeries.seasons.length} Temporadas'),
                          const SizedBox(width: 8),
                          _buildBadge('${currentSeries.totalEpisodes} Episódios'),
                          const SizedBox(width: 8),
                          _buildBadge(currentSeries.genre, isAccent: true),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Next Episode to Watch
                      if (currentSeries.nextEpisodeToWatch != null) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryRed,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 28),
                            label: Text(
                              'Assistir ${currentSeries.nextEpisodeToWatch!.formattedCode}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            onPressed: () {
                              _playEpisode(context, currentSeries, currentSeries.nextEpisodeToWatch!);
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Synopsis
                      Text(
                        currentSeries.synopsis,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Season selector Dropdown
                      if (seasons.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Episódios',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.cardBackground,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: _selectedSeasonIndex.clamp(0, seasons.length - 1),
                                  dropdownColor: AppTheme.cardBackground,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                  items: List.generate(seasons.length, (i) {
                                    return DropdownMenuItem(
                                      value: i,
                                      child: Text(seasons[i].title),
                                    );
                                  }),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() => _selectedSeasonIndex = val);
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),

              // Episodes List
              if (selectedSeason != null)
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final episode = selectedSeason.episodes[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _playEpisode(context, currentSeries, episode),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                leading: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceColor,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${episode.episodeNumber}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  episode.title,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                subtitle: Text(
                                  '${episode.formattedCode} • ${AppFormatters.formatDuration(episode.duration)}',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primaryRed,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.play_arrow, size: 20, color: Colors.white),
                                ),
                              ),
                              if (episode.progress > 0)
                                LinearProgressIndicator(
                                  value: episode.progress,
                                  backgroundColor: Colors.white12,
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                                  minHeight: 3,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: selectedSeason.episodes.length,
                  ),
                ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 40),
              ),
            ],
          ),
        );
      },
    );
  }

  void _playEpisode(BuildContext context, SeriesModel series, EpisodeModel episode) {
    widget.videoController.openEpisode(series, episode);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => LocalVideoPlayerView(videoController: widget.videoController),
      ),
    );
  }

  Widget _buildBadge(String label, {bool isAccent = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAccent ? AppTheme.accentCyan.withValues(alpha: 0.2) : Colors.white10,
        borderRadius: BorderRadius.circular(4),
        border: isAccent ? Border.all(color: AppTheme.accentCyan, width: 0.5) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isAccent ? AppTheme.accentCyan : Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, SeriesModel series) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Remover Série?'),
        content: Text('Deseja remover "${series.title}" e todos seus episódios da biblioteca?'),
        actions: [
          TextButton(
            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            child: const Text('Remover'),
            onPressed: () {
              widget.libraryController.deleteSeries(series.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
