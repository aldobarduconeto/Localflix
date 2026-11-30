import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/continue_watching_model.dart';
import '../models/media_type.dart';

class ContinueWatchingController extends ChangeNotifier {
  static const String _keyStorage = 'localflix_continue_watching';
  static const int _maxItems = 30;

  List<ContinueWatchingItem> _items = [];

  List<ContinueWatchingItem> get items => List.unmodifiable(_items);

  bool get hasItems => _items.isNotEmpty;

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyStorage);
      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw);
        _items = list
            .map((e) => ContinueWatchingItem.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.lastWatched.compareTo(a.lastWatched));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar ContinueWatchingController: $e');
    }
  }

  ContinueWatchingItem? getItemForMedia(String mediaId) {
    try {
      return _items.firstWhere(
        (it) => it.mediaId == mediaId || it.seriesId == mediaId,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProgress({
    required String mediaId,
    String? seriesId,
    String? episodeId,
    int? seasonNumber,
    int? episodeNumber,
    String? episodeTitle,
    required String title,
    required String subtitle,
    String? posterUrl,
    String? filePath,
    String? streamUrl,
    required MediaType mediaType,
    required Duration position,
    required Duration duration,
  }) async {
    // Se o vídeo foi assistido menos de 5 segundos, ignora
    if (position.inSeconds < 5) return;

    // Chave única para o item: se for série, agrupa pelo seriesId para manter 1 card na Home com o último episódio visto
    final uniqueKey = seriesId != null ? 'series_$seriesId' : 'media_$mediaId';

    // Se assistiu mais de 93% do vídeo, considera concluído e remove da fila de continuar
    if (duration.inSeconds > 0 && (position.inSeconds / duration.inSeconds) > 0.93) {
      await remove(uniqueKey);
      return;
    }

    final newItem = ContinueWatchingItem(
      id: uniqueKey,
      mediaId: mediaId,
      seriesId: seriesId,
      episodeId: episodeId,
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      episodeTitle: episodeTitle,
      title: title,
      subtitle: subtitle,
      posterUrl: posterUrl,
      filePath: filePath,
      streamUrl: streamUrl,
      mediaType: mediaType,
      position: position,
      duration: duration,
      lastWatched: DateTime.now(),
    );

    _items.removeWhere((it) => it.id == uniqueKey);
    _items.insert(0, newItem);

    if (_items.length > _maxItems) {
      _items = _items.sublist(0, _maxItems);
    }

    notifyListeners();
    await _saveToStorage();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((it) => it.id == id || it.mediaId == id || it.seriesId == id);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> clearAll() async {
    _items.clear();
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(_items.map((e) => e.toJson()).toList());
      await prefs.setString(_keyStorage, raw);
    } catch (e) {
      debugPrint('Erro ao persistir ContinueWatching: $e');
    }
  }
}
