class MovieModel {
  final String id;
  final String title;
  final String filePath;
  final String? thumbnailPath;
  final Duration duration;
  final Duration lastPosition;
  final String genre;
  final int releaseYear;
  final String synopsis;
  final int? fileSizeBytes;
  final DateTime dateAdded;
  final bool isFavorite;

  const MovieModel({
    required this.id,
    required this.title,
    required this.filePath,
    this.thumbnailPath,
    this.duration = Duration.zero,
    this.lastPosition = Duration.zero,
    this.genre = 'Geral',
    this.releaseYear = 2024,
    this.synopsis = 'Sem sinopse disponível.',
    this.fileSizeBytes,
    required this.dateAdded,
    this.isFavorite = false,
  });

  double get progress {
    if (duration.inSeconds == 0) return 0.0;
    final p = lastPosition.inSeconds / duration.inSeconds;
    return p.clamp(0.0, 1.0);
  }

  bool get isCompleted => progress >= 0.92;

  String get formattedDuration {
    if (duration == Duration.zero) return 'Duração N/D';
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  MovieModel copyWith({
    String? id,
    String? title,
    String? filePath,
    String? thumbnailPath,
    Duration? duration,
    Duration? lastPosition,
    String? genre,
    int? releaseYear,
    String? synopsis,
    int? fileSizeBytes,
    DateTime? dateAdded,
    bool? isFavorite,
  }) {
    return MovieModel(
      id: id ?? this.id,
      title: title ?? this.title,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      duration: duration ?? this.duration,
      lastPosition: lastPosition ?? this.lastPosition,
      genre: genre ?? this.genre,
      releaseYear: releaseYear ?? this.releaseYear,
      synopsis: synopsis ?? this.synopsis,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      dateAdded: dateAdded ?? this.dateAdded,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'filePath': filePath,
      'thumbnailPath': thumbnailPath,
      'durationMs': duration.inMilliseconds,
      'lastPositionMs': lastPosition.inMilliseconds,
      'genre': genre,
      'releaseYear': releaseYear,
      'synopsis': synopsis,
      'fileSizeBytes': fileSizeBytes,
      'dateAdded': dateAdded.toIso8601String(),
      'isFavorite': isFavorite,
    };
  }

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id'] as String,
      title: json['title'] as String,
      filePath: json['filePath'] as String,
      thumbnailPath: json['thumbnailPath'] as String?,
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      lastPosition: Duration(milliseconds: (json['lastPositionMs'] as num?)?.toInt() ?? 0),
      genre: json['genre'] as String? ?? 'Geral',
      releaseYear: (json['releaseYear'] as num?)?.toInt() ?? 2024,
      synopsis: json['synopsis'] as String? ?? 'Sem sinopse disponível.',
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      dateAdded: json['dateAdded'] != null
          ? (DateTime.tryParse(json['dateAdded'] as String) ?? DateTime.now())
          : DateTime.now(),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
