import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_type.dart';
import '../models/watchlist_model.dart';

class WatchlistController extends ChangeNotifier {
  static const String _keyStorage = 'localflix_watchlist';

  List<WatchlistItem> _items = [];

  List<WatchlistItem> get items => List.unmodifiable(_items);

  bool get hasItems => _items.isNotEmpty;

  bool isInWatchlist(String mediaId) {
    return _items.any((it) => it.mediaId == mediaId || it.id == mediaId);
  }

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyStorage);
      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw);
        _items = list
            .map((e) => WatchlistItem.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erro ao inicializar WatchlistController: $e');
    }
  }

  Future<bool> toggleWatchlist({
    required String mediaId,
    required String title,
    required String subtitle,
    String? posterUrl,
    required MediaType mediaType,
    String? extraRouteData,
  }) async {
    final exists = isInWatchlist(mediaId);
    if (exists) {
      _items.removeWhere((it) => it.mediaId == mediaId || it.id == mediaId);
      notifyListeners();
      await _saveToStorage();
      return false; // removido
    } else {
      final item = WatchlistItem(
        id: 'wl_${DateTime.now().millisecondsSinceEpoch}',
        mediaId: mediaId,
        title: title,
        subtitle: subtitle,
        posterUrl: posterUrl,
        mediaType: mediaType,
        addedAt: DateTime.now(),
        extraRouteData: extraRouteData,
      );
      _items.insert(0, item);
      notifyListeners();
      await _saveToStorage();
      return true; // adicionado
    }
  }

  Future<void> remove(String mediaId) async {
    _items.removeWhere((it) => it.mediaId == mediaId || it.id == mediaId);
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
      debugPrint('Erro ao persistir Watchlist: $e');
    }
  }
}
