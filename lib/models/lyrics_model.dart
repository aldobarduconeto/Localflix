class LyricLine {
  final Duration timestamp;
  final String text;

  const LyricLine({
    required this.timestamp,
    required this.text,
  });
}

class SongLyrics {
  final String title;
  final String artist;
  final bool isSynced;
  final List<LyricLine> lines;

  const SongLyrics({
    required this.title,
    required this.artist,
    required this.isSynced,
    required this.lines,
  });

  static SongLyrics parseLrc({
    required String title,
    required String artist,
    required String lrcContent,
  }) {
    final List<LyricLine> parsedLines = [];
    final rawLines = lrcContent.split('\n');
    final regex = RegExp(r'\[(\d{1,2}):(\d{2})[.:,](\d{2,3})\](.*)');

    for (final line in rawLines) {
      final match = regex.firstMatch(line.trim());
      if (match != null) {
        final min = int.tryParse(match.group(1) ?? '0') ?? 0;
        final sec = int.tryParse(match.group(2) ?? '0') ?? 0;
        final msStr = match.group(3) ?? '0';
        final ms = int.tryParse(msStr.padRight(3, '0').substring(0, 3)) ?? 0;
        final text = match.group(4)?.trim() ?? '';

        if (text.isNotEmpty) {
          parsedLines.add(
            LyricLine(
              timestamp: Duration(minutes: min, seconds: sec, milliseconds: ms),
              text: text,
            ),
          );
        }
      }
    }

    parsedLines.sort((a, b) => a.timestamp.compareTo(b.timestamp));

    return SongLyrics(
      title: title,
      artist: artist,
      isSynced: parsedLines.isNotEmpty,
      lines: parsedLines,
    );
  }
}
