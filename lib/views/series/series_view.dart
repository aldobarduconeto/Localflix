import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../widgets/media_card.dart';
import '../../widgets/app_empty_state.dart';
import '../library/import_media_view.dart';
import 'series_detail_view.dart';

class SeriesView extends StatelessWidget {
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;

  const SeriesView({
    super.key,
    required this.libraryController,
    required this.videoController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: libraryController,
      builder: (context, _) {
        final seriesList = libraryController.filteredSeries;

        if (seriesList.isEmpty) {
          final hasSeries = libraryController.series.isNotEmpty;
          return AppEmptyState(
            icon: Icons.tv_outlined,
            title: hasSeries ? 'Nenhuma série corresponde à busca' : 'Nenhuma série cadastrada',
            message: hasSeries
                ? 'Tente outro termo para encontrar uma série.'
                : 'Importe episódios para organizar sua biblioteca de séries.',
            action: hasSeries
                ? null
                : ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ImportMediaView(libraryController: libraryController),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Importar episódios'),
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
            itemCount: seriesList.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 0.70,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemBuilder: (context, index) {
              final series = seriesList[index];
              return MediaCard(
                width: double.infinity,
                title: series.title,
                subtitle: '${series.seasons.length} Temp • ${series.totalEpisodes} Eps',
                tag: '${series.seasons.length}T',
                posterUrl: series.posterPath,
                defaultIcon: Icons.tv_rounded,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => SeriesDetailView(
                        series: series,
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
