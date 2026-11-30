import 'media_type.dart';

class WatchlistItem {
  final String id;
  final String mediaId;
  final String title;
  final String subtitle;
  final String? posterUrl;
  final MediaType mediaType;
  final DateTime addedAt;
  final String? extraRouteData;

  const WatchlistItem({
    required this.id,
    required this.mediaId,
    required this.title,
    required this.subtitle,
    this.posterUrl,
    required this.mediaType,
    required this.addedAt,
    this.extraRouteData,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'mediaId': mediaId,
      'title': title,
      'subtitle': subtitle,
      'posterUrl': posterUrl,
      'mediaType': mediaType.name,
      'addedAt': addedAt.toIso8601String(),
      'extraRouteData': extraRouteData,
    };
  }

  factory WatchlistItem.fromJson(Map<String, dynamic> json) {
    return WatchlistItem(
      id: json['id'] as String,
      mediaId: json['mediaId'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      posterUrl: json['posterUrl'] as String?,
      mediaType: MediaType.values.firstWhere(
        (m) => m.name == json['mediaType'],
        orElse: () => MediaType.movie,
      ),
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
      extraRouteData: json['extraRouteData'] as String?,
    );
  }
}
