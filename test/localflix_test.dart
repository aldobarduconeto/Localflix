import 'package:flutter_test/flutter_test.dart';
import 'package:localflix/controllers/subtitle_controller.dart';
import 'package:localflix/controllers/tmdb_controller.dart';
import 'package:localflix/models/app_release_model.dart';
import 'package:localflix/models/live_channel_model.dart';
import 'package:localflix/models/movie_model.dart';
import 'package:localflix/models/playback_state_model.dart';
import 'package:localflix/models/playback_stats_model.dart';
import 'package:localflix/models/series_model.dart';
import 'package:localflix/models/subtitle_model.dart';
import 'package:localflix/models/video_resolution_model.dart';
import 'package:localflix/utils/formatters.dart';

void main() {
  group('AppFormatters Tests', () {
    test('formatDuration formats zero and small durations correctly', () {
      expect(AppFormatters.formatDuration(Duration.zero), '00:00');
      expect(AppFormatters.formatDuration(const Duration(seconds: 45)), '00:45');
      expect(AppFormatters.formatDuration(const Duration(minutes: 5, seconds: 30)), '05:30');
    });

    test('formatDuration formats hours correctly', () {
      expect(
        AppFormatters.formatDuration(const Duration(hours: 1, minutes: 23, seconds: 45)),
        '01:23:45',
      );
      expect(
        AppFormatters.formatDuration(const Duration(hours: 12, minutes: 0, seconds: 5)),
        '12:00:05',
      );
    });

    test('formatFileSize formats byte sizes correctly', () {
      expect(AppFormatters.formatFileSize(0), 'Tamanho desconhecido');
      expect(AppFormatters.formatFileSize(null), 'Tamanho desconhecido');
      expect(AppFormatters.formatFileSize(512), '512.0 B');
      expect(AppFormatters.formatFileSize(1024), '1.0 KB');
      expect(AppFormatters.formatFileSize(1024 * 1024), '1.0 MB');
      expect(AppFormatters.formatFileSize(1024 * 1024 * 1024 * 2), '2.0 GB');
    });
  });

  group('AppReleaseModel Version Comparison Tests', () {
    test('isNewerThan compares semantic versions correctly', () {
      final releaseV101 = AppReleaseModel(
        tagName: 'v1.0.1',
        releaseName: 'Release 1.0.1',
        body: 'Bug fixes',
        publishedAt: DateTime.now(),
      );

      final releaseV110 = AppReleaseModel(
        tagName: 'v1.1.0',
        releaseName: 'Release 1.1.0',
        body: 'New features',
        publishedAt: DateTime.now(),
      );

      final releaseV200 = AppReleaseModel(
        tagName: 'v2.0.0',
        releaseName: 'Release 2.0.0',
        body: 'Major upgrade',
        publishedAt: DateTime.now(),
      );

      final releaseV100 = AppReleaseModel(
        tagName: 'v1.0.0',
        releaseName: 'Release 1.0.0',
        body: 'Initial',
        publishedAt: DateTime.now(),
      );

      expect(releaseV101.isNewerThan('1.0.0'), isTrue);
      expect(releaseV110.isNewerThan('1.0.1'), isTrue);
      expect(releaseV200.isNewerThan('1.9.9'), isTrue);

      expect(releaseV100.isNewerThan('1.0.0'), isFalse);
      expect(releaseV100.isNewerThan('1.0.1'), isFalse);
      expect(releaseV100.isNewerThan('2.0.0'), isFalse);
    });

    test('fromJson handles empty assets gracefully', () {
      final json = {
        'tag_name': 'v1.0.5',
        'name': 'Update 1.0.5',
        'body': 'Notes',
        'published_at': '2026-11-20T10:00:00Z',
        'assets': <dynamic>[],
        'html_url': 'https://github.com/aldo/localflix/releases/tag/v1.0.5',
      };

      final release = AppReleaseModel.fromJson(json);
      expect(release.tagName, 'v1.0.5');
      expect(release.downloadUrl, 'https://github.com/aldo/localflix/releases/tag/v1.0.5');
      expect(release.isNewerThan('1.0.0'), isTrue);
    });
  });

  group('VideoResolution Tests', () {
    test('applyToStreamUrl leaves auto resolution untouched', () {
      const regularUrl = 'https://example.com/stream.m3u8';
      expect(VideoResolution.auto.applyToStreamUrl(regularUrl), regularUrl);
    });

    test('applyToStreamUrl appends query parameters for specific resolutions', () {
      const regularUrl = 'https://example.com/stream.m3u8';
      final res720 = VideoResolution.hd720p.applyToStreamUrl(regularUrl);
      final res1080 = VideoResolution.fhd1080p.applyToStreamUrl(regularUrl);

      expect(res720, contains('resolution=720p'));
      expect(res720, contains('quality=720p'));

      expect(res1080, contains('resolution=1080p'));
      expect(res1080, contains('quality=1080p'));
    });
  });

  group('PlaybackStateModel Tests', () {
    test('default state has correct defaults', () {
      const state = PlaybackStateModel();
      expect(state.status, PlayerStatus.idle);
      expect(state.isPlaying, isFalse);
      expect(state.position, Duration.zero);
      expect(state.duration, Duration.zero);
      expect(state.playbackSpeed, 1.0);
    });

    test('copyWith updates fields as expected', () {
      const state = PlaybackStateModel();
      final updated = state.copyWith(
        status: PlayerStatus.playing,
        position: const Duration(minutes: 10),
        duration: const Duration(minutes: 60),
        playbackSpeed: 1.5,
      );

      expect(updated.status, PlayerStatus.playing);
      expect(updated.isPlaying, isTrue);
      expect(updated.position, const Duration(minutes: 10));
      expect(updated.duration, const Duration(minutes: 60));
      expect(updated.playbackSpeed, 1.5);
    });
  });

  group('SubtitleItem Tests', () {
    test('isActiveAt calculates correctly', () {
      const sub = SubtitleItem(
        index: 1,
        start: Duration(seconds: 10),
        end: Duration(seconds: 15),
        text: 'Olá mundo!',
      );

      expect(sub.isActiveAt(const Duration(seconds: 9)), isFalse);
      expect(sub.isActiveAt(const Duration(seconds: 10)), isTrue);
      expect(sub.isActiveAt(const Duration(seconds: 12)), isTrue);
      expect(sub.isActiveAt(const Duration(seconds: 15)), isTrue);
      expect(sub.isActiveAt(const Duration(seconds: 16)), isFalse);
    });
  });

  group('StreamProvider Tests', () {
    test('tubiTv provider properties are properly configured', () {
      expect(StreamProvider.tubiTv.displayName, 'Tubi TV');
      expect(StreamProvider.tubiTv.badgeColorHex, '0xFFFA3200');
    });

    test('all providers have valid display names and badge colors', () {
      for (final provider in StreamProvider.values) {
        expect(provider.displayName, isNotEmpty);
        expect(provider.badgeColorHex, startsWith('0xFF'));
      }
    });
  });

  group('MovieModel & SeriesModel Resilience Tests', () {
    test('MovieModel.fromJson parses numbers and invalid dates safely', () {
      final json = {
        'id': 'mov_test_1',
        'title': 'Filme Teste',
        'filePath': '/storage/movie.mp4',
        'durationMs': 120000,
        'lastPositionMs': 60000,
        'releaseYear': 2023,
        'dateAdded': 'invalid-date-format',
      };

      final movie = MovieModel.fromJson(json);
      expect(movie.id, 'mov_test_1');
      expect(movie.title, 'Filme Teste');
      expect(movie.duration, const Duration(minutes: 2));
      expect(movie.lastPosition, const Duration(minutes: 1));
      expect(movie.releaseYear, 2023);
      expect(movie.progress, 0.5);
      expect(movie.isCompleted, isFalse);
    });

    test('SeriesModel.fromJson parses seasons and episodes properly', () {
      final json = {
        'id': 'ser_test_1',
        'title': 'Série Teste',
        'seasons': [
          {
            'seasonNumber': 1,
            'title': 'Temporada 1',
            'episodes': [
              {
                'id': 'ep_1',
                'seriesId': 'ser_test_1',
                'seasonNumber': 1,
                'episodeNumber': 1,
                'title': 'Piloto',
                'filePath': '/storage/ep1.mp4',
                'durationMs': 3000000,
              }
            ],
          }
        ],
      };

      final series = SeriesModel.fromJson(json);
      expect(series.id, 'ser_test_1');
      expect(series.seasons.length, 1);
      expect(series.seasons[0].episodes.length, 1);
      expect(series.seasons[0].episodes[0].title, 'Piloto');
    });

    test('PlaybackStats handles null and numbers safely', () {
      final json = {
        'totalVideoSeconds': 3600,
        'totalAudioSeconds': 1800,
        'totalMoviesWatched': 2,
        'totalEpisodesWatched': 5,
        'totalSongsPlayed': 10,
      };

      final stats = PlaybackStats.fromJson(json);
      expect(stats.totalVideoSeconds, 3600);
      expect(stats.totalAudioDuration, const Duration(minutes: 30));
      expect(stats.totalMoviesWatched, 2);
    });
  });

  group('SubtitleController Parsing Tests', () {
    test('parseSubtitleString parses standard SRT format correctly', () {
      const srt = '''
1
00:00:01,000 --> 00:00:04,000
<i>Bem-vindo ao LocalFlix!</i>

2
00:00:05,500 --> 00:00:09,000
<b>A melhor experiência de streaming local.</b>
''';

      final controller = SubtitleController();
      final success = controller.parseSubtitleString(srt);

      expect(success, isTrue);
      expect(controller.subtitles.length, 2);
      expect(controller.subtitles[0].text, 'Bem-vindo ao LocalFlix!');
      expect(controller.subtitles[0].start, const Duration(seconds: 1));
      expect(controller.subtitles[0].end, const Duration(seconds: 4));
      expect(controller.subtitles[1].text, 'A melhor experiência de streaming local.');

      controller.updatePosition(const Duration(seconds: 2));
      expect(controller.currentSubtitleText, 'Bem-vindo ao LocalFlix!');

      controller.updatePosition(const Duration(seconds: 7));
      expect(controller.currentSubtitleText, 'A melhor experiência de streaming local.');

      controller.updatePosition(const Duration(seconds: 15));
      expect(controller.currentSubtitleText, isNull);
    });
  });

  group('TmdbController Title Cleaner Tests', () {
    test('cleanMediaTitle removes noisy release tags and extension', () {
      final controller = TmdbController();

      expect(
        controller.cleanMediaTitle('Matrix.1999.1080p.BluRay.x264.mp4'),
        'Matrix 1999',
      );

      expect(
        controller.cleanMediaTitle('Stranger.Things.S01E02.720p.WEB-DL.mkv'),
        'Stranger Things',
      );

      expect(
        controller.cleanMediaTitle('Interestelar_Dual_Dublado_1080p.mp4'),
        'Interestelar',
      );
    });
  });
}
