import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/bookmark_model.dart';
import '../models/media_type.dart';

class BookmarkController extends ChangeNotifier {
  static const String _keyBookmarks = 'localflix_bookmarks';

  List<MediaBookmark> _bookmarks = [];

  List<MediaBookmark> get bookmarks => List.unmodifiable(_bookmarks);

  List<MediaBookmark> getBookmarksForMedia(String mediaId) {
    return _bookmarks.where((b) => b.mediaId == mediaId).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
  }

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_keyBookmarks);
      if (jsonStr != null) {
        final List<dynamic> list = jsonDecode(jsonStr);
        _bookmarks = list.map((e) => MediaBookmark.fromJson(e as Map<String, dynamic>)).toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erro ao carregar marcadores: $e');
    }
  }

  Future<void> addBookmark({
    required String mediaId,
    required MediaType mediaType,
    required Duration position,
    required String title,
    String note = '',
  }) async {
    final bookmark = MediaBookmark(
      id: 'bm_${DateTime.now().millisecondsSinceEpoch}',
      mediaId: mediaId,
      mediaType: mediaType,
      position: position,
      title: title.trim().isNotEmpty ? title : 'Cena salva',
      note: note,
      createdAt: DateTime.now(),
    );

    _bookmarks.add(bookmark);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> deleteBookmark(String id) async {
    _bookmarks.removeWhere((b) => b.id == id);
    notifyListeners();
    await _saveToStorage();
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(_bookmarks.map((b) => b.toJson()).toList());
      await prefs.setString(_keyBookmarks, jsonStr);
    } catch (e) {
      debugPrint('Erro ao salvar marcadores: $e');
    }
  }
}
