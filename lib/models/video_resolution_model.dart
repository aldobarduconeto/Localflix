enum VideoResolution {
  auto,
  fhd1080p,
  hd720p,
  sd480p,
  low360p;

  String get label {
    switch (this) {
      case VideoResolution.auto:
        return 'Maior disponível (Recomendado)';
      case VideoResolution.fhd1080p:
        return '1080p Full HD';
      case VideoResolution.hd720p:
        return '720p HD';
      case VideoResolution.sd480p:
        return '480p SD';
      case VideoResolution.low360p:
        return '360p Econômico';
    }
  }

  String get shortLabel {
    switch (this) {
      case VideoResolution.auto:
        return 'MAX';
      case VideoResolution.fhd1080p:
        return '1080p';
      case VideoResolution.hd720p:
        return '720p';
      case VideoResolution.sd480p:
        return '480p';
      case VideoResolution.low360p:
        return '360p';
    }
  }

  String get description {
    switch (this) {
      case VideoResolution.auto:
        return 'Usa a maior resolução disponível no stream';
      case VideoResolution.fhd1080p:
        return 'Melhor fidelidade visual • ~6.0 Mbps';
      case VideoResolution.hd720p:
        return 'Ótimo equilíbrio entre nitidez e buffer • ~3.2 Mbps';
      case VideoResolution.sd480p:
        return 'Economia de franquia de dados móveis • ~1.5 Mbps';
      case VideoResolution.low360p:
        return 'Conexões instáveis ou lentas • ~800 Kbps';
    }
  }

  int? get height {
    switch (this) {
      case VideoResolution.auto:
        return null;
      case VideoResolution.fhd1080p:
        return 1080;
      case VideoResolution.hd720p:
        return 720;
      case VideoResolution.sd480p:
        return 480;
      case VideoResolution.low360p:
        return 360;
    }
  }

  /// Atualiza controles de qualidade já expostos pela URL, sem inventar parâmetros.
  String applyToStreamUrl(String originalUrl) {
    if (this == VideoResolution.auto || originalUrl.isEmpty) {
      return originalUrl;
    }

    try {
      final uri = Uri.parse(originalUrl);
      final queryParams = Map<String, String>.from(uri.queryParameters);
      final normalizedKeys = queryParams.keys.map((key) => key.toLowerCase()).toSet();
      final hasSignature = normalizedKeys.any(
        (key) =>
            key == 'signature' ||
            key == 'sig' ||
            key == 'token' ||
            key == 'auth_key' ||
            key == 'hdnea' ||
            key.startsWith('x-amz-'),
      );
      if (hasSignature) return originalUrl;

      if (normalizedKeys.contains('resolution')) {
        final key = queryParams.keys.firstWhere((key) => key.toLowerCase() == 'resolution');
        queryParams[key] = '${height}p';
      }
      if (normalizedKeys.contains('quality')) {
        final key = queryParams.keys.firstWhere((key) => key.toLowerCase() == 'quality');
        queryParams[key] = shortLabel.toLowerCase();
      }
      if (!normalizedKeys.contains('resolution') && !normalizedKeys.contains('quality')) {
        return originalUrl;
      }

      return uri.replace(queryParameters: queryParams).toString();
    } catch (_) {
      return originalUrl;
    }
  }
}
