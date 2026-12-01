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
                expandedHeight: 280,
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
                                errorBuilder: (_, __, ___) => _buildFallbackHeader(),
                              )
                            : Image.file(
                                File(currentSeries.posterPath!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _buildFallbackHeader(),
                              )
                      else
                        _buildFallbackHeader(),
                      // Vignette Scrim
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.3),
                                Colors.transparent,
                                AppTheme.darkBackground.withValues(alpha: 0.8),
                                AppTheme.darkBackground,
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.0, 0.4, 0.8, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  _buildAppBarIcon(
                    icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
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
                  _buildAppBarIcon(
                    icon: Icon(
                      currentSeries.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: currentSeries.isFavorite ? AppTheme.primaryRed : Colors.white,
                      size: 20,
                    ),
                    tooltip: 'Favorito',
                    onPressed: () => widget.libraryController.toggleSeriesFavorite(currentSeries.id),
                  ),
                  _buildAppBarIcon(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70, size: 20),
                    tooltip: 'Excluir',
                    onPressed: () => _confirmDelete(context, currentSeries),
                  ),
                  const SizedBox(width: 8),
                ],
              ),

              // Series Info & Next Episode Button
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentSeries.title,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (currentSeries.releaseYear > 0)
                            _buildBadge('${currentSeries.releaseYear}'),
                          _buildBadge('${currentSeries.seasons.length} Temporadas'),
                          _buildBadge('${currentSeries.totalEpisodes} Episódios'),
                          _buildBadge(currentSeries.genre, isAccent: true),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Next Episode to Watch
                      if (currentSeries.nextEpisodeToWatch != null) ...[
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryRed,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              elevation: 6,
                              shadowColor: AppTheme.primaryRed.withValues(alpha: 0.5),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 28),
                            label: Text(
                              'Assistir ${currentSeries.nextEpisodeToWatch!.formattedCode}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.3),
                            ),
                            onPressed: () {
                              _playEpisode(context, currentSeries, currentSeries.nextEpisodeToWatch!);
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Synopsis
                      Row(
                        children: [
                          Container(
                            width: 3.5,
                            height: 16,
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Sinopse',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        currentSeries.synopsis.isEmpty ? 'Sem sinopse cadastrada para esta série.' : currentSeries.synopsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          height: 1.6,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Season selector
                      if (seasons.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 3.5,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.accentCyanGradient,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Episódios',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.2,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.cardBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 1,
                                ),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: _selectedSeasonIndex.clamp(0, seasons.length - 1),
                                  dropdownColor: AppTheme.surfaceElevated,
                                  icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.accentCyan),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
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
                        const SizedBox(height: 14),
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
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBackground,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.06),
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _playEpisode(context, currentSeries, episode),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${episode.episodeNumber}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                title: Text(
                                  episode.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Text(
                                  '${episode.formattedCode} • ${AppFormatters.formatDuration(episode.duration)}',
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryRed.withValues(alpha: 0.4),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.play_arrow_rounded, size: 20, color: Colors.white),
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

  Widget _buildFallbackHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1A2634), Color(0xFF10121A)],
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
    );
  }

  Widget _buildAppBarIcon({
    required Widget icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                  width: 1,
                ),
              ),
              child: Center(child: icon),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String label, {bool isAccent = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isAccent ? AppTheme.accentCyan.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: isAccent
            ? Border.all(color: AppTheme.accentCyan.withValues(alpha: 0.6), width: 1)
            : Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isAccent ? AppTheme.accentCyan : AppTheme.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, SeriesModel series) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.surfaceBorder, width: 1),
        ),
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
