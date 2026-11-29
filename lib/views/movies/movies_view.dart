import 'package:flutter/material.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../utils/theme.dart';
import '../../widgets/media_card.dart';
import 'movie_detail_view.dart';

class MoviesView extends StatelessWidget {
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;

  const MoviesView({
    super.key,
    required this.libraryController,
    required this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: libraryController,
      builder: (context, _) {
        final movies = libraryController.filteredMovies;

        if (movies.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.movie_filter_outlined, size: 70, color: Colors.white24),
                const SizedBox(height: 16),
                const Text(
                  'Nenhum filme encontrado',
                  style: TextStyle(fontSize: 18, color: Colors.white70, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Importe filmes em MP4 ou MKV para começar.',
                  style: TextStyle(fontSize: 14, color: Colors.white38),
                ),
              ],
            ),
          );
        }

        final screenWidth = MediaQuery.of(context).size.width;
        final crossAxisCount = screenWidth >= 1200
            ? 6
            : screenWidth >= 900
                ? 5
                : screenWidth >= 600
                    ? 4
                    : 2;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: GridView.builder(
            itemCount: movies.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 0.72,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemBuilder: (context, index) {
              final movie = movies[index];
              return MediaCard(
                width: double.infinity,
                title: movie.title,
                subtitle: '${movie.releaseYear} • ${movie.genre}',
                tag: movie.genre,
                posterUrl: movie.thumbnailPath,
                progress: movie.progress,
                defaultIcon: Icons.movie_outlined,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => MovieDetailView(
                        movie: movie,
                        libraryController: libraryController,
                        videoController: videoController,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
