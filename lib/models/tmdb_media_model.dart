class TmdbMediaModel {
  final int id;
  final String title;
  final String? originalTitle;
  final String? posterPath;
  final String? backdropPath;
  final String overview;
  final String releaseDate;
  final double voteAverage;
  final List<String> genres;

  const TmdbMediaModel({
    required this.id,
    required this.title,
    this.originalTitle,
    this.posterPath,
    this.backdropPath,
    this.overview = '',
    this.releaseDate = '',
    this.voteAverage = 0.0,
    this.genres = const [],
  });

  String? getPosterUrl({String size = 'w500'}) {
    if (posterPath == null || posterPath!.isEmpty) return null;
    if (posterPath!.startsWith('http')) return posterPath;
    return 'https://image.tmdb.org/t/p/$size$posterPath';
  }

  String? getBackdropUrl({String size = 'w1280'}) {
    if (backdropPath == null || backdropPath!.isEmpty) return null;
    if (backdropPath!.startsWith('http')) return backdropPath;
    return 'https://image.tmdb.org/t/p/$size$backdropPath';
  }

  int get releaseYear {
    if (releaseDate.length >= 4) {
      return int.tryParse(releaseDate.substring(0, 4)) ?? 2024;
    }
    return 2024;
  }

  factory TmdbMediaModel.fromJson(Map<String, dynamic> json) {
    final title = json['title'] as String? ?? json['name'] as String? ?? 'Sem título';
    final origTitle = json['original_title'] as String? ?? json['original_name'] as String?;
    final date = json['release_date'] as String? ?? json['first_air_date'] as String? ?? '';
    final vote = (json['vote_average'] as num?)?.toDouble() ?? 0.0;

    return TmdbMediaModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: title,
      originalTitle: origTitle,
      posterPath: json['poster_path'] as String?,
      backdropPath: json['backdrop_path'] as String?,
      overview: json['overview'] as String? ?? '',
      releaseDate: date,
      voteAverage: vote,
    );
  }
}
