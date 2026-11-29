import 'package:material_ui/material_ui.dart';

class SubtitleItem {
  final int index;
  final Duration start;
  final Duration end;
  final String text;

  const SubtitleItem({
    required this.index,
    required this.start,
    required this.end,
    required this.text,
  });

  bool isActiveAt(Duration position, {int offsetMs = 0}) {
    final effectivePosition = position - Duration(milliseconds: offsetMs);
    return effectivePosition >= start && effectivePosition <= end;
  }
}

class SubtitleSettings {
  final bool isEnabled;
  final double fontSize;
  final Color textColor;
  final Color backgroundColor;
  final int syncOffsetMs; // Delay or advance subtitles (+/- ms)

  const SubtitleSettings({
    this.isEnabled = true,
    this.fontSize = 18.0,
    this.textColor = Colors.white,
    this.backgroundColor = Colors.black54,
    this.syncOffsetMs = 0,
  });

  SubtitleSettings copyWith({
    bool? isEnabled,
    double? fontSize,
    Color? textColor,
    Color? backgroundColor,
    int? syncOffsetMs,
  }) {
    return SubtitleSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      fontSize: fontSize ?? this.fontSize,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      syncOffsetMs: syncOffsetMs ?? this.syncOffsetMs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isEnabled': isEnabled,
      'fontSize': fontSize,
      'textColor': textColor.toARGB32(),
      'backgroundColor': backgroundColor.toARGB32(),
      'syncOffsetMs': syncOffsetMs,
    };
  }

  factory SubtitleSettings.fromJson(Map<String, dynamic> json) {
    return SubtitleSettings(
      isEnabled: json['isEnabled'] as bool? ?? true,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18.0,
      textColor: json['textColor'] != null ? Color(json['textColor'] as int) : Colors.white,
      backgroundColor: json['backgroundColor'] != null
          ? Color(json['backgroundColor'] as int)
          : Colors.black54,
      syncOffsetMs: json['syncOffsetMs'] as int? ?? 0,
    );
  }
}
