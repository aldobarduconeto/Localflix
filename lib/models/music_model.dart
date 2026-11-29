class SongModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String filePath;
  final String? coverArtPath;
  final Duration duration;
  final String genre;
  final int? year;
  final int? fileSizeBytes;
  final DateTime dateAdded;
  final bool isFavorite;

  const SongModel({
    required this.id,
    required this.title,
    this.artist = 'Artista Desconhecido',
    this.album = 'Álbum Desconhecido',
    required this.filePath,
    this.coverArtPath,
    this.duration = Duration.zero,
    this.genre = 'Música',
    this.year,
    this.fileSizeBytes,
    required this.dateAdded,
    this.isFavorite = false,
  });

  SongModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? filePath,
    String? coverArtPath,
    Duration? duration,
    String? genre,
    int? year,
    int? fileSizeBytes,
    DateTime? dateAdded,
    bool? isFavorite,
  }) {
    return SongModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      filePath: filePath ?? this.filePath,
      coverArtPath: coverArtPath ?? this.coverArtPath,
      duration: duration ?? this.duration,
      genre: genre ?? this.genre,
      year: year ?? this.year,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      dateAdded: dateAdded ?? this.dateAdded,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'filePath': filePath,
      'coverArtPath': coverArtPath,
      'durationMs': duration.inMilliseconds,
      'genre': genre,
      'year': year,
      'fileSizeBytes': fileSizeBytes,
      'dateAdded': dateAdded.toIso8601String(),
      'isFavorite': isFavorite,
    };
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String? ?? 'Artista Desconhecido',
      album: json['album'] as String? ?? 'Álbum Desconhecido',
      filePath: json['filePath'] as String,
      coverArtPath: json['coverArtPath'] as String?,
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      genre: json['genre'] as String? ?? 'Música',
      year: (json['year'] as num?)?.toInt(),
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt(),
      dateAdded: json['dateAdded'] != null
          ? (DateTime.tryParse(json['dateAdded'] as String) ?? DateTime.now())
          : DateTime.now(),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}

class PlaylistModel {
  final String id;
  final String name;
  final List<String> songIds;
  final DateTime createdAt;

  const PlaylistModel({
    required this.id,
    required this.name,
    this.songIds = const [],
    required this.createdAt,
  });

  PlaylistModel copyWith({
    String? id,
    String? name,
    List<String>? songIds,
    DateTime? createdAt,
  }) {
    return PlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      songIds: songIds ?? this.songIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'songIds': songIds,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      songIds: (json['songIds'] as List<dynamic>? ?? []).cast<String>(),
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
