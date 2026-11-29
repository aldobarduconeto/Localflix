import 'package:flutter/material.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../utils/theme.dart';
import '../../widgets/media_card.dart';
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
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.tv_outlined, size: 70, color: Colors.white24),
                const SizedBox(height: 16),
                const Text(
                  'Nenhuma série cadastrada',
                  style: TextStyle(fontSize: 18, color: Colors.white70, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Adicione episódios na aba de importação.',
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
            itemCount: seriesList.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              childAspectRatio: 0.72,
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
