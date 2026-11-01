import 'package:flutter_test/flutter_test.dart';
import 'package:campo/features/group_page/data/group_model.dart';
import 'package:campo/features/profile/data/profile_model.dart';

void main() {
  group('Profile and group models', () {
    test('maps profile roles to labels and applies defaults', () {
      final teacher = Profile.fromJson({
        'id': 'teacher-1',
        'username': 'teacher',
        'display_name': 'Teacher',
        'role': 'teacher',
        'is_verified': true,
        'follower_count': 10,
        'following_count': 5,
      });
      final student = Profile.fromJson({
        'id': 'student-1',
        'username': null,
        'display_name': null,
      });

      expect(teacher.roleLabel, 'อาจารย์');
      expect(teacher.isVerified, isTrue);
      expect(student.displayName, 'ผู้ใช้');
      expect(student.roleLabel, 'นักศึกษา');
      expect(student.followerCount, 0);
    });

    test('parses group member count and copies membership state', () {
      final group = Group.fromJson({
        'id': 'group-1',
        'name': 'Flutter Club',
        'description': 'A study group',
        'owner_id': 'owner-1',
        'member_count': 12.0,
        'created_at': '2026-10-27T13:00:00Z',
      }, isMember: false);
      final joined = group.copyWith(isMember: true);

      expect(group.memberCount, 12);
      expect(group.isMember, isFalse);
      expect(joined.isMember, isTrue);
      expect(joined.name, 'Flutter Club');
    });
  });
}
