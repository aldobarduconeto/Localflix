import 'live_channel_model.dart';

enum StreamingType {
  movie,
  series,
}

class FreeEpisodeModel {
  final String id;
  final int episodeNumber;
  final String title;
  final String streamUrl;
  final Duration duration;
  final String synopsis;

  const FreeEpisodeModel({
    required this.id,
    required this.episodeNumber,
    required this.title,
    required this.streamUrl,
    this.duration = const Duration(minutes: 45),
    this.synopsis = 'Sem sinopse disponível.',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'episodeNumber': episodeNumber,
      'title': title,
      'streamUrl': streamUrl,
      'durationMs': duration.inMilliseconds,
      'synopsis': synopsis,
    };
  }

  factory FreeEpisodeModel.fromJson(Map<String, dynamic> json) {
    return FreeEpisodeModel(
      id: json['id'] as String,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 1,
      title: json['title'] as String,
      streamUrl: json['streamUrl'] as String,
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      synopsis: json['synopsis'] as String? ?? 'Sem sinopse disponível.',
    );
  }
}

class FreeStreamingModel {
  final String id;
  final String title;
  final StreamingType type;
  final StreamProvider provider;
  final String streamUrl;
  final String? posterUrl;
  final String genre;
  final int releaseYear;
  final Duration duration;
  final String synopsis;
  final List<FreeEpisodeModel> episodes;
  final bool isFavorite;

  const FreeStreamingModel({
    required this.id,
    required this.title,
    required this.type,
    required this.provider,
    required this.streamUrl,
    this.posterUrl,
    this.genre = 'Geral',
    this.releaseYear = 2023,
    this.duration = const Duration(hours: 1, minutes: 30),
    this.synopsis = 'Conteúdo sob demanda gratuito sem necessidade de cadastro ou login.',
    this.episodes = const [],
    this.isFavorite = false,
  });

  bool get isSeries => type == StreamingType.series;

  FreeStreamingModel copyWith({
    String? id,
    String? title,
    StreamingType? type,
    StreamProvider? provider,
    String? streamUrl,
    String? posterUrl,
    String? genre,
    int? releaseYear,
    Duration? duration,
    String? synopsis,
    List<FreeEpisodeModel>? episodes,
    bool? isFavorite,
  }) {
    return FreeStreamingModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      provider: provider ?? this.provider,
      streamUrl: streamUrl ?? this.streamUrl,
      posterUrl: posterUrl ?? this.posterUrl,
      genre: genre ?? this.genre,
      releaseYear: releaseYear ?? this.releaseYear,
      duration: duration ?? this.duration,
      synopsis: synopsis ?? this.synopsis,
      episodes: episodes ?? this.episodes,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type.name,
      'provider': provider.name,
      'streamUrl': streamUrl,
      'posterUrl': posterUrl,
      'genre': genre,
      'releaseYear': releaseYear,
      'durationMs': duration.inMilliseconds,
      'synopsis': synopsis,
      'episodes': episodes.map((e) => e.toJson()).toList(),
      'isFavorite': isFavorite,
    };
  }

  factory FreeStreamingModel.fromJson(Map<String, dynamic> json) {
    return FreeStreamingModel(
      id: json['id'] as String,
      title: json['title'] as String,
      type: StreamingType.values.firstWhere(
        (t) => t.name == json['type'],
        orElse: () => StreamingType.movie,
      ),
      provider: StreamProvider.values.firstWhere(
        (p) => p.name == json['provider'],
        orElse: () => StreamProvider.plutoTv,
      ),
      streamUrl: json['streamUrl'] as String,
      posterUrl: json['posterUrl'] as String?,
      genre: json['genre'] as String? ?? 'Geral',
      releaseYear: (json['releaseYear'] as num?)?.toInt() ?? 2023,
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      synopsis: json['synopsis'] as String? ?? 'Conteúdo sob demanda gratuito.',
      episodes: (json['episodes'] as List<dynamic>? ?? [])
          .map((e) => FreeEpisodeModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
