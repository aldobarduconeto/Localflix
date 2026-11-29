import 'dart:io';
import 'package:flutter/foundation.dart';

class AppReleaseModel {
  final String tagName;
  final String releaseName;
  final String body;
  final DateTime publishedAt;
  final String? downloadUrl;
  final String? assetName;
  final int assetSize;

  const AppReleaseModel({
    required this.tagName,
    required this.releaseName,
    required this.body,
    required this.publishedAt,
    this.downloadUrl,
    this.assetName,
    this.assetSize = 0,
  });

  /// Remove o prefixo 'v' e compara numericamente versões semânticas (ex: 1.0.1 > 1.0.0)
  bool isNewerThan(String currentVersion) {
    try {
      final cleanTag = tagName.replaceAll(RegExp(r'^[vV]'), '').trim();
      final cleanCurrent = currentVersion.replaceAll(RegExp(r'^[vV]'), '').trim();

      final tagParts = cleanTag.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final currentParts = cleanCurrent.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      while (tagParts.length < 3) {
        tagParts.add(0);
      }
      while (currentParts.length < 3) {
        currentParts.add(0);
      }

      for (int i = 0; i < 3; i++) {
        if (tagParts[i] > currentParts[i]) return true;
        if (tagParts[i] < currentParts[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  factory AppReleaseModel.fromJson(Map<String, dynamic> json) {
    final tag = json['tag_name'] as String? ?? 'v1.0.0';
    final name = json['name'] as String? ?? tag;
    final body = json['body'] as String? ?? 'Melhorias de desempenho e correções de bugs.';
    final publishedStr = json['published_at'] as String? ?? DateTime.now().toIso8601String();
    final published = DateTime.tryParse(publishedStr) ?? DateTime.now();

    final assets = json['assets'] as List<dynamic>? ?? [];

    String? foundUrl;
    String? foundName;
    int foundSize = 0;

    // Detecta o arquivo de instalação adequado para o sistema operacional ativo
    if (!kIsWeb) {
      for (final a in assets) {
        if (a is! Map) continue;
        final aName = (a['name'] as String? ?? '').toLowerCase();
        final browserUrl = a['browser_download_url'] as String?;
        final size = (a['size'] as num?)?.toInt() ?? 0;

        if (Platform.isAndroid && aName.endsWith('.apk')) {
          foundUrl = browserUrl;
          foundName = a['name'] as String?;
          foundSize = size;
          break;
        } else if (Platform.isWindows && (aName.endsWith('.exe') || aName.endsWith('.msi'))) {
          foundUrl = browserUrl;
          foundName = a['name'] as String?;
          foundSize = size;
          break;
        } else if (Platform.isMacOS && aName.endsWith('.dmg')) {
          foundUrl = browserUrl;
          foundName = a['name'] as String?;
          foundSize = size;
          break;
        } else if (Platform.isLinux && (aName.endsWith('.deb') || aName.endsWith('.rpm') || aName.endsWith('.flatpak'))) {
          foundUrl = browserUrl;
          foundName = a['name'] as String?;
          foundSize = size;
          break;
        }
      }
    }

    // Se não encontrou ativo exato, pega o link da release no HTML
    if (foundUrl == null && json['html_url'] != null) {
      foundUrl = json['html_url'] as String;
      foundName = 'Página da Release';
    }

    return AppReleaseModel(
      tagName: tag,
      releaseName: name,
      body: body,
      publishedAt: published,
      downloadUrl: foundUrl,
      assetName: foundName,
      assetSize: foundSize,
    );
  }
}
