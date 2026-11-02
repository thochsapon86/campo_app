import 'package:flutter/material.dart';

/// Displays hashtags in bold dark blue while preserving the surrounding text.
class HashtagText extends StatelessWidget {
  const HashtagText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  static final _hashtagPattern = RegExp(
    r'(?<![\wก-๙])#[\p{L}\p{N}_]+',
    unicode: true,
  );

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    final hashtagStyle = baseStyle.copyWith(
      color: const Color(0xFF1565C0),
      fontWeight: FontWeight.w700,
    );
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final match in _hashtagPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: hashtagStyle,
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}
