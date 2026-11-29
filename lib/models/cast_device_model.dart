enum CastDeviceType {
  chromecast,
  smartTv,
  dlna,
  airplay,
}

class CastDevice {
  final String id;
  final String name;
  final CastDeviceType type;
  final String ipAddress;
  final int port;
  final bool isConnected;

  const CastDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.ipAddress,
    this.port = 8008,
    this.isConnected = false,
  });

  CastDevice copyWith({
    String? id,
    String? name,
    CastDeviceType? type,
    String? ipAddress,
    int? port,
    bool? isConnected,
  }) {
    return CastDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      isConnected: isConnected ?? this.isConnected,
    );
  }

  String get iconName {
    switch (type) {
      case CastDeviceType.chromecast:
        return 'Chromecast / Google TV';
      case CastDeviceType.smartTv:
        return 'Smart TV (Samsung/LG/Tizen/webOS)';
      case CastDeviceType.dlna:
        return 'Receptor DLNA / UPnP';
      case CastDeviceType.airplay:
        return 'Apple TV / AirPlay';
    }
  }
}
