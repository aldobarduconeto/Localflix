import 'dart:ui';
import 'dart:io';
import 'package:fvp/fvp.dart' as fvp;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'controllers/app_update_controller.dart';
import 'controllers/audio_equalizer_controller.dart';
import 'controllers/audio_player_controller_service.dart';
import 'controllers/bookmark_controller.dart';
import 'controllers/cast_controller.dart';
import 'controllers/continue_watching_controller.dart';
import 'controllers/free_streaming_controller.dart';
import 'controllers/live_tv_controller.dart';
import 'controllers/lyrics_controller.dart';
import 'controllers/media_library_controller.dart';
import 'controllers/online_music_controller.dart';
import 'controllers/permissions_controller.dart';
import 'controllers/sleep_timer_controller.dart';
import 'controllers/stats_history_controller.dart';
import 'controllers/subtitle_controller.dart';
import 'controllers/tmdb_controller.dart';
import 'controllers/video_player_controller_service.dart';
import 'controllers/watchlist_controller.dart';
import 'utils/theme.dart';
import 'views/home/home_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize native video player engine (libmdk/ffmpeg) across desktop platforms
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    fvp.registerWith();
  }

  // Set system UI style (dark status bar / navigation bar)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0F0F12),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize MVC Controllers in parallel for optimal cold startup performance
  final mediaLibraryController = MediaLibraryController();
  final statsHistoryController = StatsHistoryController();
  final bookmarkController = BookmarkController();
  final permissionsController = PermissionsController();
  final subtitleController = SubtitleController();
  final sleepTimerController = SleepTimerController();
  final audioEqualizerController = AudioEqualizerController();
  final castController = CastController();
  final lyricsController = LyricsController();
  final liveTvController = LiveTvController();
  final freeStreamingController = FreeStreamingController();
  final continueWatchingController = ContinueWatchingController();
  final watchlistController = WatchlistController();

  await Future.wait([
    mediaLibraryController.initialize(),
    statsHistoryController.initialize(),
    bookmarkController.initialize(),
    liveTvController.initialize(),
    freeStreamingController.initialize(),
    continueWatchingController.initialize(),
    watchlistController.initialize(),
  ]);

  final onlineMusicController = OnlineMusicController();
  final tmdbController = TmdbController();
  final appUpdateController = AppUpdateController();

  // Enriquecimento automático TMDB em segundo plano sem travar inicialização
  tmdbController.autoEnrichStreaming(freeStreamingController);

  final videoPlayerController = VideoPlayerControllerService(
    libraryController: mediaLibraryController,
    subtitleController: subtitleController,
    statsController: statsHistoryController,
    sleepTimerController: sleepTimerController,
    continueWatchingController: continueWatchingController,
  );

  final audioPlayerController = AudioPlayerControllerService(
    statsController: statsHistoryController,
    sleepTimerController: sleepTimerController,
  );

  runApp(LocalFlixApp(
    libraryController: mediaLibraryController,
    videoController: videoPlayerController,
    audioController: audioPlayerController,
    statsController: statsHistoryController,
    bookmarkController: bookmarkController,
    permissionsController: permissionsController,
    subtitleController: subtitleController,
    sleepTimerController: sleepTimerController,
    liveController: liveTvController,
    streamingController: freeStreamingController,
    onlineMusicController: onlineMusicController,
    tmdbController: tmdbController,
    appUpdateController: appUpdateController,
    equalizerController: audioEqualizerController,
    castController: castController,
    lyricsController: lyricsController,
    continueWatchingController: continueWatchingController,
    watchlistController: watchlistController,
  ));
}

class LocalFlixApp extends StatelessWidget {
  final MediaLibraryController libraryController;
  final VideoPlayerControllerService videoController;
  final AudioPlayerControllerService audioController;
  final StatsHistoryController statsController;
  final BookmarkController bookmarkController;
  final PermissionsController permissionsController;
  final SubtitleController subtitleController;
  final SleepTimerController sleepTimerController;
  final LiveTvController liveController;
  final FreeStreamingController streamingController;
  final OnlineMusicController onlineMusicController;
  final TmdbController tmdbController;
  final AppUpdateController appUpdateController;
  final AudioEqualizerController equalizerController;
  final CastController castController;
  final LyricsController lyricsController;
  final ContinueWatchingController continueWatchingController;
  final WatchlistController watchlistController;

  const LocalFlixApp({
    super.key,
    required this.libraryController,
    required this.videoController,
    required this.audioController,
    required this.statsController,
    required this.bookmarkController,
    required this.permissionsController,
    required this.subtitleController,
    required this.sleepTimerController,
    required this.liveController,
    required this.streamingController,
    required this.onlineMusicController,
    required this.tmdbController,
    required this.appUpdateController,
    required this.equalizerController,
    required this.castController,
    required this.lyricsController,
    required this.continueWatchingController,
    required this.watchlistController,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LocalFlix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.trackpad,
          PointerDeviceKind.stylus,
        },
      ),
      home: HomeView(
        libraryController: libraryController,
        videoController: videoController,
        audioController: audioController,
        statsController: statsController,
        bookmarkController: bookmarkController,
        permissionsController: permissionsController,
        liveController: liveController,
        streamingController: streamingController,
        onlineMusicController: onlineMusicController,
        tmdbController: tmdbController,
        appUpdateController: appUpdateController,
        equalizerController: equalizerController,
        castController: castController,
        lyricsController: lyricsController,
        continueWatchingController: continueWatchingController,
        watchlistController: watchlistController,
      ),
    );
  }
}
