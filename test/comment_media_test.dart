import 'package:flutter_test/flutter_test.dart';
import 'package:campo/core/utils/gif_content.dart';
import 'package:campo/core/utils/media_message_content.dart';
import 'package:campo/features/post/data/comment_model.dart';

void main() {
  group('Comment and media content', () {
    test('parses a comment and exposes plain text content', () {
      final comment = Comment.fromJson({
        'id': 'comment-1',
        'post_id': 'post-1',
        'author_id': 'user-4',
        'content': 'Nice post!',
        'created_at': '2026-10-27T12:00:00Z',
        'profiles': [
          {'display_name': 'Carol', 'avatar_url': null},
        ],
      });

      expect(comment.authorDisplayName, 'Carol');
      expect(comment.parsedContent.text, 'Nice post!');
      expect(comment.parsedContent.attachments, isEmpty);
    });

    test('encodes and parses text with image and video attachments', () {
      final encoded = MessageContent.encode(
        text: 'See these files',
        attachments: const [
          MessageAttachment(url: 'https://image', kind: 'image'),
          MessageAttachment(url: 'https://video', kind: 'video'),
        ],
      );
      final parsed = MessageContent.parse(encoded);

      expect(parsed.text, 'See these files');
      expect(parsed.attachments, hasLength(2));
      expect(parsed.attachments[0].kind, 'image');
      expect(parsed.attachments[1].url, 'https://video');
    });

    test('keeps malformed media content readable as plain text', () {
      final parsed = MessageContent.parse('campo-media-v1:{invalid-json');

      expect(parsed.text, 'campo-media-v1:{invalid-json');
      expect(parsed.attachments, isEmpty);
    });

    test('recognizes legacy GIPHY GIF URLs only', () {
      expect(
        gifUrlFromContent('https://media.giphy.com/media/demo.gif'),
        'https://media.giphy.com/media/demo.gif',
      );
      expect(gifUrlFromContent('https://example.com/demo.gif'), isNull);
      expect(gifUrlFromContent('not a URL'), isNull);
    });
  });
}
