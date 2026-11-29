import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../models/movie_model.dart';
import '../../utils/formatters.dart';
import '../../utils/theme.dart';
import '../common/edit_metadata_dialog.dart';
import '../player/local_video_player_view.dart';

class MovieDetailView extends StatelessWidget {
  final MovieModel movie;
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;

  const MovieDetailView({
    super.key,
    required this.movie,
    required this.libraryController,
    required this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: CustomScrollView(
        slivers: [
          // Banner / Poster Header
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppTheme.darkBackground,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (movie.thumbnailPath != null && movie.thumbnailPath!.isNotEmpty)
                    movie.thumbnailPath!.startsWith('http')
                        ? Image.network(
                            movie.thumbnailPath!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          )
                        : Image.file(
                            File(movie.thumbnailPath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF2B1B17), Color(0xFF141419)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.movie_creation_outlined,
                          size: 90,
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                  // Gradient shadow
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
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Colors.white70),
                tooltip: 'Editar Informações',
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => EditMetadataDialog(
                      currentTitle: movie.title,
                      currentGenre: movie.genre,
                      currentYear: movie.releaseYear,
                      currentSynopsis: movie.synopsis,
                      onSave: (title, genre, year, synopsis) {
                        libraryController.updateMovieMetadata(
                          movie.id,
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
                  movie.isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: movie.isFavorite ? AppTheme.primaryRed : Colors.white,
                ),
                onPressed: () => libraryController.toggleMovieFavorite(movie.id),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white70),
                onPressed: () => _confirmDelete(context),
              ),
            ],
          ),

          // Movie Details Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    movie.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Metadata Badges (Year, Duration, Genre)
                  Row(
                    children: [
                      _buildBadge('${movie.releaseYear}'),
                      const SizedBox(width: 8),
                      _buildBadge(AppFormatters.formatDuration(movie.duration)),
                      const SizedBox(width: 8),
                      _buildBadge(movie.genre, isRed: true),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Play Button (Assistir or Continuar)
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: Text(
                        movie.progress > 0 && !movie.isCompleted
                            ? 'Continuar de ${AppFormatters.formatDuration(movie.lastPosition)}'
                            : 'Assistir Filme',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        videoController.openMovie(movie);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => LocalVideoPlayerView(videoController: videoController),
                          ),
                        );
                      },
                    ),
                  ),

                  // Progress Bar if started
                  if (movie.progress > 0) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: movie.progress,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryRed),
                      minHeight: 4,
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Synopsis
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
                    movie.synopsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // File Info
                  const Text(
                    'Informações do Arquivo Local',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        _buildFileRow('Caminho:', movie.filePath),
                        const Divider(color: Colors.white10),
                        _buildFileRow('Tamanho:', AppFormatters.formatFileSize(movie.fileSizeBytes)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String label, {bool isRed = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isRed ? AppTheme.primaryRed.withValues(alpha: 0.2) : Colors.white10,
        borderRadius: BorderRadius.circular(4),
        border: isRed ? Border.all(color: AppTheme.primaryRed, width: 0.5) : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isRed ? AppTheme.primaryRed : Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildFileRow(String key, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(key, style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBackground,
        title: const Text('Remover Filme?'),
        content: Text('Deseja remover "${movie.title}" da sua biblioteca? O arquivo original não será excluído do disco.'),
        actions: [
          TextButton(
            child: const Text('Cancelar', style: TextStyle(color: Colors.white60)),
            onPressed: () => Navigator.pop(ctx),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryRed),
            child: const Text('Remover'),
            onPressed: () {
              libraryController.deleteMovie(movie.id);
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
