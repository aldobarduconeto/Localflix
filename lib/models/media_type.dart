enum MediaType {
  movie,
  series,
  music,
}

extension MediaTypeExtension on MediaType {
  String get label {
    switch (this) {
      case MediaType.movie:
        return 'Filme';
      case MediaType.series:
        return 'Série';
      case MediaType.music:
        return 'Música';
    }
  }

  String get pluralLabel {
    switch (this) {
      case MediaType.movie:
        return 'Filmes';
      case MediaType.series:
        return 'Séries';
      case MediaType.music:
        return 'Músicas';
    }
  }
}
