import 'package:flutter/foundation.dart';
import '../models/lyrics_model.dart';

class LyricsController extends ChangeNotifier {
  bool _isLoading = false;
  SongLyrics? _currentLyrics;
  int _currentLineIndex = 0;

  bool get isLoading => _isLoading;
  SongLyrics? get currentLyrics => _currentLyrics;
  int get currentLineIndex => _currentLineIndex;
  bool get hasLyrics => _currentLyrics != null && _currentLyrics!.lines.isNotEmpty;

  Future<void> fetchLyrics({
    required String trackTitle,
    required String artist,
  }) async {
    _isLoading = true;
    notifyListeners();

    // Simulação ou busca online em base aberta / cache
    await Future.delayed(const Duration(milliseconds: 300));

    final sampleLrc = _generateSmartLrc(trackTitle, artist);
    _currentLyrics = SongLyrics.parseLrc(
      title: trackTitle,
      artist: artist,
      lrcContent: sampleLrc,
    );
    _currentLineIndex = 0;
    _isLoading = false;
    notifyListeners();
  }

  void updatePosition(Duration position) {
    if (_currentLyrics == null || _currentLyrics!.lines.isEmpty) return;

    final lines = _currentLyrics!.lines;
    int index = 0;
    for (int i = 0; i < lines.length; i++) {
      if (position >= lines[i].timestamp) {
        index = i;
      } else {
        break;
      }
    }

    if (index != _currentLineIndex) {
      _currentLineIndex = index;
      notifyListeners();
    }
  }

  void clearLyrics() {
    _currentLyrics = null;
    _currentLineIndex = 0;
    notifyListeners();
  }

  String _generateSmartLrc(String title, String artist) {
    return '''
[00:02.00]♪ $title ♪
[00:08.50]Interpretado por $artist
[00:15.20]A música começa a ecoar pelo ar...
[00:22.00]Sentindo a vibração e o ritmo no peito
[00:29.80]Cada acorde traz uma memória inesquecível
[00:38.10]Deixa o som te levar além do horizonte
[00:46.50]No compasso certo da melodia perfeita
[00:54.00]As notas flutuam como estrelas na noite
[01:02.30]E no refrão tudo se transforma em magia
[01:10.00]♪ Solo instrumental em alta fidelidade ♪
[01:25.50]Ouvindo cada detalhe em 320k Lossless
[01:35.00]Com LocalFlix a música nunca para!
''';
  }
}
