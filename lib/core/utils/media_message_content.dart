import 'dart:convert';

import 'gif_content.dart';

/// URL ของไฟล์สื่อที่เก็บอยู่ในคอลัมน์ content เดิมของข้อความหรือคอมเมนต์
class MessageAttachment {
  const MessageAttachment({required this.url, required this.kind});

  final String url;
  final String kind; // image | video | gif

  Map<String, String> toJson() => {'url': url, 'kind': kind};

  factory MessageAttachment.fromJson(Map<String, dynamic> json) {
    return MessageAttachment(
      url: json['url'] as String,
      kind: json['kind'] as String,
    );
  }
}

/// ข้อความที่แยกออกจากไฟล์แนบ โดยยังอ่านข้อมูล GIF รูปแบบเก่าได้
class MessageContent {
  const MessageContent({required this.text, this.attachments = const []});

  static const _prefix = 'campo-media-v1:';

  final String text;
  final List<MessageAttachment> attachments;

  static String encode({
    required String text,
    required List<MessageAttachment> attachments,
  }) {
    if (attachments.isEmpty) return text;
    return _prefix +
        jsonEncode({
          'text': text,
          'attachments': attachments.map((item) => item.toJson()).toList(),
        });
  }

  factory MessageContent.parse(String raw) {
    if (raw.startsWith(_prefix)) {
      try {
        final data =
            jsonDecode(raw.substring(_prefix.length)) as Map<String, dynamic>;
        final files = data['attachments'] as List<dynamic>? ?? [];
        return MessageContent(
          text: data['text'] as String? ?? '',
          attachments: files
              .whereType<Map<String, dynamic>>()
              .map(MessageAttachment.fromJson)
              .toList(),
        );
      } catch (_) {
        // ถ้าเจอข้อมูลเก่าหรือรูปแบบไม่สมบูรณ์ ให้แสดง content ดิบแทนการซ่อน
        return MessageContent(text: raw);
      }
    }

    // ก่อนเพิ่มไฟล์แนบ GIF จาก GIPHY ถูกบันทึกเป็น URL เปล่า ให้ยังแสดงได้
    final legacyGifUrl = gifUrlFromContent(raw);
    if (legacyGifUrl != null) {
      return MessageContent(
        text: '',
        attachments: [MessageAttachment(url: legacyGifUrl, kind: 'gif')],
      );
    }
    return MessageContent(text: raw);
  }
}
