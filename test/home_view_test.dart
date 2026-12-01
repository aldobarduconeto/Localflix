import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:localflix/controllers/app_update_controller.dart';
import 'package:localflix/controllers/audio_equalizer_controller.dart';
import 'package:localflix/controllers/audio_player_controller_service.dart';
import 'package:localflix/controllers/bookmark_controller.dart';
import 'package:localflix/controllers/cast_controller.dart';
import 'package:localflix/controllers/continue_watching_controller.dart';
import 'package:localflix/controllers/free_streaming_controller.dart';
import 'package:localflix/controllers/live_tv_controller.dart';
import 'package:localflix/controllers/lyrics_controller.dart';
import 'package:localflix/controllers/media_library_controller.dart';
import 'package:localflix/controllers/online_music_controller.dart';
import 'package:localflix/controllers/permissions_controller.dart';
import 'package:localflix/controllers/sleep_timer_controller.dart';
import 'package:localflix/controllers/stats_history_controller.dart';
import 'package:localflix/controllers/subtitle_controller.dart';
import 'package:localflix/controllers/video_player_controller_service.dart';
import 'package:localflix/controllers/watchlist_controller.dart';
import 'package:localflix/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Renders LocalFlixApp and switches tabs cleanly', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final windowManagerCalls = <MethodCall>[];
    const windowManagerChannel = MethodChannel('window_manager');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      windowManagerChannel,
      (call) async {
        windowManagerCalls.add(call);
        if (call.method == 'isFullScreen') return false;
        if (call.method == 'isMaximized') return false;
        if (call.method == 'getBounds') {
          return {'x': 0.0, 'y': 0.0, 'width': 1280.0, 'height': 800.0};
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(windowManagerChannel, null));

    SharedPreferences.setMockInitialValues({'localflix_welcome_seen_v1': true});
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

    await Future.wait([
      mediaLibraryController.initialize(),
      statsHistoryController.initialize(),
      bookmarkController.initialize(),
      liveTvController.initialize(),
      freeStreamingController.initialize(),
    ]);

    final onlineMusicController = OnlineMusicController();
    final appUpdateController = AppUpdateController();

    final continueWatchingController = ContinueWatchingController();
    final watchlistController = WatchlistController();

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

    await tester.pumpWidget(LocalFlixApp(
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
      appUpdateController: appUpdateController,
      equalizerController: audioEqualizerController,
      castController: castController,
      lyricsController: lyricsController,
      continueWatchingController: continueWatchingController,
      watchlistController: watchlistController,
    ));

    await tester.pumpAndSettle();

    // Verify Tab 0 (Início)
    expect(find.text('Início'), findsWidgets);

    expect(find.byTooltip('Fechar janela'), findsOneWidget);
    expect(find.byTooltip('Minimizar janela'), findsOneWidget);
    expect(find.byTooltip('Maximizar janela'), findsOneWidget);

    await tester.tap(find.byTooltip('Minimizar janela'));
    await tester.pumpAndSettle();
    expect(
      windowManagerCalls.any((call) => call.method == 'minimize'),
      isTrue,
    );

    await tester.tap(find.byTooltip('Maximizar janela'));
    await tester.pumpAndSettle();
    expect(
      windowManagerCalls.any((call) => call.method == 'maximize'),
      isTrue,
    );

    await tester.tap(find.byTooltip('Tela Cheia (F11)'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sair da Tela Cheia (F11)'), findsOneWidget);
    expect(
      windowManagerCalls.any(
        (call) =>
            call.method == 'setFullScreen' &&
            (call.arguments as Map)['isFullScreen'] == true,
      ),
      isTrue,
    );

    // Switch to Tab 1 (Ao Vivo)
    await tester.tap(find.text('Ao Vivo'));
    await tester.pumpAndSettle();
    expect(find.text('Canais Ao Vivo'), findsWidgets);

    // Switch to Tab 2 (Streaming)
    await tester.tap(find.text('Streaming'));
    await tester.pumpAndSettle();
    expect(find.text('Streaming'), findsWidgets);

    // Switch to Tab 3 (Locais)
    await tester.tap(find.text('Locais'));
    await tester.pumpAndSettle();
    expect(find.text('Biblioteca Local'), findsWidgets);

    // Switch to Tab 4 (Músicas)
    await tester.tap(find.text('Músicas'));
    await tester.pumpAndSettle();
    expect(find.text('Músicas'), findsWidgets);

    // Verify Unified Header Search Bar
    final headerSearchField = find.widgetWithText(TextField, 'Buscar mídia...');
    expect(headerSearchField, findsOneWidget);

    await tester.enterText(headerSearchField, 'Sonhos');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify search banner appears
    expect(find.text('Limpar busca'), findsOneWidget);

    // Tap clear search
    await tester.tap(find.text('Limpar busca'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Limpar busca'), findsNothing);
  });

  testWidgets('Renders cleanly on narrow mobile screen without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    SharedPreferences.setMockInitialValues({'localflix_welcome_seen_v1': true});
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

    await Future.wait([
      mediaLibraryController.initialize(),
      statsHistoryController.initialize(),
      bookmarkController.initialize(),
      liveTvController.initialize(),
      freeStreamingController.initialize(),
    ]);

    final onlineMusicController = OnlineMusicController();
    final appUpdateController = AppUpdateController();

    final continueWatchingController = ContinueWatchingController();
    final watchlistController = WatchlistController();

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

    await tester.pumpWidget(LocalFlixApp(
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
      appUpdateController: appUpdateController,
      equalizerController: audioEqualizerController,
      castController: castController,
      lyricsController: lyricsController,
      continueWatchingController: continueWatchingController,
      watchlistController: watchlistController,
    ));

    await tester.pumpAndSettle();

    // Verify Brand Logo on mobile
    expect(find.text('LOCAL'), findsOneWidget);
    expect(find.text('FLIX'), findsOneWidget);

    // Verify compact search field
    final compactSearchField =
        find.widgetWithText(TextField, 'Buscar mídia...');
    expect(compactSearchField, findsOneWidget);

    // Verify more options button is present on mobile
    expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

    // Enter search text on mobile
    await tester.enterText(compactSearchField, 'Ao Vivo');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify no renderflex overflow occurred
    expect(tester.takeException(), isNull);
  });
}
