import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/video_resolution_model.dart';

class HlsVariant {
  final int? width;
  final int height;
  final int bandwidth;
  final String url;

  const HlsVariant({
    this.width,
    required this.height,
    required this.bandwidth,
    required this.url,
  });

  @override
  String toString() => '${height}p ($bandwidth bps) -> $url';
}

class HlsStreamResolver {
  static final RegExp _bandwidthRegex = RegExp(r'BANDWIDTH=(\d+)');
  static final RegExp _resolutionRegex = RegExp(r'RESOLUTION=(\d+)x(\d+)');
  static final Map<String, List<HlsVariant>> _variantCache = {};
  static final Map<String, Future<List<HlsVariant>>> _variantRequests = {};
  static final http.Client _sharedClient = http.Client();

  /// Preserves the provider URL without fabricating device or session parameters.
  static String sanitizeStreamUrl(String rawUrl) {
    // Do not invent platform/session identifiers. Pluto playback is handed off
    // to its official website, which performs its own supported-client checks.
    return rawUrl;
  }

  /// URLs alternativas para tentar quando a principal falha.
  static List<String> fallbackUrls(String url) {
    final out = <String>[];
    // Pluto TV playback must use its official supported player.
    if (url.toLowerCase().contains('pluto.tv')) return out;
    if (url.startsWith('http://')) {
      out.add('https://${url.substring(7)}');
    }
    return out;
  }

  /// Returns playable variants ordered by requested quality, highest first.
  static Future<List<String>> resolveVariantUrls(
    String originalUrl,
    VideoResolution resolution,
  ) async {
    final sanitizedOriginal = sanitizeStreamUrl(originalUrl);
    if (sanitizedOriginal.isEmpty) return const [];

    // Non-HLS sources can only change quality through controls already present in the URL.
    final lower = sanitizedOriginal.toLowerCase();
    final isHls = lower.contains('.m3u8') || lower.contains('hls') || lower.contains('playlist');
    if (!isHls) {
      return [
        resolution == VideoResolution.auto
            ? sanitizedOriginal
            : resolution.applyToStreamUrl(sanitizedOriginal),
      ];
    }

    try {
      var variants = _variantCache[sanitizedOriginal];
      if (variants == null) {
        final request = _variantRequests.putIfAbsent(
          sanitizedOriginal,
          () => _fetchVariants(sanitizedOriginal),
        );
        try {
          variants = await request;
          if (variants.isNotEmpty) {
            _variantCache[sanitizedOriginal] = variants;
            if (_variantCache.length > 64) {
              _variantCache.remove(_variantCache.keys.first);
            }
          }
        } catch (e) {
          debugPrint('Aviso ao resolver variante HLS: $e');
        } finally {
          if (identical(_variantRequests[sanitizedOriginal], request)) {
            _variantRequests.remove(sanitizedOriginal);
          }
        }
      }

      if (variants != null && variants.isNotEmpty) {
        final targetHeight = resolution.height;
        final ordered = targetHeight == null
            ? variants.toList()
            : variants.where((variant) => variant.height <= targetHeight).toList();
        if (ordered.isEmpty) {
          debugPrint(
            'Nenhuma variante HLS respeita o limite de ${targetHeight}p.',
          );
          return const [];
        }
        ordered.sort((a, b) {
          final heightOrder = b.height.compareTo(a.height);
          return heightOrder != 0 ? heightOrder : b.bandwidth.compareTo(a.bandwidth);
        });

        for (final variant in ordered) {
          debugPrint(
            'HlsStreamResolver: tentando variante ${variant.height}p '
            '(${variant.bandwidth} bps) para ${resolution.label}',
          );
        }
        return ordered.map((variant) => sanitizeStreamUrl(variant.url)).toSet().toList();
      }
    } catch (e) {
      debugPrint('HlsStreamResolver: Falha ao obter variantes HLS: $e');
    }

    if (resolution != VideoResolution.auto) {
      debugPrint(
        'Não foi possível confirmar uma variante HLS compatível com ${resolution.label}.',
      );
      return const [];
    }

    return [sanitizedOriginal];
  }

  static Future<List<HlsVariant>> _fetchVariants(String url) async {
    final response = await _sharedClient
        .get(
          Uri.parse(url),
          headers: const {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36',
            'Accept': '*/*',
          },
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200 || !response.body.contains('#EXTM3U')) {
      return const [];
    }
    return _parseMasterPlaylist(url, response.body);
  }

  /// Analisa o conteúdo da playlist master HLS e extrai as variantes com altura/bandwidth
  static List<HlsVariant> _parseMasterPlaylist(String masterUrl, String content) {
    final baseUri = Uri.parse(masterUrl);
    final variants = <HlsVariant>[];
    int? pendingWidth;
    int? pendingHeight;
    var pendingBandwidth = 0;
    var hasPendingVariant = false;

    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.startsWith('#EXT-X-STREAM-INF:')) {
        final bwMatch = _bandwidthRegex.firstMatch(line);
        if (bwMatch != null) {
          pendingBandwidth = int.tryParse(bwMatch.group(1)!) ?? 0;
        } else {
          pendingBandwidth = 0;
        }

        final resMatch = _resolutionRegex.firstMatch(line);
        if (resMatch != null) {
          pendingWidth = int.tryParse(resMatch.group(1)!);
          pendingHeight = int.tryParse(resMatch.group(2)!);
        } else {
          pendingWidth = null;
          if (pendingBandwidth >= 3000000) {
            pendingHeight = 1080;
          } else if (pendingBandwidth >= 1800000) {
            pendingHeight = 720;
          } else if (pendingBandwidth >= 1000000) {
            pendingHeight = 480;
          } else {
            pendingHeight = 360;
          }
        }
        hasPendingVariant = true;
        continue;
      }

      if (!hasPendingVariant || line.isEmpty || line.startsWith('#')) continue;

      var variantUri = baseUri.resolve(line);
      if (baseUri.hasQuery && !variantUri.hasQuery) {
        variantUri = variantUri.replace(query: baseUri.query);
      }
      variants.add(
        HlsVariant(
          width: pendingWidth,
          height: pendingHeight ?? 720,
          bandwidth: pendingBandwidth,
          url: variantUri.toString(),
        ),
      );
      hasPendingVariant = false;
    }

    return variants;
  }
}
