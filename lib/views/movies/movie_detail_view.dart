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
            expandedHeight: 300,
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
                            errorBuilder: (_, __, ___) => _buildFallbackHeader(),
                          )
                        : Image.file(
                            File(movie.thumbnailPath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _buildFallbackHeader(),
                          )
                  else
                    _buildFallbackHeader(),
                  // Double Gradient shadow for cinematic fade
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
              _buildAppBarIcon(
                icon: Icon(
                  movie.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: movie.isFavorite ? AppTheme.primaryRed : Colors.white,
                  size: 20,
                ),
                tooltip: 'Favorito',
                onPressed: () => libraryController.toggleMovieFavorite(movie.id),
              ),
              _buildAppBarIcon(
                icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70, size: 20),
                tooltip: 'Excluir',
                onPressed: () => _confirmDelete(context),
              ),
              const SizedBox(width: 8),
            ],
          ),

          // Movie Details Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    movie.title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Metadata Badges (Year, Duration, Genre)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildBadge('${movie.releaseYear}'),
                      _buildBadge(AppFormatters.formatDuration(movie.duration)),
                      _buildBadge(movie.genre, isAccent: true),
                      _buildBadge('HD 1080P'),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Play Button (Assistir or Continuar)
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryRed,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 6,
                        shadowColor: AppTheme.primaryRed.withValues(alpha: 0.5),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 30),
                      label: Text(
                        movie.progress > 0 && !movie.isCompleted
                            ? 'Continuar de ${AppFormatters.formatDuration(movie.lastPosition)}'
                            : 'Assistir Filme',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.3),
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
                    const SizedBox(height: 14),
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: movie.progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Synopsis Header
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
                    movie.synopsis.isEmpty ? 'Sem sinopse cadastrada para este filme.' : movie.synopsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: AppTheme.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // File Info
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
                        'Informações do Arquivo Local',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.cardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.07),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildFileRow('Caminho:', movie.filePath),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(color: Colors.white10),
                        ),
                        _buildFileRow('Tamanho:', AppFormatters.formatFileSize(movie.fileSizeBytes)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2B1519), Color(0xFF10121A)],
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
        color: isAccent ? AppTheme.primaryRed.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: isAccent
            ? Border.all(color: AppTheme.primaryRed.withValues(alpha: 0.6), width: 1)
            : Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isAccent ? Colors.white : AppTheme.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildFileRow(String key, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(key, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12.5, fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12.5),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.surfaceBorder, width: 1),
        ),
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
