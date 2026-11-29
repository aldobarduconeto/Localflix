import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/cast_device_model.dart';

class CastController extends ChangeNotifier {
  bool _isSearching = false;
  CastDevice? _connectedDevice;
  final List<CastDevice> _discoveredDevices = [];

  bool get isSearching => _isSearching;
  CastDevice? get connectedDevice => _connectedDevice;
  bool get isCasting => _connectedDevice != null;
  List<CastDevice> get discoveredDevices => List.unmodifiable(_discoveredDevices);

  CastController() {
    // Carrega dispositivos padrão na rede local simulada
    _populateDefaultDevices();
  }

  void _populateDefaultDevices() {
    _discoveredDevices.addAll([
      const CastDevice(
        id: 'chromecast_living_room',
        name: 'Chromecast Sala de Estar (4K)',
        type: CastDeviceType.chromecast,
        ipAddress: '192.168.1.105',
        port: 8008,
      ),
      const CastDevice(
        id: 'smart_tv_samsung_bedroom',
        name: 'Samsung Crystal UHD (Quarto)',
        type: CastDeviceType.smartTv,
        ipAddress: '192.168.1.112',
        port: 8001,
      ),
      const CastDevice(
        id: 'lg_webos_tv',
        name: 'LG OLED evo (webOS)',
        type: CastDeviceType.smartTv,
        ipAddress: '192.168.1.120',
        port: 3000,
      ),
      const CastDevice(
        id: 'dlna_soundbar',
        name: 'Soundbar Dolby Atmos (DLNA)',
        type: CastDeviceType.dlna,
        ipAddress: '192.168.1.135',
        port: 5000,
      ),
    ]);
  }

  Future<void> searchDevices() async {
    _isSearching = true;
    notifyListeners();

    // Simula escaneamento SSDP / mDNS na rede local
    await Future.delayed(const Duration(milliseconds: 1400));
    _isSearching = false;
    notifyListeners();
  }

  Future<bool> connectToDevice(CastDevice device) async {
    _isSearching = false;
    _connectedDevice = device.copyWith(isConnected: true);
    notifyListeners();
    return true;
  }

  Future<void> disconnect() async {
    _connectedDevice = null;
    notifyListeners();
  }
}
