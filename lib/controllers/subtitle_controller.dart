import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../models/subtitle_model.dart';

class SubtitleController extends ChangeNotifier {
  final List<SubtitleItem> _subtitles = [];
  SubtitleSettings _settings = const SubtitleSettings();
  String? _currentSubtitleText;
  String? _loadedSubtitleFileName;

  List<SubtitleItem> get subtitles => List.unmodifiable(_subtitles);
  SubtitleSettings get settings => _settings;
  String? get currentSubtitleText => _currentSubtitleText;
  String? get loadedSubtitleFileName => _loadedSubtitleFileName;
  bool get hasSubtitles => _subtitles.isNotEmpty;

  void updatePosition(Duration position) {
    if (!_settings.isEnabled || _subtitles.isEmpty) {
      if (_currentSubtitleText != null) {
        _currentSubtitleText = null;
        notifyListeners();
      }
      return;
    }

    String? foundText;
    final posMs = position.inMilliseconds;
    final offset = _settings.syncOffsetMs;
    for (final sub in _subtitles) {
      if (sub.isActiveAt(position, offsetMs: offset)) {
        foundText = sub.text;
        break;
      }
      if (sub.start.inMilliseconds - offset > posMs + 1000) {
        break;
      }
    }

    if (foundText != _currentSubtitleText) {
      _currentSubtitleText = foundText;
      notifyListeners();
    }
  }

  Future<bool> pickAndLoadSubtitleFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['srt', 'vtt', 'txt'],
    );

    if (result == null || result.files.isEmpty || result.files.first.path == null) {
      return false;
    }

    final path = result.files.first.path!;
    _loadedSubtitleFileName = result.files.first.name;
    return await loadFromFile(path);
  }

  Future<bool> loadFromFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;

      String content;
      try {
        content = await file.readAsString(encoding: utf8);
      } catch (_) {
        content = await file.readAsString(encoding: latin1);
      }
      return parseSubtitleString(content);
    } catch (e) {
      debugPrint('Erro ao ler arquivo de legenda: $e');
      return false;
    }
  }

  bool parseSubtitleString(String content) {
    _subtitles.clear();
    final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final blocks = normalized.split(RegExp(r'\n\s*\n'));

    int index = 1;
    for (final block in blocks) {
      final lines = block.trim().split('\n');
      if (lines.length < 2) continue;

      int timeLineIdx = 0;
      if (int.tryParse(lines[0].trim()) != null && lines.length > 2) {
        timeLineIdx = 1;
      }

      final timeMatch = RegExp(r'(\d{2}:\d{2}:\d{2}[,\.]\d{3})\s*-->\s*(\d{2}:\d{2}:\d{2}[,\.]\d{3})')
          .firstMatch(lines[timeLineIdx]);

      if (timeMatch != null) {
        final start = _parseTimestamp(timeMatch.group(1)!);
        final end = _parseTimestamp(timeMatch.group(2)!);
        final textLines = lines.sublist(timeLineIdx + 1).join('\n');

        _subtitles.add(SubtitleItem(
          index: index++,
          start: start,
          end: end,
          text: _cleanSubtitleText(textLines),
        ));
      }
    }

    notifyListeners();
    return _subtitles.isNotEmpty;
  }

  String _cleanSubtitleText(String raw) {
    // Remove HTML-like formatting tags (e.g. <i>, <b>, <font color="...">)
    return raw.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  Duration _parseTimestamp(String raw) {
    final parts = raw.replaceAll(',', '.').split(':');
    if (parts.length != 3) return Duration.zero;

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;
    final secParts = parts[2].split('.');
    final seconds = int.tryParse(secParts[0]) ?? 0;
    final millis = secParts.length > 1 ? (int.tryParse(secParts[1].padRight(3, '0').substring(0, 3)) ?? 0) : 0;

    return Duration(hours: hours, minutes: minutes, seconds: seconds, milliseconds: millis);
  }

  void toggleEnabled() {
    _settings = _settings.copyWith(isEnabled: !_settings.isEnabled);
    if (!_settings.isEnabled) {
      _currentSubtitleText = null;
    }
    notifyListeners();
  }

  void setFontSize(double size) {
    _settings = _settings.copyWith(fontSize: size.clamp(12.0, 32.0));
    notifyListeners();
  }

  void adjustSyncOffset(int deltaMs) {
    _settings = _settings.copyWith(syncOffsetMs: _settings.syncOffsetMs + deltaMs);
    notifyListeners();
  }

  void resetSyncOffset() {
    _settings = _settings.copyWith(syncOffsetMs: 0);
    notifyListeners();
  }

  void clearSubtitles() {
    _subtitles.clear();
    _currentSubtitleText = null;
    _loadedSubtitleFileName = null;
    notifyListeners();
  }
}
