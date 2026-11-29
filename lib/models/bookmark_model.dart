import 'media_type.dart';

class MediaBookmark {
  final String id;
  final String mediaId;
  final MediaType mediaType;
  final Duration position;
  final String title;
  final String note;
  final DateTime createdAt;

  const MediaBookmark({
    required this.id,
    required this.mediaId,
    required this.mediaType,
    required this.position,
    required this.title,
    this.note = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mediaId': mediaId,
      'mediaType': mediaType.name,
      'positionMs': position.inMilliseconds,
      'title': title,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MediaBookmark.fromJson(Map<String, dynamic> json) {
    return MediaBookmark(
      id: json['id'] as String,
      mediaId: json['mediaId'] as String,
      mediaType: MediaType.values.firstWhere(
        (e) => e.name == json['mediaType'],
        orElse: () => MediaType.movie,
      ),
      position: Duration(milliseconds: (json['positionMs'] as num?)?.toInt() ?? 0),
      title: json['title'] as String? ?? 'Marcador',
      note: json['note'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
