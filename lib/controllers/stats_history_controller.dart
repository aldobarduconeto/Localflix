import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_type.dart';
import '../models/playback_stats_model.dart';

class StatsHistoryController extends ChangeNotifier {
  static const String _keyHistory = 'localflix_history';
  static const String _keyStats = 'localflix_stats';

  List<PlaybackHistoryItem> _history = [];
  PlaybackStats _stats = const PlaybackStats();

  List<PlaybackHistoryItem> get history => List.unmodifiable(_history);
  PlaybackStats get stats => _stats;

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final historyJson = prefs.getString(_keyHistory);
      if (historyJson != null) {
        final List<dynamic> list = jsonDecode(historyJson);
        _history = list.map((e) => PlaybackHistoryItem.fromJson(e as Map<String, dynamic>)).toList();
      }

      final statsJson = prefs.getString(_keyStats);
      if (statsJson != null) {
        _stats = PlaybackStats.fromJson(jsonDecode(statsJson));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Erro ao carregar estatísticas e histórico: $e');
    }
  }

  Future<void> recordPlayback({
    required String mediaId,
    required MediaType mediaType,
    required String title,
    required String subtitle,
    required Duration durationPlayed,
  }) async {
    final item = PlaybackHistoryItem(
      id: 'hist_${DateTime.now().millisecondsSinceEpoch}',
      mediaId: mediaId,
      mediaType: mediaType,
      title: title,
      subtitle: subtitle,
      playedAt: DateTime.now(),
      durationPlayed: durationPlayed,
    );

    _history.insert(0, item);
    if (_history.length > 50) {
      _history.removeLast();
    }

    int vSec = _stats.totalVideoSeconds;
    int aSec = _stats.totalAudioSeconds;
    int mCount = _stats.totalMoviesWatched;
    int eCount = _stats.totalEpisodesWatched;
    int sCount = _stats.totalSongsPlayed;

    if (mediaType == MediaType.movie) {
      vSec += durationPlayed.inSeconds;
      mCount++;
    } else if (mediaType == MediaType.series) {
      vSec += durationPlayed.inSeconds;
      eCount++;
    } else if (mediaType == MediaType.music) {
      aSec += durationPlayed.inSeconds;
      sCount++;
    }

    _stats = _stats.copyWith(
      totalVideoSeconds: vSec,
      totalAudioSeconds: aSec,
      totalMoviesWatched: mCount,
      totalEpisodesWatched: eCount,
      totalSongsPlayed: sCount,
    );

    notifyListeners();
    await _saveToStorage();
  }

  Future<void> clearHistory() async {
    _history.clear();
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> resetStats() async {
    _stats = const PlaybackStats();
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyHistory, jsonEncode(_history.map((h) => h.toJson()).toList()));
      await prefs.setString(_keyStats, jsonEncode(_stats.toJson()));
    } catch (e) {
      debugPrint('Erro ao salvar estatísticas: $e');
    }
  }
}
