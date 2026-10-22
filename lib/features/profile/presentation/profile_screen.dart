// วางไฟล์นี้ที่: lib/features/profile/presentation/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/error_message.dart';
import '../../../shared_widgets/user_avatar.dart';
import '../../chat/application/chat_providers.dart';
import '../../chat/presentation/chat_screen.dart';
import '../../feed/presentation/feed_screen.dart' show PostCard;
import '../../post/application/post_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../application/profile_providers.dart';
import '../data/profile_model.dart';
import 'edit_profile_screen.dart';
import 'user_list_screen.dart';

/// หน้าโปรไฟล์ — ใช้ได้ทั้ง 2 แบบด้วย widget เดียว:
/// - userId = null  -> โปรไฟล์ของตัวเอง (แท็บ "โปรไฟล์") มีเมนูแก้ไข/ออกจากระบบ
/// - userId = ของคนอื่น -> โปรไฟล์คนอื่น มีปุ่มติดตามและส่งข้อความ
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.userId});

  final String? userId;

  /// กดติดตาม/เลิกติดตาม แล้วโหลดข้อมูลที่เกี่ยวข้องใหม่ทั้งหมด
  Future<void> _toggleFollow(
    BuildContext context,
    WidgetRef ref,
    String targetId,
    bool currentlyFollowing,
  ) async {
    final repo = ref.read(profileRepositoryProvider);
    final myId = Supabase.instance.client.auth.currentUser!.id;
    try {
      if (currentlyFollowing) {
        await repo.unfollow(targetId);
      } else {
        await repo.follow(targetId);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('ทำรายการไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    } finally {
      // สำเร็จหรือไม่ก็โหลดใหม่ ให้หน้าจอตรงกับข้อมูลจริงเสมอ
      ref.invalidate(isFollowingProvider(targetId));
      ref.invalidate(profileProvider(targetId)); // ตัวเลข follower ของเขา
      ref.invalidate(profileProvider(myId)); // ตัวเลข following ของเรา
    }
  }

  Future<void> _handleFriend(
    BuildContext context,
    WidgetRef ref,
    String targetId,
    String status,
  ) async {
    final repo = ref.read(profileRepositoryProvider);
    try {
      if (status == 'friends') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('ยกเลิกการเป็นเพื่อน?'),
            content: const Text(
              'ต้องการยกเลิกการเป็นเพื่อนกับผู้ใช้นี้หรือไม่',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('ไม่ใช่'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('ยืนยันยกเลิก'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await repo.removeFriend(targetId);
      } else if (status == 'pending_received') {
        await repo.acceptFriendRequest(targetId);
      } else if (status == 'pending_sent') {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('ยกเลิกคำขอเป็นเพื่อน?'),
            content: const Text('ต้องการยกเลิกคำขอเป็นเพื่อนนี้หรือไม่'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('ไม่ใช่'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('ยกเลิกคำขอ'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        await repo.removeFriend(targetId);
      } else {
        await repo.sendFriendRequest(targetId);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('จัดการคำขอเป็นเพื่อนไม่สำเร็จ: ${friendlyError(e)}'),
          ),
        );
      }
    } finally {
      ref.invalidate(friendStatusProvider(targetId));
      ref.invalidate(incomingFriendRequestsProvider);
      ref.invalidate(feedProvider);
    }
  }

  /// กด "ส่งข้อความ": ขอห้องจาก RPC (ไม่เคยคุยกันจะสร้างให้) แล้วเปิดห้อง
  Future<void> _openChat(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) async {
    try {
      final convId = await ref
          .read(chatRepositoryProvider)
          .getOrCreateConversation(profile.id);
      if (!context.mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            conversationId: convId,
            otherUserId: profile.id,
            title: profile.displayName,
            avatarUrl: profile.avatarUrl,
          ),
        ),
      );
      ref.invalidate(chatUnreadCountProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เปิดแชทไม่สำเร็จ: ${friendlyError(e)}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myId = Supabase.instance.client.auth.currentUser!.id;
    final id = userId ?? myId;
    final isMe = id == myId;

    final profileAsync = ref.watch(profileProvider(id));
    final postsAsync = ref.watch(userPostsProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isMe ? 'โปรไฟล์' : (profileAsync.value?.displayName ?? 'โปรไฟล์'),
        ),
        actions: [
          // เมนูเฉพาะโปรไฟล์ตัวเอง
          if (isMe)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'edit') {
                  final profile = profileAsync.value;
                  if (profile == null) return;
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(profile: profile),
                    ),
                  );
                } else if (value == 'settings') {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('แก้ไขโปรไฟล์')),
                PopupMenuItem(value: 'settings', child: Text('ตั้งค่า')),
              ],
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'โหลดโปรไฟล์ไม่สำเร็จ\n${friendlyError(e)}',
            textAlign: TextAlign.center,
          ),
        ),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('ไม่พบผู้ใช้นี้'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(profileProvider(id));
              ref.invalidate(isFollowingProvider(id));
              ref.invalidate(feedProvider); // userPostsProvider ตามไปด้วย
              await ref.read(profileProvider(id).future);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(
                  context,
                  ref,
                  profile,
                  isMe,
                  postCount: postsAsync.value?.length,
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),
                // รายการโพสต์ของผู้ใช้คนนี้
                postsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'โหลดโพสต์ไม่สำเร็จ\n${friendlyError(e)}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  data: (posts) {
                    if (posts.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('ยังไม่มีโพสต์')),
                      );
                    }
                    return Column(
                      children: [
                        for (final post in posts) ...[
                          // tappableAuthor: false = อยู่หน้าโปรไฟล์อยู่แล้ว ไม่ต้องกดชื่อซ้ำ
                          PostCard(
                            post: post,
                            isOwner: post.authorId == myId,
                            tappableAuthor: false,
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// ส่วนหัวโปรไฟล์: อวาตาร์ ชื่อ บทบาท คณะ/สาขา bio สถิติ และปุ่มคำสั่ง
  Widget _buildHeader(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
    bool isMe, {
    int? postCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final muted = Theme.of(context).textTheme.bodySmall;
    final faculty = [
      profile.faculty,
      profile.department,
    ].where((e) => e != null && e.isNotEmpty).join(' · ');

    return Column(
      children: [
        // รูปโปรไฟล์ (ไม่มีรูปจะโชว์ตัวอักษรแรกของชื่อแทน)
        UserAvatar(
          name: profile.displayName,
          url: profile.avatarUrl,
          radius: 44,
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                profile.displayName,
                style: Theme.of(context).textTheme.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (profile.isVerified) ...[
              const SizedBox(width: 4),
              Icon(Icons.verified, size: 20, color: scheme.primary),
            ],
          ],
        ),
        Text('@${profile.username}', style: muted),
        const SizedBox(height: 8),
        Chip(
          label: Text(profile.roleLabel),
          visualDensity: VisualDensity.compact,
        ),
        if (faculty.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(faculty, style: muted, textAlign: TextAlign.center),
        ],
        if (profile.bio != null && profile.bio!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(profile.bio!, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 16),
        // สถิติ: โพสต์ / ผู้ติดตาม / กำลังติดตาม (2 อันหลังแตะดูรายชื่อได้)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _Stat(label: 'โพสต์', value: postCount?.toString() ?? '-'),
            _Stat(
              label: 'ผู้ติดตาม',
              value: '${profile.followerCount}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      UserListScreen(userId: profile.id, showFollowers: true),
                ),
              ),
            ),
            _Stat(
              label: 'กำลังติดตาม',
              value: '${profile.followingCount}',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      UserListScreen(userId: profile.id, showFollowers: false),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (isMe)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(profile: profile),
                ),
              ),
              child: const Text('แก้ไขโปรไฟล์'),
            ),
          )
        else
          _buildOtherUserButtons(context, ref, profile),
      ],
    );
  }

  /// ปุ่มติดตาม + ส่งข้อความ (เฉพาะโปรไฟล์คนอื่น)
  Widget _buildOtherUserButtons(
    BuildContext context,
    WidgetRef ref,
    Profile profile,
  ) {
    final following = ref.watch(isFollowingProvider(profile.id)).value ?? false;
    final friendStatus =
        ref.watch(friendStatusProvider(profile.id)).value ?? 'none';
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: following
                  ? ElevatedButton(
                      onPressed: () =>
                          _toggleFollow(context, ref, profile.id, following),
                      style: _selectedActionButtonStyle(context),
                      child: const Text('กำลังติดตาม'),
                    )
                  : OutlinedButton(
                      onPressed: () =>
                          _toggleFollow(context, ref, profile.id, following),
                      style: _unselectedActionButtonStyle(context),
                      child: const Text('ติดตาม'),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: friendStatus == 'friends'
                  ? ElevatedButton.icon(
                      onPressed: () =>
                          _handleFriend(context, ref, profile.id, friendStatus),
                      style: _selectedActionButtonStyle(context),
                      icon: Icon(
                        friendStatus == 'friends'
                            ? Icons.people
                            : Icons.person_add_alt_1,
                        size: 18,
                      ),
                      label: const Text('เพื่อนแล้ว'),
                    )
                  : OutlinedButton.icon(
                      onPressed: () =>
                          _handleFriend(context, ref, profile.id, friendStatus),
                      style: _unselectedActionButtonStyle(context),
                      icon: Icon(
                        friendStatus == 'friends'
                            ? Icons.people
                            : friendStatus == 'pending_received'
                            ? Icons.how_to_reg
                            : Icons.person_add_alt_1,
                        size: 18,
                      ),
                      label: Text(
                        friendStatus == 'friends'
                            ? 'เพื่อนแล้ว'
                            : friendStatus == 'pending_sent'
                            ? 'ยกเลิกคำขอ'
                            : friendStatus == 'pending_received'
                            ? 'รับเป็นเพื่อน'
                            : 'แอดเพื่อน',
                      ),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openChat(context, ref, profile),
            icon: const Icon(Icons.chat_bubble_outline, size: 18),
            label: const Text('ส่งข้อความ'),
          ),
        ),
      ],
    );
  }

  ButtonStyle _selectedActionButtonStyle(BuildContext context) {
    return ElevatedButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.primary,
      foregroundColor: Colors.white,
      side: BorderSide.none,
    );
  }

  ButtonStyle _unselectedActionButtonStyle(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return OutlinedButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.surface,
      foregroundColor: primary,
      side: BorderSide(color: primary),
    );
  }
}

/// ตัวเลขสถิติ 1 ช่อง (ตัวเลขใหญ่ + ป้ายเล็กใต้) แตะได้ถ้าส่ง onTap มา
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
