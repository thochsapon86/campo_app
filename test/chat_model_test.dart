import 'package:flutter_test/flutter_test.dart';
import 'package:campo/core/utils/media_message_content.dart';
import 'package:campo/features/chat/data/chat_models.dart';

void main() {
  group('Chat models', () {
    test('uses nickname as the conversation title when available', () {
      final conversation = ChatConversation.fromJson({
        'conversation_id': 'conversation-1',
        'other_user_id': 'user-5',
        'other_display_name': 'Eve',
        'partner_nickname': 'My Friend',
        'last_message': 'See you',
        'last_message_at': '2026-10-27T15:00:00Z',
        'has_unread': true,
      });

      expect(conversation.title, 'My Friend');
      expect(conversation.lastMessagePreview, 'See you');
      expect(conversation.hasUnread, isTrue);
    });

    test('creates the correct preview for media messages', () {
      final raw = MessageContent.encode(
        text: '',
        attachments: const [
          MessageAttachment(url: 'https://image', kind: 'image'),
          MessageAttachment(url: 'https://video', kind: 'video'),
        ],
      );
      final conversation = ChatConversation(
        id: 'conversation-2',
        otherUserId: 'user-6',
        otherDisplayName: 'Frank',
        lastMessage: raw,
      );

      expect(conversation.title, 'Frank');
      expect(conversation.lastMessagePreview, 'ส่งรูปและวิดีโอ');
    });

    test('parses a chat user with optional profile fields', () {
      final user = ChatUser.fromJson({
        'id': 'user-7',
        'display_name': null,
        'username': 'grace',
        'avatar_url': 'https://avatar',
      });

      expect(user.displayName, 'ผู้ใช้');
      expect(user.username, 'grace');
      expect(user.avatarUrl, 'https://avatar');
    });
  });
}
