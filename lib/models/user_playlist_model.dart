class UserPlaylistModel {
  final String id;
  final String name;
  final String? description;
  final String? coverUrl;
  final DateTime createdAt;
  final List<String> songIds;

  const UserPlaylistModel({
    required this.id,
    required this.name,
    this.description,
    this.coverUrl,
    required this.createdAt,
    this.songIds = const [],
  });

  int get trackCount => songIds.length;

  UserPlaylistModel copyWith({
    String? id,
    String? name,
    String? description,
    String? coverUrl,
    DateTime? createdAt,
    List<String>? songIds,
  }) {
    return UserPlaylistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      createdAt: createdAt ?? this.createdAt,
      songIds: songIds ?? this.songIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'coverUrl': coverUrl,
      'createdAt': createdAt.toIso8601String(),
      'songIds': songIds,
    };
  }

  factory UserPlaylistModel.fromJson(Map<String, dynamic> json) {
    return UserPlaylistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      coverUrl: json['coverUrl'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      songIds: (json['songIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }
}
