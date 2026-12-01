import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../views/streaming/pluto_website_view.dart';

/// Opens official Pluto TV pages in the app's embedded native WebView.
class PlutoWebsiteLauncher {
  PlutoWebsiteLauncher._();

  static const String websiteUrl = 'https://pluto.tv/';

  static String vodUrl(String id, {required bool isSeries}) =>
      'https://pluto.tv/on-demand/${isSeries ? 'series' : 'movies'}/$id/details';

  static String liveChannelUrl(String id) => 'https://pluto.tv/live-tv/$id';

  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform != TargetPlatform.fuchsia;

  static bool isPlutoUrl(String? url) =>
      url?.toLowerCase().contains('pluto.tv') ?? false;

  static Future<bool> openOfficialSite(
    NavigatorState navigator, {
    String title = 'Pluto TV',
    String? url,
  }) async {
    if (!isSupportedPlatform) return false;
    final requestedUrl = Uri.tryParse(url ?? websiteUrl);
    final initialUrl = requestedUrl != null &&
            requestedUrl.scheme == 'https' &&
            (requestedUrl.host == 'pluto.tv' ||
                requestedUrl.host == 'www.pluto.tv')
        ? requestedUrl.toString()
        : websiteUrl;
    unawaited(navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PlutoWebsiteView(title: title, initialUrl: initialUrl),
      ),
    ));
    return true;
  }
}
