class EpisodeModel {
  final String id;
  final String seriesId;
  final int seasonNumber;
  final int episodeNumber;
  final String title;
  final String filePath;
  final String? thumbnailPath;
  final Duration duration;
  final Duration lastPosition;
  final String synopsis;

  const EpisodeModel({
    required this.id,
    required this.seriesId,
    required this.seasonNumber,
    required this.episodeNumber,
    required this.title,
    required this.filePath,
    this.thumbnailPath,
    this.duration = Duration.zero,
    this.lastPosition = Duration.zero,
    this.synopsis = 'Sem sinopse disponível.',
  });

  double get progress {
    if (duration.inSeconds == 0) return 0.0;
    final p = lastPosition.inSeconds / duration.inSeconds;
    return p.clamp(0.0, 1.0);
  }

  bool get isCompleted => progress >= 0.92;

  String get formattedCode => 'T${seasonNumber.toString().padLeft(2, '0')}E${episodeNumber.toString().padLeft(2, '0')}';

  EpisodeModel copyWith({
    String? id,
    String? seriesId,
    int? seasonNumber,
    int? episodeNumber,
    String? title,
    String? filePath,
    String? thumbnailPath,
    Duration? duration,
    Duration? lastPosition,
    String? synopsis,
  }) {
    return EpisodeModel(
      id: id ?? this.id,
      seriesId: seriesId ?? this.seriesId,
      seasonNumber: seasonNumber ?? this.seasonNumber,
      episodeNumber: episodeNumber ?? this.episodeNumber,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      duration: duration ?? this.duration,
      lastPosition: lastPosition ?? this.lastPosition,
      synopsis: synopsis ?? this.synopsis,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seriesId': seriesId,
      'seasonNumber': seasonNumber,
      'episodeNumber': episodeNumber,
      'title': title,
      'filePath': filePath,
      'thumbnailPath': thumbnailPath,
      'durationMs': duration.inMilliseconds,
      'lastPositionMs': lastPosition.inMilliseconds,
      'synopsis': synopsis,
    };
  }

  factory EpisodeModel.fromJson(Map<String, dynamic> json) {
    return EpisodeModel(
      id: json['id'] as String,
      seriesId: json['seriesId'] as String,
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 1,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 1,
      title: json['title'] as String,
      filePath: json['filePath'] as String,
      thumbnailPath: json['thumbnailPath'] as String?,
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      lastPosition: Duration(milliseconds: (json['lastPositionMs'] as num?)?.toInt() ?? 0),
      synopsis: json['synopsis'] as String? ?? 'Sem sinopse disponível.',
    );
  }
}

class SeasonModel {
  final int seasonNumber;
  final String title;
  final List<EpisodeModel> episodes;

  const SeasonModel({
    required this.seasonNumber,
    required this.title,
    required this.episodes,
  });

  Map<String, dynamic> toJson() {
    return {
      'seasonNumber': seasonNumber,
      'title': title,
      'episodes': episodes.map((e) => e.toJson()).toList(),
    };
  }

  factory SeasonModel.fromJson(Map<String, dynamic> json) {
    final sNum = (json['seasonNumber'] as num?)?.toInt() ?? 1;
    return SeasonModel(
      seasonNumber: sNum,
      title: json['title'] as String? ?? 'Temporada $sNum',
      episodes: (json['episodes'] as List<dynamic>? ?? [])
          .map((e) => EpisodeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SeriesModel {
  final String id;
  final String title;
  final String? posterPath;
  final String genre;
  final int releaseYear;
  final String synopsis;
  final List<SeasonModel> seasons;
  final DateTime dateAdded;
  final bool isFavorite;

  const SeriesModel({
    required this.id,
    required this.title,
    this.posterPath,
    this.genre = 'Geral',
    this.releaseYear = 2024,
    this.synopsis = 'Sem sinopse disponível.',
    this.seasons = const [],
    required this.dateAdded,
    this.isFavorite = false,
  });

  int get seasonsCount => seasons.length;
  int get totalEpisodes => seasons.fold(0, (sum, season) => sum + season.episodes.length);
  List<EpisodeModel> get allEpisodes => seasons.expand((s) => s.episodes).toList();
  List<EpisodeModel> get episodes => allEpisodes;

  EpisodeModel? get nextEpisodeToWatch {
    for (final season in seasons) {
      for (final episode in season.episodes) {
        if (!episode.isCompleted) {
          return episode;
        }
      }
    }
    if (seasons.isNotEmpty && seasons.first.episodes.isNotEmpty) {
      return seasons.first.episodes.first;
    }
    return null;
  }

  SeriesModel copyWith({
    String? id,
    String? title,
    String? posterPath,
    String? genre,
    int? releaseYear,
    String? synopsis,
    List<SeasonModel>? seasons,
    DateTime? dateAdded,
    bool? isFavorite,
  }) {
    return SeriesModel(
      id: id ?? this.id,
      title: title ?? this.title,
      posterPath: posterPath ?? this.posterPath,
      genre: genre ?? this.genre,
      releaseYear: releaseYear ?? this.releaseYear,
      synopsis: synopsis ?? this.synopsis,
      seasons: seasons ?? this.seasons,
      dateAdded: dateAdded ?? this.dateAdded,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'posterPath': posterPath,
      'genre': genre,
      'releaseYear': releaseYear,
      'synopsis': synopsis,
      'seasons': seasons.map((s) => s.toJson()).toList(),
      'dateAdded': dateAdded.toIso8601String(),
      'isFavorite': isFavorite,
    };
  }

  factory SeriesModel.fromJson(Map<String, dynamic> json) {
    return SeriesModel(
      id: json['id'] as String,
      title: json['title'] as String,
      posterPath: json['posterPath'] as String?,
      genre: json['genre'] as String? ?? 'Geral',
      releaseYear: (json['releaseYear'] as num?)?.toInt() ?? 2024,
      synopsis: json['synopsis'] as String? ?? 'Sem sinopse disponível.',
      seasons: (json['seasons'] as List<dynamic>? ?? [])
          .map((s) => SeasonModel.fromJson(s as Map<String, dynamic>))
          .toList(),
      dateAdded: json['dateAdded'] != null
          ? (DateTime.tryParse(json['dateAdded'] as String) ?? DateTime.now())
          : DateTime.now(),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
