import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/audio_equalizer_model.dart';

class AudioEqualizerController extends ChangeNotifier {
  bool _enabled = true;
  String _selectedPresetId = 'flat';
  double _bassBoost = 0.0; // 0.0 até 1.0 (0 a 100%)
  double _virtualizer = 0.0; // Espacialização 3D / Surround (0 a 100%)

  final List<AudioEqualizerBand> _bands = [
    AudioEqualizerBand(index: 0, label: '60 Hz'),
    AudioEqualizerBand(index: 1, label: '230 Hz'),
    AudioEqualizerBand(index: 2, label: '910 Hz'),
    AudioEqualizerBand(index: 3, label: '3.6 kHz'),
    AudioEqualizerBand(index: 4, label: '14 kHz'),
  ];

  bool get enabled => _enabled;
  String get selectedPresetId => _selectedPresetId;
  double get bassBoost => _bassBoost;
  double get virtualizer => _virtualizer;
  List<AudioEqualizerBand> get bands => List.unmodifiable(_bands);
  List<EqualizerPreset> get presets => EqualizerPreset.standardPresets;

  AudioEqualizerController() {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool('eq_enabled') ?? true;
      _selectedPresetId = prefs.getString('eq_preset') ?? 'flat';
      _bassBoost = prefs.getDouble('eq_bass_boost') ?? 0.2;
      _virtualizer = prefs.getDouble('eq_virtualizer') ?? 0.15;

      for (int i = 0; i < _bands.length; i++) {
        final gain = prefs.getDouble('eq_band_$i');
        if (gain != null) {
          _bands[i].gain = gain;
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('eq_enabled', value);
    } catch (_) {}
  }

  Future<void> applyPreset(String presetId) async {
    final preset = EqualizerPreset.standardPresets.firstWhere(
      (p) => p.id == presetId,
      orElse: () => EqualizerPreset.standardPresets.first,
    );
    _selectedPresetId = preset.id;
    for (int i = 0; i < _bands.length && i < preset.gains.length; i++) {
      _bands[i].gain = preset.gains[i];
    }
    notifyListeners();
    _saveBandsAndPreset();
  }

  Future<void> setBandGain(int index, double gain) async {
    if (index >= 0 && index < _bands.length) {
      _bands[index].gain = gain.clamp(-12.0, 12.0);
      _selectedPresetId = 'custom';
      notifyListeners();
      _saveBandsAndPreset();
    }
  }

  Future<void> setBassBoost(double value) async {
    _bassBoost = value.clamp(0.0, 1.0);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('eq_bass_boost', _bassBoost);
    } catch (_) {}
  }

  Future<void> setVirtualizer(double value) async {
    _virtualizer = value.clamp(0.0, 1.0);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('eq_virtualizer', _virtualizer);
    } catch (_) {}
  }

  Future<void> resetToFlat() async {
    await applyPreset('flat');
    _bassBoost = 0.0;
    _virtualizer = 0.0;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('eq_bass_boost', 0.0);
      await prefs.setDouble('eq_virtualizer', 0.0);
    } catch (_) {}
  }

  Future<void> _saveBandsAndPreset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('eq_preset', _selectedPresetId);
      for (int i = 0; i < _bands.length; i++) {
        await prefs.setDouble('eq_band_$i', _bands[i].gain);
      }
    } catch (_) {}
  }
}
