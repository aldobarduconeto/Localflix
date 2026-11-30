import 'media_type.dart';

class ContinueWatchingItem {
  final String id;
  final String mediaId;
  final String? seriesId;
  final String? episodeId;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? episodeTitle;
  final String title;
  final String subtitle;
  final String? posterUrl;
  final String? filePath;
  final String? streamUrl;
  final MediaType mediaType;
  final Duration position;
  final Duration duration;
  final DateTime lastWatched;

  const ContinueWatchingItem({
    required this.id,
    required this.mediaId,
    this.seriesId,
    this.episodeId,
    this.seasonNumber,
    this.episodeNumber,
    this.episodeTitle,
    required this.title,
    required this.subtitle,
    this.posterUrl,
    this.filePath,
    this.streamUrl,
    required this.mediaType,
    required this.position,
    required this.duration,
    required this.lastWatched,
  });

  double get progressPercentage {
    if (duration.inMilliseconds <= 0) return 0.0;
    final val = position.inMilliseconds / duration.inMilliseconds;
    return val.clamp(0.0, 1.0);
  }

  Duration get remainingTime {
    if (duration <= position) return Duration.zero;
    return duration - position;
  }

  String get formattedRemaining {
    final rem = remainingTime;
    if (rem.inHours > 0) {
      return 'Restam ${rem.inHours}h ${rem.inMinutes.remainder(60)}m';
    }
    return 'Restam ${rem.inMinutes} min';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mediaId': mediaId,
      'seriesId': seriesId,
      'episodeId': episodeId,
      'seasonNumber': seasonNumber,
      'episodeNumber': episodeNumber,
      'episodeTitle': episodeTitle,
      'title': title,
      'subtitle': subtitle,
      'posterUrl': posterUrl,
      'filePath': filePath,
      'streamUrl': streamUrl,
      'mediaType': mediaType.name,
      'positionMs': position.inMilliseconds,
      'durationMs': duration.inMilliseconds,
      'lastWatched': lastWatched.toIso8601String(),
    };
  }

  factory ContinueWatchingItem.fromJson(Map<String, dynamic> json) {
    return ContinueWatchingItem(
      id: json['id'] as String,
      mediaId: json['mediaId'] as String,
      seriesId: json['seriesId'] as String?,
      episodeId: json['episodeId'] as String?,
      seasonNumber: (json['seasonNumber'] as num?)?.toInt(),
      episodeNumber: (json['episodeNumber'] as num?)?.toInt(),
      episodeTitle: json['episodeTitle'] as String?,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      posterUrl: json['posterUrl'] as String?,
      filePath: json['filePath'] as String?,
      streamUrl: json['streamUrl'] as String?,
      mediaType: MediaType.values.firstWhere(
        (m) => m.name == json['mediaType'],
        orElse: () => MediaType.movie,
      ),
      position: Duration(milliseconds: (json['positionMs'] as num?)?.toInt() ?? 0),
      duration: Duration(milliseconds: (json['durationMs'] as num?)?.toInt() ?? 0),
      lastWatched: DateTime.tryParse(json['lastWatched'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
