enum StreamProvider {
  plutoTv,
  runtimeTv,
  plexTv,
  tubiTv,
}

extension StreamProviderExtension on StreamProvider {
  String get displayName {
    switch (this) {
      case StreamProvider.plutoTv:
        return 'Pluto TV';
      case StreamProvider.runtimeTv:
        return 'Runtime TV';
      case StreamProvider.plexTv:
        return 'Plex TV';
      case StreamProvider.tubiTv:
        return 'Tubi TV';
    }
  }

  String get badgeColorHex {
    switch (this) {
      case StreamProvider.plutoTv:
        return '0xFFE50914'; // Red
      case StreamProvider.runtimeTv:
        return '0xFF00E5FF'; // Cyan
      case StreamProvider.plexTv:
        return '0xFFE5A00D'; // Amber/Gold Plex
      case StreamProvider.tubiTv:
        return '0xFFFA3200'; // Tubi Red-Orange
    }
  }
}

class LiveChannelModel {
  final String id;
  final String name;
  final String streamUrl;
  final StreamProvider provider;
  final String category;
  final String? logoUrl;
  final String currentProgram;
  final String description;
  final bool isFavorite;

  const LiveChannelModel({
    required this.id,
    required this.name,
    required this.streamUrl,
    required this.provider,
    required this.category,
    this.logoUrl,
    this.currentProgram = 'Transmissão Ao Vivo 24h',
    this.description = 'Canal gratuito FAST disponível sem login.',
    this.isFavorite = false,
  });

  LiveChannelModel copyWith({
    String? id,
    String? name,
    String? streamUrl,
    StreamProvider? provider,
    String? category,
    String? logoUrl,
    String? currentProgram,
    String? description,
    bool? isFavorite,
  }) {
    return LiveChannelModel(
      id: id ?? this.id,
      name: name ?? this.name,
      streamUrl: streamUrl ?? this.streamUrl,
      provider: provider ?? this.provider,
      category: category ?? this.category,
      logoUrl: logoUrl ?? this.logoUrl,
      currentProgram: currentProgram ?? this.currentProgram,
      description: description ?? this.description,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'streamUrl': streamUrl,
      'provider': provider.name,
      'category': category,
      'logoUrl': logoUrl,
      'currentProgram': currentProgram,
      'description': description,
      'isFavorite': isFavorite,
    };
  }

  factory LiveChannelModel.fromJson(Map<String, dynamic> json) {
    return LiveChannelModel(
      id: json['id'] as String,
      name: json['name'] as String,
      streamUrl: json['streamUrl'] as String,
      provider: StreamProvider.values.firstWhere(
        (p) => p.name == json['provider'],
        orElse: () => StreamProvider.plutoTv,
      ),
      category: json['category'] as String? ?? 'Geral',
      logoUrl: json['logoUrl'] as String?,
      currentProgram: json['currentProgram'] as String? ?? 'Transmissão Ao Vivo 24h',
      description: json['description'] as String? ?? 'Canal gratuito FAST disponível sem login.',
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
