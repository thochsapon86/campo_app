import 'package:flutter_test/flutter_test.dart';
import 'package:campo/features/post/data/reaction_model.dart';

void main() {
  test('parses a reaction with a joined profile', () {
    final reaction = ReactionEntry.fromJson({
      'type': 'love',
      'created_at': '2026-10-27T14:00:00Z',
      'profiles': {'display_name': 'David'},
    });

    expect(reaction.type, 'love');
    expect(reaction.userDisplayName, 'David');
    expect(reaction.createdAt.isUtc, isFalse);
  });
}
