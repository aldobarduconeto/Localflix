enum StreamProvider {
  openTv('TV Aberta', '0xFF00E676'),
  runtimeTv('Runtime TV', '0xFF00E5FF'),
  plexTv('Plex TV', '0xFFE5A00D'),
  tubiTv('Tubi TV', '0xFFFA3200'),
  fastTv('FAST TV', '0xFFE50914'),
  plutoTv('Pluto TV', '0xFFE50914');

  final String displayName;
  final String badgeColorHex;

  const StreamProvider(this.displayName, this.badgeColorHex);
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
    this.description = 'Canal FAST disponível 24h.',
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
      description: json['description'] as String? ?? 'Canal FAST disponível 24h.',
      isFavorite: json['isFavorite'] as bool? ?? false,
    );
  }
}
