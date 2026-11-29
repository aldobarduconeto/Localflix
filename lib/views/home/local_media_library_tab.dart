import 'package:material_ui/material_ui.dart';
import '../../controllers/media_library_controller.dart';
import '../../controllers/video_player_controller_service.dart';
import '../../utils/theme.dart';
import '../movies/movies_view.dart';
import '../series/series_view.dart';

class LocalMediaLibraryTab extends StatefulWidget {
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;

  const LocalMediaLibraryTab({
    super.key,
    required this.libraryController,
    required this.videoController,
  });

  @override
  State<LocalMediaLibraryTab> createState() => _LocalMediaLibraryTabState();
}

class _LocalMediaLibraryTabState extends State<LocalMediaLibraryTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: const Color(0xFF141419),
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.primaryRed,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            tabs: const [
              Tab(text: 'Filmes Locais', icon: Icon(Icons.movie_outlined, size: 20)),
              Tab(text: 'Séries Locais', icon: Icon(Icons.tv_outlined, size: 20)),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              MoviesView(
                libraryController: widget.libraryController,
                videoController: widget.videoController,
              ),
              SeriesView(
                libraryController: widget.libraryController,
                videoController: widget.videoController,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
