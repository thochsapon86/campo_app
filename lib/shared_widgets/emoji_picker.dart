import 'package:flutter/material.dart';

/// แสดงตารางอิโมจิชุดเดียวกันในช่องพิมพ์ของแต่ละฟีเจอร์
Future<String?> showEmojiPicker(BuildContext context) {
  const emojis = [
    '😀', '😄', '😂', '🤣', '😊', '😍', '🥰', '😘',
    '😎', '🥳', '😭', '😢', '😡', '🤔', '👏', '🙌',
    '👍', '👎', '🙏', '❤️', '🔥', '🎉', '✨', '💯',
  ];

  return showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: emojis
              .map(
                (emoji) => InkWell(
                  onTap: () => Navigator.pop(sheetContext, emoji),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(emoji, style: const TextStyle(fontSize: 28)),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    ),
  );
}

/// แทรกอิโมจิที่เลือกตรง cursor หรือแทนที่ข้อความที่เลือกไว้
void insertEmoji(TextEditingController controller, String emoji) {
  final selection = controller.selection;
  final start = selection.isValid ? selection.start : controller.text.length;
  final end = selection.isValid ? selection.end : start;
  final nextText = controller.text.replaceRange(start, end, emoji);
  controller.value = TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(offset: start + emoji.length),
  );
}
