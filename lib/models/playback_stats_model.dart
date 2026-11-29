import 'media_type.dart';

class PlaybackHistoryItem {
  final String id;
  final String mediaId;
  final MediaType mediaType;
  final String title;
  final String subtitle;
  final DateTime playedAt;
  final Duration durationPlayed;

  const PlaybackHistoryItem({
    required this.id,
    required this.mediaId,
    required this.mediaType,
    required this.title,
    required this.subtitle,
    required this.playedAt,
    required this.durationPlayed,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mediaId': mediaId,
      'mediaType': mediaType.name,
      'title': title,
      'subtitle': subtitle,
      'playedAt': playedAt.toIso8601String(),
      'durationPlayedMs': durationPlayed.inMilliseconds,
    };
  }

  factory PlaybackHistoryItem.fromJson(Map<String, dynamic> json) {
    return PlaybackHistoryItem(
      id: json['id'] as String,
      mediaId: json['mediaId'] as String,
      mediaType: MediaType.values.firstWhere(
        (e) => e.name == json['mediaType'],
        orElse: () => MediaType.movie,
      ),
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      playedAt: json['playedAt'] != null
          ? (DateTime.tryParse(json['playedAt'] as String) ?? DateTime.now())
          : DateTime.now(),
      durationPlayed: Duration(milliseconds: (json['durationPlayedMs'] as num?)?.toInt() ?? 0),
    );
  }
}

class PlaybackStats {
  final int totalVideoSeconds;
  final int totalAudioSeconds;
  final int totalMoviesWatched;
  final int totalEpisodesWatched;
  final int totalSongsPlayed;

  const PlaybackStats({
    this.totalVideoSeconds = 0,
    this.totalAudioSeconds = 0,
    this.totalMoviesWatched = 0,
    this.totalEpisodesWatched = 0,
    this.totalSongsPlayed = 0,
  });

  Duration get totalVideoDuration => Duration(seconds: totalVideoSeconds);
  Duration get totalAudioDuration => Duration(seconds: totalAudioSeconds);

  PlaybackStats copyWith({
    int? totalVideoSeconds,
    int? totalAudioSeconds,
    int? totalMoviesWatched,
    int? totalEpisodesWatched,
    int? totalSongsPlayed,
  }) {
    return PlaybackStats(
      totalVideoSeconds: totalVideoSeconds ?? this.totalVideoSeconds,
      totalAudioSeconds: totalAudioSeconds ?? this.totalAudioSeconds,
      totalMoviesWatched: totalMoviesWatched ?? this.totalMoviesWatched,
      totalEpisodesWatched: totalEpisodesWatched ?? this.totalEpisodesWatched,
      totalSongsPlayed: totalSongsPlayed ?? this.totalSongsPlayed,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalVideoSeconds': totalVideoSeconds,
      'totalAudioSeconds': totalAudioSeconds,
      'totalMoviesWatched': totalMoviesWatched,
      'totalEpisodesWatched': totalEpisodesWatched,
      'totalSongsPlayed': totalSongsPlayed,
    };
  }

  factory PlaybackStats.fromJson(Map<String, dynamic> json) {
    return PlaybackStats(
      totalVideoSeconds: (json['totalVideoSeconds'] as num?)?.toInt() ?? 0,
      totalAudioSeconds: (json['totalAudioSeconds'] as num?)?.toInt() ?? 0,
      totalMoviesWatched: (json['totalMoviesWatched'] as num?)?.toInt() ?? 0,
      totalEpisodesWatched: (json['totalEpisodesWatched'] as num?)?.toInt() ?? 0,
      totalSongsPlayed: (json['totalSongsPlayed'] as num?)?.toInt() ?? 0,
    );
  }
}
