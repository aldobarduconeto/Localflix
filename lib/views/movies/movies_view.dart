import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../widgets/media_card.dart';
import '../../widgets/app_empty_state.dart';
import '../library/import_media_view.dart';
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
          final hasMovies = libraryController.movies.isNotEmpty;
          return AppEmptyState(
            icon: Icons.movie_filter_outlined,
            title: hasMovies ? 'Nenhum filme corresponde à busca' : 'Nenhum filme cadastrado',
            message: hasMovies
                ? 'Tente outro termo para encontrar um filme.'
                : 'Importe seus arquivos de vídeo para começar sua biblioteca.',
            action: hasMovies
                ? null
                : ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ImportMediaView(libraryController: libraryController),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Importar filmes'),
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
              childAspectRatio: 0.70,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemBuilder: (context, index) {
              final movie = movies[index];
              return MediaCard(
                width: double.infinity,
                title: movie.title,
                subtitle: movie.releaseYear > 0
                    ? '${movie.releaseYear} • ${movie.genre}'
                    : movie.genre,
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
