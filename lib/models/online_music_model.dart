class OnlineTrackModel {
  final String id;
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final String streamUrl;
  final Duration duration;
  final String source;
  final bool isFavorite;

  const OnlineTrackModel({
    required this.id,
    required this.title,
    required this.artist,
    this.album = '',
    required this.coverUrl,
    required this.streamUrl,
    this.duration = const Duration(minutes: 3, seconds: 20),
    this.source = 'Spotify Hits',
    this.isFavorite = false,
  });

  OnlineTrackModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    String? coverUrl,
    String? streamUrl,
    Duration? duration,
    String? source,
    bool? isFavorite,
  }) {
    return OnlineTrackModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      coverUrl: coverUrl ?? this.coverUrl,
      streamUrl: streamUrl ?? this.streamUrl,
      duration: duration ?? this.duration,
      source: source ?? this.source,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'coverUrl': coverUrl,
      'streamUrl': streamUrl,
      'durationMs': duration.inMilliseconds,
      'source': source,
      'isFavorite': isFavorite,
    };
  }

  factory OnlineTrackModel.fromJson(Map<String, dynamic> json) {
    return OnlineTrackModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? 'Sem Título',
      artist: json['artist'] is Map ? (json['artist']['name'] ?? 'Artista') : (json['artist'] as String? ?? 'Artista'),
      album: json['album'] is Map ? (json['album']['title'] ?? '') : (json['album'] as String? ?? ''),
      coverUrl: json['coverUrl'] as String? ?? (json['album'] is Map ? json['album']['cover_medium'] ?? '' : ''),
      streamUrl: json['streamUrl'] as String? ?? (json['preview'] as String? ?? ''),
      duration: Duration(
        seconds: json['duration'] is int ? json['duration'] as int : 0,
        milliseconds: json['durationMs'] is int ? json['durationMs'] as int : 0,
      ),
      source: json['source'] as String? ?? 'Spotify Hits',
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}

class OnlinePlaylistModel {
  final String id;
  final String title;
  final String description;
  final String coverUrl;
  final List<OnlineTrackModel> tracks;
  final String creator;

  const OnlinePlaylistModel({
    required this.id,
    required this.title,
    this.description = 'Playlist com os maiores sucessos.',
    required this.coverUrl,
    required this.tracks,
    this.creator = 'Spotify Curadoria',
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'coverUrl': coverUrl,
      'tracks': tracks.map((t) => t.toJson()).toList(),
      'creator': creator,
    };
  }

  factory OnlinePlaylistModel.fromJson(Map<String, dynamic> json) {
    return OnlinePlaylistModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? 'Playlist',
      description: json['description'] as String? ?? '',
      coverUrl: json['coverUrl'] as String? ?? (json['picture_medium'] as String? ?? ''),
      tracks: (json['tracks'] as List<dynamic>? ?? [])
          .map((e) => OnlineTrackModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      creator: json['creator'] as String? ?? 'Spotify Curadoria',
    );
  }
}
