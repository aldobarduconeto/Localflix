import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:localflix/models/video_resolution_model.dart';
import 'package:localflix/services/hls_stream_resolver.dart';

void main() {
  late HttpServer server;
  late String playlistUrl;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      request.response
        ..headers.contentType = ContentType.text
        ..write(
          '#EXTM3U\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=3500000,RESOLUTION=1920x1080\n1080.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=2100000,RESOLUTION=1280x720\n720.m3u8\n'
          '#EXT-X-STREAM-INF:BANDWIDTH=900000,RESOLUTION=854x480\n480.m3u8\n',
        );
      await request.response.close();
    });
    playlistUrl = 'http://${server.address.address}:${server.port}/master.m3u8';
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('fixed resolution excludes variants above the requested height', () async {
    final urls = await HlsStreamResolver.resolveVariantUrls(
      playlistUrl,
      VideoResolution.hd720p,
    );

    expect(urls, [
      'http://${server.address.address}:${server.port}/720.m3u8',
      'http://${server.address.address}:${server.port}/480.m3u8',
    ]);
  });

  test('fixed resolution has no fallback above its requested height', () async {
    final urls = await HlsStreamResolver.resolveVariantUrls(
      playlistUrl,
      VideoResolution.low360p,
    );

    expect(urls, isEmpty);
  });

  test('auto orders variants from highest to lowest', () async {
    final urls = await HlsStreamResolver.resolveVariantUrls(
      playlistUrl,
      VideoResolution.auto,
    );

    expect(urls, [
      'http://${server.address.address}:${server.port}/1080.m3u8',
      'http://${server.address.address}:${server.port}/720.m3u8',
      'http://${server.address.address}:${server.port}/480.m3u8',
    ]);
  });

  test('does not alter signed single-rendition URLs', () async {
    const url = 'https://cdn.example/video.mp4?token=signed-value';
    final urls = await HlsStreamResolver.resolveVariantUrls(
      url,
      VideoResolution.hd720p,
    );

    expect(urls, [url]);
  });

  test('updates an explicit quality control on a non-HLS URL', () async {
    const url = 'https://cdn.example/video.mp4?quality=auto';
    final urls = await HlsStreamResolver.resolveVariantUrls(
      url,
      VideoResolution.hd720p,
    );

    expect(urls, ['https://cdn.example/video.mp4?quality=720p']);
  });
}
