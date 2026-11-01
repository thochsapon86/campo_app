import 'package:flutter_test/flutter_test.dart';
import 'package:campo/features/post/data/post_model.dart';

void main() {
  group('Post model', () {
    test('parses a public text post with profile data', () {
      final post = Post.fromJson({
        'id': 'post-1',
        'author_id': 'user-1',
        'content': 'Hello Campo',
        'visibility': 'public',
        'type': 'text',
        'media_urls': <String>[],
        'like_count': 3,
        'comment_count': 1,
        'created_at': '2026-10-27T10:00:00Z',
        'profiles': {'display_name': 'Alice', 'avatar_url': 'https://avatar'},
      });

      expect(post.id, 'post-1');
      expect(post.authorDisplayName, 'Alice');
      expect(post.visibility, 'public');
      expect(post.likeCount, 3);
      expect(post.mediaUrls, isEmpty);
    });

    test('applies safe defaults when optional post values are missing', () {
      final post = Post.fromJson({
        'id': 'post-2',
        'author_id': 'user-2',
        'created_at': '2026-10-27T11:00:00Z',
        'media_urls': null,
        'profiles': <Map<String, dynamic>>[],
      });
      expect(post.type, 'text');
      expect(post.visibility, 'public');
      expect(post.likeCount, 0);
      expect(post.commentCount, 0);
      expect(post.mediaUrls, isEmpty);
    });

    test('copyWith changes only the current user reaction', () {
      final original = Post(
        id: 'post-3',
        authorId: 'user-3',
        authorDisplayName: 'Bob',
        groupId: null,
        type: 'image',
        visibility: 'friends',
        content: 'Photo',
        mediaUrls: const ['https://image'],
        likeCount: 2,
        commentCount: 0,
        createdAt: DateTime.utc(2026, 10, 27),
      );

      final reacted = original.copyWith(myReaction: 'love');

      expect(reacted.myReaction, 'love');
      expect(reacted.id, original.id);
      expect(reacted.visibility, 'friends');
      expect(reacted.mediaUrls, original.mediaUrls);
    });
  });
}
